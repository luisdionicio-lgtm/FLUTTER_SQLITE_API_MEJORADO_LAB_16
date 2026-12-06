from pathlib import Path
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
import json
ROOT=Path(__file__).resolve().parent
SHOTS=ROOT/'capturas'
OUT=ROOT/'Informe_TaskFlow_Pro_Mejorado_Lab16.docx'
doc = Document()
sec = doc.sections[0]
sec.page_width=Inches(8.5); sec.page_height=Inches(11)
sec.top_margin=sec.bottom_margin=Inches(.65)
sec.left_margin=sec.right_margin=Inches(.7)
styles=doc.styles
for name in ['Normal','Title','Subtitle','Heading 1','Heading 2','Caption']:
    styles[name].font.name='Calibri'
    styles[name].font.color.rgb=RGBColor(0,0,0)
styles['Normal'].font.size=Pt(10.5)
styles['Normal'].paragraph_format.space_after=Pt(7)
styles['Normal'].paragraph_format.line_spacing=1.1
styles['Title'].font.size=Pt(25)
styles['Title'].font.bold=True
styles['Title'].paragraph_format.space_after=Pt(10)
styles['Subtitle'].font.size=Pt(12)
styles['Heading 1'].font.size=Pt(17)
styles['Heading 1'].paragraph_format.space_after=Pt(12)
styles['Heading 2'].font.size=Pt(12)
styles['Caption'].font.size=Pt(9)
styles['Caption'].paragraph_format.space_after=Pt(8)
footer=sec.footer.paragraphs[0];footer.alignment=WD_ALIGN_PARAGRAPH.CENTER
run=footer.add_run('TaskFlow Pro  |  ');run.font.size=Pt(8)
fld=OxmlElement('w:fldSimple');fld.set(qn('w:instr'),'PAGE');footer._p.append(fld)

def para(text,style=None): return doc.add_paragraph(text,style)
def link(p,label,url):
    rid=p.part.relate_to(url,'http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink',is_external=True)
    h=OxmlElement('w:hyperlink');h.set(qn('r:id'),rid)
    r=OxmlElement('w:r');pr=OxmlElement('w:rPr');c=OxmlElement('w:color');c.set(qn('w:val'),'0066CC');pr.append(c);u=OxmlElement('w:u');u.set(qn('w:val'),'single');pr.append(u)
    if 'github.com' in url:
        b=OxmlElement('w:b');pr.append(b)
        highlight=OxmlElement('w:highlight');highlight.set(qn('w:val'),'yellow');pr.append(highlight)
    r.append(pr)
    u=OxmlElement('w:u');u.set(qn('w:val'),'single');pr.append(u)
    if 'github.com' in url:
        pr.append(OxmlElement('w:b'));hi=OxmlElement('w:highlight');hi.set(qn('w:val'),'yellow');pr.append(hi)
    t=OxmlElement('w:t');t.text=label;r.append(t);h.append(r);p._p.append(h)
def page(title,intro):
    heading=doc.add_heading(title,1);heading.paragraph_format.page_break_before=True;para(intro)
def pair(a,b,caption,explain):
    p=doc.add_paragraph();p.alignment=WD_ALIGN_PARAGRAPH.CENTER
    for i,name in enumerate([a,b]):
        file=SHOTS/(name+'.png')
        if i:p.add_run('    ')
        p.add_run().add_picture(str(file),width=Inches(2.65))
    para(caption,'Caption');para(explain)
def wide(name,caption,width=6.05):
    p=doc.add_paragraph();p.alignment=WD_ALIGN_PARAGRAPH.CENTER
    p.add_run().add_picture(str(SHOTS/(name+'.png')),width=Inches(width))
    para(caption,'Caption')
