import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:maplibre_gl/maplibre_gl.dart'
    show CircleOptions, LatLng, MapLibreMapController;
import 'package:url_launcher/url_launcher.dart';

import '../../data/demo_photos.dart';
import '../../data/delivery_zones.dart';
import '../../data/district_location.dart';
import '../../data/models.dart';
import '../../data/partner_controller.dart';
import '../../ui/components.dart';
import '../../ui/free_rider_map.dart';
import '../../ui/theme.dart';
import 'create_account_screen.dart';
import 'partner_login_screen.dart';

class RiderSetupScreen extends StatefulWidget {
  const RiderSetupScreen({super.key, required this.controller});
  final PartnerController controller;

  @override
  State<RiderSetupScreen> createState() => _RiderSetupScreenState();
}

class _RiderSetupScreenState extends State<RiderSetupScreen> {
  static const _selfieKey = 'rider-profile';
  static const _documents = [
    ('aadhaar', 'Aadhaar e-KYC', Icons.fingerprint),
    ('pan', 'PAN Card', Icons.badge_outlined),
    ('dl', 'Driving License', Icons.two_wheeler),
    ('rc', 'Vehicle RC', Icons.description_outlined),
  ];
  final _photos = DemoPhotos();
  final _otp = TextEditingController();
  final _otpFocus = FocusNode();
  final _scroll = ScrollController();
  final _districtSearch = TextEditingController();
  final _zoneSelection = GlobalKey();
  bool _showDistrictResult = false;
  bool get _districtReady => _showDistrictResult &&
      _setup.district.isNotEmpty && _setup.deliveryZones.any((z) => z.district == _setup.district);
  late RiderSetup _setup;
  late RiderSetupStep _step;
  late TextEditingController _phone;
  late TextEditingController _name;
  Future<Uint8List?>? _preview;
  Timer? _resendTimer;
  int _resendIn = 0;
  String? _otpFor;
  String? _loginError;
  bool _locating = false;
  LatLng? _districtGpsPoint;
  bool _capturing = false;
  bool _showDemoLogin = false;

  PartnerController get _controller => widget.controller;
  bool get _busy => _controller.busy || _capturing || _locating;

  @override
  void initState() {
    super.initState();
    final snapshot = _controller.snapshot!;
    _setup = snapshot.riderSetup;
    _step = snapshot.signedIn ? _setup.step : RiderSetupStep.login;
    _showDistrictResult = _setup.district.isNotEmpty;
    _phone = TextEditingController(text: _setup.phone);
    _name = TextEditingController(text: _setup.name);
    if (_setup.selfie.isNotEmpty && _setup.selfie != RiderSetup.demoSelfie) {
      _preview = _photos.read(_setup.selfie);
    }
    if (_step == RiderSetupStep.profile) unawaited(_recoverSelfie());
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otp.dispose();
    _otpFocus.dispose();
    _phone.dispose();
    _name.dispose();
    _scroll.dispose();
    _districtSearch.dispose();
    super.dispose();
  }

