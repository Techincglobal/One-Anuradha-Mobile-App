import 'package:flutter/cupertino.dart';

import 'core/frappe_client.dart';
import 'core/theme.dart';
import 'models/gas_models.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GasDistributionApp());
}

class GasDistributionApp extends StatelessWidget {
  const GasDistributionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      title: 'Gas Distribution',
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        primaryColor: AppleColors.primary,
        scaffoldBackgroundColor: AppleColors.groupedBg,
      ),
      home: _BootstrapScreen(),
    );
  }
}

class _BootstrapScreen extends StatefulWidget {
  const _BootstrapScreen();

  @override
  State<_BootstrapScreen> createState() => _BootstrapScreenState();
}

class _BootstrapScreenState extends State<_BootstrapScreen> {
  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    await FrappeClient.instance.init();
    if (FrappeClient.instance.baseUrl.isNotEmpty) {
      try {
        final HomeState home = await FrappeClient.instance.getHome();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          CupertinoPageRoute(builder: (_) => HomeScreen(initialHome: home)),
        );
        return;
      } catch (_) {}
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      CupertinoPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const CupertinoPageScaffold(
      child: Center(child: CupertinoActivityIndicator(radius: 14)),
    );
  }
}
