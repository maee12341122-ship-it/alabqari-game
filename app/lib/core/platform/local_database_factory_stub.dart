import 'package:sembast/sembast.dart';

Future<String> getPlatformDatabasePath(String name) async =>
    throw UnsupportedError('No native directory implementation for this platform.');

Future<Database> openPlatformDatabase(String name, {String? nativePath}) {
  throw UnsupportedError('No local database implementation for this platform.');
}
