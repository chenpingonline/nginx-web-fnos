#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FPK="${1:?用法: verify-fpk.sh <file.fpk>}"; WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
tar -xzf "$FPK" -C "$WORK"
for f in app.tgz manifest cmd/main cmd/install_callback cmd/privilege.sh cmd/uninstall_init config/privilege config/resource wizard/uninstall ICON.PNG ICON_256.PNG; do [[ -e "$WORK/$f" ]] || { echo "FPK 缺少 $f" >&2; exit 1; }; done
[[ ! -e "$WORK/LICENSE" ]] || { echo 'FPK 根目录不应包含 LICENSE，以免触发安装许可确认页' >&2; exit 1; }
EXPECTED_MD5="$(awk -F= '$1 ~ /^[[:space:]]*checksum[[:space:]]*$/ {gsub(/[[:space:]]/, "", $2); print $2}' "$WORK/manifest")"
if command -v md5sum >/dev/null 2>&1; then ACTUAL_MD5="$(md5sum "$WORK/app.tgz" | awk '{print $1}')"; else ACTUAL_MD5="$(md5 -q "$WORK/app.tgz")"; fi
[[ -n "$EXPECTED_MD5" && "$EXPECTED_MD5" == "$ACTUAL_MD5" ]] || { echo 'app.tgz MD5 不匹配' >&2; exit 1; }
PLATFORM="$(awk -F= '$1 ~ /^[[:space:]]*platform[[:space:]]*$/ {gsub(/[[:space:]]/, "", $2); print $2}' "$WORK/manifest")"
case "$PLATFORM" in
  x86) FILE_PATTERN='x86-64|x86_64' ;;
  arm) FILE_PATTERN='ARM aarch64|ARM64|aarch64' ;;
  *) echo "manifest platform 无效：$PLATFORM" >&2; exit 1 ;;
esac
mkdir -p "$WORK/app"; tar -xzf "$WORK/app.tgz" -C "$WORK/app"
# Older FPKs stored provenance at the archive root.
INFO="$WORK"
if [[ -d "$WORK/app/package-info" ]]; then
  INFO="$WORK/app/package-info"
  for f in CORE_SOURCE.json PERMISSION_MODE NGINX_SOURCES.txt NGINX_SHA256SUMS.txt; do
    [[ -s "$INFO/$f" ]] || { echo "FPK 缺少 $f" >&2; exit 1; }
  done
fi
[[ -s "$INFO/NGINX_BINARY_SHA256SUMS.txt" ]] || { echo 'FPK 缺少 Nginx 摘要' >&2; exit 1; }
for f in bin/nginx-web-server bin/nginx etc/mime.types ui/config ui/images/icon_64.png ui/images/icon_256.png licenses/LICENSE licenses/NGINX_LICENSE licenses/NOTICE licenses/THIRD_PARTY_LICENSES.md; do [[ -e "$WORK/app/$f" ]] || { echo "app.tgz 缺少 $f" >&2; exit 1; }; done
file "$WORK/app/bin/nginx-web-server" | grep -Eq "$FILE_PATTERN" || { echo '管理程序架构错误' >&2; exit 1; }
file "$WORK/app/bin/nginx" | grep -Eq "$FILE_PATTERN" || { echo 'Nginx 架构错误' >&2; exit 1; }
VERSION="$(python3 "$ROOT/scripts/version.py" "$WORK/manifest")"
# New core packages embed a validated version marker. Older packages
# embed the original fnOS manifest and remain verifiable by that marker.
if [[ -f "$INFO/CORE_SOURCE.json" ]]; then
  grep -aFq "nginx-web-version/$VERSION/" "$WORK/app/bin/nginx-web-server" || { echo '管理程序版本与安装包不一致' >&2; exit 1; }
else
  grep -aEq "^version[[:blank:]]*=[[:blank:]]*${VERSION//./\\.}[[:blank:]]*$" "$WORK/app/bin/nginx-web-server" || { echo '管理程序版本与安装包不一致' >&2; exit 1; }
