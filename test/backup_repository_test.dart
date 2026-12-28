import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/constants/db_constants.dart';
import 'package:kasir_app/data/repositories/backup_repository.dart';

void main() {
  late BackupRepository repository;

  setUp(() {
    repository = BackupRepository();
  });

  group('importJsonBackup validasi struktur', () {
    test('tolak JSON tanpa key tables', () async {
      final result = await repository.importJsonBackup('{"version": 1}');
      expect(result, isFalse);
    });

    test('tolak JSON dengan tables kosong', () async {
      final result = await repository.importJsonBackup('{"tables": {}}');
      expect(result, isFalse);
    });

    test('tolak JSON jika salah satu tabel tidak lengkap', () async {
      const invalidJson = '''
        {
          "tables": {
            "${DbConstants.tableCategories}": [],
            "${DbConstants.tableProducts}": [],
            "${DbConstants.tableTransactions}": []
          }
        }
      ''';

      final result = await repository.importJsonBackup(invalidJson);
      expect(result, isFalse);
    });

    test('tolak JSON jika tabel bukan List', () async {
      const invalidJson = '''
        {
          "tables": {
            "${DbConstants.tableCategories}": [],
            "${DbConstants.tableProducts}": [],
            "${DbConstants.tableTransactions}": [],
            "${DbConstants.tableTransactionItems}": {}
          }
        }
      ''';

      final result = await repository.importJsonBackup(invalidJson);
      expect(result, isFalse);
    });

    test('tolak JSON rusak/malformed', () async {
      final result = await repository.importJsonBackup('{invalid json');
      expect(result, isFalse);
    });

    test('tolak jika tabel bernilai null', () async {
      const invalidJson = '''
        {
          "tables": {
            "${DbConstants.tableCategories}": null,
            "${DbConstants.tableProducts}": [],
            "${DbConstants.tableTransactions}": [],
            "${DbConstants.tableTransactionItems}": []
          }
        }
      ''';

      final result = await repository.importJsonBackup(invalidJson);
      expect(result, isFalse);
    });
  });
}
