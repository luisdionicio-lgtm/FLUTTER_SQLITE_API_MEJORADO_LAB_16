import 'package:app_13/main.dart';
import 'package:app_13/cloud/cloud_controller.dart';
import 'package:app_13/cloud/cloud_api.dart';
import 'package:app_13/models/task.dart';
import 'package:app_13/providers/task_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Lab16 Motorola sin internet conserva copia nube y CRUD SQLite', (
    tester,
  ) async {
    final cloud = CloudController();
    await cloud.load();
    expect(cloud.tasks, isNotEmpty);
    final ids = cloud.tasks.map((t) => t.id).toList();
    final local = TaskProvider();
    await local.load();
    final before = local.total;
    await tester.pumpWidget(TaskFlowApp(provider: local, cloud: cloud));
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await tester.tap(find.text('Nube').last);
    await tester.pumpAndSettle();
    expect(await cloud.refresh(), CloudApi.isDesktop);
    if (CloudApi.isDesktop) {
      expect(cloud.error, isNull);
    } else {
      expect(cloud.error, isNotNull);
    }
    expect(cloud.tasks.map((t) => t.id).toList(), unorderedEquals(ids));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('14_motorola_sin_red_cache');
    await local.save(
      Task(
        title: 'Temporal offline Lab16',
        description: 'Verifica SQLite sin API.',
      ),
    );
    final task = local.tasks.firstWhere(
      (t) => t.title == 'Temporal offline Lab16',
    );
    await local.save(
      task.copyWith(title: 'Temporal offline editada', completed: true),
    );
    expect(local.tasks.firstWhere((t) => t.id == task.id).completed, true);
    await tester.tap(find.text('Mis tareas').last);
    await tester.pumpAndSettle();
    await binding.takeScreenshot('15_motorola_sqlite_offline');
    await local.delete(local.tasks.firstWhere((t) => t.id == task.id));
    expect(local.total, before);
    binding.reportData ??= {};
    binding.reportData!['offline'] = {
      'cache_count': ids.length,
      'cache_preserved': true,
      'sqlite_crud': true,
      'local_before': before,
      'local_after': local.total,
      'error': cloud.error,
      'desktop_api_without_internet': CloudApi.isDesktop,
    };
  }, timeout: const Timeout(Duration(minutes: 2)));
}
