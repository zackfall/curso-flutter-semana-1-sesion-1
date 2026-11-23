// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:taskflow/features/tasks/domain/task.dart';

void main() {
  const response = '''
  {
    "id": 11,
    "title": "Entregar informe de laboratorio",
    "description": "Redactar conclusiones y adjuntar las gráficas del experimento 3",
    "priority": "Alta",
    "isCompleted": false,
    "userId": 1
  }
  ''';

  final json = jsonDecode(response) as Map<String, dynamic>;
  final task = Task.fromJson(json);
  print('Tarea ${task.id}: ${task.title}');
  print('Prioridad: ${task.priority}');
  print('Pendiente: ${!task.isCompleted}');
  print('JSON de salida:');
  print(const JsonEncoder.withIndent('  ').convert(task.toJson()));
}
