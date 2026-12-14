import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Resultado que el formulario devuelve a la lista cuando es válido.
///
/// `dueDate` es opcional: el formulario se puede guardar sin fecha.
class TaskDraft {
  const TaskDraft(this.title, this.description, this.priority, this.dueDate);
  final String title;
  final String description;
  final String priority;
  final DateTime? dueDate;
}

/// Fecha corta en español: 26 nov 2026.
String formatDateShort(DateTime date) {
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key});
  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _date = TextEditingController();
  String _priority = 'Media';
  DateTime? _dueDate;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _date.dispose();
    super.dispose();
  }

  /// Abre el selector nativo de fecha. La fecha es opcional: cancelar
  /// (o no tocar el campo) no impide guardar el formulario.
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? today.add(const Duration(days: 7)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365 * 5)),
      helpText: 'ELIGE LA FECHA DE ENTREGA',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      errorInvalidText: 'Elige una fecha dentro del rango permitido.',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDate = picked;
      _date.text = formatDateShort(picked);
    });
    // Quita el foco para no dejar el texto del campo resaltado.
    FocusScope.of(context).unfocus();
  }

  void _clearDate() {
    setState(() {
      _dueDate = null;
      _date.clear();
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final draft = TaskDraft(
      _title.text.trim(),
      _description.text.trim(),
      _priority,
      _dueDate,
    );
    context.pop(draft);
  }

  String? _validateTitle(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) {
      return 'El título es obligatorio: es lo que verás en la lista.';
    }
    if (title.length < 3) {
      return 'El título es demasiado corto: usa 3 caracteres o más.';
    }
    if (title.length > 60) {
      return 'El título tiene ${title.length} caracteres; el máximo es 60.';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    final description = value?.trim() ?? '';
    // La descripción es opcional, pero si se escribe debe tener sentido.
    if (description.isEmpty) return null;
    if (description.length < 10) {
      return 'Si escribes la descripción, usa al menos 10 caracteres.';
    }
    if (description.length > 300) {
      return 'La descripción tiene ${description.length} caracteres; '
          'el máximo es 300.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva tarea')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Título',
                hintText: 'Ej. Entregar informe de laboratorio',
              ),
              validator: _validateTitle,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                hintText: 'Agrega los detalles que necesites recordar',
                helperText: 'Si la dejas vacía, se guarda igual.',
              ),
              maxLines: 3,
              validator: _validateDescription,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _priority,
              decoration: const InputDecoration(labelText: 'Prioridad'),
              items: ['Alta', 'Media', 'Baja']
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _priority = value ?? 'Media'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _date,
              readOnly: true,
              onTap: _pickDate,
              decoration: InputDecoration(
                labelText: 'Fecha de entrega (opcional)',
                hintText: 'Toca el calendario para elegir',
                helperText: 'Puedes guardar la tarea sin fecha.',
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Elegir fecha',
                      icon: const Icon(Icons.calendar_today_outlined),
                      onPressed: _pickDate,
                    ),
                    if (_dueDate != null)
                      IconButton(
                        tooltip: 'Quitar fecha',
                        icon: const Icon(Icons.clear),
                        onPressed: _clearDate,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _submit, child: const Text('Guardar')),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}
