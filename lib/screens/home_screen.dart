import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_colors.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../widgets/stat_card.dart';
import '../widgets/task_card.dart';
import '../widgets/mountain_scene.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.provider,
    required this.onCreate,
    required this.onImport,
    required this.onStatistics,
    required this.onTasks,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });
  final TaskProvider provider;
  final VoidCallback onCreate, onImport, onStatistics, onTasks;
  final void Function(Task) onOpen, onEdit, onDelete, onToggle;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
    children: [
      Text('Hola, Luis 👋', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      const Text(
        'Organiza tus tareas, cumple tus metas\ny mantén tu productividad.',
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 10),
      Text(
        DateFormat('EEEE, d MMMM yyyy', 'es').format(DateTime.now()),
        style: const TextStyle(color: AppColors.blue, fontSize: 13),
      ),
      const SizedBox(height: 20),
      _CloudHero(onTap: onImport),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: StatCard(
              value: provider.total,
              label: 'Total',
              icon: Icons.task_alt,
              color: AppColors.blue,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatCard(
              value: provider.completed,
              label: 'Completadas',
              icon: Icons.check_circle_outline,
              color: AppColors.green,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatCard(
              value: provider.pending,
              label: 'Pendientes',
              icon: Icons.schedule,
              color: AppColors.amber,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0D2944), AppColors.secondary],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tu progreso',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  '${(provider.progress * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: provider.progress),
              duration: const Duration(milliseconds: 450),
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                borderRadius: BorderRadius.circular(10),
                backgroundColor: AppColors.border,
                semanticsLabel: 'Progreso de tareas',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              provider.total == 0
                  ? 'Tu próxima meta empieza con una tarea.'
                  : '${provider.completed} de ${provider.total} tareas completadas. Cada paso cuenta.',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const MountainScene(height: 50),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Text('Acciones rápidas', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      _QuickAction(
        icon: Icons.add_circle_outline,
        title: 'Nueva tarea',
        subtitle: 'Organiza tu siguiente paso',
        onTap: onCreate,
      ),
      _QuickAction(
        icon: Icons.cloud_download_outlined,
        title: 'Abrir nube Lab 16',
        subtitle: 'Crea y actualiza tareas por API REST',
        onTap: onImport,
      ),
      _QuickAction(
        icon: Icons.bar_chart_rounded,
        title: 'Ver estadísticas',
        subtitle: 'Conoce tu avance real',
        onTap: onStatistics,
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: Text(
              'Próximos vencimientos',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          TextButton(onPressed: onTasks, child: const Text('Ver todas')),
        ],
      ),
      const SizedBox(height: 8),
      if (provider.upcoming.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Text(
            'No tienes tareas pendientes con fecha. Añade una fecha para planificar tus próximos pasos.',
            style: TextStyle(color: AppColors.muted),
          ),
        )
      else
        ...provider.upcoming.map(
          (task) => TaskCard(
            task: task,
            busy: provider.busy,
            onOpen: () => onOpen(task),
            onEdit: () => onEdit(task),
            onDelete: () => onDelete(task),
            onToggle: () => onToggle(task),
          ),
        ),
      const SizedBox(height: 8),
      const Row(
        children: [
          Icon(Icons.offline_pin_outlined, size: 16, color: AppColors.green),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Tus tareas disponibles sin conexión',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    ],
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
      leading: Icon(icon, color: AppColors.blue),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.muted, fontSize: 11),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        size: 20,
        color: AppColors.muted,
      ),
    ),
  );
}

class _CloudHero extends StatelessWidget {
  const _CloudHero({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.border),
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/branding/lab16_hero.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.card),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xEB081629), Color(0x55081629)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'NUEVO WORKSPACE / LAB 16',
                style: TextStyle(
                  color: Color(0xFF8DDCFF),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Haz espacio para\ntu siguiente meta.',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.cloud_sync_rounded, size: 18),
                label: const Text('Explorar nube'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
