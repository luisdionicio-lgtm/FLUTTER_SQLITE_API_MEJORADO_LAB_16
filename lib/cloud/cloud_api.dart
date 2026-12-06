import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'cloud_task.dart';

class CloudApiException implements Exception {
  const CloudApiException(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// CRUD real por HTTP local o HTTPS público. Las escrituras no se reintentan automáticamente.
class CloudApi {
  CloudApi({http.Client? client, this.timeout = const Duration(seconds: 20)})
    : _client = client ?? http.Client();
  static const baseUrl = String.fromEnvironment(
    'TASKFLOW_API_URL',
    defaultValue: 'http://127.0.0.1:8788',
  );
  static const isDesktop = baseUrl == 'http://127.0.0.1:8788';
  final http.Client _client;
  final Duration timeout;
  void Function(ApiTrace)? onTrace;
  void close() => _client.close();
  void _id(String id) {
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,100}$').hasMatch(id)) {
      throw const CloudApiException('ID de tarea no válido.');
    }
  }

  Future<dynamic> _request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final watch = Stopwatch()..start();
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      request.headers['Accept'] = 'application/json';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await (() async => http.Response.fromStream(
        await _client.send(request),
      ))().timeout(timeout);
      final text = utf8.decode(response.bodyBytes);
      final trace = ApiTrace(
        method: method,
        path: path,
        status: response.statusCode,
        elapsedMs: watch.elapsedMilliseconds,
        at: DateTime.now(),
        response: text.length > 1800 ? '${text.substring(0, 1800)}…' : text,
      );
      onTrace?.call(trace);
      if (kDebugMode) {
        debugPrint(
          'LAB16 API $method $baseUrl$path -> HTTP ${response.statusCode} (${watch.elapsedMilliseconds} ms)',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 429 ||
            text.toLowerCase().contains('daily request limit')) {
          throw CloudApiException(
            'Límite diario de la API alcanzado. Conservamos tu copia local; reintenta después del reinicio de la cuota.',
            status: response.statusCode,
          );
        }
        throw CloudApiException(switch (response.statusCode) {
          404 => 'La tarea no existe en la nube (HTTP 404). La copia local se conserva.',
          429 => 'Límite diario de la API alcanzado (HTTP 429). Conservamos tu copia local; reintenta más tarde.',
          >= 500 =>
            'El servicio no está disponible. Tu copia local sigue intacta.',
          _ => 'La API rechazó la operación (HTTP ${response.statusCode}).',
        }, status: response.statusCode);
      }
      if (text.isEmpty) return null;
      return jsonDecode(text);
    } on TimeoutException {
      onTrace?.call(
        ApiTrace(
          method: method,
          path: path,
          status: 0,
          elapsedMs: watch.elapsedMilliseconds,
          at: DateTime.now(),
          response: 'Tiempo de espera agotado',
        ),
      );
      throw const CloudApiException(
        'Tiempo de espera agotado. Actualiza antes de repetir una escritura; podría haberse procesado.',
      );
    } on http.ClientException {
      onTrace?.call(
        ApiTrace(
          method: method,
          path: path,
          status: 0,
          elapsedMs: watch.elapsedMilliseconds,
          at: DateTime.now(),
          response: 'Sin conexión con el servidor',
        ),
      );
      throw const CloudApiException(
        'Sin conexión. Puedes consultar la copia local y tus tareas SQLite.',
      );
    } on FormatException {
      throw const CloudApiException(
        'La API respondió con un formato inesperado. La copia local se conserva.',
      );
    }
  }

  CloudTask _task(dynamic json) {
    try {
      return CloudTask.fromJson(Map<String, dynamic>.from(json as Map));
    } catch (_) {
      throw const CloudApiException(
        'La respuesta no contiene una tarea válida de Lab 16.',
      );
    }
  }

  Future<CloudTask> create(CloudTask task) async {
    if (task.title.trim().isEmpty) {
      throw const CloudApiException('Escribe el título.');
    }
    return _task(await _request('POST', '/objects', task.toJson()));
  }

  Future<CloudTask> read(String id) async {
    _id(id);
    return _task(await _request('GET', '/objects/$id'));
  }

  Future<List<CloudTask>> readMany(List<String> ids) async {
    if (ids.isEmpty) return [];
    for (final id in ids) {
      _id(id);
    }
    final query = ids.map((id) => 'id=$id').join('&');
    final json = await _request('GET', '/objects?$query');
    if (json is! List) {
      throw const CloudApiException('Lista de tareas no válida.');
    }
    final tasks = json.map(_task).toList();
    // No se acepta una respuesta incompleta como una eliminación local.
    if (tasks.length != ids.toSet().length ||
        tasks.any((t) => !ids.contains(t.id))) {
      throw const CloudApiException(
        'La nube devolvió una lista incompleta. Revisa los IDs; se conserva la copia local.',
      );
    }
    return tasks;
  }

  Future<CloudTask> update(CloudTask task) async {
    final id = task.id;
    if (id == null || task.title.trim().isEmpty) {
      throw const CloudApiException('Revisa el ID y título de la tarea.');
    }
    _id(id);
    return _task(await _request('PUT', '/objects/$id', task.toJson()));
  }

  Future<void> delete(String id) async {
    _id(id);
    await _request('DELETE', '/objects/$id');
  }
}
