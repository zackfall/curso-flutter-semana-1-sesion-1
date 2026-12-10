class Task {
  const Task({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.isCompleted,
    required this.userId,
  });

  /// Unique task identifier.
  final int id;

  /// Task title (required).
  final String title;

  /// Task description (optional).
  final String description;

  /// Priority level ('Alta', 'Media', 'Baja').
  final String priority;

  /// Whether the task is completed.
  final bool isCompleted;

  /// User identifier associated with the task.
  final int userId;

  /// Creates a new [Task] instance with optional fields updated.
  /// Non-provided fields retain their current value.
  Task copyWith({
    int? id,
    String? title,
    String? description,
    String? priority,
    bool? isCompleted,
    int? userId,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      userId: userId ?? this.userId,
    );
  }

  /// Converts a JSON map to a [Task] instance.
  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      priority: json['priority'] as String? ?? 'Media',
      isCompleted: (json['isCompleted'] ?? json['completed']) as bool,
      userId: json['userId'] as int,
    );
  }

  /// Converts this [Task] instance to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'priority': priority,
      'isCompleted': isCompleted,
      'userId': userId,
    };
  }
}
