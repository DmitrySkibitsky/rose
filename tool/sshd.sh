#!/usr/bin/env bash
# A throwaway SSH server for the SSH tunnel tests, in build/sshd.
#
#   tool/sshd.sh start   # prints the URL to export as ROSEBASE_SSH
#   tool/sshd.sh stop
#
# The server runs as the current user, listens on 127.0.0.1 only and lets in
# only that user, with the keys it generates in build/sshd: client_ed25519
# (no passphrase) and client_rsa (passphrase "rosebase"). The URL's path is
# that folder.
set -euo pipefail

dir=$(realpath -m "${ROSEBASE_SSH_DIR:-build/sshd}")
port=${ROSEBASE_SSH_PORT:-52222}
user=$(id -un)
url="ssh://$user@127.0.0.1:$port$dir"

running() { [ -f "$dir/sshd.pid" ] && kill -0 "$(cat "$dir/sshd.pid")" 2> /dev/null; }

case "${1:-}" in
  start)
    mkdir -p "$dir"
    [ -f "$dir/host_ed25519" ] || ssh-keygen -q -t ed25519 -N '' -C rosebase-host -f "$dir/host_ed25519"
    [ -f "$dir/client_ed25519" ] || ssh-keygen -q -t ed25519 -N '' -C rosebase-test -f "$dir/client_ed25519"
    [ -f "$dir/client_rsa" ] || ssh-keygen -q -t rsa -b 2048 -N rosebase -C rosebase-test -f "$dir/client_rsa"
    cat "$dir/client_ed25519.pub" "$dir/client_rsa.pub" > "$dir/authorized_keys"
    chmod 600 "$dir/authorized_keys" "$dir/host_ed25519"
    cat > "$dir/sshd_config" <<EOF
Port $port
ListenAddress 127.0.0.1
HostKey $dir/host_ed25519
PidFile $dir/sshd.pid
AuthorizedKeysFile $dir/authorized_keys
AllowUsers $user
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
UsePAM no
StrictModes no
AllowTcpForwarding local
PermitTTY no
EOF
    if ! running; then
      # sshd wants to be started by its absolute path.
      "$(command -v sshd)" -f "$dir/sshd_config" -E "$dir/sshd.log"
      for _ in $(seq 50); do
        running && break
        sleep 0.1
      done
      running || { echo "sshd did not start, see $dir/sshd.log" >&2; exit 1; }
    fi
    echo "$url"
    ;;
  stop)
    running && kill "$(cat "$dir/sshd.pid")"
    ;;
  *)
    echo "usage: $0 start|stop" >&2
    exit 2
    ;;
esac
