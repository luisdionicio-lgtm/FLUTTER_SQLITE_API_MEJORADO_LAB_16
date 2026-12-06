import 'package:flutter/foundation.dart';

import 'cloud_api.dart';
import 'cloud_store.dart';
import 'cloud_task.dart';

class CloudController extends ChangeNotifier {
  CloudController({CloudApi? api, CloudStore? store})
    : api = api ?? CloudApi(),
      store = store ?? CloudStore() {
    this.api.onTrace = (trace) {
      traces.insert(0, trace);
      if (traces.length > 25) traces.removeLast();
      notifyListeners();
    };
  }
  final CloudApi api;
  final CloudStore store;
  List<CloudTask> tasks = [];
  final List<ApiTrace> traces = [];
  bool busy = false, ready = false;
  String? error;
  DateTime? lastSync;
  Future<void> load() async {
    try {
      final data = await store.read();
      tasks = ((data['tasks'] as List?) ?? [])
          .map((e) => CloudTask.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      traces.addAll(
        ((data['traces'] as List?) ?? []).map(
          (e) => ApiTrace.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
      lastSync = DateTime.tryParse(data['last_sync'] as String? ?? '');
    } catch (_) {
      error = 'No se pudo abrir la copia local de nube. Reabre la app para reintentar.';
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _persist() => store.write({
    'tasks': tasks.map((e) => e.toCache()).toList(),
    'traces': traces.map((e) => e.toJson()).toList(),
    'last_sync': lastSync?.toIso8601String(),
  });
  Future<bool> _run(Future<void> Function() action) async {
    if (busy || !ready) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      lastSync = DateTime.now();
      await _persist();
      return true;
    } catch (e) {
      error = e is CloudApiException ? e.message : 'No se pudo confirmar la copia local. Actualiza para comprobar el estado remoto.';
      try {
        await _persist();
      } catch (_) {}
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> refresh() => _run(() async {
    tasks = await api.readMany(tasks.map((t) => t.id!).toList());
  });
  Future<bool> save(CloudTask task) => _run(() async {
    final saved = task.id == null
        ? await api.create(task)
        : await api.update(task);
    tasks = [saved, ...tasks.where((t) => t.id != saved.id)];
  });
  Future<bool> verify(String id) => _run(() async {
    final found = await api.read(id);
    tasks = [found, ...tasks.where((t) => t.id != id)];
  });
  Future<bool> remove(CloudTask task) => _run(() async {
    if (!tasks.any((t) => t.id == task.id)) {
      throw const CloudApiException(
        'La tarea no está vinculada a este dispositivo.',
      );
    }
    await api.delete(task.id!);
    tasks.removeWhere((t) => t.id == task.id);
  });
  @override
  void dispose() {
    api.close();
    super.dispose();
  }
}
