import 'package:flutter/services.dart';

/// Files outside the app, through Android's own pickers (`MainActivity`,
/// `backup/BackupCopy.kt`).
class BackupBridge {
  const BackupBridge();
  static const MethodChannel _channel = MethodChannel('fyi.procrastinator.phoebe/backup');

  /// Lets the user create the file backups go to. False if they backed out.
  Future<bool> choosePlace() async => await _channel.invokeMethod<bool>('choosePlace') ?? false;

  /// The chosen file's name, null if there is none.
  Future<String?> place() => _channel.invokeMethod<String>('place');

  /// Whether it can be written again later, as a weekly backup needs.
  Future<bool> placeLasts() async => await _channel.invokeMethod<bool>('placeLasts') ?? false;

  /// Saves `backup.ready` to the chosen file and reads it back.
  Future<bool> save() async => await _channel.invokeMethod<bool>('save') ?? false;

  /// Copies a backup the user picks to [to]. False if they backed out.
  Future<bool> pick(String to) async => await _channel.invokeMethod<bool>('pick', to) ?? false;
  Future<void> forget() => _channel.invokeMethod<void>('forget');
  Future<void> restart() => _channel.invokeMethod<void>('restart');
}
