#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> Building Capshe"
bash "scripts/bundle.sh"

installed="/Applications/Capshe.app"
# Match only the installed GUI, leaving Xcode sessions and CLI invocations alone.
installed_pid() {
    pgrep -f '^/Applications/Capshe[.]app/Contents/MacOS/Capshe( -|$)'
}

echo "==> Staging $installed"
stage="$(mktemp -d "/Applications/.Capshe-install.XXXXXX")"
cleanup() {
    if [[ -d "$stage/previous.app" && ! -e "$installed" ]]; then
        mv "$stage/previous.app" "$installed" || return 1
    fi
    rm -rf "$stage"
}
trap cleanup EXIT
ditto "build/Capshe.app" "$stage/Capshe.app"
codesign --verify --deep --strict "$stage/Capshe.app"

if pids="$(installed_pid)"; then
    echo "==> Closing the installed copy"
    while read -r pid; do kill "$pid"; done <<< "$pids"
    for ((i=0; i<50; i++)); do
        installed_pid >/dev/null || break
        sleep 0.1
    done
    if installed_pid >/dev/null; then
        echo "The installed Capshe is still running, keeping the current installation" >&2
        exit 1
    fi
fi

echo "==> Installing $installed"
if [[ -e "$installed" ]]; then mv "$installed" "$stage/previous.app"; fi
mv "$stage/Capshe.app" "$installed"
lsregister="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
if [[ -x "$lsregister" ]]; then "$lsregister" -f "$installed" || true; fi
open -n "$installed"

for ((i=0; i<50; i++)); do
    if pid="$(installed_pid)"; then
        echo "==> $installed started (PID $pid)"
        exit 0
    fi
    sleep 0.1
done
echo "$installed did not start within 5 seconds" >&2
exit 1
