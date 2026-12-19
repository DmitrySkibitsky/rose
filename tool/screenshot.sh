#!/usr/bin/env bash
# Takes the README's screenshot of Rosebase (docs/assets/rosebase.png) the same way every time:
# the profile build in a virtual X server, so no window opens on the screen.
#
# What it shows: the default settings but for the light theme; three data sources, each with
# its colour (the demo SQLite file, and the demo databases on the PostgreSQL and MariaDB servers
# of tool/pg.sh and tool/mariadb.sh); tabs of more than one of them, grouped by data source; open
# nodes in the tree of each; and a console whose first query has run, with the names of an
# INSERT's columns beside its values.
#
# The servers' password goes into a keyring of its own, in a D-Bus session of its own: the
# user's keyring is never touched.
#
#   tool/screenshot.sh [out.png]    needs the profile build and build/demo.sqlite (make screenshot)
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m -- "${1:-$root/docs/assets/rosebase.png}")
bundle=$root/apps/rosebase/build/linux/x64/profile/bundle/rosebase
# The tree shows the file's path.
demo=/tmp/demo/shop.sqlite
# The window's default size, in logical pixels, drawn at twice that for a sharp image. The
# coordinates below are logical.
readonly width=1280 height=720 scale=2

for tool in Xvfb xdotool import python3 dbus-run-session gnome-keyring-daemon secret-tool; do
  command -v "$tool" >/dev/null || { echo "screenshot: $tool is missing (nix develop)" >&2; exit 1; }
done
[[ -x $bundle ]] || { echo "screenshot: no profile build at $bundle" >&2; exit 1; }
[[ -f $root/build/demo.sqlite ]] || { echo "screenshot: no build/demo.sqlite (make demo-db)" >&2; exit 1; }

