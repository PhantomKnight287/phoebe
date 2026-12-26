import 'dart:io';

import 'package:phoebe/data/backup/backup_service.dart';
import 'package:phoebe/data/backup/restore_swap.dart';
import 'package:phoebe/platform/backup_bridge.dart';

class MemBackupPassword implements BackupPassword {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String password) async => value = password;
  @override
  Future<void> clear() async => value = null;
}

/// Does with files what `BackupCopy.kt` and Android's pickers do.
class FakeBridge implements BackupBridge {
  FakeBridge(this.dir);
  final String dir;
  bool works = true, lasts = true;
  int saves = 0, restarts = 0;
  String? _place;
  File? saved;

  @override
  Future<bool> choosePlace() async {
    _place = 'Phoebe backup.phoebe';
    return true;
  }

  @override
  Future<String?> place() async => _place;
  @override
  Future<bool> placeLasts() async => _place != null && lasts;
  @override
  Future<bool> save() async {
    final File ready = File('$dir/backup.ready'), problem = File('$dir/backup_problem.txt');
    if (!ready.existsSync()) return true;
    if (!works) {
      problem.writeAsStringSync('The backup could not be saved there. Phoebe will try again.');
      return false;
    }
    Directory('$dir/drive').createSync();
    saved = ready.copySync('$dir/drive/$_place');
    File('$dir/backup.ready.json').renameSync('$dir/backup_last.json');
    ready.deleteSync();
    if (problem.existsSync()) problem.deleteSync();
    saves++;
    return true;
  }

  @override
  Future<bool> pick(String to) async {
    saved!.copySync(to);
    return true;
  }

  @override
  Future<void> forget() async => _place = null;
  @override
  Future<void> restart() async => restarts++;
}

void finishRestore(String dir) => RestoreSwap(dir, 'phoebe.db').finish();
