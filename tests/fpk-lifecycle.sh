#!/usr/bin/env bash
set -euo pipefail

FPK="${1:?用法: fpk-lifecycle.sh <file.fpk>}"
TEST="$(mktemp -d /tmp/fnproxy-fpk.XXXXXX)"
package_cmd() {
  if [[ $(id -u) == 0 ]] && [[ "${package_run_as:-}" == package ]]; then
    runuser -u nginx-web -- "$@"
  else
    "$@"
  fi
}
cleanup() {
  if [[ -x "$TEST/pkg/cmd/main" ]]; then
    package_cmd "$TEST/pkg/cmd/main" stop >/dev/null 2>&1 || true
  fi
  rm -rf "$TEST"
}
trap cleanup EXIT

mkdir -p "$TEST/pkg" "$TEST/app" "$TEST/etc" "$TEST/var" "$TEST/home" "$TEST/tmp" "$TEST/user-data" "$TEST/share-data"
tar -xzf "$FPK" -C "$TEST/pkg"
tar -xzf "$TEST/pkg/app.tgz" -C "$TEST/app"
package_run_as="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["defaults"]["run-as"])' "$TEST/pkg/config/privilege")"
[[ -x "$TEST/app/bin/nginx-web-server" ]]
[[ ! -e "$TEST/app/bin/fnproxy-server" ]]
PORT="$(python3 - <<'PY'
import socket
s=socket.socket(); s.bind(('127.0.0.1',0)); print(s.getsockname()[1]); s.close()
PY
)"
# Model an already applied empty configuration with a random listener. An
# un-applied custom-port draft must never be activated by install_callback.
cat > "$TEST/var/fnproxy.json" <<JSON
{
  "schema_version": 1,
  "settings": {"default_http_port": $PORT, "default_https_port": 19443, "revision_limit": 20},
  "rules": [],
  "certificates": [],
  "dirty": false,
  "last_applied_at": "2026-09-02T00:00:00Z",
  "updated_at": "2026-09-02T00:00:00Z"
}
JSON

export TRIM_APPDEST="$TEST/app"
export TRIM_PKGETC="$TEST/etc"
export TRIM_PKGVAR="$TEST/var"
export TRIM_PKGHOME="$TEST/home"
export TRIM_PKGTMP="$TEST/tmp"
export TRIM_TEMP_LOGFILE="$TEST/tmp/fnos-error.log"
export TRIM_DATA_ACCESSIBLE_PATHS="$TEST/user-data"
export TRIM_DATA_SHARE_PATHS="$TEST/share-data"
export TRIM_USERNAME=nginx-web

# fnOS creates these application directories for the package user, even when
# lifecycle entrypoints request root for capability preparation.
if [[ $(id -u) == 0 ]]; then
  id nginx-web >/dev/null
  chmod 755 "$TEST"
  chown -R nginx-web:nginx-web "$TEST/app" "$TEST/etc" "$TEST/var" "$TEST/home" "$TEST/tmp"
fi

package_cmd "$TEST/pkg/cmd/install_callback"
package_cmd "$TEST/pkg/cmd/main" start
package_cmd "$TEST/pkg/cmd/main" status
[[ -s "$TEST/var/run/nginx-web-server.pid" ]]
[[ -f "$TEST/var/logs/nginx-web-server.log" ]]
[[ -S "$TEST/app/app.sock" ]]
grep -q 'nginx-web' < <(curl -fsS --unix-socket "$TEST/app/app.sock" http://localhost/)
curl -fsS --unix-socket "$TEST/app/app.sock" -H 'X-Trim-Isadmin: true' http://localhost/api/overview | grep -q 'nginx_version'
[[ "$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/")" == "404" ]]
package_cmd "$TEST/pkg/cmd/main" stop
set +e
package_cmd "$TEST/pkg/cmd/main" status
status=$?
set -e
[[ "$status" == "3" ]]

printf 'keep-config\n' > "$TEST/etc/keep.conf"
printf 'keep-home\n' > "$TEST/home/keep.txt"
printf 'keep-user-data\n' > "$TEST/user-data/keep.txt"
printf 'keep-share-data\n' > "$TEST/share-data/keep.txt"
export wizard_delete_data=false
package_cmd "$TEST/pkg/cmd/uninstall_init"
[[ -f "$TEST/var/.uninstall-preserved/etc/keep.conf" ]]
[[ -f "$TEST/var/.uninstall-preserved/home/keep.txt" ]]
find "$TEST/etc" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
find "$TEST/home" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
package_cmd "$TEST/pkg/cmd/install_callback"
[[ "$(cat "$TEST/etc/keep.conf")" == "keep-config" ]]
[[ "$(cat "$TEST/home/keep.txt")" == "keep-home" ]]
[[ ! -e "$TEST/var/.uninstall-preserved" ]]

printf 'delete-config\n' > "$TEST/etc/delete.conf"
printf 'delete-home\n' > "$TEST/home/delete.txt"
printf 'delete-hidden\n' > "$TEST/var/.delete-me"
export wizard_delete_data=true
package_cmd "$TEST/pkg/cmd/uninstall_init"
[[ -z "$(find "$TEST/etc" -mindepth 1 -print -quit)" ]]
[[ -z "$(find "$TEST/home" -mindepth 1 -print -quit)" ]]
[[ -z "$(find "$TEST/var" -mindepth 1 -print -quit)" ]]
[[ "$(cat "$TEST/user-data/keep.txt")" == "keep-user-data" ]]
[[ "$(cat "$TEST/share-data/keep.txt")" == "keep-share-data" ]]
echo "FPK lifecycle passed on port $PORT"
