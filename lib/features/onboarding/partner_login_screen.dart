import 'package:flutter/material.dart';
import '../../ui/oxro_localization.dart';
import 'package:flutter/services.dart';

import '../../ui/components.dart';
import '../../ui/theme.dart';

const _heroAsset = 'assets/images/oxro_login_header.webp';
const _navy = Color(0xff082456);
const _blue = Color(0xff1247c4);

class PartnerLoginScreen extends StatefulWidget {
  const PartnerLoginScreen({
    super.key,
    required this.onDemo,
    this.onEmailSignIn,
    this.onDemoEmailSignIn,
    this.onGoogle,
    this.onApple,
    this.onResetPassword,
    this.onCreateAccount,
    this.onContactSupport,
  });

  final VoidCallback onDemo;
  final Future<void> Function(String email)? onDemoEmailSignIn;
  final Future<void> Function(String email, String password)? onEmailSignIn;
  final Future<void> Function()? onGoogle;
  final Future<void> Function()? onApple;
  final Future<void> Function(String email)? onResetPassword;
  final Future<void> Function()? onCreateAccount;
  final Future<void> Function()? onContactSupport;

  @override
  State<PartnerLoginScreen> createState() => _PartnerLoginScreenState();
}

class _PartnerLoginScreenState extends State<PartnerLoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _demo() {
    FocusScope.of(context).unfocus();
    _password.clear();
    widget.onDemo();
  }

  Future<void> _run(
    Future<void> Function()? action, {
    String unavailable = 'Live sign-in is not connected in this frontend preview.',
  }) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (action == null) {
      final openDemo = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const OxroText('${Oxro.appName} preview'),
          content: OxroText(unavailable),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const OxroText('Close'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const OxroText('Test demo app'),
            ),
          ],
        ),
      );
      if (mounted && openDemo == true) _demo();
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) notice(context, 'Unable to continue. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signIn() async {
    if (_busy || !_form.currentState!.validate()) return;
    final action = widget.onEmailSignIn;
    final email = _email.text.trim();
    if (action != null) {
      final password = _password.text;
      await _run(() => action(email, password));
      return;
    }
    final demo = widget.onDemoEmailSignIn;
    await _run(demo == null ? null : () => demo(email));
  }

  void _forgot() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _ResetPasswordScreen(
          initialEmail: _email.text.trim(),
          onReset: widget.onResetPassword,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.dark;
    final paper = dark ? context.colors.surface : const Color(0xfff5f8ff);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: paper,
        body: ColoredBox(
          color: _navy,
          child: SafeArea(
            bottom: false,
            child: ColoredBox(
              color: paper,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: LayoutBuilder(
                    builder: (context, bounds) => _page(bounds),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(BoxConstraints viewport) {
    final width = viewport.maxWidth;
    final headerHeight = width * 581 / 875;
    final margin = width < 350 ? 18.0 : 24.0;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: RiderAuthHeader(
              height: headerHeight,
              artwork: _heroAsset,
              logoBounds: const Rect.fromLTWH(56 / 875, 58 / 581, 110 / 875, 110 / 581),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: viewport.maxHeight),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                margin,
                headerHeight - width * .046,
                margin,
                12 + MediaQuery.paddingOf(context).bottom,
              ),
              child: _content(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    final dark = context.dark;
    final ink = dark ? context.colors.onSurface : const Color(0xff101936);
    final accent = dark ? Oxro.paleBlue : _blue;
    final outline = dark ? context.colors.outlineVariant : const Color(0xffc7d3e8);
    final linkStyle = TextButton.styleFrom(foregroundColor: accent);
    final preview = widget.onEmailSignIn == null;
    // Extra height is shared between sections; on shorter screens they scroll together.
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Localizations.localeOf(context).languageCode == 'en'
                ? Text.rich(TextSpan(children: [
                    const TextSpan(text: 'Welcome '),
                    TextSpan(text: 'back', style: TextStyle(color: accent)),
                  ]), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800,
                    letterSpacing: -.8, height: 1.15, color: ink))
                : OxroText(
                'Welcome back',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.8,
                  height: 1.15,
                  color: ink,
                ),
              ),
            ),
            gap4,
            OxroText(
              preview ? 'Preview sign-in with sample details.' : 'Sign in to your partner account.',
              style: TextStyle(fontSize: 15, color: context.colors.onSurfaceVariant),
            ),
            gap24,
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _credentials(accent: accent, outline: outline, preview: preview),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(child: Divider(color: outline)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Muted('or continue with'),
              ),
              Expanded(child: Divider(color: outline)),
            ]),
            gap12,
            _SocialButton(
              label: 'Sign in with Google',
              leading: const _GoogleMark(),
              onTap: _busy ? null : () => _run(widget.onGoogle),
            ),
            gap8,
            _SocialButton(
              label: 'Sign in with Apple',
              leading: Icon(Icons.apple, color: ink, size: 25),
              onTap: _busy ? null : () => _run(widget.onApple),
            ),
            gap8,
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Muted('New rider?'),
                  TextButton(
                    style: linkStyle,
                    onPressed: _busy ? null : () => _run(
                      widget.onCreateAccount,
                      unavailable: 'Account registration is in preview. You can explore the rider setup in the demo.',
                    ),
                    child: const OxroText('Create account'),
                  ),
                ],
              ),
            ),
            Center(
              child: TextButton(
                style: linkStyle,
                onPressed: _busy ? null : () => _run(
                  widget.onContactSupport,
                  unavailable: 'Live support is not connected. In the demo, open Profile → Help & Support to try the support request form.',
                ),
                child: const OxroText('Contact support'),
              ),
            ),
            if (preview)
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _demo,
                  child: const OxroText('Test demo app'),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _credentials({required Color accent, required Color outline, required bool preview}) {
    final linkStyle = TextButton.styleFrom(foregroundColor: accent);
    const radius = BorderRadius.all(Radius.circular(12));
    const shape = RoundedRectangleBorder(borderRadius: radius);

    InputDecoration field(String label, IconData icon, {Widget? trailing}) {
      return InputDecoration(
        label: OxroText(label),
        prefixIcon: Icon(icon),
        suffixIcon: trailing,
        filled: true,
        fillColor: context.dark ? context.colors.surfaceContainerLow : Colors.white70,
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
      );
    }

    return AutofillGroup(
      onDisposeAction: preview
          ? AutofillContextAction.cancel
          : AutofillContextAction.commit,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: preview ? null : const [AutofillHints.email],
              autocorrect: false,
              validator: _validateEmail,
              decoration: field('Email address', Icons.mail_outline),
            ),
            gap12,
            TextFormField(
              controller: _password,
              enabled: !_busy,
              obscureText: _hide,
              textInputAction: TextInputAction.done,
              autofillHints: preview ? null : const [AutofillHints.password],
              autocorrect: false,
              enableSuggestions: false,
              onFieldSubmitted: (_) => _signIn(),
              validator: (v) => v == null || v.isEmpty ? 'Enter your password.' : null,
              decoration: field(
                'Password',
                Icons.lock_outline,
                trailing: IconButton(
                  tooltip: _hide ? 'Show password' : 'Hide password',
                  onPressed: _busy ? null : () => setState(() => _hide = !_hide),
                  icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: linkStyle,
                onPressed: _busy ? null : _forgot,
                child: const OxroText('Forgot password?'),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(colors: [_navy, _blue]),
              ),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  disabledBackgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: shape,
                ),
                onPressed: _busy ? null : _signIn,
                child: _busy
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Row(children: [
                        SizedBox(width: 22),
                        Expanded(child: OxroText('Sign in', textAlign: TextAlign.center)),
                        Icon(Icons.arrow_forward, size: 22),
                      ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Enter a valid email address.';
  }
  return null;
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.label, required this.leading, required this.onTap});

  final String label;
  final Widget leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      foregroundColor: context.colors.onSurface,
      backgroundColor: context.colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        leading,
        const SizedBox(width: 12),
        Container(height: 20, width: 1, color: context.colors.outlineVariant),
        const SizedBox(width: 12),
        Flexible(child: OxroText(label)),
      ],
    ),
  );
}

