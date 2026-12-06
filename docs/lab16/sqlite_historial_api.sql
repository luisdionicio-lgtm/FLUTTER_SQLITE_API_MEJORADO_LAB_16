-- 2. Historial HTTP persistido por el dispositivo.
SELECT json_extract(t.value, '$.method') AS metodo,
       json_extract(t.value, '$.status') AS http,
       json_extract(t.value, '$.elapsed_ms') AS ms,
       json_extract(t.value, '$.path') AS ruta
FROM cloud_state, json_each(cloud_state.payload, '$.traces') AS t
WHERE cloud_state.id = 2
LIMIT 12;
