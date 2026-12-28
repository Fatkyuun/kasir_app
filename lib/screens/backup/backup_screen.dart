import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../data/repositories/backup_repository.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final BackupRepository _backupRepo = BackupRepository();
  bool _isLoading = false;
  String? _statusMessage;

  Future<void> _exportTransactions() async {
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });
    try {
      final path = await _backupRepo.exportTransactionsCsv();
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (path != null) {
            _statusMessage = 'CSV Transaksi disimpan di:\n$path';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Berhasil ekspor CSV Transaksi')),
            );
          } else {
            _statusMessage = 'Penyimpanan CSV Transaksi dibatalkan';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = 'Gagal ekspor: $e';
        });
      }
    }
  }

  Future<void> _exportProducts() async {
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });
    try {
      final path = await _backupRepo.exportProductsCsv();
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (path != null) {
            _statusMessage = 'CSV Produk disimpan di:\n$path';
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Berhasil ekspor CSV Produk')),
            );
          } else {
            _statusMessage = 'Penyimpanan CSV Produk dibatalkan';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = 'Gagal ekspor: $e';
        });
      }
    }
  }

  Future<void> _exportJson() async {
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });
    try {
      final path = await _backupRepo.exportJsonBackup();
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (path != null) {
            _statusMessage = 'Backup JSON disimpan di:\n$path';
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Berhasil membuat backup JSON')),
            );
          } else {
            _statusMessage = 'Penyimpanan Backup JSON dibatalkan';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = 'Gagal backup: $e';
        });
      }
    }
  }

  Future<void> _importJson() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pulihkan Data (Restore)'),
        content: const Text(
          'Semua data saat ini akan ditimpa dengan data dari file backup JSON. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pulihkan', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (files.isEmpty) return;
      final filePath = files.first.path;
      if (filePath == null) {
        throw const FileSystemException('File backup tidak dapat dibaca');
      }

      setState(() {
        _isLoading = true;
        _statusMessage = null;
      });

      final file = File(filePath);
      final jsonString = await file.readAsString();

      final success = await _backupRepo.importJsonBackup(jsonString);

      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = success
              ? 'Pemulihan data (restore) berhasil!'
              : 'Gagal memulihkan data. Format file tidak valid.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success ? 'Pemulihan data berhasil' : 'Pemulihan data gagal',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = 'Error restore: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Ekspor')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ekspor Data (CSV)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.table_chart, color: Colors.teal),
                      title: const Text('Ekspor Transaksi ke CSV'),
                      subtitle: const Text('Unduh riwayat transaksi & kasir'),
                      trailing: const Icon(Icons.download),
                      onTap: _isLoading ? null : _exportTransactions,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.inventory, color: Colors.teal),
                      title: const Text('Ekspor Produk ke CSV'),
                      subtitle: const Text('Unduh daftar katalog produk'),
                      trailing: const Icon(Icons.download),
                      onTap: _isLoading ? null : _exportProducts,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Backup & Pemulihan (JSON)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.backup, color: Colors.blue),
                      title: const Text('Buat Backup JSON'),
                      subtitle: const Text('Simpan seluruh data aplikasi'),
                      trailing: const Icon(Icons.save_alt),
                      onTap: _isLoading ? null : _exportJson,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.restore, color: Colors.orange),
                      title: const Text('Pulihkan Data (Restore)'),
                      subtitle: const Text('Muat data dari file backup JSON'),
                      trailing: const Icon(Icons.upload_file),
                      onTap: _isLoading ? null : _importJson,
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading) ...[
              const SizedBox(height: 32),
              const Center(child: CircularProgressIndicator()),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _statusMessage!,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
