import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'cloud/cloud_controller.dart';
import 'widgets/web_preview.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/constants/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'providers/task_provider.dart';
import 'screens/main_screen.dart';
import 'services/api_service.dart';
import 'widgets/mountain_scene.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  runApp(const TaskFlowApp());
}

class TaskFlowApp extends StatefulWidget {
  const TaskFlowApp({super.key, this.provider, this.api, this.cloud});
  final TaskProvider? provider;
  final ApiService? api;
  final CloudController? cloud;
  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

class _TaskFlowAppState extends State<TaskFlowApp> {
  late final TaskProvider _provider;
  late final ApiService _api;
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    _provider = widget.provider ?? TaskProvider();
    _api = widget.api ?? ApiService();
    _start();
  }

  Future<void> _start() async {
    await initializeDateFormatting('es');
    await Future.wait([
      _provider.load(),
      Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    if (widget.provider == null) _provider.dispose();
    if (widget.api == null) _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TaskFlow Pro Lab 16',
    builder: (context, child) => kIsWeb ? WebPreview(child: child!) : child!,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: !_ready
          ? const _Splash()
          : MainScreen(provider: _provider, api: _api, cloud: widget.cloud),
    ),
  );
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          bottom: 80,
          child: MountainScene(height: 260),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/branding/taskflow_icon.png',
                width: 156,
                height: 156,
              ),
              const SizedBox(height: 10),
              const Text(
                'TaskFlow Pro',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Gestor de Tareas',
                style: TextStyle(fontSize: 18, color: AppColors.text),
              ),
              const SizedBox(height: 200),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(height: 14),
              const Text(
                'Preparando tus tareas…',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
