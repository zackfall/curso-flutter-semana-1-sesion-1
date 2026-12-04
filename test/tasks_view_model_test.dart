import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lista vacía después de cargar cero tareas', () async {
    final model = TasksViewModel(FakeTaskRepository([]));
    await model.loadTasks();
    expect(model.isEmpty, isTrue);
    expect(model.errorMessage, isNull);
  });

  test('error cuando el fallo en getTasks', () async {
    final fake = FakeTaskRepository([], getTasksThrows: true);
    final model = TasksViewModel(fake);
    await model.loadTasks();
    expect(model.status, equals(TasksStatus.error));
    expect(model.errorMessage, isNotNull);
  });
}
