import 'package:dio/dio.dart';

import '../domain/task.dart';

/// Provides API communication with the JSON Placeholder task service.
class TaskApiService {
  /// The user ID used when querying the API.
  static const int userId = 3;

  /// Dio instance configured with the base URL and timeouts for API requests.
  TaskApiService()
    : _dio = Dio(
        BaseOptions(
          baseUrl: 'https://jsonplaceholder.typicode.com',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

  final Dio _dio;

  /// Retrieves all tasks for the configured user ID from the API.
  Future<List<Task>> getTasks() async {
    final response = await _dio.get<List<dynamic>>(
      '/todos',
      queryParameters: {'userId': userId},
    );
    final rows = response.data;
    if (rows == null) {
      throw const FormatException('La respuesta no contiene una lista.');
    }

    return rows.map((row) {
      final json = Map<String, dynamic>.from(row as Map);
      return Task.fromJson(json);
    }).toList();
  }

  /// Creates a new task via the API.
  Future<Task> createTask(String title) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/todos',
      data: {'title': title, 'completed': false, 'userId': userId},
    );
    final json = response.data;
    if (json == null) throw const FormatException('Respuesta vacía.');
    return Task.fromJson(json);
  }

  /// Updates an existing task via the API.
  Future<void> updateTask(Task task) async {
    await _dio.patch(
      '/todos/${task.id}',
      data: {'title': task.title, 'completed': task.isCompleted},
    );
  }

  /// Deletes a task via the API.
  Future<void> deleteTask(int id) async {
    await _dio.delete('/todos/$id');
  }
}
