# Evidencias de TaskFlow Pro mejorado Lab 16

[Descargar el informe Word con capturas completas y explicaciones breves](Informe_TaskFlow_Pro_Mejorado_Lab16.docx)

[Repositorio de entrega](https://github.com/luisdionicio-lgtm/FLUTTER_SQLITE_API_MEJORADO_LAB_16) · [Instalación y funcionamiento](../../README.md)

Verificado el 5 de diciembre de 2026 en Motorola Edge 50 Fusion, Android 16, y Chrome con Flutter web.

## Resultado

- `flutter analyze`: sin incidencias.
- `flutter test`: 23 pruebas aprobadas, con errores HTTP controlados, timeout, bloqueo de doble pulsación, buscador y migración SQLite.
- `python3 -m unittest discover -s backend -p 'test_*.py'`: 6 pruebas del servidor REST aprobadas, incluyendo persistencia tras reinicio y validación de CORS/SQL.
- Motorola real: recorrido completo con POST 201, GET 200, PUT 200, completar, DELETE 200 y GET del ID eliminado 404; copia SQLite reabierta y cinco tareas locales conservadas.
- Motorola sin internet: API de escritorio accesible por USB y CRUD SQLite operativo; se restauró la conectividad original.
- Web: CRUD manual real completo, confirmación de eliminación y GET posterior 404, vinculación de las tareas del Motorola por ID y persistencia tras recarga.

`resultados_pruebas.txt` reúne el resumen de ejecuciones. `resultados_motorola.json` y `resultados_offline.json` provienen del driver de integración y contienen las comprobaciones y trazas, sin direcciones de depuración privadas.

## Capturas completas

| Archivos en capturas | Contenido |
| --- | --- |
| 01 a 13 | Recorrido real de la app en Motorola con la API de entrega: formulario, POST, PUT, completar, DELETE, respuesta JSON, Navidad y cine. |
| 14 y 15 | Escenario sin internet en Motorola, API por USB y CRUD local. |
| 16 y 17 | Capturas físicas completas del Motorola con la versión normal instalada y la barra del sistema. |
| 20 a 36 | Verificación adicional de la API pública RESTful API, antes de agotar su cuota; incluye calendario y persistencia web. |
| 40 a 47 | Ventana completa de VS Code: cliente HTTP, controlador, almacenamiento, servidor, consultas SQLite y resultados. |
| 50 a 59 | CRUD de la versión web de entrega contra el servidor incluido, GET posterior 404, consulta de los mismos IDs del Motorola y persistencia. |

Las imágenes generadas con IA son recursos referenciales de la app. Las capturas de pruebas se obtuvieron de la ejecución real; no son imágenes generadas ni composiciones que simulan resultados.

## API y almacenamiento

La entrega utiliza `http://127.0.0.1:8788/objects`, servida por `backend/server.py` y persistida en `backend/data/lab16.db`. Android accede por `adb reverse tcp:8788 tcp:8788`; web accede desde el escritorio. La API no está expuesta a internet.

También se comprobó la opción pública `https://api.restful-api.dev/objects`. El proveedor limita a 50 peticiones diarias y devolvió HTTP 405 al agotar esa cuota. El cliente reconoce ese mensaje y HTTP 429. El backend de escritorio permite repetir el laboratorio sin esa cuota, con respuestas reales y persistencia SQLite.

La copia Android se almacena en `taskflow.db`, `cloud_state.id = 2`; las tareas anteriores permanecen en `tasks`. Las consultas reproducibles están en `sqlite_tareas_nube.sql`, `sqlite_historial_api.sql` y `consultas.sql`. VS Code abre una copia por USB, no modifica el teléfono.

## Repetir las pruebas Android

Con servidor iniciado y un solo dispositivo autorizado:

```sh
python3 backend/server.py
adb reverse tcp:8788 tcp:8788
python3 scripts/run_lab16_evidence.py --device ID_DEL_ANDROID --mode online
python3 scripts/run_lab16_evidence.py --device ID_DEL_ANDROID --mode offline
```

El recorrido crea datos de demostración en la base real. La prueba offline elimina únicamente el registro temporal que crea. Se utiliza `--keep-app-running` para que Flutter Drive no desinstale la app. Los archivos de base de datos, copias privadas, APK y registros de depuración no se publican.

Para volver a la app normal después de ejecutar el driver: `flutter run -d ID_DEL_ANDROID --target lib/main.dart`.
