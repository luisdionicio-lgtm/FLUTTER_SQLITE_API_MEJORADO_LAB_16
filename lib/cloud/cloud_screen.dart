import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_colors.dart';
import '../models/task.dart';
import 'cloud_controller.dart';
import 'cloud_api.dart';
import 'cloud_task.dart';

class CloudScreen extends StatefulWidget {
  const CloudScreen({super.key, required this.controller});
  final CloudController controller;
  @override
  State<CloudScreen> createState() => _CloudScreenState();
}

class _CloudScreenState extends State<CloudScreen> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String query = '';
  int filter = 0;
  CloudController get c => widget.controller;
  Future<void> _edit([CloudTask? task]) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => CloudForm(controller: c, task: task),
      ),
    );
  }

  Future<void> _link() async {
    final input = TextEditingController();
    final id = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vincular tarea por ID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Copia el ID de una tarea Lab 16 creada en tu otro dispositivo. La app hará un GET real.',
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('link-id'),
              controller: input,
              decoration: const InputDecoration(labelText: 'ID remoto'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, input.text.trim()),
            child: const Text('Consultar'),
          ),
        ],
      ),
    );
    // El controlador se libera después de la transición de cierre del diálogo.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    input.dispose();
    if (id != null && id.isNotEmpty) await c.verify(id);
  }

  Future<void> _delete(CloudTask task) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar de la nube?'),
        content: Text(
          'Se eliminará “${task.title}” del servidor y de esta copia local. Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm-cloud-delete'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (yes == true) await c.remove(task);
  }

  Future<void> _detail(CloudTask task) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_done_rounded,
                color: AppColors.blue,
                size: 36,
              ),
              const SizedBox(height: 12),
              Text(task.title, style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(
                task.description.isEmpty ? 'Sin descripción' : task.description,
              ),
              const SizedBox(height: 16),
              Text(
                '${task.category} · Prioridad ${task.priority} · ${task.completed ? 'Completada' : 'Pendiente'}',
              ),
              const SizedBox(height: 12),
              SelectableText(
                'ID remoto: ${task.id}\nFecha: ${task.dueDate == null ? 'Sin fecha' : DateFormat('dd/MM/yyyy').format(task.dueDate!)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: task.id!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'ID copiado. Úsalo en Vincular ID desde otro dispositivo.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Copiar ID'),
                  ),
                  FilledButton.icon(
                    onPressed: c.busy
                        ? null
                        : () async {
                            Navigator.pop(ctx);
                            await c.verify(task.id!);
                          },
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Verificar GET'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _trace(ApiTrace t) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('${t.method} · HTTP ${t.status == 0 ? 'sin red' : t.status}'),
      content: SingleChildScrollView(
        child: SelectableText(
          '${CloudApi.baseUrl}${t.path}\n\n${DateFormat('dd/MM HH:mm:ss').format(t.at)} · ${t.elapsedMs} ms\n\n${t.response}',
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final tasks = c.tasks
          .where(
            (t) =>
                t.title.toLowerCase().contains(query.toLowerCase()) &&
                (filter == 0 || (filter == 1 ? !t.completed : t.completed)),
          )
          .toList();
      return RefreshIndicator(
        onRefresh: () async {
          await c.refresh();
        },
        child: ListView(
          key: const Key('cloud-list'),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/branding/lab16_hero.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Color(0xFF102B47)),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xED061525), Color(0x75061525)],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.hub_rounded,
                              color: AppColors.blue,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                CloudApi.isDesktop
                                    ? 'LAB 16  /  API DE ESCRITORIO'
                                    : 'LAB 16  /  CLOUD WORKSPACE',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF8DDCFF),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Tus metas,\nsiempre a mano.',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            letterSpacing: -.8,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Crea, consulta y actualiza tareas\ncon una API REST real.',
                          style: TextStyle(
                            color: Color(0xFFC2D2E3),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Pill(
                              Icons.https_rounded,
                              CloudApi.isDesktop ? 'API local' : 'HTTPS',
                            ),
                            _Pill(Icons.sync_alt_rounded, 'CRUD real'),
                            _Pill(Icons.storage_rounded, 'Copia local'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _Counter(
                    '${c.tasks.length}',
                    'En la nube',
                    Icons.cloud_outlined,
                    AppColors.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Counter(
                    '${c.tasks.where((t) => t.completed).length}',
                    'Completadas',
                    Icons.verified_rounded,
                    AppColors.green,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Counter(
                    '${c.tasks.where((t) => !t.completed).length}',
                    'Pendientes',
                    Icons.timelapse_rounded,
                    AppColors.amber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const Key('new-cloud-task'),
                  onPressed: c.busy || !c.ready ? null : () => _edit(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nueva en nube'),
                ),
                OutlinedButton.icon(
                  key: const Key('refresh-cloud'),
                  onPressed: c.busy || !c.ready ? null : c.refresh,
                  icon: const Icon(Icons.sync_rounded),
                  label: const Text('Actualizar'),
                ),
                TextButton.icon(
                  key: const Key('link-cloud'),
                  onPressed: c.busy || !c.ready ? null : _link,
                  icon: const Icon(Icons.link_rounded),
                  label: const Text('Vincular ID'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              c.lastSync == null
                  ? 'Copia local lista. Actualiza para consultar el servidor.'
                  : 'Última operación confirmada: ${DateFormat('dd MMM HH:mm:ss', 'es').format(c.lastSync!)}',
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
            if (c.busy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text(
                'Esperando respuesta del servidor…',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
            if (c.error != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('cloud-error'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.red.withValues(alpha: .4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.wifi_off_rounded, color: AppColors.amber),
                    const SizedBox(width: 10),
                    Expanded(child: Text(c.error!)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            TextField(
              key: const Key('cloud-search'),
              controller: search,
              onChanged: (v) => setState(() => query = v),
              decoration: const InputDecoration(
                hintText: 'Buscar en tus tareas de nube',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Todas')),
                ButtonSegment(value: 1, label: Text('Pendientes')),
                ButtonSegment(value: 2, label: Text('Hechas')),
              ],
              selected: {filter},
              onSelectionChanged: (s) => setState(() => filter = s.first),
            ),
            const SizedBox(height: 16),
            if (tasks.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/branding/lab16_empty.png',
                      height: 100,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.cloud_queue_rounded,
                        size: 70,
                        color: AppColors.blue,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      c.tasks.isEmpty
                          ? 'Tu primera meta empieza aquí'
                          : 'Sin coincidencias',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Crea una tarea de demostración o vincula su ID.\nCada cambio se confirma con la API.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              )
            else
              ...tasks.map(
                (task) => Card(
                  key: ValueKey('cloud-${task.id}'),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (task.title.toLowerCase().contains('navidad') ||
                            task.title.toLowerCase().contains('cine')) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              task.title.toLowerCase().contains('navidad')
                                  ? 'assets/branding/lab16_christmas.png'
                                  : 'assets/branding/lab16_cinema.png',
                              height: 110,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (task.dueDate != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              DateFormat(
                                'EEEE d MMMM yyyy',
                                'es',
                              ).format(task.dueDate!),
                              style: const TextStyle(
                                color: AppColors.blue,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 38,
                              height: 38,
                              child: Checkbox(
                                key: ValueKey('toggle-${task.id}'),
                                value: task.completed,
                                onChanged: c.busy
                                    ? null
                                    : (_) => c.save(
                                        task.copyWith(
                                          completed: !task.completed,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: InkWell(
                                onTap: () => _detail(task),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      task.title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        decoration: task.completed
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      task.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _Pill(Icons.school_outlined, task.category),
                            const SizedBox(width: 6),
                            _Pill(Icons.flag_outlined, task.priority),
                            const Spacer(),
                            IconButton(
                              key: ValueKey('edit-${task.id}'),
                              tooltip: 'Editar en nube',
                              onPressed: c.busy ? null : () => _edit(task),
                              icon: const Icon(Icons.edit_outlined, size: 20),
                            ),
                            IconButton(
                              key: ValueKey('delete-${task.id}'),
                              tooltip: 'Eliminar en nube',
                              onPressed: c.busy ? null : () => _delete(task),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppColors.red,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'ID ${task.id}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.monitor_heart_outlined, color: AppColors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Actividad de la API',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Peticiones reales de este dispositivo. Toca una para ver su respuesta JSON.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (c.traces.isEmpty)
              const Text(
                'Todavía no hay peticiones. Crea o vincula una tarea.',
                style: TextStyle(color: AppColors.muted),
              ),
            ...c.traces
                .take(8)
                .map(
                  (t) => Card(
                    child: ListTile(
                      onTap: () => _trace(t),
                      dense: true,
                      leading: Icon(
                        t.status >= 200 && t.status < 300
                            ? Icons.check_circle_outline
                            : Icons.error_outline,
                        color: t.status >= 200 && t.status < 300
                            ? AppColors.green
                            : AppColors.amber,
                      ),
                      title: Text(
                        '${t.method} /objects${t.path.contains('?')
                            ? '?id=…'
                            : t.path == '/objects'
                            ? ''
                            : '/…'}',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                      subtitle: Text(
                        '${DateFormat('HH:mm:ss').format(t.at)} · ${t.elapsedMs} ms',
                      ),
                      trailing: Text(
                        t.status == 0 ? 'Sin red' : 'HTTP ${t.status}',
                        style: const TextStyle(
                          color: AppColors.blue,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
            const SizedBox(height: 16),
            const Text(
              CloudApi.isDesktop
                  ? 'API de escritorio: 127.0.0.1:8788. En Android se conecta por USB con adb reverse. El servidor guarda los cambios en SQLite; no requiere internet.'
                  : 'API pública de demostración. Usa datos de prueba. Límite del proveedor: 50 peticiones/día; las escrituras necesitan internet. Tus tareas locales siguen en SQLite.',
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ],
        ),
      );
    },
  );
}

class _Pill extends StatelessWidget {
  const _Pill(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.blue.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.blue),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 10, color: Color(0xFFACDFFF)),
        ),
      ],
    ),
  );
}

class _Counter extends StatelessWidget {
  const _Counter(this.value, this.label, this.icon, this.color);
  final String value, label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        Icon(icon, size: 21, color: color),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ],
    ),
  );
}

class CloudForm extends StatefulWidget {
  const CloudForm({super.key, required this.controller, this.task});
  final CloudController controller;
  final CloudTask? task;
  @override
  State<CloudForm> createState() => _CloudFormState();
}

class _CloudFormState extends State<CloudForm> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.task?.title ?? '');
  late final description = TextEditingController(
    text: widget.task?.description ?? '',
  );
  late String category = widget.task?.category ?? 'Estudio',
      priority = widget.task?.priority ?? 'Alta';
  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }

  late DateTime? dueDate = widget.task?.dueDate;
  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (date != null && mounted) setState(() => dueDate = date);
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final t = CloudTask(
      id: widget.task?.id,
      title: title.text.trim(),
      description: description.text.trim(),
      category: category,
      priority: priority,
      completed: widget.task?.completed ?? false,
      dueDate: dueDate,
    );
    final ok = await widget.controller.save(t);
    if (mounted && ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cambio confirmado por la API y guardado en la copia local.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => PopScope(
      canPop: !widget.controller.busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.task == null ? 'Nueva tarea en nube' : 'Editar en nube',
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const Icon(
                      Icons.cloud_sync_rounded,
                      size: 58,
                      color: AppColors.blue,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.task == null
                          ? 'Crea una meta conectada'
                          : 'Actualiza tu siguiente paso',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.task == null
                          ? 'POST /objects → respuesta del servidor → copia local'
                          : 'PUT /objects/{id} → respuesta del servidor → copia local',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      key: const Key('cloud-title'),
                      controller: title,
                      enabled: !widget.controller.busy,
                      maxLength: 100,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Escribe un título.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('cloud-description'),
                      controller: description,
                      enabled: !widget.controller.busy,
                      maxLength: 800,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: const Key('cloud-category'),
                      initialValue: category,
                      decoration: const InputDecoration(
                        labelText: 'Categoría',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: Task.categories
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                      onChanged: widget.controller.busy
                          ? null
                          : (s) => setState(() => category = s!),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Prioridad',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<String>(
                      segments: Task.priorities
                          .map(
                            (s) => ButtonSegment(
                              value: s,
                              label: Text(s),
                              icon: Icon(
                                s == 'Alta'
                                    ? Icons.keyboard_double_arrow_up
                                    : s == 'Media'
                                    ? Icons.drag_handle
                                    : Icons.keyboard_double_arrow_down,
                              ),
                            ),
                          )
                          .toList(),
                      selected: {priority},
                      onSelectionChanged: widget.controller.busy
                          ? null
                          : (s) => setState(() => priority = s.first),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('cloud-date'),
                          onPressed: widget.controller.busy ? null : pickDate,
                          icon: const Icon(Icons.event_outlined),
                          label: Text(
                            dueDate == null
                                ? 'Fecha opcional'
                                : DateFormat(
                                    'd MMM yyyy',
                                    'es',
                                  ).format(dueDate!),
                          ),
                        ),
                        if (dueDate != null)
                          TextButton(
                            onPressed: widget.controller.busy
                                ? null
                                : () => setState(() => dueDate = null),
                            child: const Text('Quitar fecha'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    if (widget.controller.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          widget.controller.error!,
                          style: const TextStyle(color: AppColors.amber),
                        ),
                      ),
                    FilledButton.icon(
                      key: const Key('save-cloud'),
                      onPressed: widget.controller.busy ? null : save,
                      icon: widget.controller.busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload_outlined),
                      label: Text(
                        widget.controller.busy
                            ? 'Esperando API…'
                            : 'Guardar en la nube',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      CloudApi.isDesktop
                          ? 'El guardado se confirma con la API de escritorio. Mantén el servidor activo; en Android, el USB y adb reverse.'
                          : 'Solo datos de demostración. Se envían a una API pública; el guardado se confirma cuando el servidor responde.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
