import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/task.dart';

class DatabaseHelper {
  DatabaseHelper({this._factory, this._path});
  static final instance = DatabaseHelper();
  final DatabaseFactory? _factory;
  final String? _path;
  Future<Database>? _connection;
  static const webKey = 'taskflow_tasks_v1';

  Future<Database> get database => _connection ??= _open();
  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final path = _path ?? join(await factory.getDatabasesPath(), 'taskflow.db');
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL, description TEXT, due_date TEXT,
        category TEXT NOT NULL, priority TEXT NOT NULL,
        completed INTEGER NOT NULL DEFAULT 0,
        api_id INTEGER UNIQUE, created_at TEXT NOT NULL, updated_at TEXT NOT NULL
      )''');
          await db.execute(
            'CREATE TABLE cloud_state (id INTEGER PRIMARY KEY, payload TEXT NOT NULL)',
          );
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              'CREATE TABLE cloud_state (id INTEGER PRIMARY KEY, payload TEXT NOT NULL)',
            );
          }
        },
      ),
    );
  }

  Future<List<Task>> readAll() async {
    List<Task> tasks;
    if (kIsWeb) {
      final raw = (await SharedPreferences.getInstance()).getString(webKey);
      tasks = raw == null
          ? []
          : (jsonDecode(raw) as List)
                .map((e) => Task.fromMap(Map<String, Object?>.from(e as Map)))
                .toList();
    } else {
      tasks = (await (await database).query('tasks'))
          .map(Task.fromMap)
          .toList();
    }
    tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return tasks;
  }

  void _validate(Task task) {
    if (task.title.trim().isEmpty ||
        !Task.categories.contains(task.category) ||
        !Task.priorities.contains(task.priority)) {
      throw ArgumentError('Revisa el título, la categoría y la prioridad.');
    }
  }

  Future<void> _writeWeb(List<Task> tasks) async {
    final ok = await (await SharedPreferences.getInstance()).setString(
      webKey,
      jsonEncode(tasks.map((t) => t.toMap()).toList()),
    );
    if (!ok) throw StateError('No se pudo guardar en este navegador.');
  }

  Future<void> save(Task task) async {
    _validate(task);
    if (kIsWeb) {
      final tasks = await readAll();
      if (task.id == null) {
        if (task.apiId != null && tasks.any((t) => t.apiId == task.apiId)) {
          return;
        }
        final id = tasks.fold<int>(0, (a, b) => (b.id! > a) ? b.id! : a) + 1;
        tasks.add(task.copyWith(id: id));
      } else {
        final i = tasks.indexWhere((t) => t.id == task.id);
        if (i == -1) throw StateError('La tarea ya no existe.');
        tasks[i] = task;
      }
      await _writeWeb(tasks);
    } else {
      final db = await database;
      final values = task.toMap()..remove('id');
      if (task.id == null) {
        await db.insert('tasks', values);
      } else {
        final changed = await db.update(
          'tasks',
          values,
          where: 'id = ?',
          whereArgs: [task.id],
        );
        if (changed == 0) throw StateError('La tarea ya no existe.');
      }
    }
  }

  Future<int> importTasks(List<Task> incoming) async {
    for (final task in incoming) {
      _validate(task);
      if (task.apiId == null) {
        throw ArgumentError('La tarea no tiene un ID de API.');
      }
    }
    if (kIsWeb) {
      final tasks = await readAll();
      var nextId = tasks.fold<int>(0, (a, b) => b.id! > a ? b.id! : a);
      var count = 0;
      for (final task in incoming) {
        if (tasks.any((t) => t.apiId == task.apiId)) continue;
        tasks.add(task.copyWith(id: ++nextId));
        count++;
      }
      await _writeWeb(tasks);
      return count;
    }
    return (await database).transaction((txn) async {
      var count = 0;
      for (final task in incoming) {
        // La transacción y el índice UNIQUE evitan duplicados sin sobrescribir ediciones.
        final existing = await txn.query(
          'tasks',
          columns: ['id'],
          where: 'api_id = ?',
          whereArgs: [task.apiId],
        );
        if (existing.isNotEmpty) continue;
        await txn.insert('tasks', task.toMap()..remove('id'));
        count++;
      }
      return count;
    });
  }

  Future<void> delete(int id) async {
    if (kIsWeb) {
      await _writeWeb((await readAll())..removeWhere((t) => t.id == id));
    } else {
      await (await database).delete('tasks', where: 'id = ?', whereArgs: [id]);
    }
  }

  Future<void> close() async {
    final connection = _connection;
    _connection = null;
    if (connection != null) await (await connection).close();
  }
}