def table(headers,rows,widths):
    t=doc.add_table(rows=1,cols=len(headers));t.autofit=False
    for i,w in enumerate(widths):t.columns[i].width=Inches(w)
    for rowdata,row in [(headers,t.rows[0])]+[(data,t.add_row()) for data in rows]:
        for i,(value,cell) in enumerate(zip(rowdata,row.cells)):
            cell.width=Inches(widths[i]);cell.text=str(value)
            tcPr=cell._tc.get_or_add_tcPr()
            borders=OxmlElement('w:tcBorders')
            for edge in ['top','left','bottom','right']:
                e=OxmlElement('w:'+edge);e.set(qn('w:val'),'single');e.set(qn('w:sz'),'4');e.set(qn('w:color'),'D9D9D9');borders.append(e)
            tcPr.append(borders)
            margins=OxmlElement('w:tcMar')
            for edge in ['top','left','bottom','right']:
                e=OxmlElement('w:'+edge);e.set(qn('w:w'),'90');e.set(qn('w:type'),'dxa');margins.append(e)
            tcPr.append(margins)
            for p in cell.paragraphs:
                p.paragraph_format.space_after=Pt(3)
                for r in p.runs:r.font.size=Pt(9.5)
    for cell in t.rows[0].cells:
        shading=OxmlElement('w:shd');shading.set(qn('w:fill'),'173B57');cell._tc.get_or_add_tcPr().append(shading)
        for r in cell.paragraphs[0].runs:r.font.color.rgb=RGBColor(255,255,255);r.bold=True
    trPr=t.rows[0]._tr.get_or_add_trPr();repeat=OxmlElement('w:tblHeader');trPr.append(repeat)
    return t

def codeblock(text):
    p=doc.add_paragraph()
    p.paragraph_format.left_indent=Inches(.12)
    p.paragraph_format.right_indent=Inches(.12)
    p.paragraph_format.space_before=Pt(4)
    p.paragraph_format.space_after=Pt(8)
    p.paragraph_format.line_spacing=1.0
    pPr=p._p.get_or_add_pPr()
    shade=OxmlElement('w:shd');shade.set(qn('w:fill'),'F1F5F9');pPr.append(shade)
    for i,line in enumerate(text.strip('\n').splitlines()):
        if i:p.add_run().add_break()
        r=p.add_run(line);r.font.name='Consolas';r.font.size=Pt(8.5);r.font.color.rgb=RGBColor(24,48,67)
    return p

# Se conserva el formato del informe anterior y se quita el borde de título de Word.
for border in doc.styles['Title'].element.xpath('./w:pPr/w:pBdr/w:bottom'): border.set(qn('w:val'),'nil')
repo='https://github.com/luisdionicio-lgtm/FLUTTER_SQLITE_API_MEJORADO_LAB_16'
doc.add_heading('Informe de TaskFlow Pro Lab 16',0)
para('CRUD con API REST en Android y web','Subtitle')
para('Luis Dionicio\nVerificación del 5 de diciembre de 2026')
p=para('Entrega del proyecto  ');link(p,'Abrir el repositorio mejorado Lab 16',repo)
para('TaskFlow Pro incorpora un CRUD real mediante una API de escritorio con SQLite y mantiene el almacenamiento local del laboratorio anterior. Se comprueba crear, consultar, editar, completar y eliminar tareas desde el Motorola y desde Flutter web. Las capturas muestran ejecuciones reales y respuestas HTTP; las imágenes de IA se usan únicamente como recursos del diseño.')
doc.add_heading('Requisitos atendidos',2)
table(['Requisito','Implementación'],[
('Instalación de Flutter','SDK existente verificado con flutter doctor; pasos de instalación y ejecución en README.'),
('Nube y escritorio','API REST de escritorio para la entrega; RESTful API pública como opción adicional; VS Code para código y copia SQLite por USB.'),
('Diseño e interactividad','Material 3 oscuro, ilustraciones IA, formularios, calendario, prioridades, búsqueda, filtros e historial HTTP.'),
('CRUD con API','POST, GET, PUT y DELETE con persistencia remota comprobada mediante consultas posteriores.'),
('Celular y web','Motorola Edge 50 Fusion con Android 16; web interactiva con marco visual de celular.'),
('Informe y repositorio','Capturas completas, explicación técnica breve, README y commits del laboratorio.')],[1.7,5.4])
para('Las tareas de ejemplo incluyen ir al cine a ver Avengers: Doomsday y preparar Navidad el 25 de diciembre de 2026. La fecha del cine queda por confirmar; no se usa como fecha de estreno de la película.')

