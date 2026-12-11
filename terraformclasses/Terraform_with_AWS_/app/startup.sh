#!/bin/bash
set -eux
apt-get update
apt-get install -y python3 python3-venv
mkdir -p /opt/fastapi
cd /opt/fastapi
cat > main.py <<'PYTHON'
${app_code}
PYTHON
cat > requirements.txt <<'REQ'
${requirements}
REQ
python3 -m venv venv
./venv/bin/pip install -r requirements.txt
cat > /etc/systemd/system/fastapi.service <<'SERVICE'
[Unit]
Description=FastAPI
After=network-online.target
[Service]
WorkingDirectory=/opt/fastapi
ExecStart=/opt/fastapi/venv/bin/uvicorn main:app --host 0.0.0.0 --port 8000
Restart=always
User=nobody
[Install]
WantedBy=multi-user.target
SERVICE
systemctl daemon-reload
systemctl enable fastapi
systemctl restart fastapi
