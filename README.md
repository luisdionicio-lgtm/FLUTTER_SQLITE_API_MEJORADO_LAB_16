# TaskFlow Pro mejorado Lab 16

Aplicación Flutter para organizar tareas locales y realizar un **CRUD real con una API REST de escritorio y una opción de API pública en la nube**. Funciona en Android y en web, donde se presenta dentro de un marco de celular interactivo. Conserva las tareas del laboratorio anterior y añade un workspace de nube, fechas, filtros, historial HTTP e imágenes referenciales generadas con IA.

[Repositorio](https://github.com/luisdionicio-lgtm/FLUTTER_SQLITE_API_MEJORADO_LAB_16) · [API pública de referencia](https://restful-api.dev/) · [Evidencias Lab 16](docs/lab16/README.md)

## API de entrega sin cuota diaria

La configuración predeterminada utiliza **la API REST de escritorio incluida en `backend/server.py`**, con SQLite persistente en la computadora. Web y Motorola llaman al mismo servidor, con operaciones HTTP reales. Se añadió después de verificar que la API pública RESTful API limita su uso a 50 peticiones diarias y bloqueó pruebas repetidas. La aplicación conserva también su adaptador compatible con ese servicio público.

En tres terminales:

```sh
# 1. Servidor de escritorio, solo loopback
python3 backend/server.py

# 2. Motorola conectado y autorizado
adb reverse tcp:8788 tcp:8788
flutter run -d ID_DEL_ANDROID

# 3. Web, con el origen permitido por CORS
flutter run -d chrome --web-port 8787
```

API principal: `http://127.0.0.1:8788/objects`; estado: `http://127.0.0.1:8788/health`. En Android, `127.0.0.1:8788` se redirige por USB a la computadora mediante `adb reverse`; no es la dirección pública del teléfono. El túnel debe recrearse al reconectar o reiniciar ADB. El backend y el USB son necesarios para la API de escritorio; el CRUD SQLite local sigue disponible cuando no están.

Para usar la opción pública por Wi-Fi o datos móviles, sin el servidor de escritorio:

```sh
flutter run -d ID_DEL_ANDROID --dart-define=TASKFLOW_API_URL=https://api.restful-api.dev
# O en navegador:
flutter run -d chrome --web-port 8787 --dart-define=TASKFLOW_API_URL=https://api.restful-api.dev
```

Cada opción mantiene su copia por separado: `cloud_state.id = 2` para escritorio e `id = 1` para pública, con claves independientes en web. Los IDs no se mezclan entre servidores. La etiqueta Nube identifica el workspace de API; el banner y el pie indican si se usa escritorio o API pública.

[Descargar informe Word de Lab 16](docs/lab16/Informe_TaskFlow_Pro_Mejorado_Lab16.docx)

## Qué hace cada pantalla

| Pantalla | Funcionamiento y respuesta |
| --- | --- |
| Inicio | Muestra fecha, progreso y tareas locales. El banner abre Nube Lab 16. |
| Mis tareas | CRUD local, búsqueda y filtros por estado, categoría y prioridad. Funciona sin internet. |
| Nube | Crea tareas en el servidor, lista los IDs vinculados, busca y filtra. Cada guardado espera la respuesta HTTP y después actualiza la copia local. |
| Nueva tarea en nube y edición | Valida título, descripción, categoría, prioridad y fecha opcional. Usa POST para crear y PUT para editar. Bloquea pulsaciones repetidas durante la petición. |
| Detalle de nube | Muestra el ID remoto, permite copiarlo y volver a verificarlo mediante GET. Vincular ID permite consultar la misma tarea desde otro dispositivo. |
| Eliminar en nube | Solicita confirmación. Solo retira la copia local cuando DELETE tiene éxito. |
| Actividad de la API | Guarda método, ruta, código HTTP, tiempo y respuesta JSON de las últimas 25 peticiones. Tocar un registro abre el detalle. |
| Importar | Conserva la función anterior de lectura de JSONPlaceholder; sus importaciones son locales y no pertenecen al CRUD nuevo. |
| Estadísticas | Calcula progreso y actividad de las tareas locales. Los contadores de nube aparecen por separado en Nube. |

Los ejemplos incluyen **Ir al cine a ver Avengers: Doomsday** (fecha por confirmar) y **Navidad 25 de diciembre de 2026**. Las ilustraciones son referenciales y generadas con IA; no son afiches oficiales ni pruebas de ejecución.

## API elegida y CRUD

Base de entrega: `http://127.0.0.1:8788`. Su contrato es compatible con la API pública de referencia `https://api.restful-api.dev`, consultada en su documentación oficial. Ambos permiten POST, GET, PUT y DELETE; el backend incluido garantiza persistencia SQLite entre reinicios sin depender de la cuota del proveedor.

| Operación | Método y ruta | Comprobación |
| --- | --- | --- |
| Crear | `POST /objects` | El servidor devuelve un ID opaco de texto y la tarea creada. |
| Consultar | `GET /objects/{id}` | Recupera la tarea guardada; también verifica cambios. |
| Listar vinculadas | `GET /objects?id=ID1&id=ID2` | Consulta únicamente los IDs guardados en este dispositivo. |
| Editar o completar | `PUT /objects/{id}` | Envía el objeto completo y recibe su versión actualizada. |
| Eliminar | `DELETE /objects/{id}` | Elimina la tarea remota; un GET posterior devuelve 404. |

El backend incluido devuelve **201 al crear**, **200 al consultar, editar o eliminar** y **404 al consultar un ID eliminado**. En las comprobaciones adicionales de la API pública, el proveedor devolvió HTTP 200 también en POST. La app acepta respuestas 2xx y contempla cuerpo vacío.

Ejemplo del cuerpo enviado, sin credenciales:

```json
{
  "name": "Navidad 25 de diciembre",
  "data": {
    "project": "taskflow_lab16",
    "description": "Organizar cena y regalos",
    "category": "Personal",
    "priority": "Alta",
    "completed": false,
    "due_date": "2026-12-25T00:00:00.000"
  }
}
```

La API pública es un entorno de demostración, sin autenticación ni aislamiento por usuario: **usar solo datos de prueba**. El marcador `project` identifica el formato de las tareas; no es un control de acceso. El proveedor indica 50 peticiones diarias en su modalidad pública y puede limpiar datos. La aplicación trata HTTP 404, 429, errores del servidor, timeout y fallos de red. No sustituye un backend privado para producción. No requiere claves ni desactiva validaciones TLS.

## Arquitectura y archivos principales

```text
Pantalla → CloudController → CloudApi → HTTP local → API de escritorio
                                    → HTTPS → opción pública
                    ↓ respuesta confirmada
                 CloudStore
          Android: SQLite / web: navegador
```

- `backend/server.py`: rutas HTTP reales, validación de JSON, consultas SQL parametrizadas, CORS restringido al origen local y almacenamiento SQLite.
- `lib/cloud/cloud_api.dart`: métodos create, read, readMany, update y delete; JSON, timeout y errores HTTP.
- `lib/cloud/cloud_controller.dart`: estado observable, bloqueo de operaciones y actualización de la copia después de la confirmación remota.
- `lib/cloud/cloud_task.dart`: modelo, serialización y fecha ISO 8601; valida el formato Lab 16.
- `lib/cloud/cloud_store.dart`: copia de tareas y trazas en SQLite o almacenamiento del navegador.
- `lib/cloud/cloud_screen.dart`: formulario, listado, detalle, búsqueda, filtros, confirmación de eliminación e historial.
- `lib/database/database_helper.dart`: SQLite `taskflow.db`; migración de versión 1 a 2 que añade `cloud_state` sin borrar `tasks`.
- `lib/widgets/web_preview.dart`: marco de celular en pantallas web amplias. En pantallas pequeñas muestra la app directamente. Es Flutter web, no un emulador Android.
- `lib/services/api_service.dart`: lectura antigua de JSONPlaceholder, separada del CRUD nuevo.

La tabla `tasks` mantiene el CRUD local anterior. `cloud_state` guarda un documento JSON con `tasks`, `traces` y `last_sync`; cada tarea de nube conserva su ID remoto. En web se usa `shared_preferences`. No hay cuentas, notificaciones programadas, sincronización automática ni cola de escrituras offline. Para ver cambios hechos desde otro dispositivo hay que vincular el ID y pulsar **Actualizar**. La API de escritorio puede seguir funcionando sin internet mientras el USB y el servidor estén activos.

Si falla una operación remota, la copia guardada permanece. Las escrituras no se reintentan automáticamente: ante un timeout se debe consultar antes de repetir, porque el servidor podría haber procesado la petición. La lectura local funciona sin conexión; crear, editar o borrar **en la API** necesita el servidor y, en la opción pública, internet.

## Instalación de Flutter y requisitos

Instalar Flutter desde su [guía oficial](https://docs.flutter.dev/install), Git, Android Studio con Android SDK y Java 17. En VS Code instalar las extensiones oficiales Flutter y Dart. Este proyecto se verificó con **Flutter 3.47.5 y Dart 3.13.4**, y con un Motorola Edge 50 Fusion, Android 16. `pubspec.lock` fija las dependencias usadas.

```sh
git clone https://github.com/luisdionicio-lgtm/FLUTTER_SQLITE_API_MEJORADO_LAB_16.git
cd FLUTTER_SQLITE_API_MEJORADO_LAB_16
flutter doctor
flutter pub get
flutter devices
```

Resolver los avisos de `flutter doctor` correspondientes al destino que se va a usar. Si Android solicita licencias del SDK, revisarlas mediante `flutter doctor --android-licenses`.

### Ejecutar en Motorola o emulador Android

Activar Opciones de desarrollador y Depuración USB. Conectar un cable de datos, desbloquear el teléfono y aceptar su autorización RSA. Seleccionar el dispositivo en VS Code y pulsar F5, o ejecutar:

```sh
flutter run -d ID_DEL_ANDROID
```

Un emulador Android aparece también en `flutter devices`. La opción pública utiliza HTTPS y funciona con Wi-Fi o datos móviles. La configuración de entrega utiliza el servidor de escritorio por USB; iniciar `backend/server.py` y ejecutar `adb reverse` antes de abrir la app. HTTP está autorizado en Android únicamente para loopback; el resto del tráfico mantiene la protección predeterminada.

Para actualizar la app instalada conservando sus datos:

```sh
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

El identificador Android se mantiene en `com.example.app_13`. No desinstalar si se quieren conservar los datos locales. La firma release actual es de desarrollo; publicar en Google Play requiere una firma propia fuera de Git.

### Ejecutar en web y abrir el mockup interactivo

```sh
flutter run -d chrome --web-port 8787
```

O construir y servir la versión de entrega:

```sh
flutter build web --no-web-resources-cdn
python3 -m http.server 8787 --bind 127.0.0.1 --directory build/web
```

Abrir `http://127.0.0.1:8787`. El servidor permite CORS para `http://127.0.0.1:8787` y `http://localhost:8787`; la web llama directamente a la API de escritorio. La opción pública permite CORS y utiliza HTTPS. El puerto y origen del navegador determinan su almacenamiento local: usar el mismo origen para conservar la demostración entre recargas.

## Consultar SQLite del Motorola en VS Code

Con la app debug instalada y el teléfono autorizado:

```sh
python3 scripts/watch_sqlite.py
```

Abrir `database_export/taskflow.db` con la extensión SQLite y refrescar el visor después de un cambio. El script actualiza la **copia por USB** aproximadamente cada dos segundos. No envía ediciones de VS Code al celular y no depende de internet. Consultas de Lab 16: `docs/lab16/consultas.sql`. También está disponible la tarea de VS Code **TaskFlow: SQLite del móvil en vivo**.

## Pruebas y evidencias

```sh
python3 -m unittest discover -s backend -p 'test_*.py'
flutter analyze
flutter test
flutter drive --no-pub --keep-app-running -d ID_DEL_ANDROID --driver=test_driver/evidence_driver.dart --target=integration_test/lab16_evidence_test.dart
```

El recorrido con capturas utiliza el servidor API real seleccionado y la base real de la app; añade ejemplos de demostración y elimina solo sus registros temporales. Usa `--keep-app-running` para que Flutter Drive no desinstale la app. En pruebas Android con `flutter test`, usar `--no-uninstall`.

Las pruebas locales separan el cliente HTTP mediante inyección y respuestas controladas para comprobar casos de error sin gastar la cuota. Las pruebas del Motorola y la validación manual web realizan peticiones reales. Véanse los comandos, resultados, capturas completas e informe en [docs/lab16](docs/lab16/README.md). El informe anterior se mantiene en [docs/evidencias](docs/evidencias/README.md).

## Recursos y privacidad del repositorio

`assets/branding/` contiene el icono y las ilustraciones de IA; su descripción y prompts están documentados allí. No se publican bases del teléfono, copias de seguridad, registros privados de depuración, tokens, `.env`, claves de firma ni compilaciones. Las capturas publicadas muestran únicamente el proyecto y sus datos de demostración.


## Seguridad y alcance del backend de escritorio

El servidor escucha en `127.0.0.1`, no en todas las interfaces. No se expone a internet. Permite los orígenes web locales indicados, valida el cuerpo JSON (máximo 16 KB), usa UUIDs y parámetros SQL, y guarda la base en `backend/data/lab16.db`, excluida de Git. El HTTP de loopback viaja por el túnel USB en Android. No hay cuentas ni autenticación multiusuario: es una API de laboratorio para el escritorio autorizado, no un despliegue público de producción. No cambiar a `0.0.0.0` sin añadir autenticación, HTTPS y una política de acceso.

Prueba sin internet en Motorola:

```sh
python3 scripts/run_lab16_evidence.py --device ID_DEL_ANDROID --mode offline
```

El script restaura Wi-Fi, datos y modo avión al terminar. En modo escritorio, la API continúa accesible por USB aun sin internet; la prueba verifica esta respuesta y el CRUD SQLite local. La API pública necesita internet y muestra el error correspondiente. Para repetir el recorrido completo en el servidor local: `--mode online`.
