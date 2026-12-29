import 'dart:convert';
import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';

import '../background/entrypoint.dart';
import '../background/tasks.dart';
import '../data/notify/category_notifier.dart';

/// Never rename an id: Android keeps the user's choices by it.
({String id, String name, String description}) _channel(NoteChannel c) => switch (c) {
      NoteChannel.category => (
          id: 'needs_category',
          name: 'Needs a category',
          description: 'Spending Phoebe could not sort on its own',
        ),
      NoteChannel.reserve => (
          id: 'below_reserve',
          name: 'Below reserve',
          description: 'An account has less than you want to keep in it',
        ),
    };

/// What a tapped notification is about.
class NoteTap {
  const NoteTap(this.txnId);

  /// Null when it is not about one payment.
  final int? txnId;

  static NoteTap? from(NotificationResponse? r) {
    final Map<String, dynamic>? p = _payload(r);
    return p == null ? null : NoteTap(p['txn'] as int?);
  }
}

Map<String, dynamic>? _payload(NotificationResponse? r) {
  final String? s = r?.payload;
  if (s == null) return null;
  try {
    return jsonDecode(s) as Map<String, dynamic>;
  } on FormatException {
    return null;
  }
}

/// A category button was tapped. This isolate lives inside a broadcast and
/// may be killed at any moment, so it only hands the choice to WorkManager,
/// which runs it to completion with the app closed.
@pragma('vm:entry-point')
Future<void> onNoteAction(NotificationResponse r) async {
  DartPluginRegistrant.ensureInitialized();
  final Map<String, dynamic>? p = _payload(r);
  final int? category = int.tryParse(r.actionId ?? '');
  if (p == null || p['txn'] is! int || p['dir'] is! String || category == null) return;
  await Workmanager().initialize(callbackDispatcher);
  await scheduleChooseCategory(p['dir'] as String, txnId: p['txn'] as int, categoryId: category);
}

/// Posts through `flutter_local_notifications`. [filesDir] travels in the
/// payload because a background isolate cannot ask `MainActivity` for it.
class LocalNotePoster implements NotePoster {
  LocalNotePoster(this._filesDir);

  final String _filesDir;
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Call once per isolate before anything else.
  Future<void> init({void Function(NoteTap)? onTap}) => _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notification')),
        onDidReceiveNotificationResponse: (NotificationResponse r) {
          final NoteTap? tap = NoteTap.from(r);
          if (tap != null) onTap?.call(tap);
        },
        onDidReceiveBackgroundNotificationResponse: onNoteAction,
      );

  /// The notification that started the app, if one did.
  Future<NoteTap?> launchedFrom() async {
    final NotificationAppLaunchDetails? d = await _plugin.getNotificationAppLaunchDetails();
    return d?.didNotificationLaunchApp ?? false ? NoteTap.from(d!.notificationResponse) : null;
  }

  @override
  Future<bool> enabled() async => await _android?.areNotificationsEnabled() ?? false;

  Future<bool> requestPermission() async => await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<Set<int>> active() async => <int>{
        for (final ActiveNotification n in await _plugin.getActiveNotifications())
          if (n.id != null && NoteChannel.values.any((NoteChannel c) => _channel(c).id == n.channelId)) n.id!,
      };

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> show(CategoryNote note, {required bool silent}) => _plugin.show(
        id: note.id,
        title: note.title,
        body: note.body,
        payload: jsonEncode(<String, Object?>{'txn': note.txnId, 'dir': _filesDir}),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel(note.channel).id,
            _channel(note.channel).name,
            channelDescription: _channel(note.channel).description,
            onlyAlertOnce: true,
            silent: silent,
            actions: <AndroidNotificationAction>[
              for (final NoteAction a in note.actions) AndroidNotificationAction('${a.categoryId}', a.label),
            ],
          ),
        ),
      );
}
