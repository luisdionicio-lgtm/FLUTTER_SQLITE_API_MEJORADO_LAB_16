import 'dart:convert';

import 'cloud_api.dart';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';

/// SQLite Android, almacenamiento del navegador web. Nunca contiene claves.
class CloudStore {
  CloudStore({DatabaseHelper? database})
    : database = database ?? DatabaseHelper.instance;
  final DatabaseHelper database;
  Future<Map<String, dynamic>> read() async {
    String? raw;
    if (kIsWeb) {
      raw = (await SharedPreferences.getInstance()).getString(
        CloudApi.isDesktop ? 'taskflow_desktop_v1' : 'taskflow_cloud_v1',
      );
    } else {
      final rows = await (await database.database).query(
        'cloud_state',
        where: 'id = ?',
        whereArgs: [CloudApi.isDesktop ? 2 : 1],
      );
      raw = rows.isEmpty ? null : rows.first['payload'] as String;
    }
    return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> write(Map<String, dynamic> data) async {
    final raw = jsonEncode(data);
    if (kIsWeb) {
      final ok = await (await SharedPreferences.getInstance()).setString(
        CloudApi.isDesktop ? 'taskflow_desktop_v1' : 'taskflow_cloud_v1',
        raw,
      );
      if (!ok) throw StateError('No se pudo guardar la copia del navegador.');
    } else {
      final db = await database.database;
      await db.rawInsert(
        'INSERT OR REPLACE INTO cloud_state(id, payload) VALUES(?, ?)',
        [CloudApi.isDesktop ? 2 : 1, raw],
      );
    }
  }
}
