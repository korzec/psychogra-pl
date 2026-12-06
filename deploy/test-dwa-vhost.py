#!/usr/bin/env python3
"""Check that the DWA deployment templates, Certbot arguments and sudoers agree."""
from pathlib import Path

root = Path(__file__).resolve().parent
config = (root / "nginx-psychogra.host.conf").read_text()
bootstrap = (root / "nginx-psychogra.host-bootstrap.conf").read_text()
deploy = (root / "deploy-dwa-host.sh").read_text()
sudoers = (root / "dwa-vhost.sudoers").read_text()

domains = ("psychogra.pl", "www.psychogra.pl", "psychogra.w.korzec-it.pl")
assert "canonical=psychogra.pl" in deploy
assert "www=www.psychogra.pl" in deploy
assert "alias=psychogra.w.korzec-it.pl" in deploy
server_name = "server_name " + " ".join(domains) + ";"
for domain in domains:
    assert config.count(server_name) == 2
    assert server_name in bootstrap
    assert f"--domain {domain}" in sudoers
    assert f'"$host:443:127.0.0.1"' in deploy

assert "/etc/letsencrypt/live/psychogra.pl/fullchain.pem" in config
assert "/etc/letsencrypt/live/psychogra.pl/privkey.pem" in config
assert "/etc/letsencrypt/live/psychogra.pl/fullchain.pem" in sudoers
assert "/etc/letsencrypt/live/psychogra.pl/privkey.pem" in sudoers
assert '--domain "$canonical" --domain "$www" --domain "$alias"' in deploy
print("DWA vhost configuration is consistent for psychogra.pl, www and its retained alias.")
