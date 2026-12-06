import 'dart:convert';

import 'package:app_13/main.dart';
import 'package:app_13/cloud/cloud_controller.dart';
import 'package:app_13/cloud/cloud_task.dart';
import 'package:app_13/cloud/cloud_api.dart';
import 'package:app_13/cloud/cloud_store.dart';
import 'package:app_13/providers/task_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Lab16 CRUD real API, interfaz Motorola y persistencia SQLite', (
    tester,
  ) async {
    final cloud = CloudController();
    await cloud.load();
    final local = TaskProvider();
    await local.load();
    final before = local.tasks.map((t) => t.toMap()).toList();
    await tester.pumpWidget(TaskFlowApp(provider: local, cloud: cloud));
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    Future<void> shot(String name) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await binding.takeScreenshot(name);
    }

    Future<void> visible(Finder finder) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final scroll = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last;
      tester.state<ScrollableState>(scroll).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        finder,
        220,
        scrollable: scroll,
        maxScrolls: 100,
      );
      await Scrollable.ensureVisible(tester.element(finder), alignment: .25);
      await tester.pumpAndSettle();
    }

    Future<void> settleNetwork() async {
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 200));
        if (!cloud.busy) break;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
      }
      expect(cloud.busy, false);
      await tester.pumpAndSettle();
    }

    Future<void> submit() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await visible(find.byKey(const Key('save-cloud')));
      await tester.tap(find.byKey(const Key('save-cloud')));
      await settleNetwork();
      expect(cloud.error, isNull);
    }

    await shot('01_motorola_inicio_lab16');
    await tester.tap(find.text('Nube').last);
    await tester.pumpAndSettle();
    await shot('02_motorola_workspace');
    await tester.tap(find.byKey(const Key('new-cloud-task')));
    await tester.pumpAndSettle();
    await visible(find.byKey(const Key('save-cloud')));
    await tester.tap(find.byKey(const Key('save-cloud')));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un título.'), findsOneWidget);
    await visible(find.byKey(const Key('cloud-title')));
    await tester.enterText(
      find.byKey(const Key('cloud-title')),
      'Ir al cine a ver Avengers: Doomsday',
    );
    await tester.enterText(
      find.byKey(const Key('cloud-description')),
      'Plan personal de demostración. Elegir función y comprar entradas; fecha por confirmar.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await shot('03_motorola_formulario_post');
    await submit();
    final task = cloud.tasks.first;
    expect(task.id, isNotNull);
    expect(cloud.traces.first.method, 'POST');
    expect(cloud.traces.first.status, 201);
    await shot('04_motorola_post_confirmado');
    expect(await cloud.verify(task.id!), true);
    await tester.pumpAndSettle();
    expect(cloud.traces.first.method, 'GET');
    await visible(find.byKey(ValueKey('edit-${task.id}')));
    await tester.tap(find.byKey(ValueKey('edit-${task.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('cloud-description')),
      'Actualizado desde Motorola: POST, GET, PUT y DELETE reales; copia local SQLite verificada.',
    );
    await shot('05_motorola_edicion_put');
    await submit();
    expect(
      cloud.tasks.first.description,
      contains('Actualizado desde Motorola'),
    );
    expect(await cloud.verify(task.id!), true);
    await tester.pumpAndSettle();
    expect(
      cloud.tasks.first.description,
      contains('Actualizado desde Motorola'),
    );
    await shot('06_motorola_put_y_get');
    await visible(find.byKey(ValueKey('toggle-${task.id}')));
    await tester.tap(find.byKey(ValueKey('toggle-${task.id}')));
    await settleNetwork();
    expect(cloud.tasks.first.completed, true);
    await shot('07_motorola_completada');
    await cloud.save(
      const CloudTask(
        title: 'Prueba temporal de eliminación Lab16',
        description:
            'Registro creado para verificar DELETE; se retira al finalizar.',
      ),
    );
    await tester.pumpAndSettle();
    final temporary = cloud.tasks.first;
    await visible(find.byKey(ValueKey('delete-${temporary.id}')));
    await tester.tap(find.byKey(ValueKey('delete-${temporary.id}')));
    await tester.pumpAndSettle();
    await shot('08_motorola_confirmar_delete');
    await tester.tap(find.byKey(const Key('confirm-cloud-delete')));
    await settleNetwork();
    expect(cloud.tasks.any((t) => t.id == temporary.id), false);
    final check = CloudApi();
    await expectLater(
      check.read(temporary.id!),
      throwsA(isA<CloudApiException>().having((e) => e.status, 'status', 404)),
    );
    check.close();
    await shot('09_motorola_delete_confirmado');
    final reopened = CloudController();
    await reopened.load();
    expect(reopened.tasks.any((t) => t.id == task.id && t.completed), true);
    expect(
      reopened.traces.any((t) => t.method == 'DELETE' && t.status == 200),
      true,
    );
    reopened.dispose();
    await cloud.refresh();
    await tester.pumpAndSettle();
    expect(cloud.error, isNull);
    expect(
      await cloud.save(
        CloudTask(
          title: 'Navidad 25 de diciembre',
          description: 'Organizar cena, regalos y reunión familiar para el 25 de diciembre de 2026.',
          category: 'Personal',
          priority: 'Alta',
          dueDate: DateTime(2026, 12, 25),
        ),
      ),
      true,
    );
    final christmas = cloud.tasks.first;
    expect(await cloud.verify(christmas.id!), true);
    expect(cloud.tasks.first.dueDate, DateTime(2026, 12, 25));
    await tester.pumpAndSettle();
    await visible(find.byKey(ValueKey('cloud-${christmas.id}')));
    await shot('12_motorola_navidad_25_diciembre');
    await visible(find.byKey(ValueKey('cloud-${task.id}')));
    await shot('13_motorola_cine_avengers');
    final history = find.text('Actividad de la API');
    await visible(history);
    await shot('10_motorola_historial_http');
    final deleteTrace = cloud.traces.firstWhere((t) => t.method == 'DELETE');
    final traceTile = find.text('DELETE /objects/…');
    await visible(traceTile);
    await tester.tap(traceTile);
    await tester.pumpAndSettle();
    await shot('11_motorola_respuesta_delete_json');
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    await local.load();
    expect(
      jsonEncode(local.tasks.map((t) => t.toMap()).toList()),
      jsonEncode(before),
    );
    binding.reportData ??= {};
    binding.reportData!['lab16'] = {
      'api': CloudApi.baseUrl,
      'remote_id': task.id,
      'christmas_id': christmas.id,
      'christmas_date': christmas.dueDate?.toIso8601String(),
      'temporary_deleted': temporary.id,
      'delete_status': deleteTrace.status,
      'get_after_delete': 404,
      'cache_persistent': true,
      'local_tasks_preserved': before.length,
      'trace': cloud.traces.map((t) => t.toJson()).toList(),
    };
    // Conserva un resumen consultable en SQLite y el recorrido capturado en el host.
    final stored = await CloudStore().read();
    expect((stored['tasks'] as List).any((e) => e['id'] == task.id), true);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
