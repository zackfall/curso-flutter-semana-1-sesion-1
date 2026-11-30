# TaskFlow — versión 0.1.0 (MVP)

## Alcance de TaskFlow

Problema: necesito organizar actividades académicas y saber cuáles faltan.
Usuario objetivo: estudiante que planifica entregas semanales.

### Historias de usuario y criterios de aceptación
1. Como estudiante, quiero listar mis tareas para ver qué debo hacer.
   Criterio: la lista muestra título, prioridad y estado de cada tarea.
2. Como estudiante, quiero abrir una tarea para leer su descripción.
   Criterio: al tocar una tarjeta aparece el detalle de la tarea elegida.
3. Como estudiante, quiero crear una tarea para registrar un pendiente.
   Criterio: el formulario guarda una tarea válida y la lista la muestra.
4. Como estudiante, quiero editar una tarea para corregir sus datos.
   Criterio: los cambios guardados aparecen en lista y detalle.
5. Como estudiante, quiero eliminar una tarea terminada para limpiar la lista.
   Criterio: después de confirmar, la tarea desaparece de la lista.

### Modelo de datos
Task: id (entero único), title (texto), description (texto),
priority (Alta, Media o Baja), isCompleted (verdadero/falso),
userId (entero que identifica al usuario de prueba).

### Tareas de ejemplo (userId 1, sin ids repetidos)

| id  | title                            | priority | isCompleted |
| --- | -------------------------------- | -------- | ----------- |
| 11  | Entregar informe de laboratorio  | Alta     | false       |
| 12  | Leer capítulo de bases de datos  | Media    | false       |
| 13  | Preparar exposición de historia  | Alta     | true        |
| 14  | Revisar cálculo integral         | Baja     | false       |
| 15  | Cargar calificaciones parciales  | Media    | true        |

### Pantallas previstas
Lista: tarjetas de tareas y acción para crear.
Detalle: información completa y futuras acciones de editar o eliminar.
Formulario: campos de título, descripción y prioridad.

### Requisitos no funcionales
La navegación debe tener textos comprensibles.
Un id inexistente debe mostrar un mensaje en vez de cerrar la app.

### Contrato de API que necesitaremos
GET /tasks        listar tareas
GET /tasks/:id    consultar detalle
POST /tasks       crear tarea
PATCH /tasks/:id  actualizar tarea
DELETE /tasks/:id eliminar tarea

La API concreta se elegirá después. Estas rutas son requisitos, no
direcciones de un servidor ya conectado.

### Contrato JSON de una tarea

```json
{
  "id": 11,
  "title": "Entregar informe de laboratorio",
  "description": "Redactar conclusiones y adjuntar las gráficas del experimento 3",
  "priority": "Alta",
  "isCompleted": false,
  "userId": 1
}
```

`fromJson` / `toJson` viven en `lib/features/tasks/domain/task.dart`.

### Evidencia

Pantalla de lista:

![Pantalla de lista con las cinco tareas](test/goldens/task_list.png)

Pantalla de detalle (tarea 11):

![Pantalla de detalle de la tarea 11](test/goldens/task_detail.png)

Análisis estático: `flutter analyze` sin errores.

## API de tareas

TaskFlow ya no lee la lista local de ejemplo: `main.dart` conecta
`RemoteTaskRepository` y la app consulta una API real por red.

### URL exacta

```
GET https://jsonplaceholder.typicode.com/todos?userId=3
```

- **Parámetro**: `userId` (entero). Vive en la constante
  `TaskApiService.userId` (`lib/features/tasks/data/task_api_service.dart`).
- **Valor elegido en esta entrega: `3`** (el valor guiado era `1`; se cambió
  para consultar un usuario distinto y comprobar que la cadena sigue
  funcionando). El servidor responde **HTTP 200** con 20 tareas, de la
  id 41 a la id 60.
- TaskFlow solo usa `GET /todos?userId=...`; el resto de rutas del
  contrato (POST/PATCH/DELETE) todavía no se consumen.

### Campos que llegan

| campo       | tipo    | significado                                      |
| ----------- | ------- | ------------------------------------------------ |
| `userId`    | entero  | dueño de la tarea (siempre 3 con este parámetro) |
| `id`        | entero  | identificador único de la tarea (41–60)          |
| `title`     | texto   | título de la tarea                               |
| `completed` | boolean | estado real de terminación en el servidor        |

Ejemplo real de la respuesta:

```json
{
  "userId": 3,
  "id": 41,
  "title": "aliquid amet impedit consequatur aspernatur placeat eaque fugiat suscipit",
  "completed": false
}
```

### Valores que TaskFlow completa por defecto

La API no trae los seis campos del modelo, así que `Task.fromJson`
(`lib/features/tasks/domain/task.dart`) rellena lo que falta:

