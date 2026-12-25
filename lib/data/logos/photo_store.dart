import 'dart:io';

/// Pictures the user chose for vendors, square PNGs named by [save]. Private
/// to the app; they never leave the phone.
class PhotoStore {
  PhotoStore(this._dir);
  final Directory _dir;

  File file(String name) => File('${_dir.path}/$name');

  Future<String> save(List<int> png) async {
    await _dir.create(recursive: true);
    // A new name each time, so an old picture is never shown from memory.
    final String name = '${DateTime.now().microsecondsSinceEpoch}.png';
    final File part = File('${_dir.path}/$name.part');
    await part.writeAsBytes(png, flush: true);
    await part.rename(file(name).path);
    return name;
  }

  Future<void> delete(String name) async {
    if (await file(name).exists()) await file(name).delete();
  }

  Future<void> clear() async {
    if (await _dir.exists()) await _dir.delete(recursive: true);
  }
}
