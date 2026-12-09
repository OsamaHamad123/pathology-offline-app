import 'dart:convert';
import 'dart:io';

/// Stores history as one JSON file in the app's private documents folder.
/// Writes go to a temp file first and are then renamed, so a crash mid-write
/// never leaves a half-written history.
class HistoryLocalSource {
  HistoryLocalSource(this._directory, {this.fileName = 'history.json'});

  final Future<Directory> Function() _directory;
  final String fileName;

  Future<File> get _file async =>
      File('${(await _directory()).path}/$fileName');

  Future<List<Map<String, dynamic>>> readAll() async {
    final f = await _file;
    if (!await f.exists()) return [];
    final decoded = jsonDecode(await f.readAsString());
    return (decoded as List).cast<Map<String, dynamic>>();
  }

  Future<void> writeAll(List<Map<String, dynamic>> items) async {
    final f = await _file;
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(items), flush: true);
    await tmp.rename(f.path);
  }
}