| campo        | llega en la API | valor que usa TaskFlow                      |
| ------------ | --------------- | ------------------------------------------- |
| `id`         | sí (`id`)       | el que llega                                |
| `title`      | sí (`title`)    | el que llega                                |
| `userId`     | sí (`userId`)   | el que llega                                |
| `isCompleted`| sí (`completed`)| se copia desde `completed`                  |
| `description`| no              | `'Sin descripción (API)'`                   |
| `priority`   | no              | `'Sin prioridad (API)'`                     |

Por eso en el detalle aparecen "Sin descripción (API)" y
"Sin prioridad (API)": son valores por defecto, no datos del servidor.

### Marcar una tarea sigue siendo local

`toggleCompleted` llama a `RemoteTaskRepository.save(...)`, que solo
reemplaza la tarea dentro de la lista en memoria. **No se envía ningún
`PATCH` ni `POST` a la API**: si recargas la página, el estado vuelve al
que tiene el servidor.

### Cadena de datos

```
TaskApiService (Dio + async/await + Future + Task.fromJson)
    → RemoteTaskRepository (contrato TaskRepository)
        → TasksViewModel (loadTasks / toggleCompleted)
            → pantallas (lista y detalle, un solo ViewModel)
```

Las cinco tareas locales de la sesión anterior (`local_task_repository.dart`,
ids 11–15) siguen en el código como referencia, pero `main.dart` ya no las
usa: la app está cableada a `RemoteTaskRepository`.

### Evidencia de la consulta remota

Listado remoto (20 tareas de `userId=3`):

![Listado remoto](docs/listado_remoto.png)

Detalle de una tarea remota:

![Detalle remoto](docs/detalle_remoto.png)

Consola de `flutter run` con la respuesta del servidor:

```
GET /todos?userId=3 → HTTP 200
```

## Formulario: form, validación, controladores y selector

`lib/features/tasks/presentation/task_form_screen.dart` implementa el
formulario con:

- **Form**: un `Form` con `GlobalKey<FormState>`; `Guardar` llama a
  `validate()` y solo hace `context.pop(TaskDraft)` si todo es válido.
- **Controladores**: `_title`, `_description` y `_date`
  (`TextEditingController`), liberados en `dispose()`.
- **Selector**: `DropdownButtonFormField<String>` de prioridad
  (Alta, Media, Baja), con valor inicial `Media`.
- **Mensajes personalizados** (nada de textos genéricos):

  | campo         | caso                     | mensaje                                                            |
  | ------------- | ------------------------ | ------------------------------------------------------------------ |
  | Título        | vacío                    | El título es obligatorio: es lo que verás en la lista.             |
  | Título        | menos de 3 caracteres    | El título es demasiado corto: usa 3 caracteres o más.               |
  | Título        | más de 60 caracteres     | El título tiene N caracteres; el máximo es 60.                      |
  | Descripción   | entre 1 y 9 caracteres   | Si escribes la descripción, usa al menos 10 caracteres.            |
  | Descripción   | más de 300 caracteres    | La descripción tiene N caracteres; el máximo es 300.                |

  La descripción y la fecha son opcionales: vacías no bloquean el guardado.

- **Fecha opcional con `showDatePicker`**: el campo "Fecha de entrega
  (opcional)" abre el selector nativo (`firstDate` = hoy, `lastDate` = hoy
  + 5 años). Cancelar o no elegir nada no impide guardar; si se elige, se
  muestra con `formatDateShort` (`16 dic 2026`) y se puede quitar con la
  × del campo. `TaskDraft.dueDate` es `DateTime?` y el snackbar de la
  lista lo reporta como `sin fecha de entrega` o `entrega 16 dic 2026`.

### Evidencia del formulario

Errores de validación (título vacío y descripción demasiado corta):

![Errores de validación personalizados](docs/formulario_errores.png)

Selector de fecha abierto y fecha elegida:

![Selector showDatePicker](docs/formulario_fecha_picker.png)

![Fecha elegida en el campo](docs/formulario_fecha_elegida.png)

Formulario válido, sin fecha (se puede guardar igual):

![Formulario válido](docs/formulario_valido.png)

Mensaje de retorno en la lista, sin fecha:

![Mensaje de retorno sin fecha](docs/mensaje_retorno.png)

Mensaje de retorno en la lista, con fecha elegida:

![Mensaje de retorno con fecha](docs/mensaje_retorno_fecha.png)

Análisis estático: `flutter analyze` sin errores.

### Cómo reproducir las capturas

```
flutter build web
python -m http.server 8080 --directory build/web
brave --headless --remote-debugging-port=9333 http://127.0.0.1:8080/
node tool/capture_form.mjs errores fecha valido retorno retorno_fecha
```
