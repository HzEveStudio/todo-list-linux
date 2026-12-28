#!/usr/bin/env bash
# Todo 清单 Linux 软件源和安装程序。用法：bash todo-list-install.sh [install|add|remove]
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
umask 077

die() { printf '%s\n' "$*" >&2; exit 1; }
action=${1:-install}
[[ $# -le 1 && $action =~ ^(install|add|remove)$ ]] ||
  die '用法：bash todo-list-install.sh [install|add|remove]'
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] ||
  die '目前仅提供 Linux x86_64 版本。'
base=https://updatetodo.evestudio.cn/linux
as_root=()
if (( EUID != 0 )); then
  command -v sudo >/dev/null || die '需要 sudo 或管理员权限。'
  as_root=(sudo --)
fi
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

fetch() {
  curl --disable -fsSL --proto '=https' --proto-redir '=https' --retry 2 \
    --connect-timeout 10 --max-time 60 "$1" -o "$2"
  printf '%s  %s\n' "$3" "$2" | sha256sum --check --status ||
    die '下载内容未通过校验，未更改软件源。'
}

if [[ -f /etc/debian_version ]] && command -v apt-get >/dev/null; then
  [[ $(dpkg --print-architecture) == amd64 ]] || die '仅支持 amd64 架构。'
  version=$(dpkg-query -W -f='${Version}' apt)
  dpkg --compare-versions "$version" ge 2.4 ||
    die '添加软件源需要 APT 2.4 或以上版本，您也可以单独下载 deb 包。'
  sources_hash=86778d9e37072dc159867b6f87eb775e32e4d355e1ded0cde6d7036f4f0c3a73
  if [[ $action != remove ]]; then
    fetch "$base/debian/todo-list.sources" "$work/source" "$sources_hash"
  else
    : > "$work/source"
  fi
  # Only add a new file or remove an unmodified file owned by this release.
  "${as_root[@]}" bash -euc '
    export PATH=/usr/sbin:/usr/bin:/sbin:/bin
    file=/etc/apt/sources.list.d/todo-list.sources
    valid() { [[ -f $file && ! -L $file ]] && printf "%s  %s\n" "$1" "$file" | sha256sum --check --status; }
    if [[ -e $file || -L $file ]]; then
      valid "$2" || { echo "已存在其他 Todo 清单源配置，未覆盖。请检查 $file" >&2; exit 1; }
      if [[ $1 == remove ]]; then rm -- "$file"; fi
    elif [[ $1 != remove ]]; then
      temp=$(mktemp /etc/apt/sources.list.d/.todo-list.XXXXXXXX)
      trap "rm -f -- \"$temp\"" EXIT
      cat > "$temp"
      printf "%s  %s\n" "$2" "$temp" | sha256sum --check --status
      chmod 0644 "$temp"
      ln -- "$temp" "$file"
    fi
  ' todo-list-apt "$action" "$sources_hash" < "$work/source"
  case "$action" in
    install)
      "${as_root[@]}" apt-get update
      "${as_root[@]}" apt-get install todo-list ;;
    add) echo '已添加 Todo 清单软件源。' ;;
    remove) echo '已移除 Todo 清单软件源，保留应用和个人数据。' ;;
  esac
  exit 0
fi

[[ -f /etc/arch-release ]] && command -v pacman-conf >/dev/null ||
  die '一键安装适用于 Debian、Ubuntu 和 Arch Linux。其他系统可在 https://github.com/HzEveStudio/todo-list-linux 下载 AppImage。'