page('1 Entorno y tecnologías','Flutter y Dart construyen una sola aplicación para Android y web. La instalación existente se verificó; no se reinstaló el SDK ni se borraron las tareas del teléfono.')
wide('46_vscode_entorno_pruebas','Verificación del entorno y resultados de las pruebas, consultados en VS Code.')
table(['Tecnología','Uso concreto'],[
('Flutter 3.47.5 y Dart 3.13.4','Pantallas, navegación, formularios y lógica de estado.'),
('http y JSON','Peticiones HTTP local o HTTPS público, validación de respuesta y conversión a CloudTask.'),
('SQLite con sqflite','Tareas locales y copia persistente de nube en Android.'),
('shared_preferences','Persistencia de la versión web en el navegador.'),
('ChangeNotifier','Actualiza la interfaz cuando termina cada operación.'),
('integration_test y flutter_test','Pruebas reales en Android y pruebas locales de errores, interfaz y migración.')],[2.1,5.0])
para('flutter doctor confirma Flutter, Android SDK 36 y Chrome. Su aviso de CocoaPods afecta iOS/macOS, destinos fuera del alcance de esta entrega. Para ejecutar: flutter pub get; flutter devices; flutter run -d ID_DEL_ANDROID. Para web: flutter run -d chrome --web-port 8787.')

page('2 Cómo viajan los datos','La pantalla pide una acción al controlador. El cliente HTTP llama al servidor de escritorio en 127.0.0.1:8788. Android llega por el túnel USB adb reverse y web por loopback. La respuesta confirmada actualiza la copia local y la interfaz.')
wide('40_vscode_peticion_https','CloudApi construye la petición HTTP, aplica timeout y registra el código HTTP y la duración.')
wide('42_vscode_controlador','CloudController coordina la operación y guarda la respuesta confirmada. No cambia la lista como si un error hubiera sido un éxito.')
para('Recorrido: pantalla → CloudController → CloudApi → API REST → respuesta JSON → CloudTask → CloudStore → SQLite o navegador → pantalla actualizada. Una escritura no se reintenta automáticamente después de un timeout.')

page('3 Métodos del CRUD y almacenamiento','La API de entrega está en http://127.0.0.1:8788/objects. Su servidor Python usa SQLite persistente, valida el JSON y ofrece POST, GET, PUT y DELETE. Mantiene un contrato compatible con la API pública de referencia, cuyo límite de 50 peticiones diarias se alcanzó durante las pruebas.')
p=para('Documentación del servicio  ');link(p,'RESTful API', 'https://restful-api.dev/')
wide('41_vscode_metodos_crud','Métodos reales del cliente: create y read, readMany, update y delete, con rutas /objects y /objects/{id}.')
wide('43_vscode_sqlite_guardado','CloudStore guarda las tareas y el historial en cloud_state de SQLite; en web utiliza almacenamiento del navegador.')

page('API de escritorio y persistencia del servidor','El servidor incluido en backend/server.py recibe HTTP real y guarda cada cambio en backend/data/lab16.db. La base del servidor y la copia SQLite del Motorola son archivos distintos.')
wide('47_vscode_backend_rest','Servidor REST de laboratorio abierto en VS Code: rutas HTTP y operaciones SQLite parametrizadas.')
para('El servidor solo escucha en 127.0.0.1. Android utiliza adb reverse tcp:8788 tcp:8788; la web llama directamente desde el escritorio. No se publica una base ni un puerto de la computadora en internet. El backend sigue guardando los datos entre reinicios, como verifica su prueba automática.')
table(['Respuesta','Cuándo se recibe'],[('201 Created','POST guarda una tarea nueva.'),('200 OK','GET, PUT o DELETE se procesan correctamente.'),('400 Bad Request','El JSON o los campos no cumplen la validación.'),('404 Not Found','El ID consultado o editado no existe.'),('403 Forbidden','El origen web no está permitido por CORS.')],[2.0,5.1])
para('La conexión HTTP sin cifrar se limita a loopback y al túnel USB autorizado. La alternativa pública usa HTTPS. El servidor de escritorio es una API para laboratorio; un despliegue público requiere autenticación y HTTPS.')

