import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

enum _AuthMode { welcome, login, signup }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _username = TextEditingController();

  AuthService? _authInstance;
  AuthService get _auth => _authInstance ??= AuthService();

  _AuthMode _mode = _AuthMode.welcome;
  bool _busy = false;
  bool _obscurePassword = true;
  String? _error;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  )..forward();

  @override
  void dispose() {
    _entrance.dispose();
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode next) {
    if (_busy) return;
    setState(() {
      _mode = next;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_mode == _AuthMode.signup) {
        await _auth.signUp(
          name: _name.text,
          username: _username.text,
          email: _email.text,
          password: _password.text,
        );
      } else {
        await _auth.signIn(_email.text, _password.text);
      }
      // AuthGate takes over on state change.
    } on UsernameTakenException catch (e) {
      setState(() => _error = e.message);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _friendlyAuthError(e));
    } on GoogleSignInException catch (e) {
      setState(
        () => _error = 'Google sign-in failed: ${e.description ?? e.code.name}',
      );
    } catch (e) {
      setState(() => _error = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.signInWithGoogle();
    } on GoogleSignInException catch (e) {
      setState(
        () => _error = 'Google sign-in failed: ${e.description ?? e.code.name}',
      );
    } on UsernameTakenException catch (e) {
      setState(() => _error = e.message);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _friendlyAuthError(e));
    } catch (_) {
      setState(() => _error = 'Google sign-in failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyAuthError(FirebaseAuthException e) => switch (e.code) {
    'invalid-email' => 'That email address looks invalid.',
    'user-not-found' => 'No account found with that email.',
    'wrong-password' => 'Incorrect password.',
    'email-already-in-use' => 'An account already exists with that email.',
    'weak-password' => 'Password must be at least 6 characters.',
    'invalid-credential' => 'Incorrect email or password.',
    'network-request-failed' =>
      'Network error — check your internet connection.',
    _ => e.message ?? 'Sign-in failed. Please try again.',
  };

  @override
  Widget build(BuildContext context) {
    final entrance = CurvedAnimation(parent: _entrance, curve: Curves.easeOut);
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Stack(
        children: [
          const PawWatermarkLayer(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.lg,
                    vertical: AppSpace.md,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - AppSpace.xl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: FadeTransition(
                          opacity: entrance,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            child: _mode == _AuthMode.welcome
                                ? _buildWelcome(constraints.maxHeight, entrance)
                                : _buildAuthForm(),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcome(double viewportHeight, Animation<double> entrance) {
    final minH = (viewportHeight - AppSpace.xl - 32).clamp(480.0, 760.0);
    return ConstrainedBox(
      key: const ValueKey(_AuthMode.welcome),
      constraints: BoxConstraints(minHeight: minH),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: AppSpace.lg),
            child: Column(
              children: [
                Text(
                  'Paw Rescue',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                    letterSpacing: -0.5,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Report injured, lost & abandoned strays,\nall in one caring place.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.inkSoft,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
            child: ScaleTransition(
              scale: Tween(begin: 0.94, end: 1.0).animate(entrance),
              child: Center(
                child: Image.asset(
                  'assets/auth/hero_pets.png',
                  width: 260,
                  height: 210,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: AppSpace.sm),
            child: Column(
              children: [
                PeekPillButton(
                  label: 'Get Started',
                  onPressed: () => _switchMode(_AuthMode.signup),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft),
                    ),
                    GestureDetector(
                      onTap: () => _switchMode(_AuthMode.login),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 2,
                        ),
                        child: Text(
                          'Log in',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthForm() {
    final isSignup = _mode == _AuthMode.signup;
    return Form(
      key: _formKey,
      child: Column(
        key: ValueKey(_mode),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: _busy ? null : () => _switchMode(_AuthMode.welcome),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.ink, width: 1.5),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Center(
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.ink, width: 1.8),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.ink,
                    offset: Offset(0, 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Image.asset(
                'assets/auth/paw_logo.png',
                width: 56,
                height: 56,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            isSignup ? 'Create account' : 'Welcome back!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isSignup
                ? 'Join Paw Rescue to report & help stray animals.'
                : 'Sign in to check nearby rescue cases.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft),
          ),
          const SizedBox(height: AppSpace.lg),
          if (isSignup) ...[
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: _fieldDecoration(
                label: 'Full name',
                icon: Icons.badge_outlined,
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter your name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _username,
              textInputAction: TextInputAction.next,
              decoration: _fieldDecoration(
                label: 'Username',
                icon: Icons.alternate_email,
              ),
              validator: AuthService.validateUsername,
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: _fieldDecoration(
              label: 'Email',
              icon: Icons.email_outlined,
            ),
            validator: (v) =>
                v == null || !v.contains('@') ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _busy ? null : _submit(),
            decoration: _fieldDecoration(
              label: 'Password',
              icon: Icons.lock_outline,
              suffix: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.inkSoft,
                  size: 20,
                ),
              ),
            ),
            validator: (v) =>
                v == null || v.length < 6 ? 'At least 6 characters' : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.rescueSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.rescue.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.rescueDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          PeekPillButton(
            label: isSignup ? 'Create Account' : 'Log in',
            busy: _busy,
            onPressed: _submit,
          ),
          const SizedBox(height: AppSpace.md),
          const Row(
            children: [
              Expanded(child: Divider(color: AppColors.fieldBorder)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.md),
                child: Text(
                  'or',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
                ),
              ),
              Expanded(child: Divider(color: AppColors.fieldBorder)),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _google,
              icon: const Text(
                'G',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: AppColors.ink,
                ),
              ),
              label: const Text(
                'Continue with Google',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                isSignup
                    ? 'Already have an account? '
                    : "Don't have an account? ",
                style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft),
              ),
              GestureDetector(
                onTap: _busy
                    ? null
                    : () => _switchMode(
                        isSignup ? _AuthMode.login : _AuthMode.signup,
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 2,
                  ),
                  child: Text(
                    isSignup ? 'Log in' : 'Sign up',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.inkSoft, fontSize: 14),
      prefixIcon: Icon(icon, color: AppColors.inkSoft, size: 20),
      suffixIcon: suffix,
    );
  }
}
