import '../domain/task.dart';
import 'task_api_service.dart';
import 'task_repository.dart';

class RemoteTaskRepository implements TaskRepository {
  /// Creates a remote task repository with the given API service.
  RemoteTaskRepository(TaskApiService apiService) : _apiService = apiService;

  final TaskApiService _apiService;
  List<Task> _tasks = [];

  /// Retrieves all tasks from the API and caches them locally.
  @override
  Future<List<Task>> getTasks() async {
    _tasks = await _apiService.getTasks();
    return List.unmodifiable(_tasks);
  }

  /// Creates a new task via the API and adds it to the local cache.
  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    final response = await _apiService.createTask(title);
    final task = Task(
      id: response.id,
      title: title,
      description: description,
      priority: priority,
      isCompleted: false,
      userId: response.userId,
    );
    _tasks = [..._tasks, task];
    return task;
  }

  /// Updates a task via the API and synchronizes the local cache.
  @override
  Future<void> updateTask(Task task) async {
    await _apiService.updateTask(task);
    save(task);
  }

  /// Deletes a task via the API and removes it from the local cache.
  @override
  Future<void> deleteTask(int id) async {
    await _apiService.deleteTask(id);
    _tasks = _tasks.where((task) => task.id != id).toList();
  }

  /// Synchronizes the local task cache after a mutation.
  @override
  void save(Task task) {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) return;
    _tasks[index] = task;
  }
}