para('La migración SQLite de versión 1 a 2 añade cloud_state sin borrar tasks. Cada registro de nube conserva un ID de texto. La fecha se guarda en data.due_date con formato ISO 8601. Los métodos se encuentran en lib/cloud/cloud_api.dart; el guardado, en lib/cloud/cloud_store.dart.')

page('La llamada a la API paso a paso','Esta sección describe qué hace Flutter en una operación real. La app usa el cliente HTTP del paquete http, convierte la tarea a JSON y envía la solicitud al servidor. No se trata solo de una pantalla que simula un CRUD.')
table(['Paso','Qué ocurre'],[
('1. Elegir base URL','CloudApi lee TASKFLOW_API_URL. Si no se define, usa http://127.0.0.1:8788. La URL pública se selecciona al compilar o ejecutar con --dart-define.'),
('2. Preparar petición','CloudApi crea una petición HTTP, agrega Accept: application/json y, para POST/PUT, Content-Type: application/json.'),
('3. Enviar y esperar','El cliente envía método, ruta y cuerpo. Espera hasta 20 segundos; registra método, ruta, código, duración y respuesta.'),
('4. Validar respuesta','Comprueba el rango 2xx, decodifica JSON y verifica que los campos formen una CloudTask válida.'),
('5. Actualizar estado','CloudController solo añade o reemplaza la tarea después de confirmar la respuesta del servidor.'),
('6. Guardar copia','CloudStore persiste tarea e historial en cloud_state de SQLite Android, o en SharedPreferences en web; luego actualiza la pantalla.')],[1.55,5.55])
wide('40_vscode_peticion_https','En VS Code: CloudApi selecciona la URL, arma los encabezados, impone timeout y registra la respuesta HTTP.')
codeblock('''# URL predeterminada de entrega (servidor local)
http://127.0.0.1:8788

# Ejecutar apuntando a la opción pública HTTPS
flutter run -d ID_DEL_ANDROID \\
  --dart-define=TASKFLOW_API_URL=https://api.restful-api.dev''')

page('Qué envía y qué recibe cada operación','El prefijo común es /objects. POST crea y recibe el ID asignado; GET consulta ese ID; PUT reemplaza sus datos; DELETE elimina el registro. El modelo CloudTask serializa el título como name y los demás campos bajo data.')
codeblock('''POST /objects
Content-Type: application/json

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
}''')
codeblock('''HTTP/1.0 201 Created
Content-Type: application/json

{
  "id": "8ecc864743e7454bbd6f7c0d473cf680",
  "name": "Navidad 25 de diciembre",
  "data": { "project": "taskflow_lab16", "completed": false,
             "due_date": "2026-12-25T00:00:00.000" }
}''')
table(['Acción en la app','Solicitud enviada','Respuesta esperada'],[
('Guardar tarea nueva','POST /objects + JSON completo','201 Created + JSON con ID'),
('Actualizar listado','GET /objects?id=ID1&id=ID2','200 OK + lista JSON'),
('Abrir/verificar tarea','GET /objects/{id}','200 OK + JSON de la tarea'),
('Editar o completar','PUT /objects/{id} + JSON actualizado','200 OK + JSON actualizado'),
('Eliminar confirmada','DELETE /objects/{id}','200 OK; después GET devuelve 404')],[1.55,2.8,2.75])
para('La API pública puede responder 200 también al crear; el cliente acepta cualquier código 2xx y procesa el JSON. El servidor de entrega devuelve 201 para POST y 200 para GET, PUT y DELETE. En ambos casos, el ID es la referencia que se guarda localmente y se puede vincular desde otro dispositivo.')