conf=/etc/pacman.conf
[[ -f $conf && ! -L $conf ]] || die '未找到普通文件 /etc/pacman.conf。'
server=$base/arch
fingerprint=FE7F4E1C883BC20390077120CC023669F2E2FC9C
key_hash=5beeaa49b021dd0c62c2a3f14713576918b55a36f27c027f0a9217d2fd73e93d
cp -- "$conf" "$work/original"
repos=$(pacman-conf -c "$work/original" --repo-list)
block="$work/repo"
cat > "$block" <<EOF
# BEGIN HzEveStudio todo-list
[todo-list]
SigLevel = Required TrustedOnly
Server = $server
# END HzEveStudio todo-list
EOF
same_repo() {
  [[ $(pacman-conf -c "$1" -r todo-list Server) == "$server" &&
     $(pacman-conf -c "$1" -r todo-list SigLevel) == $'PackageRequired\nPackageTrustedOnly\nDatabaseRequired\nDatabaseTrustedOnly' ]]
}

if [[ $action != remove ]]; then
  if grep -Fxq todo-list <<<"$repos"; then
    same_repo "$work/original" || die '已有其他 [todo-list] 软件源，未覆盖。'
    cp -- "$work/original" "$work/new"
  else
    if grep -Eq '^# (BEGIN|END) HzEveStudio todo-list$' "$work/original"; then
      die '已有不完整的 Todo 清单源配置，未覆盖。'
    fi
    cp -- "$work/original" "$work/new"
    if [[ -n $(tail -c 1 "$work/new") ]]; then printf '\n' >> "$work/new"; fi
    cat "$block" >> "$work/new"
    same_repo "$work/new" || die 'pacman 无法识别新配置。'
  fi
  fetch "$server/repo-signing-key.asc" "$work/key.asc" "$key_hash"
  "${as_root[@]}" pacman-key --add "$work/key.asc"
  "${as_root[@]}" pacman-key --lsign-key "$fingerprint"
else
  if ! grep -Fxq '# BEGIN HzEveStudio todo-list' "$work/original"; then
    echo '未找到由此脚本添加的软件源。'
    exit 0
  fi
  sed -n '/^# BEGIN HzEveStudio todo-list$/,/^# END HzEveStudio todo-list$/p' "$work/original" |
    cmp -s -- "$block" - || die 'Todo 清单源配置已更改，未移除。'
  sed '/^# BEGIN HzEveStudio todo-list$/,/^# END HzEveStudio todo-list$/d' "$work/original" > "$work/new"
  remaining=$(pacman-conf -c "$work/new" --repo-list)
  [[ $remaining == "$(grep -Fxv todo-list <<<"$repos")" ]] || die '其他软件源发生变化，已停止。'
fi

if ! cmp -s -- "$work/original" "$work/new"; then
  # Serialize edits, check the original again and replace atomically. Leave
  # the system file untouched if it changed while fetching the signing key.
  hash=$(sha256sum < "$work/original")
  expected=$(sha256sum < "$work/new")
  "${as_root[@]}" bash -ec '
    set -u
    export PATH=/usr/bin:/bin
    conf=/etc/pacman.conf
    exec 9<"$conf"
    flock -w 10 9
    [[ -f $conf && ! -L $conf && $(sha256sum < "$conf") == "$1" ]] ||
      { echo "pacman.conf 已更改，请重试。" >&2; exit 1; }
    new=$(mktemp /etc/.todo-list-pacman.XXXXXXXX)
    trap "rm -f -- \"$new\"" EXIT
    cp --preserve=all -- "$conf" "$new"
    cat > "$new"
    [[ $(sha256sum < "$new") == "$2" ]] || { echo "配置不完整。" >&2; exit 1; }
    pacman-conf -c "$new" --repo-list > /dev/null
    [[ $(sha256sum < "$conf") == "$1" ]]
    mv -fT -- "$new" "$conf"
  ' update-pacman "$hash" "$expected" < "$work/new"
fi
if [[ $action == remove ]]; then
  echo '已移除 Todo 清单软件源，保留公钥、应用和个人数据。'
else
  same_repo "$conf" || die '请检查 /etc/pacman.conf。'
  if [[ $action == install ]]; then
    echo '将按 Arch 的完整升级流程安装 Todo 清单，请核对 pacman 列出的更新。'
    "${as_root[@]}" pacman -Syu --needed todo-list
  else
    echo '已添加 Todo 清单软件源。'
  fi
fi
