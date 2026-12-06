#!/usr/bin/env python3
"""Pruebas Android reales; restaura la conectividad incluso si Flutter falla."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import time

parser = argparse.ArgumentParser()
parser.add_argument('--device', required=True)
parser.add_argument('--mode', choices=['online', 'mobile-data', 'offline'], default='online')
parser.add_argument('--output', default='build/lab16-evidence')
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
adb = shutil.which('adb')
if not adb:
    sdk = Path(os.environ.get('ANDROID_HOME', str(Path.home() / 'Library/Android/sdk')))
    adb = str(sdk / 'platform-tools/adb')

def shell(*values):
    return subprocess.check_output([adb, '-s', args.device, 'shell', *values], text=True).strip()

def restore(*values):
    for attempt in range(15):
        try:
            return shell(*values)
        except subprocess.CalledProcessError:
            if attempt == 14:
                print('No se pudo restaurar la conexión: reconecta el USB y revisa Wi-Fi/datos.', flush=True)
                return None
            time.sleep(1)


wifi = shell('settings', 'get', 'global', 'wifi_on')
data = shell('settings', 'get', 'global', 'mobile_data')
airplane = shell('settings', 'get', 'global', 'airplane_mode_on')
if args.mode == 'mobile-data' and data != '1':
    raise SystemExit('Activa los datos móviles de una SIM con acceso a internet.')
output = Path(args.output).resolve()
output.mkdir(parents=True, exist_ok=True)
env = dict(os.environ, TASKFLOW_EVIDENCE_DIR=str(output),
           TASKFLOW_EVIDENCE_REPORT='resultados_offline.json' if args.mode == 'offline' else 'resultados_motorola.json')
target = 'integration_test/lab16_offline_test.dart' if args.mode == 'offline' else 'integration_test/lab16_evidence_test.dart'
try:
    if args.mode in ('mobile-data', 'offline'):
        shell('svc', 'wifi', 'disable')
    if args.mode == 'offline':
        shell('cmd', 'connectivity', 'airplane-mode', 'enable')
        shell('svc', 'data', 'disable')
    if args.mode != 'online':
        time.sleep(3)
    result = subprocess.run(['flutter', 'drive', '--no-pub', '--keep-app-running', '-d', args.device,
                             '--driver=test_driver/evidence_driver.dart', f'--target={target}'],
                            cwd=root, env=env)
finally:
    if args.mode == 'offline':
        restore('cmd', 'connectivity', 'airplane-mode', 'enable' if airplane == '1' else 'disable')
        restore('svc', 'data', 'enable' if data == '1' else 'disable')
    if args.mode != 'online':
        restore('svc', 'wifi', 'enable' if wifi in ('1', '2') else 'disable')
print('Conexión restaurada a su estado anterior.', flush=True)
raise SystemExit(result.returncode)