page('De la respuesta HTTP a SQLite','La API remota y la base del teléfono son dos almacenamientos distintos. El servidor confirma su operación y guarda el registro en su propio archivo SQLite. Después, Flutter conserva una copia local para mostrar las tareas vinculadas aunque cierre la app o pierda conectividad.')
table(['Lugar','Datos y uso'],[
('Servidor de escritorio','backend/server.py persiste el objeto remoto en backend/data/lab16.db. Para Android, adb reverse redirige el puerto 8788 por USB.'),
('Motorola','taskflow.db, tabla cloud_state, id = 2: JSON de las tareas vinculadas, trazas HTTP y última sincronización.'),
('Web','SharedPreferences del navegador conserva la copia de nube y las trazas para el mismo origen local.'),
('SQLite anterior','La tabla tasks mantiene el CRUD local previo. La migración v1 → v2 añade cloud_state sin borrar esa tabla.')],[1.55,5.55])
wide('44_vscode_sqlite_tareas_nube','VS Code muestra la copia del SQLite del Motorola: ID remoto, título, estado y JSON que quedaron guardados.')
para('Importante: VS Code abre una copia de la base obtenida por USB para inspección; editar ese archivo no cambia la base del teléfono. Las consultas están en docs/lab16/consultas.sql. Los cambios locales de nube se guardan después de confirmar HTTP, no antes. Si falla la API, se conserva la copia que ya existía.')

page('Conectividad, errores y evidencia de cuota','En la configuración de entrega, la web y el Motorola llaman a la API del escritorio. El Motorola usa loopback a través de adb reverse y USB. Por eso el servidor local puede responder incluso sin internet, pero requiere que la computadora y el túnel sigan activos.')
codeblock('''# Terminal 1: iniciar el servicio REST en la computadora
python3 backend/server.py

# Terminal 2: conectar el puerto del teléfono al de la computadora
adb reverse tcp:8788 tcp:8788

# Comprobar disponibilidad
curl http://127.0.0.1:8788/health''')
table(['Caso','Comportamiento de la app'],[
('201/200','Decodifica el JSON, actualiza la copia SQLite/navegador y la vista.'),
('404','Indica que el ID ya no existe; conserva el resto de la copia local.'),
('429 o mensaje daily request limit','Explica que se alcanzó el límite diario y conserva la copia.'),
('5xx, timeout o sin conexión','Muestra un error controlado. No reintenta escrituras automáticamente; se recomienda consultar antes de repetir.'),
('Sin internet, API local','Funciona si backend y USB están activos. El CRUD local SQLite no depende de la API.'),
('Sin internet, API pública','No se puede llamar; esa opción necesita Wi-Fi o datos móviles.')],[1.85,5.25])
para('La API RESTful API pública se probó como alternativa y devolvió HTTP 405 con el mensaje de cuota diaria agotada. Las capturas web 20–36 registran la verificación pública antes del límite; las capturas 50–59 y el recorrido del Motorola registran el CRUD completo contra el servidor local de entrega. Por eso las pruebas repetibles no dependen de la cuota pública.')
para('Archivos para revisar el flujo: lib/cloud/cloud_api.dart construye las llamadas; lib/cloud/cloud_controller.dart coordina éxito y error; lib/cloud/cloud_task.dart serializa el JSON; lib/cloud/cloud_store.dart guarda la copia; backend/server.py recibe y persiste los cambios. En docs/lab16/resultados_motorola.json constan métodos, rutas, códigos y duración de la ejecución.')

page('4 Inicio y workspace en Motorola','La app se ejecuta en el Motorola conectado por USB. Inicio conserva las tareas locales; Nube muestra sus propios contadores y operaciones remotas, separados de los datos anteriores.')
pair('01_motorola_inicio_lab16','02_motorola_workspace','Izquierda: inicio mejorado. Derecha: workspace de nube ejecutado en el teléfono.','El nuevo banner abre Nube Lab 16, nombre del workspace de API. El banner indica API de escritorio. Nueva en nube envía POST; Actualizar hace GET de los IDs vinculados. El servidor debe seguir activo y, en Android, el USB conectado.')

page('5 Crear una tarea desde el celular','Se ingresa la tarea de cine en el formulario. El título es obligatorio; mientras se guarda, los controles quedan bloqueados para evitar envíos duplicados.')
pair('03_motorola_formulario_post','04_motorola_post_confirmado','Izquierda: datos antes del POST. Derecha: regreso al listado después de la respuesta del servidor.','La API devuelve el identificador del nuevo registro. La app conserva ese ID junto a su copia SQLite. La API de entrega devuelve HTTP 201 al crear. La opción pública devuelve 200; el cliente acepta ambos códigos 2xx.')