/// Small vector brand-style mark; no network image or asset dependency.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();
  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 23, child: CustomPaint(painter: _GoogleMarkPainter()));
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = 4.2..strokeCap = StrokeCap.butt;
    const rect = Rect.fromLTWH(3, 3, 18, 18);
    canvas.drawArc(rect, 3.77, 1.8, false, p..color = const Color(0xffea4335));
    canvas.drawArc(rect, 2.45, 1.32, false, p..color = const Color(0xfffbbc05));
    canvas.drawArc(rect, .73, 1.72, false, p..color = const Color(0xff34a853));
    canvas.drawArc(rect, 0, .73, false, p..color = const Color(0xff4285f4));
    canvas.drawLine(const Offset(12, 12), const Offset(23, 12), p);
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ResetPasswordScreen extends StatefulWidget {
  const _ResetPasswordScreen({required this.initialEmail, required this.onReset});
  final String initialEmail;
  final Future<void> Function(String email)? onReset;
  @override
  State<_ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<_ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _busy = false, _sent = false;
  @override
  void dispose() { _email.dispose(); super.dispose(); }
  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    final action = widget.onReset;
    if (action == null) { notice(context, 'Password recovery is not connected. No email was sent.'); return; }
    setState(() => _busy = true);
    try {
      await action(_email.text.trim());
      if (mounted) setState(() => _sent = true);
    } catch (_) {
      if (mounted) notice(context, 'Unable to request a reset. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const OxroText('Reset password')),
    body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: ListView(
      padding: const EdgeInsets.all(24), children: [
        Align(alignment: Alignment.centerLeft, child: Container(width: 64, height: 64, decoration: BoxDecoration(color: context.colors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)), child: Icon(Icons.lock_reset, size: 34, color: context.colors.primary))),
        gap24, Heading(_sent ? 'Check your email' : 'Forgot your password?', size: 27), gap8,
        Muted(_sent ? 'If an account exists, a password reset link will be sent to its email address.' : 'Enter your registered email to request a password reset link.', size: 14), gap24,
        if (!_sent) ...[
          Form(key: _form, child: TextFormField(controller: _email, enabled: !_busy, validator: _validateEmail, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(label: OxroText('Email address'), prefixIcon: Icon(Icons.mail_outline)), onFieldSubmitted: (_) => _send())), gap16,
          FilledButton(onPressed: _busy ? null : _send, child: OxroText(_busy ? 'Requesting…' : 'Send reset link')),
          if (widget.onReset == null) ...[gap12, const Muted('Development preview · No emails are sent.')],
        ],
        gap16, TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const OxroText('Back to sign in')),
      ],
    )))),
  );
}
