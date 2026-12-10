import '../domain/task.dart';

abstract class TaskRepository {
  /// Retrieves all tasks.
  Future<List<Task>> getTasks();

  /// Creates a new task.
  Future<Task> createTask(String title, String description, String priority);

  /// Updates an existing task.
  Future<void> updateTask(Task task);

  /// Deletes a task by ID.
  Future<void> deleteTask(int id);

  /// Saves a task.
  void save(Task task);
}