page('6 Editar completar y volver a consultar','Editar modifica la descripción con PUT. Después se vuelve a consultar el mismo ID con GET para comprobar que el cambio está en el servidor. Completar también envía PUT.')
pair('05_motorola_edicion_put','07_motorola_completada','Izquierda: edición de la descripción. Derecha: tarea completada y respuestas HTTP visibles.','El checkbox representa el campo completed. El cambio se refleja en los contadores de nube y queda persistido localmente después de la confirmación remota. Las estadísticas de tareas locales se mantienen independientes.')

page('7 Eliminar y comprobar la respuesta','La eliminación se prueba con un registro temporal creado para ese fin. Se muestra la confirmación y se envía DELETE con su ID; las tareas personales anteriores permanecen intactas.')
pair('08_motorola_confirmar_delete','11_motorola_respuesta_delete_json','Izquierda: confirmación antes de borrar. Derecha: respuesta JSON real de DELETE.','El servidor confirmó la eliminación con HTTP 200. Un GET posterior al ID temporal devolvió HTTP 404, comprobando el borrado remoto. La app retira la copia local únicamente cuando DELETE tiene éxito.')

page('8 Ejemplos de cine y Navidad','Se incorporan ilustraciones referenciales generadas con IA para las tareas de cine y Navidad. La información sigue siendo texto y datos reales de tareas, no una imagen que simula el funcionamiento.')
pair('12_motorola_navidad_25_diciembre','13_motorola_cine_avengers','Izquierda: Navidad del 25 de diciembre de 2026. Derecha: plan de cine de Avengers: Doomsday.','Navidad conserva su fecha al volver a leer la API. La tarea de cine no tiene fecha de función confirmada. Las tarjetas mantienen categoría, prioridad, estado e ID remoto y permiten editar o eliminar.')

page('9 Uso sin conexión en Android','Con Wi-Fi y datos desactivados temporalmente, la API de escritorio continúa respondiendo por el túnel USB. Las tareas locales conservan además su CRUD SQLite independiente del servidor.')
pair('14_motorola_sin_red_cache','15_motorola_sqlite_offline','Izquierda: workspace disponible sin internet y GET por USB confirmado. Derecha: tarea local creada y editada sin internet.','La prueba creó, editó, completó y eliminó un registro local temporal; las cinco tareas anteriores se conservaron. La API de escritorio no necesita internet, pero sí servidor y USB. La opción pública requiere internet. El script restauró la conectividad al terminar.')

page('10 Crear y editar desde Flutter web','La aplicación web se ejecuta dentro de un marco visual de celular. Es una vista interactiva de Flutter web, no un emulador Android. La validación del teléfono se realizó por separado en el Motorola real.')
wide('50_web_local_formulario_post','Formulario web antes de enviar el registro temporal al servidor de escritorio.')
wide('52_web_local_put_get','Tarea temporal y actividad HTTP después de POST 201, PUT 200 y GET 200.')
para('La web usa el mismo cliente REST y las mismas reglas de validación. Se cambió la descripción y GET recuperó el valor editado. El navegador guarda los IDs para futuras consultas. El servidor aplica CORS a los orígenes web locales permitidos.')

page('11 Eliminar desde web y verificar el 404','El ciclo web se probó con un registro de demostración: creación, consulta, edición y eliminación. La eliminación requiere confirmación antes de enviar la petición.')
wide('54_web_local_delete_json','Respuesta JSON de DELETE y HTTP 200 dentro de la aplicación web.')
wide('55_web_local_get_404','GET del ID eliminado: el servidor devuelve 404 y la app muestra un mensaje controlado.')
para('El registro ya no existe en el servidor. El historial conserva método, código HTTP, fecha y duración para verificar el recorrido. Los errores no borran las demás tareas ni vacían la copia del navegador.')

