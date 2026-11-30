#!/usr/bin/env bash
# Builds Chop Chop Home for itch.io, checking everything first.
#
#   tools/release.sh           checks, then exports Windows, Linux, macOS and
#                              Web builds and zips each one into build/itch/
#   tools/release.sh --push    the same, then uploads every zip to itch.io with
#                              butler (set ITCH_TARGET=your-name/chop-chop-home)
#
# Nothing is packaged unless every check passes:
#   1. every script compiles and every level of the campaign loads and plays
#      (tools/verify.tscn), with no script errors in the log;
#   2. the network self-test (the game's own --net-check) proves rooms work:
#      a real host and real clients, in this process and in a second copy of
#      the game, handshake, trade messages, and turn away a fifth player.
#
# Needs Godot 4.7 on PATH as `godot` (or GODOT=/path/to/godot), its export
# templates (Editor > Manage Export Templates), and python3 for zipping.
set -euo pipefail

cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
OUT=build
ITCH=$OUT/itch
VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
VERSION=${VERSION:-dev}
PUSH=0
[[ ${1:-} == "--push" ]] && PUSH=1

say() { printf '\n== %s\n' "$*"; }
fail() { printf '\nRELEASE STOPPED: %s\n' "$*" >&2; exit 1; }

say "Chop Chop Home $VERSION"
"$GODOT" --version >/dev/null 2>&1 || fail "godot not found (set GODOT=/path/to/godot)"

say "Importing"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

say "Checking every script and every level"
mkdir -p "$OUT"
touch "$OUT/.gdignore"  # Godot leaves the builds alone
if ! timeout 600 "$GODOT" --headless --path . res://tools/verify.tscn >"$OUT/verify.log" 2>&1; then
	grep -E "VERIFY|SCRIPT ERROR|Parse Error" "$OUT/verify.log" || true
	fail "the game check failed (full log: $OUT/verify.log)"
fi
grep -E "^VERIFY" "$OUT/verify.log"
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" "$OUT/verify.log"; then
	grep -E -A2 "SCRIPT ERROR|Parse Error|Failed to load script" "$OUT/verify.log"
	fail "script errors while playing (full log: $OUT/verify.log)"
fi

say "Network self-test"
if ! timeout 300 "$GODOT" --headless --path . -- --net-check >"$OUT/net-check.log" 2>&1; then
	cat "$OUT/net-check.log"
	fail "the network self-test failed (full log: $OUT/net-check.log)"
fi
grep -vE "^(Godot Engine|WARNING: .*leaked|ERROR: .*still in use|[[:space:]]+at: |$)" "$OUT/net-check.log" || true

say "Exporting"
rm -rf "$OUT/windows" "$OUT/linux" "$OUT/macos" "$OUT/web" "$ITCH"
mkdir -p "$OUT/windows" "$OUT/linux" "$OUT/macos" "$OUT/web" "$ITCH"
export_one() {
	local preset=$1 path=$2
	if ! "$GODOT" --headless --path . --export-release "$preset" "$path" >"$OUT/export-$preset.log" 2>&1 || [[ ! -s $path ]]; then
		grep -iE "error" "$OUT/export-$preset.log" | grep -v Storing || true
		fail "export for $preset failed (log: $OUT/export-$preset.log)"
	fi
	echo "   $preset -> $path"
}
export_one "Windows" "$OUT/windows/ChopChopHome.exe"
export_one "Linux" "$OUT/linux/ChopChopHome.x86_64"
export_one "macOS" "$OUT/macos/ChopChopHome.zip"
export_one "Web" "$OUT/web/index.html"

say "Packaging for itch.io"
python3 - "$OUT" "$ITCH" "$VERSION" <<'PY'
import os, shutil, sys, zipfile
out, itch, version = sys.argv[1:4]

def pack(src_dir, zip_path, executables=()):
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
        for root, _, files in os.walk(src_dir):
            for name in sorted(files):
                full = os.path.join(root, name)
                rel = os.path.relpath(full, src_dir)
                info = zipfile.ZipInfo.from_file(full, rel)
                mode = 0o755 if name in executables else 0o644
                info.external_attr = (0o100000 | mode) << 16
                info.compress_type = zipfile.ZIP_DEFLATED
                with open(full, "rb") as f:
                    z.writestr(info, f.read())
    print("   %s (%.1f MB)" % (zip_path, os.path.getsize(zip_path) / 1e6))

pack(os.path.join(out, "windows"), os.path.join(itch, "chop-chop-home-windows.zip"))
pack(os.path.join(out, "linux"), os.path.join(itch, "chop-chop-home-linux.zip"), {"ChopChopHome.x86_64"})
shutil.copy(os.path.join(out, "macos", "ChopChopHome.zip"), os.path.join(itch, "chop-chop-home-macos.zip"))
print("   %s" % os.path.join(itch, "chop-chop-home-macos.zip"))
pack(os.path.join(out, "web"), os.path.join(itch, "chop-chop-home-web.zip"))
PY

if [[ $PUSH == 1 ]]; then
	say "Uploading with butler"
	command -v butler >/dev/null || fail "butler not found (https://itch.io/docs/butler/)"
	[[ -n ${ITCH_TARGET:-} ]] || fail "set ITCH_TARGET=your-itch-name/your-game-slug"
	butler push "$ITCH/chop-chop-home-windows.zip" "$ITCH_TARGET:windows" --userversion "$VERSION"
	butler push "$ITCH/chop-chop-home-linux.zip" "$ITCH_TARGET:linux" --userversion "$VERSION"
	butler push "$ITCH/chop-chop-home-macos.zip" "$ITCH_TARGET:mac" --userversion "$VERSION"
	butler push "$ITCH/chop-chop-home-web.zip" "$ITCH_TARGET:html5" --userversion "$VERSION"
fi

say "Ready: upload the zips in $ITCH (see README, Publishing on itch.io)"
