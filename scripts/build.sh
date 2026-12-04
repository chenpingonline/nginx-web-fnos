#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CORE="$(python3 "$ROOT/scripts/resolve-core.py")"
VERSION="$(python3 "$CORE/scripts/version.py")"
MODE=standard
if [[ "${1:-}" == --mode ]]; then MODE="${2:?missing mode}"; shift 2; fi
case "$MODE" in
  standard|full-ports) ;;
  all) "$0" --mode standard "$@"; "$0" --mode full-ports "$@"; exit 0 ;;
  *) echo 'Use standard, full-ports or all' >&2; exit 1 ;;
esac
if (( $# == 0 )); then set -- x86; fi
for arch in "$@"; do case "$arch" in x86|x86_64|amd64|arm|arm64|aarch64) ;; *) exit 1 ;; esac; done
export LC_ALL=C
if ! fnpack --help 2>/dev/null | grep -Fx 'Version 1.3.3' >/dev/null; then
  echo '构建 FPK 需要 fnpack 1.3.3，请检查 PATH。' >&2
  exit 1
fi
fnpack_args=(build)
case "${FNPROXY_FPK_SIGNING-signed}" in
  signed) DIST="${FNPROXY_DIST:-$ROOT/dist}" ;;
  unsigned) DIST="${FNPROXY_DIST:-$ROOT/dist/unsigned}"; fnpack_args+=(--nosign) ;;
  *) echo 'FNPROXY_FPK_SIGNING 必须为 signed 或 unsigned。' >&2; exit 1 ;;
esac
source "$CORE/scripts/package-lib.sh"
make --no-print-directory -C "$CORE" FRONTEND_MODE=fnos PERMISSION_MODE="$MODE" frontend-build
(cd "$CORE" && go test -tags "$([[ $MODE == full-ports ]] && echo full_ports || true)" ./...)
mkdir -p "$DIST"
for arch in "$@"; do
  case "$arch" in
    x86|x86_64|amd64) ARCH=x86; GOARCH=amd64; PLATFORM=x86; OUTPUT_ARCH=x86_64 ;;
    arm|arm64|aarch64) ARCH=arm64; GOARCH=arm64; PLATFORM=arm; OUTPUT_ARCH=arm64 ;;
  esac
  WORK="$ROOT/.build/$MODE/$ARCH"; STAGE="$WORK/fpk"; APP_STAGE="$STAGE/app"
  INFO="$APP_STAGE/package-info"
  rm -rf "$WORK"; mkdir -p "$STAGE"
  "$CORE/scripts/stage-app.sh" "$GOARCH" "$MODE" "$APP_STAGE"
  cp -a "$ROOT/packaging/fnos/app/ui" "$APP_STAGE/"
  NGINX_SHA256="$(sha256_file "$APP_STAGE/bin/nginx")"
  mkdir -p "$INFO"
  cp -a "$ROOT/packaging/fnos/"{cmd,config,wizard} "$STAGE/"
  if [[ $MODE == full-ports ]]; then
    cp "$ROOT/packaging/fnos/variants/full-ports/privilege.sh" "$STAGE/cmd/privilege.sh"
    (cd "$ROOT" && CGO_ENABLED=0 GOOS=linux GOARCH="$GOARCH" go build -trimpath -buildvcs=false -ldflags='-s -w' -o "$STAGE/cmd/repair-app-data" ./cmd/repair-app-data)
  fi
  python3 - "$ROOT" "$CORE" "$STAGE" "$VERSION" "$MODE" "$PLATFORM" <<'PY'
import html,json,pathlib,re,subprocess,sys
root,core,stage=map(pathlib.Path,sys.argv[1:4])
version,mode,platform=sys.argv[4:]
p=stage/'config/privilege'; privilege=json.loads(p.read_text())
privilege['defaults']['run-as']='root' if mode=='full-ports' else 'package'
p.write_text(json.dumps(privilege,indent=2)+'\n')
(stage/'app/package-info/PERMISSION_MODE').write_text(mode+'\n')
text=(root/'packaging/fnos/manifest.template').read_text()
if text.count('@CORE_VERSION@')!=1: sys.exit('Manifest template needs exactly one @CORE_VERSION@')
text=text.replace('@CORE_VERSION@',version)
def version_notes(changelog):
    notes=[]
    if not changelog.is_file():
        return notes
    in_version=False
    for line in changelog.read_text().splitlines():
        if line.startswith('## '):
            in_version=line[3:].strip()==version
        elif in_version:
            item=re.match(r'^(?:- |\d+\. )(.+)',line)
            if item:
                notes.append(html.escape(item[1].strip().replace('`','').replace('**','')))
    return notes
notes=version_notes(root/'CHANGELOG.md') or version_notes(core/'CHANGELOG.md')
# Keep each store entry on its own line inside one multiline INI value.
changelog = '\n'.join(notes)
if len(notes) > 1:
    changelog = '"""' + changelog + '"""'
text=text.replace('@FPK_CHANGELOG@',changelog)
text=re.sub(r'^platform\s*=.*$',f'platform                   = {platform}',text,flags=re.M)
(stage/'manifest').write_text(text)
lock=json.loads((root/'core.lock').read_text())
def git(*args): return subprocess.check_output(['git',*args],cwd=core,text=True).strip()
provenance={'repository':lock['repository'],'commit':git('rev-parse','HEAD'),'version':version,'dirty':bool(git('status','--porcelain'))}
(stage/'app/package-info/CORE_SOURCE.json').write_text(json.dumps(provenance,indent=2)+'\n')
PY
  cp "$ROOT/packaging/fnos/"{ICON.PNG,ICON_256.PNG} "$STAGE/"
  cp "$CORE/third_party/nginx/$OUTPUT_ARCH/SOURCES.txt" "$INFO/NGINX_SOURCES.txt"
  cp "$CORE/third_party/nginx/$OUTPUT_ARCH/SHA256SUMS.txt" "$INFO/NGINX_SHA256SUMS.txt"
  printf '%s  nginx\n' "$NGINX_SHA256" > "$INFO/NGINX_BINARY_SHA256SUMS.txt"
  chmod 755 "$STAGE/cmd/"*
  FPK_NAME="nginx-web-${VERSION}-${MODE}-${OUTPUT_ARCH}.fpk"
  (cd "$WORK" && fnpack "${fnpack_args[@]}" --directory "$STAGE")
  "$ROOT/scripts/verify-fpk.sh" "$WORK/nginx-web.fpk"
  mv "$WORK/nginx-web.fpk" "$DIST/$FPK_NAME"
  printf '%s  %s\n' "$(sha256_file "$DIST/$FPK_NAME")" "$FPK_NAME" > "$DIST/${FPK_NAME}.sha256"
  echo "Created $DIST/$FPK_NAME"
done
