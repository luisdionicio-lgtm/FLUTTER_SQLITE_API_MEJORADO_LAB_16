import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../cloud/cloud_controller.dart';
import '../cloud/cloud_screen.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../services/api_service.dart';
import '../widgets/empty_state.dart';
import 'home_screen.dart';
import 'tasks_screen.dart';
import 'import_screen.dart';
import 'statistics_screen.dart';
import 'task_form_screen.dart';
import 'task_detail_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.provider,
    required this.api,
    this.cloud,
  });
  final TaskProvider provider;
  final ApiService api;
  final CloudController? cloud;
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  late final CloudController _cloud = widget.cloud ?? CloudController();
  @override
  void initState() {
    super.initState();
    if (!_cloud.ready) _cloud.load();
  }

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  @override
  void dispose() {
    _fade.dispose();
    if (widget.cloud == null) _cloud.dispose();
    super.dispose();
  }

  int _index = 0;
  TaskProvider get provider => widget.provider;
  void _switch(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    _fade.forward(from: 0.6);
  }

  void _edit([Task? task]) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => TaskFormScreen(provider: provider, task: task),
    ),
  );
  void _open(Task task) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => TaskDetailScreen(provider: provider, taskId: task.id!),
    ),
  );
  Future<void> _toggle(Task task) async {
    try {
      await provider.toggle(task);
    } catch (_) {
      _message('No se pudo cambiar el estado. Reintenta.');
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _delete(Task task) async {
    if (!await confirmDelete(context, task)) return;
    try {
      await provider.delete(task);
      _message('Tarea eliminada.');
    } catch (_) {
      _message('No se pudo eliminar la tarea. Reintenta.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: provider,
    builder: (context, _) {
      final pages = [
        HomeScreen(
          provider: provider,
          onCreate: _edit,
          onImport: () => _switch(4),
          onStatistics: () => _switch(3),
          onTasks: () => _switch(1),
          onOpen: _open,
          onEdit: _edit,
          onDelete: _delete,
          onToggle: _toggle,
        ),
        TasksScreen(
          provider: provider,
          onCreate: _edit,
          onOpen: _open,
          onEdit: _edit,
          onDelete: _delete,
          onToggle: _toggle,
        ),
        ImportScreen(provider: provider, api: widget.api),
        StatisticsScreen(provider: provider),
        CloudScreen(controller: _cloud),
      ];
      return Scaffold(
        appBar: AppBar(
          title: _index == 0
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/branding/taskflow_icon.png',
                      width: 34,
                      height: 34,
                    ),
                    SizedBox(width: 9),
                    Text('TaskFlow Pro'),
                  ],
                )
              : Text(
                  [
                    'TaskFlow Pro',
                    'Mis tareas',
                    'Importar tareas',
                    'Estadísticas',
                    'Nube Lab 16',
                  ][_index],
                ),
          actions: [
            IconButton(
              tooltip: 'Información y almacenamiento',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('TaskFlow Pro'),
                  content: const Text(
                    'Tareas locales: SQLite en Android; navegador en web. Funcionan sin internet.\n\nNube Lab 16: CRUD real por API REST. En la entrega usa la API de escritorio por USB (adb reverse). También admite RESTful API pública por HTTPS mediante configuración. Guarda una copia local; la edición remota necesita acceso al servidor.\n\nImportar: catálogo anterior de JSONPlaceholder. Datos independientes por dispositivo; vincula un ID para consultar la misma tarea de nube.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Entendido'),
                    ),
                  ],
                ),
              ),
              icon: const Icon(Icons.info_outline, size: 22),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: provider.loading
                  ? const Center(child: CircularProgressIndicator())
                  : provider.error != null
                  ? Center(
                      child: EmptyState(
                        title: 'No pudimos abrir tus tareas',
                        message: provider.error!,
                        icon: Icons.storage_outlined,
                        action: FilledButton(
                          onPressed: provider.load,
                          child: const Text('Reintentar'),
                        ),
                      ),
                    )
                  : IndexedStack(
                      index: _index,
                      children: pages
                          .asMap()
                          .entries
                          .map(
                            (entry) => TickerMode(
                              enabled: entry.key == _index,
                              child: FadeTransition(
                                opacity: _fade,
                                child: entry.value,
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
        ),
        floatingActionButton:
            _index < 2 && !provider.loading && provider.error == null
            ? FloatingActionButton(
                tooltip: 'Nueva tarea',
                onPressed: provider.busy ? null : _edit,
                backgroundColor: AppColors.blue,
                foregroundColor: Colors.white,
                child: const Icon(Icons.add, size: 30),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _switch,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.checklist_rounded),
              label: 'Mis tareas',
            ),
            NavigationDestination(
              icon: Icon(Icons.cloud_download_outlined),
              label: 'Importar',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Estadísticas',
            ),
            NavigationDestination(
              icon: Icon(Icons.cloud_outlined),
              selectedIcon: Icon(Icons.cloud_rounded),
              label: 'Nube',
            ),
          ],
        ),
      );
    },
  );
}
