import 'package:flutter/foundation.dart';

import '../data/task_repository.dart';
import '../domain/task.dart';

/// Estados asíncronos posibles de la lista de tareas.
enum TasksStatus { loading, success, empty, error }

class TasksViewModel extends ChangeNotifier {
  TasksViewModel(this._repository);

  final TaskRepository _repository;
  List<Task> _tasks = [];
  TasksStatus _status = TasksStatus.loading;
  String? _errorMessage;
  bool _loadInFlight = false;

  TasksStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == TasksStatus.loading;
  List<Task> get tasks => List.unmodifiable(_tasks);

  Future<void> loadTasks() async {
    // Evita cargas duplicadas mientras una petición sigue en curso.
    if (_loadInFlight) return;
    _loadInFlight = true;
    _status = TasksStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _tasks = await _repository.getTasks();
      _status = _tasks.isEmpty ? TasksStatus.empty : TasksStatus.success;
    } catch (error) {
      _tasks = [];
      _status = TasksStatus.error;
      _errorMessage = 'No se pudieron cargar las tareas. Revisa tu conexión.';
      debugPrint('Error al cargar tareas: $error');
    } finally {
      _loadInFlight = false;
      notifyListeners();
    }
  }

  Task? findTask(int? id) {
    if (id == null) return null;
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  Future<void> createTask(
    String title,
    String description,
    String priority,
  ) async {
    final created = await _repository.createTask(title, description, priority);
    _tasks = [..._tasks, created];
    notifyListeners();
  }

  Future<void> updateTask(Task task) async {
    await _repository.updateTask(task);
    _tasks = [
      for (final item in _tasks)
        if (item.id == task.id) task else item,
    ];
    notifyListeners();
  }

  Future<void> deleteTask(int id) async {
    await _repository.deleteTask(id);
    _tasks = _tasks.where((task) => task.id != id).toList();
    notifyListeners();
  }

  void toggleCompleted(int id) {
    final current = findTask(id);
    if (current == null) return;
    final updated = current.copyWith(isCompleted: !current.isCompleted);
    _repository.save(updated);
    _tasks = [
      for (final task in _tasks)
        if (task.id == id) updated else task,
    ];
    notifyListeners();
  }
}
