import 'package:flutter_test/flutter_test.dart';
import 'package:app_13/cloud/cloud_api.dart';
import 'package:app_13/cloud/cloud_controller.dart';
import 'package:app_13/cloud/cloud_store.dart';
import 'package:app_13/cloud/cloud_task.dart';

class MemoryStore extends CloudStore {
  Map<String, dynamic> data = {};
  @override
  Future<Map<String, dynamic>> read() async => data;
  @override
  Future<void> write(Map<String, dynamic> value) async {
    data = value;
  }
}

class TestApi extends CloudApi {
  bool fail = false;
  int calls = 0;
  @override
  Future<CloudTask> create(CloudTask task) async {
    calls++;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return CloudTask(id: 'owned', title: task.title);
  }

  @override
  Future<CloudTask> update(CloudTask task) async {
    if (fail) throw const CloudApiException('Sin red');
    return task;
  }

  @override
  Future<void> delete(String id) async {
    if (fail) throw const CloudApiException('Sin red');
  }
}

void main() {
  test('Una escritura fallida conserva caché; un borrado solo se aplica al confirmarse', () async {
    final api = TestApi();
    final store = MemoryStore();
    final c = CloudController(api: api, store: store);
    await c.load();
    expect(await c.save(const CloudTask(title: 'Original')), isTrue);
    api.fail = true;
    expect(
      await c.save(c.tasks.single.copyWith(title: 'No confirmado')),
      isFalse,
    );
    expect(c.tasks.single.title, 'Original');
    expect(await c.remove(c.tasks.single), isFalse);
    expect(c.tasks.length, 1);
    final reopened = CloudController(api: TestApi(), store: store);
    await reopened.load();
    expect(reopened.tasks.single.title, 'Original');
    api.fail = false;
    expect(await c.remove(c.tasks.single), isTrue);
    expect(c.tasks, isEmpty);
    c.dispose();
    reopened.dispose();
  });
  test('Bloquea doble pulsación mientras la petición sigue en curso', () async {
    final api = TestApi();
    final c = CloudController(api: api, store: MemoryStore());
    await c.load();
    final first = c.save(const CloudTask(title: 'Una vez'));
    expect(await c.save(const CloudTask(title: 'Duplicado')), isFalse);
    await first;
    expect(api.calls, 1);
    expect(c.tasks.length, 1);
    c.dispose();
  });
}
