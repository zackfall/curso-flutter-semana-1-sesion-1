import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/features/tasks/presentation/task_form_screen.dart';
import 'package:taskflow/features/tasks/presentation/task_search_controls.dart';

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
            onPressed: () => context.read<TasksViewModel>().loadTasks(),
            icon: const Icon(Icons.refresh),
            iconSize: 20,
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings),
            tooltip: 'Configuración',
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

  /// Construye el mensaje que se muestra cuando no hay tareas que coincidan
  /// con los filtros activos (búsqueda + "solo pendientes").
  String _buildNoResultsMessage(BuildContext context, TasksViewModel vm) {
    if (vm.onlyPending && vm.query.isEmpty) {
      return 'No hay tareas pendientes';
    }
    if (vm.query.isNotEmpty && !vm.onlyPending) {
      return 'No hay tareas que coincidan con "$vm.query"';
    }
    if (vm.query.isNotEmpty && vm.onlyPending) {
      return 'No hay tareas pendientes que coincidan con "$vm.query"';
    }
    return 'No hay tareas para mostrar';
  }

  Widget _buildBody(BuildContext context, TasksViewModel viewModel) {
    // Controles de búsqueda y filtros siempre visibles arriba de la lista
    final searchControls = const TaskSearchControls();

    switch (viewModel.status) {
      case TasksStatus.loading:
        return Column(
          children: [
            searchControls,
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Cargando tus tareas…'),
                  ],
                ),
              ),
            ),
          ],
        );
      case TasksStatus.error:
        return Column(
          children: [
            searchControls,
            Expanded(
              child: Center(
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
                      onPressed: () =>
                          context.read<TasksViewModel>().loadTasks(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      case TasksStatus.empty:
        return Column(
          children: [
            searchControls,
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.inbox, size: 48),
                    const SizedBox(height: 12),
                    const Text('Todavía no hay tareas para mostrar.'),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () =>
                          context.read<TasksViewModel>().loadTasks(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Actualizar'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      case TasksStatus.success:
        // Si no hay tareas visibles (por filtros de búsqueda o "solo pendientes"),
        // mostramos un mensaje en lugar de una lista vacía.
        if (!viewModel.hasVisibleTasks) {
          return Column(
            children: [
              searchControls,
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.search_off, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        _buildNoResultsMessage(context, viewModel),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          viewModel.clearFilters();
                          context.read<TasksViewModel>().loadTasks();
                        },
                        icon: const Icon(Icons.clear),
                        label: const Text('Limpiar filtros'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            searchControls,
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => context.read<TasksViewModel>().loadTasks(),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: viewModel.visibleTasks.length,
                  itemBuilder: (context, index) {
                    final task = viewModel.visibleTasks[index];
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
              ),
            ),
          ],
        );
    }
  }
}
