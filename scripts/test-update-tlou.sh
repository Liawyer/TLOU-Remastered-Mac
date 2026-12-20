#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Real filesystem/patch/manifest tests; no simulated successful Mac build.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
# The production functions can be sourced without entering the Mac-specific main.
source "$ROOT/update_tlou.sh"
# ROOT is reset by the source; keep the fixture outside the source checkout.
BUILD="$WORK/existing build"
# The default output must depend on the release version, not the old folder name.
for old in TLOU_Mac_Build TLOU_Mac_Build_Updated "renamed build" TLOU_Mac_Build_v2; do
    [ "$(default_output "$WORK/$old")" = "$WORK/TLOU_Mac_Build_v2" ]
done
echo "PASS versioned default output paths"
mkdir -p "$BUILD/runtime/modules" "$BUILD/eboot.app/Contents/"{MacOS,Frameworks,SharedSupport}
for module in libScePad libSceMouse libSceVideoOut libSceSystemService; do
    cp -R "$ROOT/pkg/runtime/modules/$module" "$BUILD/runtime/modules/"
done
cp -R "$ROOT/pkg/runtime/core" "$BUILD/runtime/"
# The valid old fixture is made from the real repository runtime by reversing the actual patch.
git -C "$BUILD" apply --reverse "$PATCH"
# These fixtures only exercise shape/existence checks, not a linker or game.
touch "$BUILD/eboot.app/Contents/MacOS/eboot" "$BUILD/eboot.app/Contents/Info.plist"
touch "$BUILD/code_000.o" "$BUILD/code_000_reg.o" "$BUILD/main.o"
for target in "${TARGETS[@]}"; do
    if [ "$target" != "$MOUSE_OBJ" ]; then touch "$BUILD/$target"; fi
done
cat > "$BUILD/build.ninja" <<'NINJA'
rule compile_c
  command = clang -c $in -o $out
rule compile_m
  command = clang -fobjc-arc -c $in -o $out
rule link_bin
  command = clang $in -o $out
build runtime/modules/libScePad/ps4_pad.o: compile_m runtime/modules/libScePad/ps4_pad.m
build runtime/modules/libSceMouse/ps4_mouse.o: compile_c runtime/modules/libSceMouse/ps4_mouse.c
build runtime/modules/libSceVideoOut/ps4_metal_screen.o: compile_m runtime/modules/libSceVideoOut/ps4_metal_screen.m
build runtime/core/ps4_settings_file.o: compile_c runtime/core/ps4_settings_file.c
build runtime/modules/libSceSystemService/ps4_settings.o: compile_m runtime/modules/libSceSystemService/ps4_settings.m
build runtime/modules/libSceSystemService/ps4_settings_text.o: compile_c runtime/modules/libSceSystemService/ps4_settings_text.c
build ps4_app: link_bin main.o code_000.o code_000_reg.o runtime/modules/libScePad/ps4_pad.o runtime/modules/libSceMouse/ps4_mouse.o runtime/modules/libSceVideoOut/ps4_metal_screen.o runtime/core/ps4_settings_file.o runtime/modules/libSceSystemService/ps4_settings.o runtime/modules/libSceSystemService/ps4_settings_text.o | /path/to/static.a
default ps4_app
NINJA

must_fail() {
    local label="$1" expected="$2"; shift 2
    if "$@" > "$WORK/error.log" 2>&1; then
        echo "FAIL: $label unexpectedly succeeded"; exit 1
    fi
    grep -F "$expected" "$WORK/error.log" >/dev/null || { cat "$WORK/error.log"; exit 1; }
    echo "PASS $label"
}

before="$(git hash-object "$BUILD/build.ninja" "$BUILD/runtime/modules/libScePad/ps4_pad.m")"
out="$(bash "$ROOT/update_tlou.sh" --check "$BUILD")"
grep -F 'Runtime mouse patch: pending' <<< "$out" >/dev/null
[ "$before" = "$(git hash-object "$BUILD/build.ninja" "$BUILD/runtime/modules/libScePad/ps4_pad.m")" ]
echo "PASS read-only compatibility check"

mv "$BUILD/code_000.o" "$WORK/removed.o"
must_fail 'missing game object' 'Missing or linked file:' bash "$ROOT/update_tlou.sh" --check "$BUILD"
mv "$WORK/removed.o" "$BUILD/code_000.o"
ln -s "$BUILD/runtime/modules/libScePad/ps4_pad.m" "$BUILD/runtime/unsafe"
must_fail 'runtime symlink' 'Runtime contains a symlink:' bash "$ROOT/update_tlou.sh" --check "$BUILD"
rm "$BUILD/runtime/unsafe"

# Modify a patch hunk context without touching any actual user files.
cp "$BUILD/runtime/modules/libSceMouse/ps4_mouse.c" "$WORK/mouse-save"
sed 's/bool ps4_mouse_host_enabled(void)/bool incompatible_mouse_function(void)/' "$WORK/mouse-save" > "$BUILD/runtime/modules/libSceMouse/ps4_mouse.c"
must_fail 'incompatible runtime' 'Runtime version does not match' bash "$ROOT/update_tlou.sh" --check "$BUILD"
cp "$WORK/mouse-save" "$BUILD/runtime/modules/libSceMouse/ps4_mouse.c"

git -C "$BUILD" apply "$PATCH"
[ "$(patch_state "$BUILD")" = applied ]
echo "PASS apply actual runtime patch and detect applied state"

cp "$BUILD/build.ninja" "$WORK/orig.ninja"
update_manifest "$BUILD/build.ninja"
grep -F "$MOUSE_OBJ: compile_c $MOUSE_SRC" "$BUILD/build.ninja" >/dev/null
grep -F ' | /path/to/static.a' "$BUILD/build.ninja" >/dev/null
verify_graph "$BUILD" applied
hash="$(git hash-object "$BUILD/build.ninja")"
update_manifest "$BUILD/build.ninja"
[ "$hash" = "$(git hash-object "$BUILD/build.ninja")" ]
echo "PASS Ninja update and idempotence"
out="$(bash "$ROOT/update_tlou.sh" --check "$BUILD")"
grep -F 'Runtime mouse patch: applied' <<< "$out" >/dev/null
echo "PASS already patched build"

# A v1 build must be recognised even after its original patch no longer reverses
# against the new runtime. Applying v2 produces precisely the current baseline.
git -C "$BUILD" apply --reverse "$PATCH_V2"
[ "$(patch_state "$BUILD")" = legacy ]
out="$(bash "$ROOT/update_tlou.sh" --check "$BUILD")"
grep -F 'Runtime mouse patch: legacy' <<< "$out" >/dev/null
git -C "$BUILD" apply "$PATCH_V2"
[ "$(patch_state "$BUILD")" = applied ]
echo "PASS upgrade from existing mouse build"

cp "$BUILD/build.ninja" "$WORK/good.ninja"
sed "s@link_bin $MOUSE_OBJ @link_bin $MOUSE_OBJ $MOUSE_OBJ @" "$WORK/good.ninja" > "$BUILD/build.ninja"
must_fail 'duplicate linker input' 'Duplicate mouse object' bash "$ROOT/update_tlou.sh" --check "$BUILD"
cp "$WORK/good.ninja" "$BUILD/build.ninja"
sed 's@^build ps4_app: link_bin @build wrong_target: link_bin @' "$WORK/good.ninja" > "$BUILD/build.ninja"
must_fail 'unsupported link target' 'Unsupported Ninja link target' bash "$ROOT/update_tlou.sh" --check "$BUILD"

echo "All updater preflight/manifest tests passed. macOS compilation/signing not exercised."
