import 'package:flutter/cupertino.dart';

import '../core/frappe_client.dart';
import '../core/theme.dart';
import '../models/gas_models.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _urlController = TextEditingController();
  final _userController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    await FrappeClient.instance.init();
    if (!mounted) return;
    _urlController.text = FrappeClient.instance.baseUrl;
    _userController.text = FrappeClient.instance.lastUser;
  }

  @override
  void dispose() {
    _urlController.dispose();
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_urlController.text.trim().isEmpty ||
        _userController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      await showAppleAlert(
        context,
        title: 'Missing Details',
        message: 'Enter your server URL, username, and password.',
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await FrappeClient.instance.login(
        serverUrl: _urlController.text,
        username: _userController.text,
        password: _passwordController.text,
      );
      final HomeState home = await FrappeClient.instance.getHome();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        CupertinoPageRoute(builder: (_) => HomeScreen(initialHome: home)),
      );
    } on FrappeException catch (e) {
      if (!mounted) return;
      await showAppleAlert(context, title: 'Sign In Failed', message: e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoDynamicColor.resolve(
      AppleColors.secondaryLabel,
      context,
    );
    return CupertinoPageScaffold(
      backgroundColor: CupertinoDynamicColor.resolve(
        AppleColors.groupedBg,
        context,
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0A84FF), Color(0xFF0051D5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0A84FF)
                                .withValues(alpha: 0.28),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        CupertinoIcons.flame_fill,
                        color: CupertinoColors.white,
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Gas Distribution',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sign in with your ERPNext account',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: secondary),
                  ),
                  const SizedBox(height: 28),
                  AppleCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _FieldRow(
                          icon: CupertinoIcons.globe,
                          child: CupertinoTextField.borderless(
                            controller: _urlController,
                            placeholder: 'Server URL (e.g. gas.example.com)',
                            keyboardType: TextInputType.url,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                        Container(
                          height: 0.5,
                          margin: const EdgeInsets.only(left: 48),
                          color: CupertinoDynamicColor.resolve(
                            AppleColors.separator,
                            context,
                          ).withValues(alpha: 0.4),
                        ),
                        _FieldRow(
                          icon: CupertinoIcons.person,
                          child: CupertinoTextField.borderless(
                            controller: _userController,
                            placeholder: 'Email or username',
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                        Container(
                          height: 0.5,
                          margin: const EdgeInsets.only(left: 48),
                          color: CupertinoDynamicColor.resolve(
                            AppleColors.separator,
                            context,
                          ).withValues(alpha: 0.4),
                        ),
                        _FieldRow(
                          icon: CupertinoIcons.lock,
                          child: Row(
                            children: [
                              Expanded(
                                child: CupertinoTextField.borderless(
                                  controller: _passwordController,
                                  placeholder: 'Password',
                                  obscureText: _obscure,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _signIn(),
                                ),
                              ),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(28, 28),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                child: Icon(
                                  _obscure
                                      ? CupertinoIcons.eye
                                      : CupertinoIcons.eye_slash,
                                  size: 18,
                                  color: secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ApplePrimaryButton(
                    label: 'Sign In',
                    loading: _loading,
                    onPressed: _signIn,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final IconData icon;
  final Widget child;

  const _FieldRow({required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: CupertinoDynamicColor.resolve(
              AppleColors.secondaryLabel,
              context,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: child),
        ],
      ),
    );
  }
}
