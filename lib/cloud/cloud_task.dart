import '../models/task.dart';

class CloudTask {
  const CloudTask({
    this.id,
    required this.title,
    this.description = '',
    this.category = 'Estudio',
    this.priority = 'Media',
    this.completed = false,
    this.dueDate,
  });
  final String? id;
  final String title, description, category, priority;
  final bool completed;
  final DateTime? dueDate;
  static const project = 'taskflow_lab16';
  factory CloudTask.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (json['id'] is! String ||
        json['name'] is! String ||
        data is! Map ||
        data['project'] != project ||
        data['completed'] is! bool ||
        (data['category'] != null &&
            !Task.categories.contains(data['category'])) ||
        (data['priority'] != null &&
            !Task.priorities.contains(data['priority'])) ||
        (json['name'] as String).trim().isEmpty) {
      throw const FormatException(
        'El registro no es una tarea de TaskFlow Lab 16.',
      );
    }
    return CloudTask(
      id: json['id'] as String,
      title: json['name'] as String,
      description: data['description'] as String? ?? '',
      category: data['category'] as String? ?? 'Estudio',
      priority: data['priority'] as String? ?? 'Media',
      completed: data['completed'] as bool,
      dueDate: DateTime.tryParse(data['due_date'] as String? ?? ''),
    );
  }
  Map<String, dynamic> toJson() => {
    'name': title.trim(),
    'data': {
      'project': project,
      'description': description.trim(),
      'category': category,
      'priority': priority,
      'completed': completed,
      'due_date': dueDate?.toIso8601String(),
    },
  };
  Map<String, dynamic> toCache() => {...toJson(), 'id': id};
  CloudTask copyWith({
    String? title,
    String? description,
    String? category,
    String? priority,
    bool? completed,
    DateTime? dueDate,
    bool clearDueDate = false,
  }) => CloudTask(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    priority: priority ?? this.priority,
    completed: completed ?? this.completed,
    dueDate: clearDueDate ? null : dueDate ?? this.dueDate,
  );
}

class ApiTrace {
  const ApiTrace({
    required this.method,
    required this.path,
    required this.status,
    required this.elapsedMs,
    required this.at,
    required this.response,
  });
  final String method, path, response;
  final int status, elapsedMs;
  final DateTime at;
  Map<String, dynamic> toJson() => {
    'method': method,
    'path': path,
    'status': status,
    'elapsed_ms': elapsedMs,
    'at': at.toIso8601String(),
    'response': response,
  };
  factory ApiTrace.fromJson(Map<String, dynamic> j) => ApiTrace(
    method: j['method'] as String,
    path: j['path'] as String,
    status: j['status'] as int,
    elapsedMs: j['elapsed_ms'] as int,
    at: DateTime.parse(j['at'] as String),
    response: j['response'] as String,
  );
}
