import 'dart:async';
import 'dart:io' show Directory;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workmanager/workmanager.dart';

import 'background/entrypoint.dart';
import 'background/tasks.dart';

import 'data/backup/backup_service.dart';
import 'data/db/database.dart';
import 'data/db/open.dart';
import 'data/fx/fx_rates.dart';
import 'data/logos/logo_search.dart';
import 'data/logos/logo_store.dart';
import 'data/logos/photo_store.dart';
import 'data/repositories/accounts_repository.dart';
import 'data/repositories/transactions_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/update/app_update.dart';
import 'features/accounts/card_taps.dart';
import 'features/privacy/reveal.dart';
import 'features/review/review_screen.dart';
import 'features/transactions/add_transaction_screen.dart';
import 'features/shell/app_shell.dart';
import 'platform/card_reader.dart';
import 'platform/app_installer.dart';
import 'platform/app_paths.dart';
import 'platform/home_widgets.dart';
import 'platform/mail_password.dart';
import 'platform/note_poster.dart';
import 'platform/raw_inbox_sqlite.dart';
import 'providers.dart';
import 'ui/showcase.dart';
import 'ui/theme/theme.dart';
import 'ui/widgets/device_clock.dart';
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
  Showcase.on.value = await SettingsRepository(db).getBool(SettingsRepository.showcaseKey);
  final String filesDir = await AppPaths.filesDir();
  try {
    await Workmanager().initialize(callbackDispatcher);
    await scheduleBackgroundWork(filesDir);
  } catch (_) {
    // Capture still drains on app start and resume without background work.
  }
  final LocalNotePoster poster = LocalNotePoster(filesDir);
  NoteTap? launch;
  try {
    await poster.init(onTap: _openReview);
    launch = await poster.launchedFrom();
  } catch (_) {
    // Without notifications the pinned Review row still asks.
  }
  runApp(
    ProviderScope(
      overrides: [
        logoStoreProvider.overrideWithValue(LogoStore(Directory('$filesDir/logos'))),
        logoSearchProvider.overrideWithValue(LogoSearch()),
        photoStoreProvider.overrideWithValue(PhotoStore(Directory('$filesDir/vendor_images'))),
        backupServiceProvider.overrideWithValue(BackupService(filesDir: filesDir, db: db)),
        cardReaderProvider.overrideWithValue(CardReader()),
        appUpdatesProvider.overrideWithValue(
          AppUpdates(settings: SettingsRepository(db), installer: const AndroidInstaller()),
        ),
        marketRateProvider.overrideWithValue(fetchMarketRate),
        mailPasswordProvider.overrideWithValue(const SecureMailPassword()),
        notePosterProvider.overrideWithValue(poster),
        requestNotesPermissionProvider.overrideWithValue(poster.requestPermission),
        databaseProvider.overrideWithValue(db),
        rawInboxProvider.overrideWithValue(
          SqliteRawInbox('$filesDir/${SqliteRawInbox.fileName}'),
        ),
      ],
      child: const PhoebeApp(),
    ),
  );
  widgetTaps.listen(_openFromWidget, onError: (_) {});
  try {
    final String? from = await launchedFromWidget();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openFromWidget(from));
  } catch (_) {
    // Opens on Home.
  }
  if (launch case final NoteTap tap) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _openReview(tap));
  }
}

void _openFromWidget(String? what) {
  final Widget? page = switch (what) {
    'add' => const AddTransactionScreen(),
    'review' => const ReviewScreen(),
    _ => null,
  };
  // From the bottom, so Back never lands in the middle of something else.
  if (page != null) {
    _navigator.currentState
      ?..popUntil((Route<void> r) => r.isFirst)
      ..push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> _messenger = GlobalKey<ScaffoldMessengerState>();

/// A tapped notification: the Review queue, straight on the category picker
/// when it was about one transaction.
void _openReview(NoteTap tap) => _navigator.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => ReviewScreen(askAbout: tap.txnId)),
    );

class PhoebeApp extends ConsumerStatefulWidget {
  const PhoebeApp({super.key});

  @override
  ConsumerState<PhoebeApp> createState() => _PhoebeAppState();
}

class _PhoebeAppState extends ConsumerState<PhoebeApp> with WidgetsBindingObserver {
  final PrivacyController _privacy = PrivacyController();
  Timer? _reserveSync;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Plan §11: process the inbox on start and on every resume.
    _refresh();
  }

  /// Reads new messages, then brings the home screen widgets up to date.
  Future<void> _refresh() async {
    await processInboxNow(ref);
    if (mounted && (await readMailNow(ref) ?? 0) > 0 && mounted) await processInboxNow(ref);
    if (mounted) await updateHomeWidgets(ref.read(databaseProvider));
    if (!mounted) return;
    try {
      await ref.read(backupServiceProvider)?.weekly();
      if (mounted) ref.invalidate(backupStateProvider);
    } catch (e) {
      debugPrint('Phoebe: weekly backup failed: $e'); // Tried again next time.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reserveSync?.cancel();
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
      if (state == AppLifecycleState.paused) updateHomeWidgets(ref.read(databaseProvider));
    }
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(appReleaseProvider); // Asks at most once a day.
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    // A category picked, or a transaction deleted, anywhere in the app
    // clears its notification at once.
    ref.listen(needsCategoryProvider, (_, AsyncValue<List<TxnView>> next) {
      if (next.hasValue) syncCategoryNotes(ref);
    });
    // Reading many messages takes a balance through values it never had, so
    // only where it settles counts.
    ref.listen(reserveQuestionsProvider, (_, AsyncValue<List<AccountSummary>> next) {
      if (!next.hasValue) return;
      _reserveSync?.cancel();
      _reserveSync = Timer(const Duration(seconds: 2), () async {
        try {
          await ref.read(reserveAlertsProvider).sync(ref.read(notePosterProvider));
        } catch (e) {
          debugPrint('Phoebe: reserve notifications failed: $e');
        }
      });
    });
    return PrivacyScope(
      controller: _privacy,
      child: MaterialApp(
        title: 'Phoebe',
        navigatorKey: _navigator,
        scaffoldMessengerKey: _messenger,
        // For the calendar and clock pickers.
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: phoebeLocales,
        debugShowCheckedModeBanner: false,
        theme: buildPhoebeTheme(),
        themeMode: ThemeMode.dark,
        darkTheme: buildPhoebeTheme(),
        builder: (BuildContext context, Widget? child) =>
            DeviceClock(child: ShowcaseScope(child: CardTaps(messenger: _messenger, child: IdleMasker(controller: _privacy, child: child!)))),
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