  void _show(RiderSetupStep step) {
    FocusScope.of(context).unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _step = step);
  }

  void _back() {
    if (_busy || _step == RiderSetupStep.login) return;
    _show(RiderSetupStep.values[_step.index - 1]);
  }

  Future<void> _advance(RiderSetup next) async {
    if (_busy) return;
    final saved = await runAction(
      context,
      _controller,
      () => _controller.repository.saveRiderSetup(next),
    );
    if (!saved || !mounted) return;
    _setup = _controller.snapshot!.riderSetup;
    _show(_setup.step);
  }

  Future<String?> _emailSession(String email, {required bool register}) async {
    final saved = await _controller.run(
      () => _controller.repository.openDemoEmailSession(email, register: register),
    );
    if (saved) return null;
    return _controller.error ?? 'Please try again in a moment.';
  }

  void _resumeSetup() {
    _setup = _controller.snapshot!.riderSetup;
    _show(_setup.step);
  }

  Future<void> _openRegistration() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateAccountScreen(
          onRegister: (email) => _emailSession(email, register: true),
        ),
      ),
    );
    if (mounted && created == true) _resumeSetup();
  }

  Future<void> _emailDemoSignIn(String email) async {
    final error = await _emailSession(email, register: false);
    if (!mounted) return;
    if (error != null) {
      notice(context, error);
      return;
    }
    _resumeSetup();
  }

  Future<void> _openDemoSession() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final saved = await runAction(
      context,
      _controller,
      _controller.repository.openDemoGuestSession,
    );
    if (!saved || !mounted) return;
    _resumeSetup();
  }

  void _next() =>
      _advance(_setup.copyWith(step: RiderSetupStep.values[_step.index + 1]));

  Future<void> _skipDemoSetup() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    await runAction(
      context,
      _controller,
      _controller.repository.skipDemoRiderSetup,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_step == RiderSetupStep.login && !_showDemoLogin) {
      return PartnerLoginScreen(
        onDemo: () => unawaited(_openDemoSession()),
        onDemoEmailSignIn: _emailDemoSignIn,
        onCreateAccount: _openRegistration,
      );
    }
    if (_step == RiderSetupStep.language) {
      return _languagePage(context);
    }
    if (_step == RiderSetupStep.district) {
      return _districtPage(context);
    }
    if (_step == RiderSetupStep.profile) {
      return _profilePage(context);
    }
    if (_step == RiderSetupStep.vehicle) {
      return _vehiclePage(context);
    }
    if (_step == RiderSetupStep.kyc) {
      return _kycPage(context);
    }
    if (_step == RiderSetupStep.kit) {
      return _kitPage(context);
    }
    final (title, subtitle) = switch (_step) {
      RiderSetupStep.login => (Oxro.appName, 'Demo testing only'),
      RiderSetupStep.language => (
        'Select Language',
        'Choose your preferred app language',
      ),
      RiderSetupStep.district => (
        'Verify District',
        'Tamil Nadu Delivery Network',
      ),
      RiderSetupStep.profile => ('Profile Setup', 'Step 1 of 3 · Live Selfie'),
      RiderSetupStep.vehicle => (
        'Vehicle Setup',
        'Step 2 of 3 · Delivery Ride Type',
      ),
      RiderSetupStep.kyc => ('KYC Verification', 'Step 3 of 3 · Documents'),
      RiderSetupStep.kit => (
        'Rider Kit',
        'T-Shirt & Thermal Delivery Bag',
      ),
      RiderSetupStep.done => (Oxro.appName, 'Opening Home'),
    };
    return PopScope(
      canPop: _step == RiderSetupStep.login,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 88,
          centerTitle: false,
          automaticallyImplyLeading: false,
          leading: _step == RiderSetupStep.login
              ? BackButton(color: Colors.white, onPressed: _busy ? null : () {
                  _resendTimer?.cancel();
                  _otp.clear();
                  setState(() { _showDemoLogin = false; _otpFor = null; _resendIn = 0; _loginError = null; });
                })
              : BackButton(
                  color: Colors.white,
                  onPressed: _busy ? null : _back,
                ),
          systemOverlayStyle: SystemUiOverlayStyle.light,
          backgroundColor: Oxro.navy,
          title: Row(
            children: [
              const BrandLogo(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Heading(title, size: 18, color: Colors.white),
                    Muted(subtitle, color: Oxro.paleBlue),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  if (_step == RiderSetupStep.login) ...[
                    const Heading('Welcome, Rider', size: 28),
                    gap8,
                    const Muted(
                      'This is the existing offline demo. No real authentication or SMS is used.',
                    ),
                    gap16,
                  ],
                  if (_step != RiderSetupStep.done) ...[
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _skipDemoSetup,
                      icon: const Icon(Icons.fast_forward_rounded),
                      label: const OxroText('Skip Demo Setup'),
                    ),
                    gap16,
                  ],
                  if (_step.index >= RiderSetupStep.profile.index &&
                      _step.index <= RiderSetupStep.kyc.index) ...[
                    _SetupProgress(step: _step),
                    gap16,
                  ],
                  ...switch (_step) {
                    RiderSetupStep.login => _login(),
                    RiderSetupStep.language => _language(),
                    RiderSetupStep.district => _district(),
                    RiderSetupStep.profile => _profile(),
                    RiderSetupStep.vehicle => _vehicle(),
                    RiderSetupStep.kyc => _kyc(),
                    RiderSetupStep.kit => _kit(),
                    RiderSetupStep.done => [
                      const Center(child: CircularProgressIndicator()),
                    ],
                  },
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: _footer(),
      ),
    );
  }

  Widget? _footer() {
    final (label, action) = switch (_step) {
      RiderSetupStep.language => (
        'Continue in ${_setup.language.label}',
        _next,
      ),
      RiderSetupStep.district => (
        _setup.district.isEmpty
            ? 'Confirm District & Continue'
            : 'Confirm ${_setup.district} & Continue',
        _districtReady ? _next : null,
      ),
      RiderSetupStep.profile => ('Next: Select Vehicle', _saveProfile),
      RiderSetupStep.vehicle => ('Next: Aadhaar, PAN & License', _next),
      RiderSetupStep.kyc => ('Continue', _next),
      RiderSetupStep.kit => (
        _setup.plan == KitPlan.weekly
            ? 'Go to Home · ₹0 upfront'
            : 'Review Demo Payment · ₹599',
        _finish,
      ),
      _ => ('', null),
    };
    if (label.isEmpty) return null;
    final button = FilledButton.icon(
      onPressed: _busy ? null : action,
      icon: Icon(
        _step == RiderSetupStep.kit ? Icons.two_wheeler : Icons.arrow_forward,
      ),
      label: OxroText(label),
    );
    return BottomAction(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 488),
          child: _step == RiderSetupStep.kyc
              ? Row(
                  children: [
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _advance(
                              _setup.copyWith(
                                step: RiderSetupStep.kit,
                                demoKyc: {},
                              ),
                            ),
                      child: const OxroText('Skip'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: button),
                  ],
                )
              : SizedBox(width: double.infinity, child: button),
        ),
      ),
    );
  }

  List<Widget> _login() => [
    _SetupCard(
      children: [
        TextField(
          controller: _phone,
          enabled: !_busy,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          keyboardType: TextInputType.phone,
          maxLength: 10,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          decoration: const InputDecoration(
            label: OxroText('Mobile Number'),
            prefixText: '+91 ',
            counterText: '',
          ),
          onChanged: (_) => setState(() => _loginError = null),
          onSubmitted: (_) => _sendOtp(),
        ),
        gap12,
        FilledButton.icon(
          onPressed: _busy || (_resendIn > 0 && _otpFor == _phone.text)
              ? null
              : _sendOtp,
          icon: const Icon(Icons.sms_outlined),
          label: OxroText(
            _otpFor == _phone.text && _resendIn > 0
                ? 'Resend in ${_resendIn}s'
                : _otpFor == _phone.text
                ? 'Resend OTP'
                : 'Send OTP',
          ),
        ),
        if (_otpFor == _phone.text) ...[
          gap16,
          Heading('Enter 4-Digit OTP', size: 16),
          gap4,
          Muted('Demo code for +91 ${_phone.text}'),
          gap8,
          TextField(
            controller: _otp,
            focusNode: _otpFocus,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 4,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, letterSpacing: 10),
            decoration: const InputDecoration(
              label: OxroText('OTP'),
              counterText: '',
            ),
            onSubmitted: (_) => _verify(),
          ),
          TextButton(
            onPressed: _busy ? null : () => _otp.text = RiderSetup.demoOtp,
            child: const OxroText('Fill Demo OTP (1234)'),
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _verify,
            style: FilledButton.styleFrom(
              backgroundColor: Oxro.green,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.verified_user_outlined),
            label: const OxroText('Verify & Continue'),
          ),
        ],
        if (_loginError case final error?) ...[
          gap8,
          Muted(error, color: context.colors.error),
        ],
      ],
    ),
    gap12,
    const Muted('Demo OTP is generated in the app. No SMS is sent.'),
  ];

  void _sendOtp() {
    if (_busy || (_resendIn > 0 && _otpFor == _phone.text)) return;
    if (!RiderSetup.validPhone(_phone.text)) {
      setState(() => _loginError = 'Enter your 10-digit mobile number.');
      return;
    }
    setState(() {
      _otpFor = _phone.text;
      _otp.clear();
      _resendIn = 30;
      _loginError = null;
    });
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _resendIn--);
      if (_resendIn == 0) timer.cancel();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _step == RiderSetupStep.login) _otpFocus.requestFocus();
    });
  }

  Future<void> _verify() async {
    if (_busy || _otpFor != _phone.text) return;
    final okay = await _controller.run(
      () => _controller.repository.verifyDemoLogin(_phone.text, _otp.text),
    );
    if (!mounted) return;
    if (!okay) {
      setState(() => _loginError = _controller.error ?? 'Try again.');
      return;
    }
    _resendTimer?.cancel();
    _setup = _controller.snapshot!.riderSetup;
    _show(_setup.step);
  }

  Widget _setupBrandRow({Widget? trailing}) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 16, 16, 0),
    child: Row(
      children: [
        BackButton(color: Colors.white, onPressed: _busy ? null : _back),
        const BrandLogo(),
        const SizedBox(width: 12),
        const Expanded(
          child: OxroText(
            Oxro.appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ),
        if (trailing != null) trailing,
      ],
    ),
  );

  Widget _languagePage(BuildContext context) {
    final dark = context.dark;
    final paper = dark ? context.colors.surface : const Color(0xfff5f8ff);
    final ink = dark ? context.colors.onSurface : const Color(0xff101936);
    const navy = Color(0xff082456);
    final accent = dark ? Oxro.paleBlue : const Color(0xff1247c4);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _back(); },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: navy,
          body: SafeArea(
            bottom: false,
            child: ColoredBox(
              color: paper,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: ListView(
                    controller: _scroll,
                    padding: EdgeInsets.zero,
                    children: [
                      LayoutBuilder(builder: (context, bounds) {
                        final width = bounds.maxWidth;
                        final height = (width * .60).clamp(196.0, 310.0).toDouble();
                        return SizedBox(
                          height: height,
                          child: Stack(fit: StackFit.expand, children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                              child: Image.asset(
                                'assets/images/oxro_language_header.webp',
                                fit: BoxFit.cover,
                                alignment: Alignment.centerRight,
                                excludeFromSemantics: true,
                                errorBuilder: (_, _, _) => const ColoredBox(color: navy),
                              ),
                            ),
                            const Positioned(
                              top: 0, left: 0, right: 0, height: 94,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0xff082456), Color(0xcc082456), Color(0x00082456)],
                                    stops: [0, .57, 1],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 0, left: 0, right: 0,
                              child: _setupBrandRow(),
                            ),
                            Positioned(
                              left: 24, top: 86, bottom: 22, width: width * .48,
                              child: const Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  alignment: Alignment.centerLeft,
                                  fit: BoxFit.scaleDown,
                                  child: OxroText(
                                    'Your language.\nYour journey.',
                                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.15),
                                  ),
                                ),
                              ),
                            ),
                          ]),
                        );
                      }),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Localizations.localeOf(context).languageCode == 'en'
                            ? Text.rich(TextSpan(children: [
                                TextSpan(text: 'Choose your ', style: TextStyle(color: ink)),
                                TextSpan(text: 'language', style: TextStyle(color: accent)),
                              ]), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.7, height: 1.15))
                            : OxroText('Choose your language', style: TextStyle(color: ink, fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.7, height: 1.15)),
                          gap8,
                          const Muted('Select your preferred language to continue.', size: 14),
                          gap24,
                          ..._language(),
                          gap16,
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(Icons.info_outline, size: 18, color: context.colors.onSurfaceVariant),
                            const SizedBox(width: 8),
                            const Expanded(child: Muted('You can change your language later in Profile settings.')),
                          ]),
                          gap8,
                          TextButton(onPressed: _busy ? null : _skipDemoSetup, child: const OxroText('Skip Demo Setup')),
                        ]),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: BottomAction(child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 488),
              child: SizedBox(width: double.infinity, child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white, minimumSize: const Size(0, 54)),
                onPressed: _busy ? null : _next,
                child: Row(children: [
                  const SizedBox(width: 24),
                  Expanded(child: OxroText('Continue in ${_setup.language.label}', textAlign: TextAlign.center)),
                  const Icon(Icons.arrow_forward_rounded),
                ]),
              )),
            ),
          )),
        ),
      ),
    );
  }

  List<Widget> _language() => [
    LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(16) > 23
          ? box.maxWidth : (box.maxWidth - 12) / 2;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final language in RiderLanguage.values)
          SizedBox(width: width, child: _languageCard(language)),
      ]);
    }),
  ];

  Future<void> _selectLanguage(RiderLanguage language) async {
    if (_busy || _setup.language == language) return;
    final saved = await runAction(context, _controller,
      () => _controller.repository.updateRiderLanguage(language));
    if (!mounted || !saved) return;
    setState(() => _setup = _setup.copyWith(language: language));
  }

  Widget _languageCard(RiderLanguage language) {
    final selected = _setup.language == language;
    final dark = context.dark;
    final accent = dark ? Oxro.paleBlue : const Color(0xff1247c4);
    final symbol = switch (language) {
      RiderLanguage.english => 'A',
      RiderLanguage.tamil => 'அ',
      RiderLanguage.kannada => 'ಅ',
      RiderLanguage.hindi => 'अ',
      RiderLanguage.telugu => 'అ',
      RiderLanguage.malayalam => 'അ',
    };
    return Semantics(
      button: true, selected: selected,
      child: Material(
        color: selected ? (dark ? const Color(0xff243656) : const Color(0xffeaf1ff)) : context.colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: selected ? accent : context.colors.outlineVariant, width: selected ? 1.7 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _busy ? null : () => unawaited(_selectLanguage(language)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 36, height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? accent : context.colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: OxroText(symbol, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: selected ? (dark ? Oxro.navy : Colors.white) : accent)),
                  )),
                ),
                const Spacer(),
                Icon(selected ? Icons.check_circle : Icons.radio_button_unchecked, size: 20, color: selected ? accent : context.colors.outline),
              ]),
              gap8,
              Text(language.nativeName, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: context.colors.onSurface)),
              gap4,
              Text(language.label, style: TextStyle(fontSize: 12, color: context.colors.onSurfaceVariant)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _districtPage(BuildContext context) {
    const navy = Color(0xff082456);
    final paper = context.dark ? context.colors.surface : const Color(0xfff5f8ff);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _back(); },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: navy,
          body: SafeArea(bottom: false, child: ColoredBox(color: paper,
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540),
              child: ListView(controller: _scroll, padding: EdgeInsets.zero,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  ClipRRect(borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                    child: ColoredBox(color: navy, child: Column(children: [
                      _setupBrandRow(),
                      const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Heading('Delivery district', size: 25, color: Colors.white, align: TextAlign.center)),
                      const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
                        child: Muted('Choose where you want to deliver.', color: Oxro.paleBlue, size: 13, align: TextAlign.center)),
                    ]))),
                  Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _district())),
                ]))))),
          bottomNavigationBar: !_showDistrictResult ? null : BottomAction(child: Center(heightFactor: 1,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 488),
              child: SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: _busy || !_districtReady ? null : _next,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: OxroText(_districtReady ? 'Continue' : 'Select at least one zone'),
              ))))),
        ),
      ),
    );
  }

  List<Widget> _district() {
    final district = _setup.district;
    final gpsPoint = _districtGpsPoint;
    final selected = _setup.deliveryZones.where((z) => z.district == district).map((z) => z.id).toSet();
    final zones = deliveryZoneCatalog[district] ?? const <String>[];
    final query = _districtSearch.text.trim().toLowerCase();
    return [
      if (!_showDistrictResult) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 1086 / 760,
            child: Image.asset('assets/images/oxro_district_rider.webp',
              width: double.infinity, fit: BoxFit.contain,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const Center(child: Icon(Icons.delivery_dining, size: 100))),
          ),
        ),
        gap16,
        const Heading('Set your delivery area', size: 23, align: TextAlign.center), gap8,
        const Muted('Choose your district and the zones you prefer.', size: 14, align: TextAlign.center), gap16,
        FilledButton.icon(onPressed: _busy ? null : _detectDistrict,
          icon: _locating ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.my_location_rounded),
          label: OxroText(_locating ? 'Detecting district…' : 'Use my current location')),
        gap12,
        OutlinedButton.icon(onPressed: _busy ? null : _openDistrictPicker,
          icon: const Icon(Icons.map_outlined), label: const OxroText('Select district')),
      ] else ...[
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Icon(Icons.location_on_outlined, color: context.colors.primary), const SizedBox(width: 8),
            Expanded(child: Heading(district, size: 20)),
            TextButton(onPressed: _busy ? null : _openDistrictPicker, child: const OxroText('Change'))]),
          Muted(gpsPoint == null ? 'Selected district · Tamil Nadu' : 'Detected district · Tamil Nadu'),
          gap12,
          _DistrictOverviewMap(
            key: ValueKey((district, gpsPoint?.latitude, gpsPoint?.longitude)),
            district: district,
            gpsPoint: gpsPoint,
          ),
          gap8,
          if (gpsPoint == null)
            const Muted('District overview · approximate map centre', size: 11)
          else
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                const Muted('Blue dot · Your current location', size: 11),
                TextButton(
                  onPressed: _openDistrictDataSource,
                  child: const OxroText('Boundary data'),
                ),
              ],
            ),
          gap8,
          OutlinedButton.icon(
            onPressed: _busy ? null : _detectDistrict,
            icon: const Icon(Icons.my_location_rounded),
            label: OxroText(_locating ? 'Detecting…' : 'Use my current location'),
          ),
        ])), gap16,
        Row(
          key: _zoneSelection,
          children: [
            const Expanded(child: Heading('Select delivery zones', size: 20)),
            Tag('${selected.length} selected'),
          ],
        ),
        gap4,
        const Muted('Choose one or more preferred zones. Demo coverage only.'), gap12,
        TextField(controller: _districtSearch, enabled: !_busy, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hint: OxroText('Search zones'), prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isEmpty ? null : IconButton(onPressed: () => setState(_districtSearch.clear), icon: const Icon(Icons.close)))), gap12,
        Panel(padding: EdgeInsets.zero, child: Column(children: [
          for (final name in zones.where((name) => name.toLowerCase().contains(query)))
            CheckboxListTile(value: selected.contains('$district/$name'), title: OxroText(name),
              controlAffinity: ListTileControlAffinity.trailing,
              onChanged: _busy ? null : (checked) => setState(() {
                final ids = {...selected};
                if (checked == true) { ids.add('$district/$name'); } else { ids.remove('$district/$name'); }
                _setup = _setup.copyWith(selectedZoneIds: ids.toList(growable: false));
              })),
          if (!zones.any((name) => name.toLowerCase().contains(query)))
            const Padding(padding: EdgeInsets.all(16), child: Muted('No matching zones.')),
        ])),
      ],
    ];
  }

  void _selectDistrict(String value, {LatLng? gpsPoint}) {
    final keep = _setup.district == value && _setup.selectedZoneIds != null
        ? _setup.deliveryZones.where((z) => z.district == value).map((z) => z.id).toList()
        : <String>[];
    setState(() {
      _setup = _setup.copyWith(district: value, selectedZoneIds: keep);
      _showDistrictResult = true;
      _districtGpsPoint = gpsPoint;
      _districtSearch.clear();
    });
    if (gpsPoint == null) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final zones = _zoneSelection.currentContext;
      if (!mounted || zones == null) return;
      unawaited(Scrollable.ensureVisible(
        zones,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      ));
    });
  }

  Future<void> _openDistrictDataSource() async {
    try {
      if (await launchUrl(
        Uri.parse(districtDataSource),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // The district result is still available if the external link fails.
    }
    if (mounted) notice(context, 'District data: geoBoundaries · ODbL 1.0');
  }

  Future<void> _openDistrictPicker() async {
    if (_busy) return;
    final selected = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => const _DistrictPickerPage()));
    if (!mounted || selected == null) return;
    _selectDistrict(selected);
  }

  Future<void> _detectDistrict() async {
    if (_busy) return;
    setState(() {
      _locating = true;
      _districtGpsPoint = null;
    });
    try {
      if (!kIsWeb) {
        final enabled = await Geolocator.isLocationServiceEnabled()
            .timeout(const Duration(seconds: 5));
        if (!mounted) return;
        if (!enabled) {
          notice(context, 'Turn on device location and try again.');
          return;
        }

        var permission = await Geolocator.checkPermission();
        if (!mounted) return;
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (!mounted) return;
        }
        if (permission == LocationPermission.deniedForever) {
          notice(context, 'Allow location in OXRO Rider app settings and try again.');
          return;
        }
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          notice(context, 'Allow location access or select your district manually.');
          return;
        }
      }

      // The browser prompts from this button tap. It needs a secure context.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );
      if (!mounted || _step != RiderSetupStep.district) return;
      final district = tamilNaduDistrictAt(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMetres: position.accuracy,
      );
      if (district == null) {
        notice(context, 'Could not confirm a Tamil Nadu district from this location. Try again or select your district.');
        return;
      }

      _selectDistrict(
        district,
        gpsPoint: LatLng(position.latitude, position.longitude),
      );
    } on PermissionDeniedException {
      if (mounted) notice(context, kIsWeb
          ? 'Allow location for this site in the browser, then try again.'
          : 'Allow location in OXRO Rider app settings and try again.');
    } on LocationServiceDisabledException {
      if (mounted) notice(context, 'Turn on device location and try again.');
    } on TimeoutException {
      if (mounted) notice(context, 'Location timed out. Try again or select your district.');
    } catch (_) {
      if (mounted) notice(context, kIsWeb
          ? 'Location is unavailable. Check browser location access or select your district.'
          : 'Location is unavailable. Try again or select your district.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Widget _profilePage(BuildContext context) {
    const navy = Color(0xff082456);
    final paper = context.dark ? context.colors.surface : const Color(0xfff5f8ff);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _back(); },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: navy,
          body: SafeArea(bottom: false, child: ColoredBox(color: paper,
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540),
              child: ListView(controller: _scroll, padding: EdgeInsets.zero,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  ClipRRect(borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                    child: ColoredBox(color: navy, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _setupBrandRow(),
                      Padding(padding: const EdgeInsets.fromLTRB(22, 12, 22, 22), child: Row(children: [
                        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Muted('STEP 1 OF 3', color: Oxro.paleBlue, size: 11), gap8,
                          Heading('Set up your profile', size: 26, color: Colors.white), gap8,
                          Muted('Add your details and a clear selfie to get started.', color: Oxro.paleBlue, size: 13),
                        ])),
                        const SizedBox(width: 12),
                        Container(width: 76, height: 76, decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .09), borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24)),
                          child: const Icon(Icons.face_retouching_natural, size: 43, color: Colors.white)),
                      ])),
                    ]))),
                  Padding(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Container(height: 4, decoration: BoxDecoration(
                              color: i == 0 ? context.colors.primary : context.colors.outlineVariant,
                              borderRadius: BorderRadius.circular(4))), gap8,
                            OxroText(['Profile', 'Vehicle', 'KYC'][i], style: TextStyle(fontSize: 12,
                              fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500,
                              color: i == 0 ? context.colors.primary : context.colors.onSurfaceVariant)),
                          ])),
                        ],
                      ]), gap16,
                      ..._profile(), gap8,
                      TextButton(onPressed: _busy ? null : _skipDemoSetup, child: const OxroText('Skip Demo Setup')),
                    ])),
                ]))))),
          bottomNavigationBar: BottomAction(child: Center(heightFactor: 1,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 488),
              child: FilledButton(style: FilledButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white,
                minimumSize: const Size(0, 54)), onPressed: _busy ? null : _saveProfile,
                child: const Row(children: [SizedBox(width: 24),
                  Expanded(child: OxroText('Continue to vehicle setup', textAlign: TextAlign.center)),
                  Icon(Icons.arrow_forward_rounded)])),
            ))),
        ),
      ),
    );
  }

  List<Widget> _profile() => [
    _SetupCard(children: [
      const SectionTitle('Personal details'), gap12,
      TextField(controller: _name, enabled: !_busy, textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done, maxLength: 80,
        decoration: const InputDecoration(label: OxroText('Full name'), hint: OxroText('Enter your full name'),
          prefixIcon: Icon(Icons.person_outline_rounded), counterText: '')),
      if (_setup.email.trim().isNotEmpty) ...[
        gap12, InputDecorator(decoration: const InputDecoration(label: OxroText('Registered email'), prefixIcon: Icon(Icons.mail_outline)),
          child: OxroText(_setup.email, softWrap: true)),
      ] else if (_setup.phone.trim().isNotEmpty) ...[
        gap12, InputDecorator(decoration: const InputDecoration(label: OxroText('Demo mobile number'), prefixIcon: Icon(Icons.phone_outlined)),
          child: OxroText(_setup.formattedPhone)),
      ],
    ]), gap16,
    _SetupCard(children: [
      Row(children: [const Expanded(child: SectionTitle('Live selfie')),
        if (_setup.selfie.isNotEmpty) Tag(_setup.selfie == RiderSetup.demoSelfie ? 'Demo photo' : 'Photo added', tone: TagTone.green),
      ]), gap4,
      const Muted('Face the camera and keep your face clearly visible.'), gap16,
      Center(child: SizedBox(width: 164, height: 164, child: Stack(alignment: Alignment.center, children: [
        Container(width: 164, height: 164, decoration: BoxDecoration(shape: BoxShape.circle,
          border: Border.all(color: _setup.selfie.isEmpty ? context.colors.outlineVariant : context.success, width: 2))),
        ClipOval(child: SizedBox.square(dimension: 148, child: _setup.selfie == RiderSetup.demoSelfie
          ? Image.asset('assets/images/rider.webp', fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.person_outline, size: 58))
          : FutureBuilder<Uint8List?>(future: _preview, builder: (context, shot) {
            if (shot.data != null) return Image.memory(shot.data!, fit: BoxFit.cover);
            if (shot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
            return _SelfieScanGuide(active: _setup.selfie.isEmpty && !_capturing);
          }))),
        if (_setup.selfie.isNotEmpty) Positioned(bottom: 2, right: 2,
          child: CircleAvatar(radius: 18, backgroundColor: context.success,
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 21))),
      ]))), gap16,
      Wrap(alignment: WrapAlignment.center, spacing: 14, runSpacing: 8, children: [
        _selfieTip(Icons.light_mode_outlined, 'Good lighting'),
        _selfieTip(Icons.face_outlined, 'Face visible'),
      ]), gap16,
      FilledButton.icon(onPressed: _busy ? null : _captureSelfie,
        icon: _capturing ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.camera_alt_outlined),
        label: OxroText(_capturing ? 'Opening camera…' : _setup.selfie.isEmpty ? 'Capture selfie' : 'Retake selfie')),
      TextButton(onPressed: _busy ? null : () => _setSelfie(RiderSetup.demoSelfie), child: const OxroText('Use demo selfie')),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, color: context.colors.onSurfaceVariant, size: 16), const SizedBox(width: 8),
        const Expanded(child: Muted('Photo capture only. Identity verification is not active in this demo.')),
      ]),
    ]),
  ];

  Widget _selfieTip(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 17, color: context.colors.primary), const SizedBox(width: 5), Muted(text),
  ]);

  Future<void> _captureSelfie() async {
    if (_busy) return;
    setState(() => _capturing = true);
    try {
      final ref = kIsWeb
          ? await _photos.captureProfile(ImageSource.camera)
          : await _photos.capture(
              _selfieKey,
              ImageSource.camera,
              preferredCamera: CameraDevice.front,
            );
      if (mounted && ref != null) _setSelfie(ref);
    } catch (_) {
      if (mounted)
        notice(
          context,
          'Camera unavailable. Try again or use the demo selfie.',
        );
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _recoverSelfie() async {
    if (kIsWeb) return;
    try {
      final ref = await _photos.recover(_selfieKey);
      if (mounted && ref != null) _setSelfie(ref);
    } catch (_) {
      // The rider can reopen the camera.
    }
  }

  void _setSelfie(String ref) => setState(() {
    _setup = _setup.copyWith(selfie: ref);
    _preview = ref == RiderSetup.demoSelfie ? null : _photos.read(ref);
  });

  void _saveProfile() {
    final name = _name.text.trim();
    if (name.isEmpty || _setup.selfie.isEmpty) {
      notice(context, 'Enter your name and add a selfie to continue.');
      return;
    }
    _advance(_setup.copyWith(step: RiderSetupStep.vehicle, name: name));
  }

  String _vehicleAsset(RiderVehicle vehicle) => switch (vehicle) {
    RiderVehicle.bike => 'assets/images/oxro_vehicle_petrol.webp',
    RiderVehicle.electric => 'assets/images/oxro_vehicle_electric.webp',
    RiderVehicle.bicycle => 'assets/images/oxro_vehicle_bicycle.webp',
  };

  IconData _vehicleIcon(RiderVehicle vehicle) => switch (vehicle) {
    RiderVehicle.bike => Icons.two_wheeler,
    RiderVehicle.electric => Icons.electric_moped,
    RiderVehicle.bicycle => Icons.pedal_bike,
  };

  String _vehicleDescription(RiderVehicle vehicle) => switch (vehicle) {
    RiderVehicle.bike => 'Petrol two-wheeler',
    RiderVehicle.electric => 'Electric two-wheeler',
    RiderVehicle.bicycle => 'Cycle for nearby deliveries',
  };

  Widget _vehiclePhoto(RiderVehicle vehicle) => Image.asset(
    _vehicleAsset(vehicle),
    fit: BoxFit.contain,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => Center(child: Icon(_vehicleIcon(vehicle),
      size: 38, color: const Color(0xff082456))),
  );

  Widget _vehiclePage(BuildContext context) {
    const navy = Color(0xff082456);
    final paper = context.dark ? context.colors.surface : const Color(0xfff5f8ff);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _back(); },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: navy,
          body: SafeArea(bottom: false, child: ColoredBox(color: paper,
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540),
              child: ListView(controller: _scroll, padding: EdgeInsets.zero, children: [
                ClipRRect(borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
                  child: DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xff071a40), Color(0xff124184)])),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _setupBrandRow(),
                      Padding(padding: const EdgeInsets.fromLTRB(22, 12, 22, 34),
                        child: Row(children: [
                          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Muted('STEP 2 OF 3', color: Oxro.paleBlue, size: 11), gap8,
                            Heading('Your ride.\nYour journey.', size: 29, color: Colors.white), gap8,
                            Muted('Choose the vehicle you use for deliveries.', color: Oxro.paleBlue, size: 13),
                          ])),
                          const SizedBox(width: 12),
                          Container(width: 64, height: 64, decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .09), borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white24)),
                            child: const Icon(Icons.route_outlined, color: Colors.white, size: 34)),
                        ])),
                    ]))),
                Padding(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      for (var i = 0; i < 3; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(height: 4, decoration: BoxDecoration(
                            color: i == 0 ? context.success : i == 1 ? context.colors.primary : context.colors.outlineVariant,
                            borderRadius: BorderRadius.circular(4))), gap8,
                          OxroText(['Profile', 'Vehicle', 'KYC'][i], style: TextStyle(fontSize: 12,
                            fontWeight: i == 1 ? FontWeight.w700 : FontWeight.w500,
                            color: i == 1 ? context.colors.primary : context.colors.onSurfaceVariant)),
                        ])),
                      ],
                    ]), gap16,
                    ..._vehicle(),
                    gap8,
                    TextButton(onPressed: _busy ? null : _skipDemoSetup, child: const OxroText('Skip Demo Setup')),
                  ])),
              ]))))),
          bottomNavigationBar: BottomAction(child: Center(heightFactor: 1,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 488),
              child: FilledButton(style: FilledButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white,
                minimumSize: const Size(0, 54)), onPressed: _busy ? null : _next,
                child: const Row(children: [SizedBox(width: 24),
                  Expanded(child: OxroText('Continue to KYC', textAlign: TextAlign.center)),
                  Icon(Icons.arrow_forward_rounded)])),
            ))),
        ),
      ),
    );
  }

  List<Widget> _vehicle() => [
    const Heading('Select your vehicle', size: 22), gap4,
    const Muted('Tap a vehicle below to select it.'), gap12,
    Panel(padding: EdgeInsets.zero, outline: context.colors.outlineVariant,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ColoredBox(color: const Color(0xffe7effb), child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.check_circle, size: 16, color: Color(0xff082456)),
              const SizedBox(width: 6),
              const Expanded(child: OxroText('SELECTED VEHICLE', style: TextStyle(color: Color(0xff082456),
                fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .5))),
            ]),
            SizedBox(height: 172, width: double.infinity,
              child: AnimatedSwitcher(duration: MediaQuery.of(context).disableAnimations
                ? Duration.zero : const Duration(milliseconds: 220),
                child: SizedBox.expand(key: ValueKey(_setup.vehicle), child: _vehiclePhoto(_setup.vehicle)))),
          ]))),
        Padding(padding: const EdgeInsets.all(15), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Heading(_setup.vehicle.label, size: 19), gap4,
            Muted(_vehicleDescription(_setup.vehicle), size: 13),
          ])),
          Icon(Icons.check_circle_rounded, color: context.success, size: 24),
        ])),
      ])), gap12,
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (i, vehicle) in RiderVehicle.values.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(child: _vehicleOption(vehicle)),
      ],
    ]), gap16,
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.info_outline, color: context.colors.onSurfaceVariant, size: 18),
      const SizedBox(width: 8),
      const Expanded(child: Muted('Your selected vehicle will be used in the next document verification step.')),
    ]),
  ];

  Widget _vehicleOption(RiderVehicle vehicle) {
    final selected = _setup.vehicle == vehicle;
    final label = switch (vehicle) {
      RiderVehicle.bike => 'Petrol bike',
      RiderVehicle.electric => 'Electric',
      RiderVehicle.bicycle => 'Bicycle',
    };
    return Semantics(button: true, selected: selected, label: vehicle.label,
      child: Panel(padding: const EdgeInsets.all(7),
        outline: selected ? context.colors.primary : context.colors.outlineVariant,
        borderWidth: selected ? 2 : 1,
        color: selected ? context.colors.primary.withValues(alpha: .07) : null,
        onTap: _busy ? null : () => setState(() => _setup = _setup.copyWith(vehicle: vehicle)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(alignment: Alignment.centerRight, child: Icon(
            selected ? Icons.check_circle : Icons.radio_button_unchecked,
            color: selected ? context.colors.primary : context.colors.outline, size: 18)),
          gap4,
          ClipRRect(borderRadius: BorderRadius.circular(9), child: ColoredBox(
            color: const Color(0xffe7effb), child: SizedBox(height: 62, child: _vehiclePhoto(vehicle)))),
          gap8,
          OxroText(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? context.colors.primary : context.colors.onSurface)),
        ])));
  }

  Widget _kycPage(BuildContext context) {
    const navy = Color(0xff082456);
    final paper = context.dark ? context.colors.surface : const Color(0xfff5f8ff);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _back(); },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: navy,
          body: SafeArea(bottom: false, child: ColoredBox(color: paper,
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540),
              child: ListView(controller: _scroll, padding: EdgeInsets.zero, children: [
                ClipRRect(borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
                  child: DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xff071a40), Color(0xff124184)])),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _setupBrandRow(),
                      Padding(padding: const EdgeInsets.fromLTRB(22, 12, 18, 28),
                        child: Row(children: [
                          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Muted('STEP 3 OF 3', color: Oxro.paleBlue, size: 11), gap8,
                            Heading('Verify your\nidentity', size: 28, color: Colors.white), gap8,
                            Muted('Complete your document checks.', color: Oxro.paleBlue, size: 13),
                          ])),
                          const SizedBox(width: 8),
                          Flexible(child: Image.asset('assets/images/oxro_kyc_header.webp',
                            fit: BoxFit.contain, height: 126, excludeFromSemantics: true,
                            errorBuilder: (_, _, _) => const Icon(Icons.verified_user_outlined, color: Colors.white, size: 64))),
                        ])),
                    ]))),
                Padding(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      for (var i = 0; i < 3; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(height: 4, decoration: BoxDecoration(
                            color: i < 2 ? context.success : context.colors.primary,
                            borderRadius: BorderRadius.circular(4))), gap8,
                          OxroText(['Profile', 'Vehicle', 'KYC'][i], style: TextStyle(fontSize: 12,
                            fontWeight: i == 2 ? FontWeight.w700 : FontWeight.w500,
                            color: i == 2 ? context.colors.primary : context.colors.onSurfaceVariant)),
                        ])),
                      ],
                    ]), gap16,
                    ..._kyc(),
                    gap8,
                    TextButton(onPressed: _busy ? null : _skipDemoSetup, child: const OxroText('Skip Demo Setup')),
                  ])),
              ]))))),
          bottomNavigationBar: _footer(),
        ),
      ),
    );
  }

  List<Widget> _kyc() {
    final count = _documents.where((doc) => _setup.demoKyc.contains(doc.$1)).length;
    return [
      Row(children: [
        const Expanded(child: Heading('Your documents', size: 22)),
        Tag('$count / ${_documents.length} checked', tone: TagTone.neutral),
      ]), gap8,
      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
        value: count / _documents.length, minHeight: 5,
        color: context.success, backgroundColor: context.colors.outlineVariant)),
      gap12,
      const Muted('Demo only. No real OTP or document upload is performed.'), gap16,
      for (final (id, label, icon) in _documents) ...[
        _kycDocument(id, label, icon), gap12,
      ],
    ];
  }

  Widget _kycDocument(String id, String label, IconData icon) {
    final checked = _setup.demoKyc.contains(id);
    final asset = switch (id) {
      'aadhaar' => 'assets/images/oxro_kyc_aadhaar.webp',
      'pan' => 'assets/images/oxro_kyc_pan.webp',
      'dl' => 'assets/images/oxro_kyc_dl.webp',
      'rc' => 'assets/images/oxro_kyc_rc.webp',
      _ => null,
    };
    final detail = switch (id) {
      'aadhaar' => 'Aadhaar OTP check',
      'pan' => 'Bank payout identity check',
      'dl' => 'Driving licence check',
      'rc' => _setup.vehicle == RiderVehicle.bike
          ? 'Petrol bike document' : 'Optional for this vehicle',
      _ => 'Document verification',
    };
    return Panel(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(width: 94, height: 72, padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: context.colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12)),
            child: asset == null
              ? Icon(icon, size: 34, color: context.colors.primary)
              : Image.asset(asset, fit: BoxFit.contain, excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => Icon(icon, size: 34, color: context.colors.primary))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Heading(label, size: 16), gap4,
            Muted(detail, size: 12), gap8,
            Tag(checked ? 'Demo verified' : 'Pending', tone: checked ? TagTone.green : TagTone.neutral),
          ])),
          Icon(checked ? Icons.check_circle : Icons.chevron_right_rounded,
            color: checked ? context.success : context.colors.onSurfaceVariant, size: 21),
        ]),
        if (!checked) ...[
          gap12,
          OutlinedButton.icon(
            onPressed: _busy ? null : () => setState(() => _setup = _setup.copyWith(demoKyc: {..._setup.demoKyc, id})),
            icon: const Icon(Icons.verified_user_outlined, size: 18),
            label: OxroText(switch (id) {
              'aadhaar' => 'Send & Verify Demo OTP',
              'pan' => 'Verify Demo PAN',
              'dl' => 'Verify Demo DL OTP',
              _ => 'Verify Demo RC',
            }),
          ),
        ],
      ],
    ));
  }

  Widget _kitPage(BuildContext context) {
    const navy = Color(0xff082456);
    final paper = context.dark ? context.colors.surface : const Color(0xfff5f8ff);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _back(); },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: navy,
          body: SafeArea(bottom: false, child: ColoredBox(color: paper,
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540),
              child: ListView(controller: _scroll, padding: EdgeInsets.zero, children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [Color(0xff071a40), Color(0xff124184)])),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _setupBrandRow(
                        trailing: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 64, maxWidth: 100),
                          child: TextButton(
                            onPressed: _busy ? null : _skipDemoSetup,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white38,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const OxroText('Skip', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const Padding(padding: EdgeInsets.fromLTRB(22, 16, 22, 27),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Muted('FINAL STEP · PARTNER KIT', color: Oxro.paleBlue, size: 11), gap8,
                          Heading('Gear up for delivery', size: 28, color: Colors.white), gap8,
                          Muted('Your uniform and delivery bag, ready for your first ride.', color: Oxro.paleBlue, size: 13),
                        ])),
                    ]))),
                Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    ..._kit(),
                  ])),
              ]))))),
          bottomNavigationBar: _footer(),
        ),
      ),
    );
  }

  Widget _kitProduct(String asset, String title, String description, IconData fallback) {
    return Panel(padding: const EdgeInsets.all(10), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(borderRadius: BorderRadius.circular(12), child: AspectRatio(
          aspectRatio: .88,
          child: ColoredBox(color: const Color(0xffe5edf7), child: Image.asset(
            asset, fit: BoxFit.contain, excludeFromSemantics: true,
            errorBuilder: (_, _, _) => Center(child: Icon(fallback, color: Oxro.navy, size: 48)),
          )),
        )),
        gap12, Heading(title, size: 15), gap4,
        Muted(description, size: 12), gap8,
        const Tag('Qty 1', tone: TagTone.neutral),
      ]));
  }

  Widget _kitPlan(KitPlan plan, String title, String subtitle, String price, String total) {
    final selected = _setup.plan == plan;
    return Semantics(button: true, selected: selected, child: Panel(
      outline: selected ? context.colors.primary : context.colors.outlineVariant,
      borderWidth: selected ? 1.7 : 1,
      onTap: _busy ? null : () => setState(() => _setup = _setup.copyWith(plan: plan)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? context.colors.primary : context.colors.onSurfaceVariant, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Heading(title, size: 16), gap4, Muted(subtitle, size: 12),
          ])),
          const SizedBox(width: 8),
          Mono(price, size: 19, color: context.colors.primary),
        ]),
        gap12, const Divider(height: 1), gap8,
        Row(children: [const Expanded(child: Muted('Total kit cost')), OxroText(total,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))]),
      ]),
    ));
  }

  List<Widget> _kit() => [
    const SectionTitle('Your partner essentials'), gap4,
    const Muted('One official T-shirt and one thermal delivery bag.'), gap12,
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: _kitProduct('assets/images/oxro_kit_tshirt.webp', 'OXRO T-shirt', 'Navy blue uniform', Icons.checkroom_outlined)),
      const SizedBox(width: 10),
      Expanded(child: _kitProduct('assets/images/oxro_kit_bag.webp', 'Delivery bag', 'Insulated food carrier', Icons.backpack_outlined)),
    ]), gap16,
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Expanded(child: Heading('Select T-shirt size', size: 17)), Tag('Size ${_setup.kitSize}')]),
      gap8, Muted(riderKitSizes[_setup.kitSize]!), gap12,
      Wrap(spacing: 8, runSpacing: 6, children: [
        for (final size in riderKitSizes.keys)
          ChoiceChip(label: OxroText(size), selected: _setup.kitSize == size,
            onSelected: _busy ? null : (_) => setState(() => _setup = _setup.copyWith(kitSize: size))),
      ]),
    ])), gap24,
    const SectionTitle('Choose payment plan'), gap4,
    const Muted('Select how you would like to pay for your kit.'), gap12,
    _kitPlan(KitPlan.weekly, 'Weekly earnings plan', '₹150/week for 4 weeks', '₹0 now', '₹600'), const SizedBox(height: 10),
    _kitPlan(KitPlan.upfront, 'One-time payment', 'Pay the full kit fee upfront', '₹599', '₹599'), gap16,
    Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Heading('Kit summary', size: 17), gap8,
      DetailRow('Items', '1 T-shirt + 1 bag'),
      DetailRow('T-shirt size', _setup.kitSize),
      DetailRow('Payment plan', _setup.plan == KitPlan.weekly ? 'Weekly earnings' : 'One-time payment'),
      const Divider(),
      DetailRow('Pay now', _setup.plan == KitPlan.weekly ? '₹0' : '₹599', emphasis: true),
      if (_setup.plan == KitPlan.weekly) const DetailRow('Future deductions (demo)', '₹150 × 4 weeks'),
    ])), gap12,
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.info_outline, color: context.colors.onSurfaceVariant, size: 19),
      const SizedBox(width: 8),
      const Expanded(child: Muted('Demo activation saves your plan choice. Charges and deductions are simulated.')),
    ]),
  ];

  Future<void> _finish() async {
    if (_busy) return;
    if (_setup.plan == KitPlan.upfront &&
        !await confirm(
          context,
          'Demo Kit Payment',
          'Simulate the ₹599 kit payment and finish setup.',
          'Confirm Demo Payment',
        )) {
      return;
    }
    if (mounted) await _advance(_setup.copyWith(step: RiderSetupStep.done));
  }
}


