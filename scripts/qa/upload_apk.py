"""Танҳо APK-ро ба сервер бор мекунад ва хеши онро месанҷад (пеш аз deploy-и конфиг).

Истифода: venv/bin/python scripts/qa/upload_apk.py NIGOH_Family_Android_v3.4.0.apk
Бор кардани APK пеш аз конфиг лозим аст: агар интернет канда шавад, сервер то бор шудани
файли пурра версияи пешинаро медиҳад ва телефонҳо APK-и нопурра намегиранд.
"""

import hashlib
import os
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, "scripts")
import deploy_production as d  # noqa: E402

name = sys.argv[1]
local = os.path.join("app", "static", "downloads", name)
remote = f"{d.REMOTE_PATH}/app/static/downloads/{name}"
digest = hashlib.sha256(open(local, "rb").read()).hexdigest()
env = d.askpass_env()
target = f"{d.REMOTE_USER}@{d.REMOTE_HOST}"
try:
    d.run(f'rsync -a --partial --timeout=300 -e "{d.SSH_OPTS}" "{local}" {target}:{remote}', env, attempts=5)
    out = subprocess.run(f'{d.SSH_OPTS} {target} "chown nigoh:nigoh {remote} && sha256sum {remote}"',
                         shell=True, env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=300)
    remote_digest = out.stdout.split()[0] if out.stdout else ""
finally:
    os.unlink(env["SSH_ASKPASS"])
if remote_digest != digest:
    print(f"HASH MISMATCH local={digest[:16]} remote={remote_digest[:16]}")
    sys.exit(1)
print(f"APK uploaded and verified: {digest[:16]}")
