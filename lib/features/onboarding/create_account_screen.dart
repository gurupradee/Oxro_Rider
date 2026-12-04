import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ui/components.dart' show RiderAuthHeader;
import '../../ui/oxro_localization.dart';
import '../../ui/theme.dart';

/// Local demo registration. Only the email is passed to the rider repository.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key, required this.onRegister});

  final Future<String?> Function(String email) onRegister;

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPassword = false;
  bool _showConfirmation = false;
  bool _submitted = false;
  bool _saving = false;
  String? _error;

  static const _navy = Color(0xff081d53);
  static const _blue = Color(0xff104ad8);

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    String? error;
    try {
      error = await widget.onRegister(_email.text.trim());
    } catch (_) {
      error = 'Could not save this demo account. Try again.';
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
    if (error == null) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final paper = context.dark ? context.colors.surface : const Color(0xfff4f7ff);
    return PopScope(
      canPop: !_saving,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: _navy,
          body: SafeArea(
            bottom: false,
            child: ColoredBox(
              color: paper,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: LayoutBuilder(
                    builder: (_, bounds) => _page(bounds),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BoxConstraints bounds) {
    final headerHeight = bounds.maxWidth * 505 / 875;
    final margin = bounds.maxWidth < 350 ? 18.0 : 24.0;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: bounds.maxHeight),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Stack(children: [
                RiderAuthHeader(
                  height: headerHeight,
                  artwork: 'assets/images/oxro_create_account_header.webp',
                  logoBounds: const Rect.fromLTWH(57 / 875, 114 / 505, 106 / 875, 106 / 505),
                ),
                Positioned(
                  left: 8,
                  top: 0,
                  child: IconButton(
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    color: Colors.white,
                    onPressed: _saving ? null : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
              ]),
              Padding(
                padding: EdgeInsets.fromLTRB(margin, 0, margin, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(
                    header: true,
                    child: OxroText('Create account', style: TextStyle(
                      color: context.dark ? context.colors.onSurface : _navy,
                      fontSize: 32, height: 1.15, fontWeight: FontWeight.w800,
                      letterSpacing: -.8,
                    )),
                  ),
                  const SizedBox(height: 4),
                  OxroText('Set up your rider account.', style: TextStyle(
                    fontSize: 16, color: context.colors.onSurfaceVariant,
                  )),
                ]),
              ),
            ]),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: _fields(),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                margin, 16, margin, 12 + MediaQuery.paddingOf(context).bottom,
              ),
              child: _actions(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fields() {
    return Form(
      key: _form,
      autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _field(
          'Email address', _email, Icons.mail_outline,
          hint: 'name@example.com',
          validator: (value) {
            final email = value?.trim() ?? '';
            return email.length <= 120 && RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
                ? null : 'Enter a valid email address.';
          },
        ),
        const SizedBox(height: 16),
        _field(
          'Password', _password, Icons.lock_outline,
          hint: 'Enter password',
          obscure: !_showPassword,
          toggle: () => setState(() => _showPassword = !_showPassword),
          validator: (v) => v == null || v.trim().isEmpty ? 'Enter a sample password.' : null,
        ),
        const SizedBox(height: 16),
        _field(
          'Confirm password', _confirm, Icons.lock_outline,
          hint: 'Re-enter password',
          obscure: !_showConfirmation,
          toggle: () => setState(() => _showConfirmation = !_showConfirmation),
          last: true,
          validator: (value) {
            if (value == null || value.isEmpty) return 'Re-enter your password.';
            return value == _password.text ? null : 'Passwords do not match.';
          },
        ),
      ]),
    );
  }

  Widget _field(
    String label, TextEditingController controller, IconData icon, {
    required String hint,
    required FormFieldValidator<String> validator,
    bool obscure = false,
    VoidCallback? toggle,
    bool last = false,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ExcludeSemantics(child: OxroText(label, style: const TextStyle(
        fontSize: 15, fontWeight: FontWeight.w700,
      ))),
      const SizedBox(height: 7),
      Semantics(
        label: label,
        child: TextFormField(
          controller: controller,
          enabled: !_saving,
          obscureText: obscure,
          keyboardType: toggle == null ? TextInputType.emailAddress : TextInputType.visiblePassword,
          textInputAction: last ? TextInputAction.done : TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          onFieldSubmitted: last ? (_) => _submit() : null,
          validator: validator,
          decoration: InputDecoration(
            hint: OxroText(hint),
            prefixIcon: Icon(icon),
            suffixIcon: toggle == null ? null : IconButton(
              tooltip: '${obscure ? 'Show' : 'Hide'} ${label.toLowerCase()}',
              onPressed: _saving ? null : toggle,
              icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            filled: true,
            fillColor: context.dark ? context.colors.surfaceContainerLow : Colors.white60,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.dark ? context.colors.outlineVariant : const Color(0xffc3d1ea)),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _actions() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OxroText('Use sample details for this demo.', style: TextStyle(color: context.colors.onSurfaceVariant)),
      if (_error != null) ...[
        const SizedBox(height: 8),
        Semantics(liveRegion: true, child: OxroText(_error!, style: TextStyle(color: context.colors.error))),
      ],
      const SizedBox(height: 16),
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(colors: [_navy, _blue]),
        ),
        child: FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Row(children: [
                  SizedBox(width: 22),
                  Expanded(child: OxroText('Create account', textAlign: TextAlign.center)),
                  Icon(Icons.arrow_forward, size: 22),
                ]),
        ),
      ),
      const SizedBox(height: 6),
      Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const OxroText('Already have an account?'),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: context.dark ? Oxro.paleBlue : _blue),
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const OxroText('Sign in'),
        ),
      ]),
    ],
  );
}
