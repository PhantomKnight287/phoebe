import '../../domain/categorize/normalize.dart';
import '../../domain/money.dart';
import '../../domain/time.dart';
import '../db/database.dart';
import '../repositories/categorization_repository.dart';

/// A category offered on a notification button.
class NoteAction {
  const NoteAction(this.categoryId, this.label);
  final int categoryId;
  final String label;
}

/// One sticky "what was this?" notification, or the summary ([txnId] null).
class CategoryNote {
  const CategoryNote({
    required this.id,
    required this.title,
    required this.body,
    this.txnId,
    this.actions = const <NoteAction>[],
  });
  final int id;
  final int? txnId;
  final String title;
  final String body;
  final List<NoteAction> actions;
}

/// The phone's notification shade, limited to our channel.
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
/// [sync] is the whole protocol: it can run at any time, any number of
/// times, from any isolate. One that was swiped away without an answer is
/// simply missing, so the next sync posts it again.
class CategoryNotifier {
  CategoryNotifier(this._repo, this._poster, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final CategorizationRepository _repo;
  final NotePoster _poster;
  final int Function() _now;

  static const int summaryId = 1;
  static const int maxNotes = 3;
  static const int freshMs = 2 * dayMs;

  /// Notification id of a transaction; ids below 100 are reserved.
  static int noteId(int txnId) => _firstNoteId + txnId;
  static const int _firstNoteId = 100;

  /// Android adds its own header (id 0) when it groups our notifications.
  static bool _ours(int id) => id == summaryId || id >= _firstNoteId;

  Future<void> sync() async {
    if (!await _poster.enabled()) return;
    final Set<int> active = (await _poster.active()).where(_ours).toSet();
    final int oldest = _now() - freshMs;
    // Only recent spending asks, so an import never floods the shade. One
    // that is already up stays until it is answered.
    final List<ReviewItem> asking = <ReviewItem>[
      for (final ReviewItem i in groupForReview(await _repo.watchNeedsCategory().first))
        if (i.newest.txn.occurredAt >= oldest || active.contains(noteId(i.newest.txn.id))) i,
    ];
    final List<NoteAction> actions = asking.isEmpty
        ? const <NoteAction>[]
        : <NoteAction>[
            for (final Category c in await _repo.topCategories(limit: 3)) NoteAction(c.id, c.name),
          ];
    final List<CategoryNote> want = <CategoryNote>[
      for (final ReviewItem i in asking.take(maxNotes)) _note(i, actions),
      if (asking.length > maxNotes)
        CategoryNote(
          id: summaryId,
          title: '${asking.fold<int>(0, (int s, ReviewItem i) => s + i.count)} transactions need a category',
          body: 'Tap to sort them.',
        ),
    ];
    final Set<int> keep = <int>{for (final CategoryNote n in want) n.id};
    for (final int id in active.difference(keep)) {
      await _poster.cancel(id);
    }
    bool silent = active.isNotEmpty;
    for (final CategoryNote n in want) {
      await _poster.show(n, silent: silent);
      silent = true;
    }
  }

  /// Only debits get here, so the amount may be shown (plan §8.11).
  static CategoryNote _note(ReviewItem i, List<NoteAction> actions) {
    final Txn t = i.newest.txn;
    final Account a = i.newest.account;
    final String name = displayMerchant(t.merchantRaw);
    final String who = name.isEmpty ? 'Unknown merchant' : name;
    final String account = (a.last4 ?? '').isEmpty ? a.name : '${a.name} ••${a.last4}';
    return CategoryNote(
      id: noteId(t.id),
      txnId: t.id,
      title: '${formatRupees(t.amountPaise)} · $who',
      body: '$account · Tap for other categories',
      actions: actions,
    );
  }
}
