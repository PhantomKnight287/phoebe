import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'data/db/database.dart';
import 'data/db/open.dart';
import 'data/repositories/settings_repository.dart';
import 'features/privacy/reveal.dart';
import 'features/shell/app_shell.dart';
import 'platform/app_paths.dart';
import 'providers.dart';
import 'ui/theme/theme.dart';
import 'ui/widgets/privacy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final PhoebeDatabase db;
  try {
    db = await openEncryptedDatabase();
  } catch (e) {
    // Never delete or recreate the database to "recover": that would destroy
    // the user's data. Show the problem and stop.
    runApp(_StartupError(message: '$e'));
    return;
  }
  final bool allowShots = await SettingsRepository(db).getBool(
    SettingsRepository.allowScreenshotsKey,
  );
  await AppWindow.setAllowScreenshots(allowShots);
  runApp(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: const PhoebeApp(),
    ),
  );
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

  /// Re-mask when the app is backgrounded or the screen locks (plan §8.11).
  /// `inactive` alone is ignored: the system biometric prompt causes it.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _privacy.mask();
    }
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
        builder: (BuildContext context, Widget? child) =>
            IdleMasker(controller: _privacy, child: child!),
        home: const AppShell(),
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: buildPhoebeTheme(),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Phoebe could not open its database, so nothing was changed.\n\n$message',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
