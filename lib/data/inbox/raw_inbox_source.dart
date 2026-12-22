import '../../domain/enums.dart';

/// One row captured by Kotlin into the plain `raw_inbox.db` (plan §2).
class InboxRow {
  const InboxRow({
    required this.id,
    required this.source,
    required this.origin,
    required this.receivedAt,
    required this.body,
    this.title = '',
  });
  final int id;
  final RawSource source;
  final String origin;
  final int receivedAt;
  final String title;
  final String body;
}

/// Where captured messages wait before Dart moves them into the encrypted
/// database. Rows are deleted as soon as they are safely stored.
abstract class RawInboxSource {
  Future<List<InboxRow>> read({int limit = 200});
  Future<void> delete(List<int> ids);

  /// Drops every waiting row (used by "Erase all data").
  Future<void> clearAll();
}

/// No native side (tests, desktop): nothing is ever captured.
class EmptyRawInbox implements RawInboxSource {
  const EmptyRawInbox();
  @override
  Future<List<InboxRow>> read({int limit = 200}) async => const <InboxRow>[];
  @override
  Future<void> delete(List<int> ids) async {}
  @override
  Future<void> clearAll() async {}
}
