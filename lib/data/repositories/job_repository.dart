import 'package:flutter/foundation.dart';
import '../datasources/database_helper.dart';
import '../models/job.dart';

class JobRepository extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<int> insertJob(JobRecord job) async {
    final db = await _dbHelper.database;
    final id = await db.insert('jobs', job.toMap()..remove('id'));
    await db.insert('history', {
      'job_id': id,
      'type': job.type,
      'display_name': job.inputPaths.isNotEmpty
          ? job.inputPaths.first.split(RegExp(r'[\\/]')).last
          : job.type,
      'status': job.status,
      'outputPaths': job.toMap()['outputPaths'],
      'total_size_bytes': null,
      'page_count': null,
      'createdAt': job.createdAt.toIso8601String(),
    });
    notifyListeners();
    return id;
  }

  Future<List<JobRecord>> getAllJobs() async {
    final db = await _dbHelper.database;
    final maps = await db.query('jobs', orderBy: 'createdAt DESC');
    return maps.map(JobRecord.fromMap).toList();
  }

  Future<List<JobRecord>> getHistory({String? type, String? status}) async {
    final db = await _dbHelper.database;
    final where = <String>[];
    final args = <Object>[];
    if (type != null && type.isNotEmpty) {
      where.add('type = ?');
      args.add(type);
    }
    if (status != null && status.isNotEmpty) {
      where.add('status = ?');
      args.add(status);
    }
    final maps = await db.query(
      'jobs',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'createdAt DESC',
    );
    return maps.map(JobRecord.fromMap).toList();
  }

  Future<void> updateJob(JobRecord job) async {
    final db = await _dbHelper.database;
    await db.update(
      'jobs',
      job.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [job.id],
    );
    await db.update(
      'history',
      {'status': job.status, 'outputPaths': job.toMap()['outputPaths']},
      where: 'job_id = ?',
      whereArgs: [job.id],
    );
    notifyListeners();
  }

  Future<void> deleteJob(int id) async {
    final db = await _dbHelper.database;
    await db.delete('jobs', where: 'id = ?', whereArgs: [id]);
    await db.delete('history', where: 'job_id = ?', whereArgs: [id]);
    notifyListeners();
  }

  Future<void> setSetting(String key, String value) =>
      _dbHelper.setSetting(key, value);
  Future<String?> getSetting(String key) => _dbHelper.getSetting(key);
  Future<Map<String, String>> getAllSettings() => _dbHelper.getAllSettings();
}
