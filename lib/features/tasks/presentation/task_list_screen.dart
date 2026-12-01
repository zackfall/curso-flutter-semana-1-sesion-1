import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/features/tasks/presentation/task_form_screen.dart';

import 'tasks_view_model.dart';

class TaskListScreen extends StatelessWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // context.watch reconstruye la pantalla cuando el ChangeNotifier avisa.
    final viewModel = context.watch<TasksViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis tareas'),
        actions: [
          IconButton(
            tooltip: 'Actualizar tareas',
            onPressed: viewModel.isLoading
                ? null
                // context.read solo invoca el método, sin escuchar cambios.
                : () => context.read<TasksViewModel>().loadTasks(),
            icon: const Icon(Icons.refresh),
            iconSize: 20,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final draft = await context.push<TaskDraft>('/new');
          if (!context.mounted || draft == null) return;
          try {
            await context.read<TasksViewModel>().createTask(
              draft.title,
              draft.description,
              draft.priority,
            );
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Tarea creada')));
            }
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No se pudo crear la tarea')),
              );
            }
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Nueva tarea'),
      ),
      body: _buildBody(context, viewModel),
    );
  }

  Widget _buildBody(BuildContext context, TasksViewModel viewModel) {
    switch (viewModel.status) {
      case TasksStatus.loading:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Cargando tus tareas…'),
            ],
          ),
        );
      case TasksStatus.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text(
                viewModel.errorMessage ?? 'Error al cargar las tareas.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => context.read<TasksViewModel>().loadTasks(),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        );
      case TasksStatus.empty:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inbox, size: 48),
              const SizedBox(height: 12),
              const Text('Todavía no hay tareas para mostrar.'),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => context.read<TasksViewModel>().loadTasks(),
                icon: const Icon(Icons.refresh),
                label: const Text('Actualizar'),
              ),
            ],
          ),
        );
      case TasksStatus.success:
        return RefreshIndicator(
          onRefresh: () => context.read<TasksViewModel>().loadTasks(),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: viewModel.tasks.length,
            itemBuilder: (context, index) {
              final task = viewModel.tasks[index];
              return Card(
                child: ListTile(
                  leading: Icon(
                    task.isCompleted
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                  ),
                  title: Text(task.title),
                  subtitle: Text('Prioridad: ${task.priority}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/task/${task.id}'),
                ),
              );
            },
          ),
        );
    }
  }
}
