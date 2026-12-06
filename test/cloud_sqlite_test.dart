import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:app_13/database/database_helper.dart';
import 'package:app_13/cloud/cloud_store.dart';
import 'package:app_13/models/task.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'Migración SQLite v1 a v2 conserva tareas y persiste la copia de nube',
    () async {
      final dir = await Directory.systemTemp.createTemp('lab16-migration-');
      final path = '${dir.path}/taskflow.db';
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE tasks(id INTEGER PRIMARY KEY AUTOINCREMENT,title TEXT NOT NULL,description TEXT,due_date TEXT,category TEXT NOT NULL,priority TEXT NOT NULL,completed INTEGER NOT NULL DEFAULT 0,api_id INTEGER UNIQUE,created_at TEXT NOT NULL,updated_at TEXT NOT NULL)',
            );
          },
        ),
      );
      await old.insert(
        'tasks',
        Task(title: 'Tarea que debe conservarse').toMap()..remove('id'),
      );
      await old.close();
      final db = DatabaseHelper(factory: databaseFactoryFfi, path: path);
      expect((await db.readAll()).single.title, 'Tarea que debe conservarse');
      final store = CloudStore(database: db);
      await store.write({
        'tasks': [
          {'id': 'remote-id'},
        ],
        'traces': [],
      });
      await db.close();
      final reopened = DatabaseHelper(factory: databaseFactoryFfi, path: path);
      expect((await CloudStore(database: reopened).read())['tasks'], [
        {'id': 'remote-id'},
      ]);
      expect((await reopened.readAll()).length, 1);
      await reopened.close();
      await dir.delete(recursive: true);
    },
  );
}
