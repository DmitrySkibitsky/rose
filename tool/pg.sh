#!/usr/bin/env bash
# A throwaway PostgreSQL server for development and tests, in build/pg.
#
#   tool/pg.sh start   # prints the URL to export as WINGBASE_PG
#   tool/pg.sh stop
#   tool/pg.sh demo    # loads tool/demo_pg.sql into a "demo" database
#
# User and password are both "wingbase"; the server listens on 127.0.0.1 only.
set -euo pipefail

dir=${WINGBASE_PG_DIR:-build/pg}
port=${WINGBASE_PG_PORT:-55432}
url="postgres://wingbase:wingbase@127.0.0.1:$port/wingbase"
export PGPASSWORD=wingbase

psql_admin() { psql -X -q -h 127.0.0.1 -p "$port" -U wingbase "$@"; }

case "${1:-}" in
  start)
    if [ ! -d "$dir/data" ]; then
      mkdir -p "$dir"
      printf 'wingbase\n' > "$dir/password"
      initdb -D "$dir/data" -U wingbase --pwfile="$dir/password" \
        --auth=scram-sha-256 -E UTF8 --locale=C > "$dir/initdb.log"
    fi
    if ! pg_ctl -D "$dir/data" status > /dev/null 2>&1; then
      pg_ctl -D "$dir/data" -l "$dir/server.log" -w \
        -o "-p $port -k $(realpath "$dir") -c listen_addresses=127.0.0.1" start > /dev/null
    fi
    if ! psql_admin -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = 'wingbase'" | grep -q 1; then
      psql_admin -d postgres -c 'CREATE DATABASE wingbase'
    fi
    echo "$url"
    ;;
  stop)
    pg_ctl -D "$dir/data" -m fast stop
    ;;
  demo)
    psql_admin -d postgres -c 'DROP DATABASE IF EXISTS demo' -c 'CREATE DATABASE demo'
    psql_admin -d demo -f "$(dirname "$0")/demo_pg.sql"
    echo "postgres://wingbase:wingbase@127.0.0.1:$port/demo"
    ;;
  *)
    echo "usage: $0 start|stop|demo" >&2
    exit 2
    ;;
esac