# Inside a D-Bus session of its own (see the end of the file).
if [[ ${1:-} != --inside ]]; then
  cd "$root"
  pg=$(tool/pg.sh start)
  tool/pg.sh demo >/dev/null
  mariadb=$(tool/mariadb.sh start)
  tool/mariadb.sh demo >/dev/null
  pg_port=${pg##*:}; pg_port=${pg_port%%/*}
  mariadb_port=${mariadb##*:}; mariadb_port=${mariadb_port%%/*}
  # Everything the app, the bus and what the bus starts (the keyring, desktop portals) keep is
  # in here, the runtime directory included.
  work=$(mktemp -d)
  export XDG_DATA_HOME=$work/data XDG_CONFIG_HOME=$work/config XDG_CACHE_HOME=$work/cache
  export XDG_STATE_HOME=$work/state XDG_RUNTIME_DIR=$work/run
  mkdir -p "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"
  # Nix's D-Bus has no system configuration to find a session's in.
  config=$(dirname "$(readlink -f "$(command -v dbus-daemon)")")/../share/dbus-1/session.conf
  # The bus's messages go to a log; the script's own keep the terminal (descriptor 3).
  exec 3>&2
  exec dbus-run-session --config-file="$config" -- \
    "$0" --inside "$out" "$pg_port" "$mariadb_port" "$work" 2>"$work/dbus.log"
fi
exec 2>&3
out=$2 pg_port=$3 mariadb_port=$4 work=$5

display=
app=
server=
cleanup() {
  [[ -n $app ]] && kill "$app" 2>/dev/null || true
  [[ -n $server ]] && kill "$server" 2>/dev/null || true
  # SCREENSHOT_KEEP=1 keeps the app's data and log to look into.
  if [[ -n ${SCREENSHOT_KEEP:-} ]]; then echo "screenshot: kept $work"; else rm -rf "$work"; fi
}
trap cleanup EXIT

# A new keyring, unlocked; it ends with the D-Bus session.
eval "$(printf screenshot | gnome-keyring-daemon --unlock --components=secrets --daemonize)"
export GNOME_KEYRING_CONTROL

for n in $(seq 90 120); do
  if [[ ! -e /tmp/.X11-unix/X$n && ! -e /tmp/.X$n-lock ]]; then display=:$n; break; fi
done
[[ -n $display ]] || { echo "screenshot: no free X display" >&2; exit 1; }
Xvfb "$display" -screen 0 "$((width * scale))x$((height * scale))x24" -nolisten tcp \
  >"$work/xvfb.log" 2>&1 &
server=$!
export DISPLAY=$display
for _ in $(seq 50); do xdotool getmouselocation >/dev/null 2>&1 && break; sleep 0.1; done

mkdir -p "$(dirname "$demo")"
cp "$root/build/demo.sqlite" "$demo"
start() {
  GDK_BACKEND=x11 GDK_SCALE=$scale "$bundle" "$@" >>"$work/app.log" 2>&1 &
  app=$!
  xdotool search --sync --name '^Rosebase' >/dev/null
  # The first frames: the session's tabs open and connect, the tree reads its schemas.
  sleep 5
}
stop() {
  kill "$app"
  wait "$app" 2>/dev/null || true
  app=
}

# A first start on the file makes the app's database, the data source and its console.
start "$demo"
stop

for id in pg:screenshot mariadb:screenshot; do
  printf rosebase | secret-tool store --label="Rosebase $id" application rosebase key "password:$id"
done

python3 - "$XDG_DATA_HOME/dev.rosebase.rosebase/rosebase.sqlite" "$pg_port" "$mariadb_port" <<'EOF'
import json, sqlite3, sys, urllib.parse

db = sqlite3.connect(sys.argv[1])
pg_port, mariadb_port = int(sys.argv[2]), int(sys.argv[3])
console, shop = db.execute(
    "SELECT id, profile_id FROM session_tabs WHERE kind = 'console'").fetchone()
db.execute("UPDATE profiles SET color = 'green' WHERE id = ?", (shop,))
servers = [
    ('pg:screenshot', 'warehouse', 'postgres', pg_port, 'blue'),
    ('mariadb:screenshot', 'web store', 'mariadb', mariadb_port, 'orange'),
]
for position, (id, name, driver, port, color) in enumerate(servers, 2):
    db.execute(
        "INSERT INTO profiles(id, name, driver, host, port, database_name, username, "
        "ssl_mode, read_only, color, position) "
        "VALUES (?, ?, ?, '127.0.0.1', ?, 'demo', 'rosebase', 'disable', 0, ?, ?)",
        (id, name, driver, port, color, position))

sql = """SELECT c.name, c.country, round(sum(o.total), 2) AS spent
FROM orders AS o JOIN customers AS c ON c.id = o.customer_id
GROUP BY c.id ORDER BY spent DESC;

INSERT INTO customers (name, email, country)
VALUES ('Olga Petrov', 'olga@example.com', 'UA');
"""
db.execute("UPDATE session_tabs SET sql = ?, selection_start = 0, selection_end = 0 "
           "WHERE id = ?", (sql, console))
tabs = [(shop, 'customers'), ('pg:screenshot', 'orders'), ('pg:screenshot', 'products'),
        ('mariadb:screenshot', 'visits')]
for position, (profile, table) in enumerate(tabs, 1):
    schema = 'public' if profile.startswith('pg:') else None
    db.execute("INSERT INTO session_tabs(id, position, kind, profile_id, table_name, schema_name) "
               "VALUES (?, ?, 'table', ?, ?, ?)",
               (f'tab-{10 + position}', position, profile, table, schema))

# The tree's open nodes, by the keys of explorer_panel.dart.
def node(profile):
    return 'p:' + urllib.parse.quote(profile, safe='')
shop_tables = node(shop) + '/g:tables'
pg = node('pg:screenshot')
expanded = [node(shop), shop_tables, pg, pg + '/s:public', pg + '/s:public/g:tables']
tree = json.loads(db.execute(
    "SELECT value FROM settings WHERE key = 'session.tree'").fetchone()[0])
tree['expanded'] = expanded
db.execute("UPDATE settings SET value = ? WHERE key = 'session.tree'", (json.dumps(tree),))
db.execute("INSERT OR REPLACE INTO settings(key, value) VALUES ('theme', 'light')")
db.commit()
EOF

start
# Run the first statement by its mark beside line 1. The pointer has to rest on the mark before
# the click: the column finds the mark under it when it hovers.
click() {
  xdotool mousemove $(($1 * scale)) $(($2 * scale))
  sleep 0.8
  xdotool click 1
}
click 297 92
# The rows arrive, the grid's glyphs are drawn.
sleep 5
# Out of the way: no hover, no tooltip.
xdotool mousemove $((width * scale - 1)) $((height * scale - 1))
sleep 1
import -window root "$out"
echo "screenshot: $out"
# diagnostic
