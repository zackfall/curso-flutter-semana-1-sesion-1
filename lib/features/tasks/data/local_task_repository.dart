import '../domain/task.dart';
import 'task_repository.dart';

class LocalTaskRepository implements TaskRepository {
  /// Local in-memory task repository with pre-populated sample data.
  LocalTaskRepository();

  final List<Task> _tasks = [
    const Task(
      id: 11,
      title: 'Entregar informe de laboratorio',
      description:
          'Redactar conclusiones y adjuntar las gráficas del experimento 3',
      priority: 'Alta',
      isCompleted: false,
      userId: 1,
    ),
    const Task(
      id: 12,
      title: 'Leer capítulo de bases de datos',
      description:
          'Leer el capítulo 4 y resumir los conceptos de normalización',
      priority: 'Media',
      isCompleted: false,
      userId: 1,
    ),
    const Task(
      id: 13,
      title: 'Preparar exposición de historia',
      description: 'Ordenar las diapositivas y practicar la explicación',
      priority: 'Alta',
      isCompleted: true,
      userId: 1,
    ),
    const Task(
      id: 14,
      title: 'Revisar cálculo integral',
      description: 'Resolver los ejercicios 5 al 12 del tema de integración',
      priority: 'Baja',
      isCompleted: false,
      userId: 1,
    ),
    const Task(
      id: 15,
      title: 'Cargar calificaciones parciales',
      description: 'Registrar las notas del primer parcial en el sistema',
      priority: 'Media',
      isCompleted: true,
      userId: 1,
    ),
  ];

  /// Retrieves all tasks from the local list.
  @override
  Future<List<Task>> getTasks() async => List.unmodifiable(_tasks);

  /// Creates a new task and adds it to the local list.
  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    final nextId = _tasks.isEmpty
        ? 1
        : _tasks.map((task) => task.id).reduce((a, b) => a > b ? a : b) + 1;
    final task = Task(
      id: nextId,
      title: title,
      description: description,
      priority: priority,
      isCompleted: false,
      userId: 1,
    );
    _tasks.add(task);
    return task;
  }

  /// Updates a task in the local list.
  @override
  Future<void> updateTask(Task task) async => save(task);

  /// Removes a task from the local list by ID.
  @override
  Future<void> deleteTask(int id) async {
    _tasks.removeWhere((task) => task.id == id);
  }

  /// Saves a task to the local list.
  @override
  void save(Task task) {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) return;
    _tasks[index] = task;
  }
}
