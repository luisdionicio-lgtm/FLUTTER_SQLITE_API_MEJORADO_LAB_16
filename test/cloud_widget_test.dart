import 'package:app_13/cloud/cloud_controller.dart';
import 'package:app_13/cloud/cloud_screen.dart';
import 'package:app_13/cloud/cloud_task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:app_13/core/theme/app_theme.dart';

void main() {
  testWidgets(
    'Búsqueda de cine y Navidad conserva texto al desplazar la lista',
    (tester) async {
      await initializeDateFormatting('es');
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = CloudController()
        ..ready = true
        ..tasks = [
          CloudTask(
            id: 'christmas',
            title: 'Navidad 25 de diciembre',
            dueDate: DateTime(2026, 12, 25),
          ),
          const CloudTask(
            id: 'cinema',
            title: 'Ir al cine a ver Avengers: Doomsday',
            completed: true,
          ),
        ];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('es'),
          supportedLocales: const [Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(body: CloudScreen(controller: c)),
        ),
      );
      await tester.pumpAndSettle();
      final scroll = find.byType(Scrollable).first;
      Future<void> visible(Finder f) async {
        tester.state<ScrollableState>(scroll).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(f, 220, scrollable: scroll);
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
      }

      await visible(find.byKey(const Key('cloud-search')));
      await tester.enterText(find.byKey(const Key('cloud-search')), 'Navidad');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await visible(find.byKey(const ValueKey('cloud-christmas')));
      await visible(find.byKey(const Key('cloud-search')));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('cloud-search')))
            .controller!
            .text,
        'Navidad',
      );
      await tester.enterText(find.byKey(const Key('cloud-search')), 'cine');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await visible(find.byKey(const ValueKey('cloud-cinema')));
      expect(find.text('Ir al cine a ver Avengers: Doomsday'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
