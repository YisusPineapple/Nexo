import 'package:drift/drift.dart';

@DataClassName('ExcludedFolderRow')
class ExcludedFolders extends Table {
  TextColumn get path => text()();
  IntColumn get dateAddedUtcMs => integer()();

  @override
  Set<Column> get primaryKey => {path};
}
