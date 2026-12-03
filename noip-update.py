#!/usr/bin/python3
import base64
import json
import time
from urllib.error import HTTPError
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.parse import urlencode

config = json.loads(Path('/opt/aguafix/noip.json').read_text())
retry = Path('/opt/aguafix/noip-retry-at')
if retry.exists() and float(retry.read_text()) > time.time():
    raise SystemExit(0)
# IMDSv2: no dependencia de servicios externos para obtener la IP pública.
base = 'http://169.254.169.254/latest/'
with urlopen(Request(base + 'api/token', method='PUT', headers={'X-aws-ec2-metadata-token-ttl-seconds':'60'}), timeout=10) as response:
    token = response.read().decode()
with urlopen(Request(base + 'meta-data/public-ipv4', headers={'X-aws-ec2-metadata-token':token}), timeout=10) as response:
    ip = response.read().decode()
cache = Path('/opt/aguafix/noip-last-ip')
if cache.exists() and cache.read_text() == ip:
    raise SystemExit(0)
auth = base64.b64encode((config['username'] + ':' + config['password']).encode()).decode()
url = 'https://dynupdate.no-ip.com/nic/update?' + urlencode({'hostname':config['hostname'], 'myip':ip})
req = Request(url, headers={'Authorization':'Basic '+auth, 'User-Agent':'AguaFix EC2/Linux-3.0 ' + config['contact']})
try:
    with urlopen(req, timeout=30) as response:
        status = response.read().decode().strip().split()[0]
except HTTPError as error:
    if error.code >= 500:
        retry.write_text(str(time.time() + 1800))
    raise SystemExit('No-IP: fallo HTTP; revisa configuración o disponibilidad.')
except Exception:
    raise SystemExit('No-IP: no fue posible completar la actualización; revisa red/configuración.')
if status == '911':
    retry.write_text(str(time.time() + 1800))
if status not in ('good', 'nochg'):
    # Evita repetir solicitudes rechazadas por credenciales/hostname incorrectos.
    if status in ('badauth', 'nohost', 'badagent', '!donator', 'abuse'):
        import subprocess
        subprocess.run(['systemctl', 'stop', 'aguafix-noip.timer'], check=False)
    raise SystemExit('No-IP rechazó la actualización: ' + status)
cache.write_text(ip)
print('No-IP actualizado correctamente.')
