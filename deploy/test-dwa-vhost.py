#!/usr/bin/env python3
"""Check that the DWA deployment templates, Certbot arguments and sudoers agree."""
from pathlib import Path

root = Path(__file__).resolve().parent
config = (root / "nginx-psychogra.host.conf").read_text()
bootstrap = (root / "nginx-psychogra.host-bootstrap.conf").read_text()
deploy = (root / "deploy-dwa-host.sh").read_text()
sudoers = (root / "dwa-vhost.sudoers").read_text()

domains = ("psychogra.pl", "psychogra.w.korzec-it.pl")
assert "canonical=psychogra.pl" in deploy
assert "alias=psychogra.w.korzec-it.pl" in deploy
for domain in domains:
    assert config.count(f"server_name {domains[0]} {domains[1]};") == 2
    assert f"server_name {domains[0]} {domains[1]};" in bootstrap
    assert f"--domain {domain}" in sudoers
    assert f'"$host:443:127.0.0.1"' in deploy

assert "/etc/letsencrypt/live/psychogra.pl/fullchain.pem" in config
assert "/etc/letsencrypt/live/psychogra.pl/privkey.pem" in config
assert "/etc/letsencrypt/live/psychogra.pl/fullchain.pem" in sudoers
assert "/etc/letsencrypt/live/psychogra.pl/privkey.pem" in sudoers
assert '--domain "$canonical" --domain "$alias"' in deploy
print("DWA vhost configuration is consistent for psychogra.pl and its retained alias.")