class _DistrictPickerPage extends StatefulWidget {
  const _DistrictPickerPage();
  @override
  State<_DistrictPickerPage> createState() => _DistrictPickerPageState();
}
class _DistrictPickerPageState extends State<_DistrictPickerPage> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final names = tamilNaduDistricts.where((d) => deliveryZoneMatches(DeliveryZone(d, d), _query)).toList();
    return Scaffold(appBar: AppBar(title: const OxroText('Select district')),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: TextField(onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(hint: OxroText('Search district'), prefixIcon: Icon(Icons.search)))),
        Expanded(child: names.isEmpty ? const Center(child: Muted('No districts found')) : ListView.separated(
          itemCount: names.length, separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) => ListTile(leading: const Icon(Icons.location_on_outlined),
            title: OxroText(names[i]), subtitle: const OxroText('Tamil Nadu'), trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pop(names[i])))),
      ])));
  }
}

class _DistrictOverviewMap extends StatelessWidget {
  const _DistrictOverviewMap({
    super.key,
    required this.district,
    required this.gpsPoint,
  });

  final String district;
  final LatLng? gpsPoint;

  // Approximate district headquarters, not GPS positions or service boundaries.
  static const centres = <String, LatLng>{
    'Ariyalur': LatLng(11.14,79.08), 'Chengalpattu': LatLng(12.69,79.98),
    'Chennai': LatLng(13.08,80.27), 'Coimbatore': LatLng(11.02,76.96),
    'Cuddalore': LatLng(11.75,79.77), 'Dharmapuri': LatLng(12.13,78.16),
    'Dindigul': LatLng(10.37,77.98), 'Erode': LatLng(11.34,77.72),
    'Kallakurichi': LatLng(11.74,78.96), 'Kancheepuram': LatLng(12.83,79.70),
    'Kanniyakumari': LatLng(8.18,77.43), 'Karur': LatLng(10.96,78.08),
    'Krishnagiri': LatLng(12.52,78.21), 'Madurai': LatLng(9.93,78.12),
    'Mayiladuthurai': LatLng(11.10,79.65), 'Nagapattinam': LatLng(10.77,79.84),
    'Namakkal': LatLng(11.22,78.17), 'Nilgiris': LatLng(11.41,76.70),
    'Perambalur': LatLng(11.23,78.88), 'Pudukkottai': LatLng(10.38,78.82),
    'Ramanathapuram': LatLng(9.36,78.84), 'Ranipet': LatLng(12.93,79.33),
    'Salem': LatLng(11.66,78.15), 'Sivaganga': LatLng(9.85,78.48),
    'Tenkasi': LatLng(8.96,77.32), 'Thanjavur': LatLng(10.79,79.14),
    'Theni': LatLng(10.01,77.48), 'Thoothukudi': LatLng(8.76,78.13),
    'Tiruchirappalli': LatLng(10.81,78.69), 'Tirunelveli': LatLng(8.71,77.76),
    'Tirupathur': LatLng(12.50,78.57), 'Tiruppur': LatLng(11.11,77.34),
    'Tiruvallur': LatLng(13.14,79.91), 'Tiruvannamalai': LatLng(12.23,79.07),
    'Tiruvarur': LatLng(10.77,79.64), 'Vellore': LatLng(12.92,79.13),
    'Viluppuram': LatLng(11.94,79.49), 'Virudhunagar': LatLng(9.59,77.95),
  };
  Future<void> _drawGpsPoint(MapLibreMapController map, LatLng point) async {
    try {
      await map.addCircle(CircleOptions(
        geometry: point,
        circleRadius: 8,
        circleColor: '#1674d1',
        circleStrokeColor: '#ffffff',
        circleStrokeWidth: 3,
      ));
    } catch (_) {
      // A map reload can dispose the style before the marker is drawn.
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = gpsPoint;
    final point = current ?? centres[district];
    if (point == null) {
      return const SizedBox(
        height: 90,
        child: Center(child: Muted('District map unavailable. You can still select zones.')),
      );
    }
    return SizedBox(
      height: 210,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: FreeRiderMap(
          center: point,
          zoom: current == null ? 10 : 12,
          captureGestures: false,
          openAreaOnFailure: true,
          onStyleReady: current == null ? null : (map) {
            unawaited(_drawGpsPoint(map, current));
          },
        ),
      ),
    );
  }
}

