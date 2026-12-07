#!/usr/bin/env bash
# Deploy this repository's Nginx virtual host over pinned SSH.
set -euo pipefail

: "${SERVER_HOST:?Set SERVER_HOST}"
: "${SERVER_USER:?Set SERVER_USER}"
: "${SSH_KEY:?Set the SSH_KEY Actions secret}"
: "${SSH_KNOWN_HOSTS:?Set SSH_KNOWN_HOSTS to the verified DWA host key line}"
SERVER_SSH_PORT="${SERVER_SSH_PORT:-22}"
SERVER_APP_DIR=/projects/dwa-vhosts/psychogra
remote="${SERVER_USER}@${SERVER_HOST}"
ssh_key="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/psychogra-dwa-ssh-key"
known_hosts="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/psychogra-dwa-known-hosts"
trusted_known_hosts="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/psychogra-dwa-trusted-known-hosts"
scanned_host_keys="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/psychogra-dwa-scanned-host-keys"

[[ "$SERVER_HOST" =~ ^[A-Za-z0-9.-]+$ ]]
[[ "$SERVER_USER" =~ ^[A-Za-z_][A-Za-z0-9_-]*$ ]]
[[ "$SERVER_SSH_PORT" =~ ^[0-9]{1,5}$ ]] && (( SERVER_SSH_PORT >= 1 && SERVER_SSH_PORT <= 65535 ))

mkdir -p "$(dirname "$ssh_key")"

cleanup() {
  rm -f "$ssh_key" "$known_hosts" "$trusted_known_hosts" "$scanned_host_keys"
}
trap cleanup EXIT

install -m 600 /dev/null "$ssh_key"
printf '%s\n' "$SSH_KEY" > "$ssh_key"
install -m 600 /dev/null "$trusted_known_hosts"
printf '%s\n' "$SSH_KNOWN_HOSTS" > "$trusted_known_hosts"
ssh-keyscan -T 10 -p "$SERVER_SSH_PORT" -t ed25519,ecdsa,rsa \
  "$SERVER_HOST" 2>/dev/null > "$scanned_host_keys"
python3 - "$trusted_known_hosts" "$scanned_host_keys" "$known_hosts" \
  "$SERVER_HOST" "$SERVER_SSH_PORT" <<'PY'
import sys
from pathlib import Path

trusted_path, scanned_path, output_path, host, port = sys.argv[1:]
trusted_keys = set()
for line in Path(trusted_path).read_text().splitlines():
    fields = line.split()
    if len(fields) >= 3 and not fields[0].startswith(('#', '@')):
        trusted_keys.add((fields[1], fields[2]))

alias = host if port == '22' else f'[{host}]:{port}'
matches = {
    (fields[1], fields[2])
    for line in Path(scanned_path).read_text().splitlines()
    if len(fields := line.split()) >= 3
    and (fields[1], fields[2]) in trusted_keys
}
if not matches:
    print('No scanned DWA host key matches SSH_KNOWN_HOSTS.', file=sys.stderr)
    print('Update SSH_KNOWN_HOSTS with the verified key line for the configured SSH server.', file=sys.stderr)
    sys.exit(1)

with Path(output_path).open('w') as known_hosts_file:
    for key_type, key_data in sorted(matches):
        known_hosts_file.write(f'{alias} {key_type} {key_data}\n')
print(f'Verified {len(matches)} DWA SSH host key(s) against SERVER_SSH_KNOWN_HOSTS.')
PY
chmod 600 "$known_hosts"

ssh_options=(-p "$SERVER_SSH_PORT" -i "$ssh_key" -o BatchMode=yes -o IdentitiesOnly=yes \
  -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$known_hosts")
scp_options=(-P "$SERVER_SSH_PORT" -i "$ssh_key" -o BatchMode=yes -o IdentitiesOnly=yes \
  -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$known_hosts")
if ! ssh "${ssh_options[@]}" "$remote" \
  "umask 077; mkdir -p '$SERVER_APP_DIR/deploy' && test -d '$SERVER_APP_DIR/deploy' && test -w '$SERVER_APP_DIR/deploy'"; then
  echo "Cannot create or write $SERVER_APP_DIR/deploy as $SERVER_USER." >&2
  exit 1
fi
scp "${scp_options[@]}" deploy/nginx-psychogra.host.conf deploy/nginx-psychogra.host-bootstrap.conf deploy/deploy-dwa-host.sh "$remote:$SERVER_APP_DIR/deploy/"
printf -v remote_command 'sh %q' "$SERVER_APP_DIR/deploy/deploy-dwa-host.sh"
ssh "${ssh_options[@]}" "$remote" "$remote_command"
