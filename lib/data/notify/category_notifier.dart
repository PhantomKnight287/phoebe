import '../../domain/money.dart';
import '../../domain/time.dart';
import '../account_label.dart';
import '../db/database.dart';
import '../repositories/categorization_repository.dart';
import '../repositories/settings_repository.dart';

/// A category offered on a notification button.
class NoteAction {
  const NoteAction(this.categoryId, this.label);
  final int categoryId;
  final String label;
}

/// What a notification is about; each can be turned off in Android.
enum NoteChannel { category, reserve }

/// One notification, such as "what was this?".
class CategoryNote {
  const CategoryNote({
    required this.id,
    required this.title,
    required this.body,
    this.txnId,
    this.channel = NoteChannel.category,
    this.actions = const <NoteAction>[],
  });
  final int id;
  final int? txnId;
  final NoteChannel channel;
  final String title;
  final String body;
  final List<NoteAction> actions;
}

/// The phone's notification shade, limited to our channels.
abstract interface class NotePoster {
  Future<bool> enabled();
  Future<Set<int>> active();

  /// Posts or replaces a notification.
  Future<void> show(CategoryNote note, {required bool silent});
  Future<void> cancel(int id);
}

/// No notifications: tests, and platforms without them.
class NoNotes implements NotePoster {
  const NoNotes();
  @override
  Future<bool> enabled() async => false;
  @override
  Future<Set<int>> active() async => const <int>{};
  @override
  Future<void> show(CategoryNote note, {required bool silent}) async {}
  @override
  Future<void> cancel(int id) async {}
}

/// Keeps the shade in step with what still needs a category (plan §7.4).
/// [sync] can run at any time, any number of times, from any isolate. Each
/// transaction is announced once: swiped away means no, for good, and the
/// Review row on Home still has it.
class CategoryNotifier {
  CategoryNotifier(this._repo, this._poster, this._settings, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final CategorizationRepository _repo;
  final NotePoster _poster;
  final SettingsRepository _settings;
  final int Function() _now;

  /// `sync_state` keys: on unless 'false'; ids already announced.
  static const String enabledKey = 'category_reminders';
  static const String announcedKey = 'category_announced';

  static const int maxNotes = 3;
  static const int freshMs = 2 * dayMs;

  /// Notification id of a transaction; ids below 100 are reserved.
  static int noteId(int txnId) => _firstNoteId + txnId;
  static const int _firstNoteId = 100;

  /// Android adds its own header (id 0) when it groups our notifications;
  /// id 1 was a summary in older versions and is cleared if still up.
  /// Negative ids are accounts below their reserve.
  static bool _ours(int id) => id > 0;

  Future<void> sync() async {
    if (!await _poster.enabled()) return;
    final Set<int> active = (await _poster.active()).where(_ours).toSet();
    if (!await _settings.getBool(enabledKey, fallback: true)) {
      for (final int id in active) {
        await _poster.cancel(id);
      }
      return;
    }
    final Set<int> announced =
        (await _settings.get(announcedKey) ?? '').split(',').map(int.tryParse).nonNulls.toSet();
    final int oldest = _now() - freshMs;
    // Only recent spending asks, so an import never floods the shade. One
    // that is still up stays; one that was swiped away does not return.
    final List<ReviewItem> asking = <ReviewItem>[
      for (final ReviewItem i in groupForReview(await _repo.watchNeedsCategory().first))
        if (active.contains(noteId(i.newest.txn.id)) ||
            (i.newest.txn.occurredAt >= oldest && !announced.contains(i.newest.txn.id)))
          i,
    ];
    final List<NoteAction> actions = asking.isEmpty
        ? const <NoteAction>[]
        : <NoteAction>[
            for (final Category c in await _repo.topCategories(limit: 3)) NoteAction(c.id, c.name),
          ];
    final bool showcase = await _settings.getBool(SettingsRepository.showcaseKey);
    final List<CategoryNote> want = <CategoryNote>[
      for (final ReviewItem i in asking.take(maxNotes)) _note(i, actions, showcase: showcase),
    ];
    final Set<int> keep = <int>{for (final CategoryNote n in want) n.id};
    for (final int id in active.difference(keep)) {
      await _poster.cancel(id);
    }
    // Those past the first few are left to Home's Review row: posting them
    // later, one per answer, would feel endless.
    final Set<int> now = <int>{...announced, for (final ReviewItem i in asking) i.newest.txn.id};
    if (now.length != announced.length) {
      final List<int> recent = now.toList()..sort();
      await _settings.set(announcedKey, recent.reversed.take(500).join(','));
    }
    bool silent = active.isNotEmpty;
    for (final CategoryNote n in want) {
      await _poster.show(n, silent: silent);
      silent = true;
    }
  }

  /// Only debits get here, so the amount may be shown (plan §8.11).
  static CategoryNote _note(ReviewItem i, List<NoteAction> actions, {required bool showcase}) {
    final Txn t = i.newest.txn;
    final Account a = i.newest.account;
    final String who = i.newest.name.isEmpty ? 'Unknown merchant' : i.newest.name;
    return CategoryNote(
      id: noteId(t.id),
      txnId: t.id,
      title: '${showcase ? maskedAmount : formatRupees(t.amountPaise)} · $who',
      body: '${accountLabel(a)} · Tap for other categories',
      actions: actions,
    );
  }
}