fi
NGINX_VERSION="$(sed -nE 's/^NGINX version: ([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' "$WORK/app/licenses/NOTICE")"
[[ -n "$NGINX_VERSION" ]] || { echo '缺少 Nginx 版本声明' >&2; exit 1; }
grep -aFq "nginx version: nginx/$NGINX_VERSION" "$WORK/app/bin/nginx" || { echo 'Nginx 版本不正确' >&2; exit 1; }
EXPECTED_SHA="$(awk 'NR == 1 {print $1}' "$INFO/NGINX_BINARY_SHA256SUMS.txt")"
if command -v sha256sum >/dev/null 2>&1; then ACTUAL_SHA="$(sha256sum "$WORK/app/bin/nginx" | awk '{print $1}')"; else ACTUAL_SHA="$(shasum -a 256 "$WORK/app/bin/nginx" | awk '{print $1}')"; fi
[[ -n "$EXPECTED_SHA" && "$ACTUAL_SHA" == "$EXPECTED_SHA" ]] || { echo 'Nginx 摘要不匹配' >&2; exit 1; }
file "$WORK/app/bin/nginx" | grep -Fq 'statically linked' || { echo 'Nginx 不是静态链接' >&2; exit 1; }
grep -aEq 'nginx-auth-jwt|nginx-keyval|echo-nginx-module|headers-more-nginx-module|set-misc-nginx-module' "$WORK/app/bin/nginx" && { echo 'Nginx 含非官方第三方模块' >&2; exit 1; }
python3 - "$WORK" "$INFO" <<'PY'
import json, pathlib, re, sys
root,metadata=map(pathlib.Path,sys.argv[1:])
privilege=json.loads((root/'config/privilege').read_text())
json.loads((root/'config/resource').read_text())
json.loads((root/'app/ui/config').read_text())
uninstall=json.loads((root/'wizard/uninstall').read_text())
if privilege.get('username') != 'nginx-web': raise SystemExit('运行用户名不正确')
if privilege.get('groupname') != 'nginx-web': raise SystemExit('运行组名不正确')
mode_file = metadata / 'PERMISSION_MODE'
# Compatibility with older full-ports packages.
mode = mode_file.read_text().strip() if mode_file.exists() else 'full-ports'
if mode not in ('standard', 'full-ports'): raise SystemExit('无效的权限模式')
expected_user = 'root' if mode == 'full-ports' else 'package'
if privilege.get('defaults', {}).get('run-as') != expected_user: raise SystemExit('权限模式与生命周期用户不一致')
if mode_file.exists():
    helper = (root/'cmd/privilege.sh').read_text()
    if 'readonly PACKAGE_PERMISSION_MODE=' + mode + '\n' not in helper: raise SystemExit('生命周期权限模式不一致')
    import subprocess
    info = subprocess.check_output(['go', 'version', '-m', str(root/'app/bin/nginx-web-server')], text=True)
    full_ports = '-tags=full_ports' in info
    if full_ports != (mode == 'full-ports'): raise SystemExit('后端端口模式与安装包不一致')
for entry in ('main', 'install_callback', 'upgrade_callback', 'uninstall_init'):
    script=(root/'cmd'/entry).read_text()
    if 'enter_package_user "$@"' not in script: raise SystemExit(f'{entry} 缺少降权入口')
helper=(root/'cmd/privilege.sh').read_text()
if mode == 'full-ports':
    if 'repair-app-data' in helper and not (root/'cmd/repair-app-data').is_file():
        raise SystemExit('缺少应用数据权限修复程序')
    if 'setcap cap_net_bind_service=ep' not in helper or 'exec runuser -u "$user"' not in helper:
        raise SystemExit('缺少低位端口能力设置或降权执行')
else:
    import re
    forbidden = re.compile(r'\b(setcap|getcap|runuser|chown|sudo|prepare_low_ports|prepare_package_directories)\b')
    for script in (root/'cmd').rglob('*'):
        if script.is_file() and forbidden.search(script.read_text()):
            raise SystemExit(f'标准包包含特权代码：{script.name}')
    if (root/'variants').exists(): raise SystemExit('标准包不应包含其他权限模式的脚本')
manifest=(root/'manifest').read_text()
for key in ('appname','version','display_name','platform','checksum'):
    if not any(line.split('=',1)[0].strip()==key for line in manifest.splitlines() if '=' in line): raise SystemExit(f'manifest 缺少 {key}')
values={line.split('=',1)[0].strip():line.split('=',1)[1].strip() for line in manifest.splitlines() if '=' in line}
source_file = metadata/'CORE_SOURCE.json'
if source_file.exists():
    source = json.loads(source_file.read_text())
    if source.get('repository') != 'https://github.com/chenpingonline/nginx-web.git': raise SystemExit('核心仓库来源不正确')
    if not re.fullmatch(r'[0-9a-f]{40}', str(source.get('commit', ''))): raise SystemExit('核心来源缺少完整提交 SHA')
    if source.get('version') != values.get('version'): raise SystemExit('核心来源版本与 manifest 不一致')
    if not isinstance(source.get('dirty'), bool): raise SystemExit('核心来源缺少源码修改状态')
if values.get('appname') != 'nginx-web': raise SystemExit('manifest appname 不正确')
if values.get('display_name') != 'nginx-web': raise SystemExit('manifest display_name 不正确')
if values.get('disable_authorization_path') != 'false': raise SystemExit('应用使用外部文件，必须显示授权目录设置')
try:
    item=next(item for step in uninstall for item in step.get('items', []) if item.get('field') == 'wizard_delete_data')
except StopIteration:
    raise SystemExit('卸载向导缺少 wizard_delete_data')
if item.get('type') != 'radio' or item.get('initValue') != 'false': raise SystemExit('卸载向导必须默认保留数据')
if {option.get('value') for option in item.get('options', [])} != {'false', 'true'}: raise SystemExit('卸载向导选项值必须为字符串 false/true')
PY
for script in "$WORK/cmd/"*; do
  [[ "$(basename "$script")" == repair-app-data ]] && continue
  bash -n "$script"
done
if [[ -f "$WORK/cmd/repair-app-data" ]]; then
  file "$WORK/cmd/repair-app-data" | grep -Eq "$FILE_PATTERN" || { echo '权限修复程序架构错误' >&2; exit 1; }
fi
echo "FPK 验证通过：$(basename "$FPK")"
