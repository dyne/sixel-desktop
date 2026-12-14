#!/bin/sh
# Copyright (C) 2026-2027 Dyne.org foundation
# Designed, written and maintained by Denis Roio <jaromil@dyne.org>
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu
manager=$1
export PATH="$PATH:/usr/local/bin:/usr/X11R6/bin"

case "$(uname -s)/$(uname -m)" in
    Linux/x86_64) arch=x86_64 ;;
    Linux/aarch64) arch=aarch64 ;;
    Linux/armv7l|Linux/armv8l) arch=armhf ;;
    Linux/riscv64) arch=riscv64 ;;
    OpenBSD/amd64) arch=openbsd-amd64 ;;
    FreeBSD/amd64) arch=freebsd-amd64 ;;
    *) printf 'platform\n'; exit 1 ;;
esac
printf '%s\n' "$arch"
IFS= read -r action && [ "$action" = install ] || exit 0

for tool in scp xauth xkbcomp mkdir mktemp mkfifo ln mv od tr cat rm sleep; do
    command -v "$tool" >/dev/null || { printf 'missing:%s\n' "$tool"; exit 1; }
done
command -v "$manager" >/dev/null || { printf 'missing-manager\n'; exit 1; }

umask 077
install_dir="${HOME:?}/.local/lib/sixel-desktop"
mkdir -p -- "$install_dir"
dir=$(mktemp -d /tmp/sixel-desktop.XXXXXXXXXX)
upload=
logger=
cleanup() {
    if [ -n "$logger" ]; then
        kill "$logger" 2>/dev/null || :
        wait "$logger" 2>/dev/null || :
    fi
    rm -rf -- "$dir" ${upload:+"$upload"} || exit 1
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
upload=$(mktemp -d "$install_dir/.upload.XXXXXXXXXX")
ln -s -- "$upload" "$dir/upload"
mkfifo -- "$dir/stderr"

# The separate SSH channel carries logs while the PTY carries SIXEL.
printf '%s\n' "$dir"
cat "$dir/stderr" &
logger=$!
if IFS= read -r action && [ "$action" = 'done' ] && [ -f "$dir/log-started" ]; then
    wait "$logger"
    logger=
fi
