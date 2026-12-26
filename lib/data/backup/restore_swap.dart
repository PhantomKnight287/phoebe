import 'dart:io';

/// Putting another database in place of the current one. Prepared while the
/// app runs, done when it next starts, before anything opens the file.
class RestoreSwap {
  RestoreSwap(String filesDir, String dbName)
      : current = File('$filesDir/$dbName'),
        ready = File('$filesDir/restore.ready'),
        before = File('$filesDir/before-restore.db');

  final File current;

  /// Complete and checked: only ever made by a rename.
  final File ready;

  /// What was there before the last restore.
  final File before;

  bool get canGoBack => before.existsSync();

  /// [next] takes over at the next start; a copy of what is there now is kept.
  /// The database must be closed.
  void prepare(File next) {
    if (current.existsSync()) {
      final File copy = File('${before.path}.part');
      current.copySync(copy.path);
      copy.renameSync(before.path);
    }
    next.renameSync(ready.path);
  }

  /// Back to what was there before the last restore.
  void prepareGoingBack() => before.renameSync(ready.path);

  /// Called at every start. A kill at any point leaves either the old or the
  /// new database in place, never none.
  void finish() {
    if (!ready.existsSync()) return;
    // Leftovers of the old file would be applied to the new one.
    for (final String s in <String>['-journal', '-wal', '-shm']) {
      final File f = File('${current.path}$s');
      if (f.existsSync()) f.deleteSync();
    }
    ready.renameSync(current.path);
  }
}
