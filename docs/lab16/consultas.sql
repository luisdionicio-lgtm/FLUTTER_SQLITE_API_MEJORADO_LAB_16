-- Copia SQLite del Motorola: database_export/taskflow.db
-- 1. Tareas de nube confirmadas por la API.
SELECT json_extract(t.value, '$.id') AS id_remoto,
       json_extract(t.value, '$.name') AS tarea,
       json_extract(t.value, '$.data.category') AS categoria,
       json_extract(t.value, '$.data.completed') AS completada,
       json_extract(t.value, '$.data.due_date') AS fecha
FROM cloud_state, json_each(cloud_state.payload, '$.tasks') AS t
WHERE cloud_state.id = 2;

-- 2. Historial HTTP persistido por el dispositivo.
SELECT json_extract(t.value, '$.method') AS metodo,
       json_extract(t.value, '$.status') AS http,
       json_extract(t.value, '$.elapsed_ms') AS ms,
       json_extract(t.value, '$.path') AS ruta
FROM cloud_state, json_each(cloud_state.payload, '$.traces') AS t
WHERE cloud_state.id = 2
LIMIT 12;

-- 3. Verificar que las tareas locales anteriores siguen intactas.
SELECT id, title, completed, due_date FROM tasks ORDER BY id;
