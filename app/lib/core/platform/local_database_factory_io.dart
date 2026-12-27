import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast.dart';
import 'package:sembast/sembast_io.dart';

Future<String> getPlatformDatabasePath(String name) async {
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  return p.join(directory.path, name);
}

Future<Database> openPlatformDatabase(String name, {String? nativePath}) {
  final path = nativePath;
  if (path == null || path.isEmpty) {
    throw ArgumentError.value(nativePath, 'nativePath', 'A database path is required.');
  }
  return databaseFactoryIo.openDatabase(path);
}
