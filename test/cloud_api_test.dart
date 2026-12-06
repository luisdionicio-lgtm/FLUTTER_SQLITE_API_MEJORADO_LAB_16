import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:app_13/cloud/cloud_api.dart';
import 'package:app_13/cloud/cloud_task.dart';

void main() {
  const task = CloudTask(
    id: 'lab16-owned',
    title: 'Prueba académica',
    description: 'Solo demostración',
  );
  test(
    'CRUD usa POST GET PUT DELETE, JSON y el ID devuelto por el servidor',
    () async {
      final methods = <String>[];
      final api = CloudApi(
        client: MockClient((r) async {
          methods.add(r.method);
          expect(r.url.scheme, 'http');
          expect(r.url.host, '127.0.0.1');
          if (r.method == 'POST' || r.method == 'PUT') {
            expect(r.headers['content-type'], 'application/json');
            final body = jsonDecode(r.body) as Map;
            expect(body['name'], task.title);
            expect((body['data'] as Map)['project'], CloudTask.project);
          }
          return http.Response(
            jsonEncode(
              r.method == 'DELETE' ? {'message': 'deleted'} : task.toCache(),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final traces = <ApiTrace>[];
      api.onTrace = traces.add;
      expect((await api.create(task)).id, task.id);
      expect((await api.read(task.id!)).title, task.title);
      expect((await api.update(task)).title, task.title);
      await api.delete(task.id!);
      expect(methods, ['POST', 'GET', 'PUT', 'DELETE']);
      expect(traces.length, 4);
      api.close();
    },
  );
  for (final code in [404, 429, 503]) {
    test('HTTP $code produce error explícito y conserva el código', () async {
      final api = CloudApi(
        client: MockClient((_) async => http.Response('{}', code)),
      );
      await expectLater(
        api.read('own-id'),
        throwsA(
          isA<CloudApiException>().having((e) => e.status, 'status', code),
        ),
      );
      api.close();
    });
  }
  test(
    'Solo consulta IDs vinculados; rechaza respuestas incompletas',
    () async {
      final api = CloudApi(
        client: MockClient((r) async {
          expect(r.url.queryParametersAll['id'], [
            'lab16-owned',
            'other-owned',
          ]);
          return http.Response(jsonEncode([task.toCache()]), 200);
        }),
      );
      await expectLater(
        api.readMany(['lab16-owned', 'other-owned']),
        throwsA(isA<CloudApiException>()),
      );
      api.close();
    },
  );
  test('No usa el catálogo compartido si no hay IDs propios', () async {
    final api = CloudApi(
      client: MockClient((_) async => throw StateError('No debe llamar')),
    );
    expect(await api.readMany([]), isEmpty);
    api.close();
  });
  test('Rechaza registros de otros proyectos y JSON inválido', () async {
    for (final body in [
      '{"id":"7","name":"otro","data":null}',
      '<html>error</html>',
    ]) {
      final api = CloudApi(
        client: MockClient((_) async => http.Response(body, 200)),
      );
      await expectLater(api.read('own-id'), throwsA(isA<CloudApiException>()));
      api.close();
    }
  });
  test(
    'Sin conexión y timeout se comunican sin reintentar escrituras',
    () async {
      var calls = 0;
      final api = CloudApi(
        timeout: const Duration(milliseconds: 10),
        client: MockClient((_) async {
          calls++;
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return http.Response('{}', 200);
        }),
      );
      await expectLater(api.create(task), throwsA(isA<CloudApiException>()));
      expect(calls, 1);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      api.close();
      final offline = CloudApi(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        offline.read('own-id'),
        throwsA(isA<CloudApiException>()),
      );
      offline.close();
    },
  );
  test('El proveedor también comunica su cuota con HTTP 405', () async {
    final api = CloudApi(
      client: MockClient(
        (_) async => http.Response('{"error":"daily request limit"}', 405),
      ),
    );
    await expectLater(
      api.read('own-id'),
      throwsA(
        isA<CloudApiException>().having(
          (e) => e.message,
          'mensaje',
          contains('Límite diario'),
        ),
      ),
    );
    api.close();
  });
  test('ID inválido se rechaza antes de acceder a la red', () async {
    final api = CloudApi(
      client: MockClient((_) async => throw StateError('No debe llamar')),
    );
    await expectLater(api.read('../other'), throwsA(isA<CloudApiException>()));
    api.close();
  });
}
