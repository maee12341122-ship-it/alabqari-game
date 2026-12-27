import 'package:sembast/sembast.dart';
import 'package:sembast_web/sembast_web.dart';

Future<String> getPlatformDatabasePath(String name) async => name;

Future<Database> openPlatformDatabase(String name, {String? nativePath}) =>
    databaseFactoryWeb.openDatabase(name);
