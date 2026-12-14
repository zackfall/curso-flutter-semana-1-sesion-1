# Presentación escrita de TaskFlow

## 1. Proyecto
- Repositorio: https://github.com/zackfall/curso-flutter-semana-1-sesion-1
- APK: https://drive.google.com/file/d/1Dv-13B3GlV5kQPyRIQQq2cDBMIK7_Kd3/view?usp=sharing
- Problema que resuelve: TaskFlow es una aplicación de gestión de tareas que permite a los usuarios crear, ver, actualizar y eliminar sus pendientes de forma local y remota, resolviendo la necesidad de organizar actividades diarias con sincronización a una API externa.
- Usuario objetivo: Estudiantes y profesionales que necesitan llevar un control personal o académico de tareas y actividades pendientes.
- Historial: el repositorio muestra 14 commits con evolución desde la pantalla de bienvenida hasta el CRUD completo y manejo de errores.

## 2. Resultado de la aplicación
![Página principal](../capturas/index.jpeg)
![Filtrando en la página principal](../capturas/index_filtro.jpeg)
![Búsqueda desde la página principal](../capturas/index_busqueda.jpeg)
![Nueva tarea](../capturas/nueva_tarea.jpeg)
![Detalles de tarea pendiente](../capturas/detalle_tarea_pendiente.jpeg)
![Detalles de tarea completada](../capturas/detalle_tarea_completada.jpeg)
![Configuración](../capturas/configuracion.jpeg)
![Busqueda de nueva tarea](../capturas/busqueda_nueva_tarea.jpeg)
![Busqueda de nueva tarea completada](../capturas/busqueda_nueva_tarea_completada.jpeg)

Explica en una frase qué acción y resultado muestra cada captura:
1. **Listado remoto**: Muestra la pantalla con la lista de tareas obtenidas desde la API JSONPlaceholder, filtradas por userId 3.
2. **Detalle de una tarea**: Muestra la pantalla de detalle donde se puede ver la información completa de una tarea individual.
3. **Formulario y validación**: Muestra el formulario de creación/edición con validación de campos (título y descripción) y el mensaje de error personalizado.
4. **Error recuperable y Reintentar**: Muestra el mensaje de error de red con el botón "Reintentar" para volver a intentar la carga de tareas.

## 3. Cómo funciona
- Arquitectura: View → ViewModel → Repository → TaskApiService → API.
- API y endpoint utilizado: JSONPlaceholder en `https://jsonplaceholder.typicode.com/todos` (métodos GET para listar, POST para crear, PATCH para actualizar, DELETE para eliminar).
- Flujo comprobado: listar tareas desde API, ver detalle de una tarea, y operación de reintento ante error de red.
- Pruebas: `flutter analyze` sin errores y `flutter test` con 6 tests pasados.
- Limitación conocida: JSONPlaceholder simula escrituras (las operaciones POST/PATCH/DELETE no persisten datos reales en una base de datos, solo responden exitosamente).
