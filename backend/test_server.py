import json
from pathlib import Path
import tempfile
import threading
import unittest
from urllib.request import Request, urlopen
from urllib.error import HTTPError
from server import ApiServer

class ApiTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.db = Path(self.temp.name)/'test.db'
        self.start()
    def start(self):
        self.server = ApiServer(('127.0.0.1', 0), self.db)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.base = f'http://127.0.0.1:{self.server.server_port}'
    def stop(self):
        self.server.shutdown(); self.server.server_close(); self.thread.join()
    def tearDown(self):
        self.stop(); self.temp.cleanup()
    def request(self, method, path, body=None, origin=None):
        headers = {'Content-Type':'application/json'}
        if origin: headers['Origin']=origin
        req = Request(self.base+path, data=json.dumps(body).encode() if body is not None else None, headers=headers, method=method)
        try:
            with urlopen(req) as r: return r.status, json.load(r), dict(r.headers)
        except HTTPError as e: return e.code, json.load(e), dict(e.headers)
    def task(self, title='Navidad 25 de diciembre'):
        return {'name':title,'data':{'project':'taskflow_lab16','description':'Prueba de API','completed':False,'category':'Personal','priority':'Alta','due_date':'2026-12-25T00:00:00.000'}}
    def test_crud_persistence_and_deleted_404(self):
        code, created, _=self.request('POST','/objects',self.task());self.assertEqual(code,201)
        ident=created['id'];self.assertEqual(self.request('GET','/objects/'+ident)[1]['name'],created['name'])
        changed=self.task('Navidad editada');changed['data']['completed']=True
        self.assertEqual(self.request('PUT','/objects/'+ident,changed)[0],200)
        self.stop();self.start()
        self.assertTrue(self.request('GET','/objects/'+ident)[1]['data']['completed'])
        self.assertEqual(self.request('DELETE','/objects/'+ident)[0],200)
        self.assertEqual(self.request('GET','/objects/'+ident)[0],404)
    def test_empty_and_invalid_body(self):
        self.assertEqual(self.request('POST','/objects',self.task(''))[0],400)
        invalid=self.task();invalid['data']['priority']='urgente'
        self.assertEqual(self.request('POST','/objects',invalid)[0],400)
    def test_ids_parameter_and_not_global_catalog(self):
        a=self.request('POST','/objects',self.task('A'))[1]['id'];self.request('POST','/objects',self.task('B'))
        self.assertEqual(self.request('GET','/objects')[1],[])
        listed=self.request('GET','/objects?id='+a)[1];self.assertEqual(len(listed),1);self.assertEqual(listed[0]['id'],a)
        self.assertEqual(self.request('GET','/objects?id=unknown')[1],[])
    def test_cors_only_local_allowed_origins(self):
        self.assertEqual(self.request('POST','/objects',self.task(),origin='https://untrusted.example')[0],403)
        code,_,headers=self.request('GET','/health',origin='http://127.0.0.1:8787')
        self.assertEqual(code,200);self.assertEqual(headers['Access-Control-Allow-Origin'],'http://127.0.0.1:8787')
    def test_parameterized_queries(self):
        title="Navidad ' OR 1=1; --"
        created=self.request('POST','/objects',self.task(title))[1]
        self.assertEqual(self.request('GET','/objects/'+created['id'])[1]['name'],title)
    def test_missing_and_invalid_routes(self):
        self.assertEqual(self.request('GET','/missing')[0],404)
        self.assertEqual(self.request('PUT','/objects/unknown',self.task())[0],404)
        self.assertEqual(self.request('DELETE','/objects')[0],405)
if __name__=='__main__': unittest.main(verbosity=2)
