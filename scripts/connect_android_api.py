#!/usr/bin/env python3
"""Reconstruye el túnel USB hacia la API de escritorio para F5 en VS Code."""
import os
from pathlib import Path
import shutil
import subprocess
import sys

adb = shutil.which('adb')
if not adb:
    sdk = Path(os.environ.get('ANDROID_HOME') or os.environ.get('ANDROID_SDK_ROOT') or str(Path.home() / 'Library/Android/sdk'))
    executable = sdk / 'platform-tools' / ('adb.exe' if os.name == 'nt' else 'adb')
    if not executable.exists():
        raise SystemExit('No se encontró adb. Configura ANDROID_HOME o añade platform-tools al PATH.')
    adb = str(executable)
args = [adb]
if len(sys.argv) > 1:
    args += ['-s', sys.argv[1]]
subprocess.run(args + ['reverse', 'tcp:8788', 'tcp:8788'], check=True)
print('API por USB lista. Mantén python3 backend/server.py ejecutándose en el escritorio.')
