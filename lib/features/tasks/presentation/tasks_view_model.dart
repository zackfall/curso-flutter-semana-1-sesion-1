import 'package:flutter/foundation.dart';

import '../data/task_repository.dart';
import '../domain/task.dart';

/// Errores específicos que pueden ocurrir en la capa de tareas.
class TaskException implements Exception {
  final String message;
  final Object? cause;

  TaskException(this.message, [this.cause]);

  @override
  String toString() => 'TaskException: $message';
}

class NetworkException implements Exception {
  final String message;
  NetworkException([this.message = 'Error de red. Verifica tu conexión.']);

  @override
  String toString() => 'NetworkException: $message';
}

class RepositoryException implements Exception {
  final String message;
  RepositoryException([this.message = 'Error del repositorio.']);

  @override
  String toString() => 'RepositoryException: $message';
}

/// Estados asíncronos posibles de la lista de tareas.
enum TasksStatus { loading, success, empty, error }

class TasksViewModel extends ChangeNotifier {
  TasksViewModel(this._repository);

  final TaskRepository _repository;
  List<Task> _tasks = [];
  TasksStatus _status = TasksStatus.loading;
  String? _errorMessage;
  bool _loadInFlight = false;
  String query = '';
  bool onlyPending = false;

  TasksStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == TasksStatus.loading;
  List<Task> get tasks => List.unmodifiable(_tasks);
  bool get isEmpty => _tasks.isEmpty;

  /// Retorna true si hay tareas visibles (pasaron el filtro de búsqueda y estado).
  bool get hasVisibleTasks => visibleTasks.isNotEmpty;

  /// Número de tareas que coinciden con los filtros actuales.
  int get visibleTaskCount => visibleTasks.length;

  List<Task> get visibleTasks => tasks.where((task) {
    final textMatch =
        query.isEmpty ||
        task.title.toLowerCase().contains(query.trim().toLowerCase());
    final stateMatch = !onlyPending || !task.isCompleted;
    return textMatch && stateMatch;
  }).toList();

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void setOnlyPending(bool value) {
    onlyPending = value;
    notifyListeners();
  }

  void clearFilters() {
    query = '';
    onlyPending = false;
    notifyListeners();
  }

  /// Intenta cargar las tareas con reintentos automáticos para casos transitorios.
  Future<void> loadTasks({int maxRetries = 3}) async {
    // Evita cargas duplicadas mientras una petición sigue en curso.
    if (_loadInFlight) return;
    _loadInFlight = true;
    _status = TasksStatus.loading;
    _errorMessage = null;
    notifyListeners();

    int retryCount = 0;
    while (retryCount <= maxRetries) {
      try {
        _tasks = await _repository.getTasks();
        _status = _tasks.isEmpty ? TasksStatus.empty : TasksStatus.success;
        _errorMessage = null;
        notifyListeners();
        return; // Éxito, salir de la función
      } on NetworkException {
        // Error de red: puede ser transitorio, aplicar backoff antes de reintentar
        if (retryCount < maxRetries) {
          retryCount++;
          await _delay(retryCount * 1000); // backoff lineal simple
          continue;
        }
        _tasks = [];
        _status = TasksStatus.error;
        _errorMessage = 'No hay conexión a internet. Verifica que estés en línea e inténtalo de nuevo.';
        notifyListeners();
        return;
      } on RepositoryException catch (repoError) {
        // Error del lado del repositorio (base de datos, API, etc.)
        _tasks = [];
        _status = TasksStatus.error;
        _errorMessage = _formatRepositoryError(repoError);
        debugPrint('Error del repositorio: $repoError');
        notifyListeners();
        return;
      } catch (error) {
        // Errores inesperados
        retryCount++;
        if (retryCount <= maxRetries) {
          await _delay(retryCount * 500);
          continue;
        }
        _tasks = [];
        _status = TasksStatus.error;
        _errorMessage = 'Error inesperado: ${error.toString()}';
        debugPrint('Error inesperado al cargar tareas: $error');
        notifyListeners();
        return;
      }
    }
  }

  /// Manejo diferido con backoff exponencial simple.
  Future<void> _delay(int milliseconds) async {
    final duration = Duration(milliseconds: milliseconds);
    await Future.delayed(duration);
  }

  /// Formatea los errores del repositorio en mensajes amigables para el usuario.
  String _formatRepositoryError(RepositoryException error) {
    switch (error.message.toLowerCase()) {
      case 'not found':
        return 'No se encontraron tareas.';
      case 'conflict':
        return 'Hay un conflicto de datos. Por favor, inténtalo de nuevo.';
      case 'unauthorized':
        return 'No tienes permiso para acceder a esta información.';
      default:
        return error.message;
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
