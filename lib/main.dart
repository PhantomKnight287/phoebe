import 'package:material_ui/material_ui.dart';

import 'features/debug_kitchen_sink/kitchen_sink_screen.dart';
import 'ui/theme/theme.dart';
import 'ui/widgets/privacy.dart';

void main() {
  runApp(const PhoebeApp());
}

class PhoebeApp extends StatefulWidget {
  const PhoebeApp({super.key});

  @override
  State<PhoebeApp> createState() => _PhoebeAppState();
}

class _PhoebeAppState extends State<PhoebeApp> with WidgetsBindingObserver {
  final PrivacyController _privacy = PrivacyController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _privacy.dispose();
    super.dispose();
  }

  /// Re-mask whenever the app leaves the foreground (plan §8.11).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _privacy.mask();
  }

  @override
  Widget build(BuildContext context) {
    return PrivacyScope(
      controller: _privacy,
      child: MaterialApp(
        title: 'Phoebe',
        debugShowCheckedModeBanner: false,
        theme: buildPhoebeTheme(),
        themeMode: ThemeMode.dark,
        darkTheme: buildPhoebeTheme(),
        home: const KitchenSinkScreen(),
      ),
    );
  }
}