page('12 Fecha de Navidad y persistencia web','La fecha de Navidad se conserva en la API y en las copias de Android y web. Se vinculó en web el mismo ID creado desde el Motorola, comprobando el acceso al mismo recurso del servidor.')
wide('56_web_local_navidad_mismo_id','Navidad del viernes 25 de diciembre de 2026, consultada desde web con el ID creado en el Motorola.')
wide('59_web_local_persistencia_recarga','Después de recargar la página, las tareas de Navidad y cine siguen disponibles en el navegador.')
para('La recarga recupera la copia local sin crear nuevos registros en el servidor. Actualizar vuelve a consultar los IDs guardados. Para compartir una tarea entre web y celular se copia su ID y se utiliza Vincular ID; no hay sincronización automática de cuentas.')

page('13 SQLite real visto desde VS Code','El visor abre una copia actualizada de taskflow.db obtenida por USB desde el Motorola. Las consultas permiten comparar los IDs, títulos, estados y fechas guardados con lo mostrado por la app.')
wide('44_vscode_sqlite_tareas_nube','Consulta de cloud_state con json_each: tareas de nube y sus datos guardados en SQLite.',width=6.05)
wide('45_vscode_sqlite_historial','Consulta del historial HTTP persistido en SQLite, con método, código y ruta.',width=6.05)
para('Ubicación de las consultas: docs/lab16/consultas.sql. El seguimiento se ejecuta con python3 scripts/watch_sqlite.py. VS Code consulta una copia por USB; editar esa copia no modifica el teléfono. Las cinco tareas locales anteriores se conservaron.')

page('Aplicación normal instalada en Motorola','Después de las pruebas se reinstaló la versión normal de la app mediante adb install -r, conservando los datos. El servidor de escritorio quedó activo para usar el CRUD desde el teléfono conectado.')
pair('16_motorola_instalada_inicio','17_motorola_instalada_api','Capturas completas del Motorola, incluida la barra del sistema: inicio y workspace de API.','La app se abre desde su icono habitual. El almacenamiento SQLite local permanece disponible al cerrar la app. Para operaciones de API de escritorio deben mantenerse el servidor y el USB; las instrucciones para reconstruir el túnel están en el README.')

page('14 Resultados y alcance de las pruebas','Las comprobaciones se separan por entorno. Las pruebas locales usan respuestas controladas para los errores; el recorrido del Motorola y las acciones web envían peticiones reales al servidor REST seleccionado.')
wide('46_vscode_entorno_pruebas','Resumen de verificación, resultados reales y entorno, abierto en Visual Studio Code.')
table(['Comprobación','Resultado y evidencia'],[
('Análisis estático','flutter analyze sin incidencias en la ejecución final.'),
('Backend REST','6 pruebas aprobadas: CRUD real, persistencia tras reinicio, CORS, validación y parámetros SQL.'),
('Pruebas locales','23 pruebas: CRUD local, cliente HTTP, errores, controlador, buscador y migración SQLite.'),
('Motorola y API real','POST, GET, PUT, completar, DELETE y GET posterior 404; persistencia y conservación de tareas locales.'),
('Motorola sin internet','API de escritorio accesible por USB y CRUD SQLite operativo; conectividad restaurada.'),
('Web interactiva','Validación, POST, GET, PUT, DELETE, 404, calendario y persistencia tras recargar.'),
('Compilación web','flutter build web completado; ejecución local en http://127.0.0.1:8787.')],[2.0,5.1])
para('El backend de entrega escucha solo en loopback, usa SQL parametrizado, valida el JSON y limita CORS a la web local. No se expone a internet ni incorpora cuentas. La opción pública tiene cuota diaria y devolvió HTTP 405 al agotarla; la app reconoce también ese caso. No usarla para datos sensibles.')
p=para('Repositorio de entrega  ');link(p,repo,repo)
p=para('API de entrega  ');link(p,'http://127.0.0.1:8788/objects','http://127.0.0.1:8788/objects')
for i,shape in enumerate(doc.inline_shapes,1):shape._inline.docPr.set('descr',f'Captura real Lab 16 número {i}')
doc.core_properties.title='Informe de TaskFlow Pro mejorado Lab 16'
doc.core_properties.author='Luis Dionicio'
doc.save(OUT)
print(OUT)