class _SetupProgress extends StatelessWidget {
  const _SetupProgress({required this.step});
  final RiderSetupStep step;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final (index, text) in ['Profile', 'Vehicle', 'KYC'].indexed)
        Tag(
          '${index + 1}. $text',
          tone: step.index - RiderSetupStep.profile.index == index
              ? TagTone.green
              : TagTone.neutral,
        ),
    ],
  );
}

class _SetupCard extends StatelessWidget {
  const _SetupCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _SetupChoice extends StatelessWidget {
  const _SetupChoice({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Panel(
      padding: EdgeInsets.zero,
      outline: selected ? context.colors.primary : null,
      color: selected ? context.colors.secondaryContainer : null,
      child: ListTile(
        onTap: onTap,
        leading: icon == null
            ? null
            : Icon(icon, color: context.colors.primary),
        title: Heading(title, size: 15),
        subtitle: Muted(subtitle),
        trailing: Icon(
          selected ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 19,
          color: selected ? context.colors.primary : context.colors.outline,
        ),
      ),
    ),
  );
}

// Animated framing guide only: never performs facial recognition or liveness checks.
class _SelfieScanGuide extends StatefulWidget {
  const _SelfieScanGuide({required this.active});
  final bool active;
  @override
  State<_SelfieScanGuide> createState() => _SelfieScanGuideState();
}

class _SelfieScanGuideState extends State<_SelfieScanGuide> with SingleTickerProviderStateMixin {
  late final AnimationController _scan = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  void _sync() {
    if (widget.active && !MediaQuery.of(context).disableAnimations) {
      if (!_scan.isAnimating) _scan.repeat(reverse: true);
    } else { _scan.stop(); _scan.value = .5; }
  }
  @override
  void didChangeDependencies() { super.didChangeDependencies(); _sync(); }
  @override
  void didUpdateWidget(covariant _SelfieScanGuide oldWidget) { super.didUpdateWidget(oldWidget); _sync(); }
  @override
  void dispose() { _scan.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ColoredBox(color: context.colors.surfaceContainerLow,
    child: Stack(alignment: Alignment.center, children: [
      Icon(Icons.face_retouching_natural, size: 62, color: context.colors.primary),
      if (widget.active) AnimatedBuilder(animation: _scan, builder: (context, _) => Align(
        alignment: Alignment(0, -.65 + 1.3 * _scan.value),
        child: Container(width: 100, height: 2, decoration: BoxDecoration(
          color: context.colors.primary.withValues(alpha: .55), borderRadius: BorderRadius.circular(2))))),
    ]));
}
