#!/usr/bin/env python3
"""API REST Lab 16: contratos compatibles con /objects, SQLite y CORS local.
Sin dependencias externas. Escucha solo en loopback; Android accede con adb reverse.
"""
import argparse
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import sqlite3
from urllib.parse import parse_qs, urlsplit
import uuid

MAX_BODY = 16_384
ALLOWED_ORIGINS = {'http://127.0.0.1:8787', 'http://localhost:8787'}

class ApiServer(ThreadingHTTPServer):
    def __init__(self, address, database):
        self.database = str(database)
        Path(self.database).parent.mkdir(parents=True, exist_ok=True)
        with sqlite3.connect(self.database) as db:
            db.execute('CREATE TABLE IF NOT EXISTS objects(id TEXT PRIMARY KEY, payload TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)')
        super().__init__(address, Handler)

class Handler(BaseHTTPRequestHandler):
    server_version = 'TaskFlowLab16/1.0'
    def reply(self, status, data):
        body = json.dumps(data, ensure_ascii=False).encode()
        self.send_response(status)
        origin = self.headers.get('Origin')
        if origin in ALLOWED_ORIGINS:
            self.send_header('Access-Control-Allow-Origin', origin)
            self.send_header('Vary', 'Origin')
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Cache-Control', 'no-store')
        self.send_header('X-Content-Type-Options', 'nosniff')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def do_OPTIONS(self):
        if self.headers.get('Origin') not in ALLOWED_ORIGINS:
            return self.reply(403, {'error': 'Origen no permitido'})
        self.send_response(204)
        self.send_header('Access-Control-Allow-Origin', self.headers['Origin'])
        self.send_header('Access-Control-Allow-Methods', 'GET,POST,PUT,DELETE,OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type,Accept')
        self.send_header('Content-Length', '0')
        self.end_headers()
    def route(self):
        url = urlsplit(self.path)
        parts = url.path.rstrip('/').split('/')
        if parts == ['', 'health']:
            return 'health', None, url
        if len(parts) in (2, 3) and parts[:2] == ['', 'objects']:
            return 'objects', parts[2] if len(parts) == 3 else None, url
        return None, None, url
    def origin_allowed(self):
        origin = self.headers.get('Origin')
        if origin and origin not in ALLOWED_ORIGINS:
            self.reply(403, {'error': 'Origen no permitido'})
            return False
        return True
    def body(self):
        if 'application/json' not in self.headers.get('Content-Type', ''):
            raise ValueError('Se requiere application/json')
        length = int(self.headers.get('Content-Length', '0'))
        if not 0 < length <= MAX_BODY:
            raise ValueError('Cuerpo vacío o demasiado grande')
        body = json.loads(self.rfile.read(length))
        if not isinstance(body, dict) or not isinstance(body.get('name'), str) or not 1 <= len(body['name'].strip()) <= 100:
            raise ValueError('Título requerido, máximo 100 caracteres')
        data = body.get('data')
        if not isinstance(data, dict) or data.get('project') != 'taskflow_lab16' or not isinstance(data.get('completed'), bool):
            raise ValueError('Formato de tarea Lab 16 no válido')
        if data.get('category') not in ['Estudio', 'Trabajo', 'Personal', 'Salud', 'Otros'] or data.get('priority') not in ['Alta', 'Media', 'Baja']:
            raise ValueError('Categoría o prioridad no válida')
        if not isinstance(data.get('description', ''), str) or len(data.get('description', '')) > 800:
            raise ValueError('Descripción no válida')
        if data.get('due_date') is not None:
            datetime.fromisoformat(data['due_date'])
        return {'name': body['name'].strip(), 'data': data}
    def do_GET(self):
        if not self.origin_allowed(): return
        route, ident, url = self.route()
        if route == 'health': return self.reply(200, {'status': 'ok', 'api': 'TaskFlow Lab 16', 'storage': 'SQLite'})
        if route != 'objects': return self.reply(404, {'error': 'Ruta no encontrada'})
        with sqlite3.connect(self.server.database) as db:
            if ident:
                row = db.execute('SELECT payload FROM objects WHERE id=?', (ident,)).fetchone()
                return self.reply(200, json.loads(row[0])) if row else self.reply(404, {'error': 'Tarea no encontrada'})
            ids = list(dict.fromkeys(parse_qs(url.query).get('id', [])))
            if not ids: return self.reply(200, [])
            if len(ids) > 100: return self.reply(400, {'error': 'Máximo 100 IDs por consulta'})
            rows = db.execute('SELECT payload FROM objects WHERE id IN (' + ','.join('?' for _ in ids) + ')', ids).fetchall()
            return self.reply(200, [json.loads(row[0]) for row in rows])
    def write_object(self, create):
        if not self.origin_allowed(): return
        route, ident, _ = self.route()
        if route != 'objects' or (create and ident) or (not create and not ident):
            return self.reply(405, {'error': 'Método no permitido en esta ruta'})
        try: payload = self.body()
        except (ValueError, TypeError, UnicodeError): return self.reply(400, {'error': 'Revisa el JSON, título, categoría, prioridad y fecha'})
        now = datetime.now(timezone.utc).isoformat()
        with sqlite3.connect(self.server.database) as db:
            if create:
                ident = uuid.uuid4().hex
                payload.update(id=ident, createdAt=now)
                db.execute('INSERT INTO objects VALUES(?,?,?,?)', (ident, json.dumps(payload, ensure_ascii=False), now, now))
            else:
                if not db.execute('SELECT id FROM objects WHERE id=?', (ident,)).fetchone(): return self.reply(404, {'error': 'Tarea no encontrada'})
                payload.update(id=ident, updatedAt=now)
                db.execute('UPDATE objects SET payload=?,updated_at=? WHERE id=?', (json.dumps(payload, ensure_ascii=False), now, ident))
        return self.reply(201 if create else 200, payload)
    def do_POST(self): self.write_object(True)
    def do_PUT(self): self.write_object(False)
    def do_DELETE(self):
        if not self.origin_allowed(): return
        route, ident, _ = self.route()
        if route != 'objects' or not ident: return self.reply(405, {'error': 'ID requerido'})
        with sqlite3.connect(self.server.database) as db:
            changed = db.execute('DELETE FROM objects WHERE id=?', (ident,)).rowcount
        return self.reply(200, {'message': f'Object with id = {ident} has been deleted.'}) if changed else self.reply(404, {'error': 'Tarea no encontrada'})

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--port', type=int, default=8788)
    parser.add_argument('--database', default=str(Path(__file__).resolve().parent/'data'/'lab16.db'))
    args = parser.parse_args()
    print(f'API Lab 16 en http://127.0.0.1:{args.port}; almacenamiento SQLite persistente', flush=True)
    ApiServer(('127.0.0.1', args.port), args.database).serve_forever()
