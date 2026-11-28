#!/usr/bin/env bash
# A throwaway MariaDB server for development and tests, in build/mariadb.
#
#   tool/mariadb.sh start   # prints the URL to export as WINGBASE_MARIADB
#   tool/mariadb.sh stop
#   tool/mariadb.sh demo    # loads tool/demo_mariadb.sql into a "demo" database
#
# User and password are both "wingbase"; the user may create databases (the
# tests make their own). The server listens on 127.0.0.1 only.
set -euo pipefail

dir=$(realpath -m "${WINGBASE_MARIADB_DIR:-build/mariadb}")
port=${WINGBASE_MARIADB_PORT:-53306}
url="mariadb://wingbase:wingbase@127.0.0.1:$port/wingbase"
socket="$dir/mariadb.sock"

# The server's root account has no password and is reachable only through
# the socket in build/mariadb.
admin() { mariadb --no-defaults -S "$socket" -u root "$@"; }

running() { admin -e 'SELECT 1' > /dev/null 2>&1; }

case "${1:-}" in
  start)
    if [ ! -d "$dir/data" ]; then
      mkdir -p "$dir"
      mariadb-install-db --no-defaults --datadir="$dir/data" \
        --auth-root-authentication-method=normal --skip-test-db \
        > "$dir/install.log" 2>&1
    fi
    if ! running; then
      mariadbd --no-defaults --datadir="$dir/data" --port="$port" \
        --bind-address=127.0.0.1 --socket="$socket" --pid-file="$dir/mariadb.pid" \
        --log-error="$dir/server.log" > /dev/null 2>&1 &
      for _ in $(seq 100); do
        running && break
        sleep 0.1
      done
      running || { echo "MariaDB did not start, see $dir/server.log" >&2; exit 1; }
    fi
    admin -e "CREATE USER IF NOT EXISTS wingbase@'%' IDENTIFIED BY 'wingbase';
      GRANT ALL PRIVILEGES ON *.* TO wingbase@'%';
      CREATE DATABASE IF NOT EXISTS wingbase;"
    echo "$url"
    ;;
  stop)
    admin -e 'SHUTDOWN'
    ;;
  demo)
    admin -e 'DROP DATABASE IF EXISTS demo; CREATE DATABASE demo'
    admin demo < "$(dirname "$0")/demo_mariadb.sql"
    echo "mariadb://wingbase:wingbase@127.0.0.1:$port/demo"
    ;;
  *)
    echo "usage: $0 start|stop|demo" >&2
    exit 2
    ;;
esac
