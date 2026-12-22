#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Incremental update for retained PS4Recomp build directories, not standalone app bundles.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BUILD_VERSION=v2
DEFAULT_BUILD_NAME="TLOU_Mac_Build_${BUILD_VERSION}"
PATCH_V1="$ROOT/scripts/updates/0001-mouse-pad.patch"
PATCH_V2="$ROOT/scripts/updates/0002-mouse-default.patch"
PATCH="$ROOT/scripts/updates/mouse-pad-current.patch"
MOUSE_OBJ=runtime/modules/libScePad/ps4_pad_mouse.o
MOUSE_SRC=runtime/modules/libScePad/ps4_pad_mouse.c
TARGETS=(runtime/modules/libScePad/ps4_pad.o "$MOUSE_OBJ"
         runtime/modules/libSceMouse/ps4_mouse.o runtime/modules/libSceVideoOut/ps4_metal_screen.o
         runtime/core/ps4_settings_file.o runtime/modules/libSceSystemService/ps4_settings.o
         runtime/modules/libSceSystemService/ps4_settings_text.o)

say() { printf '\n== %s ==\n' "$*"; }
fail() { printf '\nSTOP: %s\n' "$*" >&2; exit 1; }
usage() {
    cat <<HELP
Update a retained TLOU build without the original PKG or decrypted game.
Currently supports the experimental keyboard/mouse runtime and settings update.

Usage:
  bash update_tlou.sh [build-directory] [new-output-directory]
  bash update_tlou.sh --check [build-directory]

Default build: ~/Downloads/TLOU_Mac_Build (or choose a directory if absent).
Default output: a new sibling directory named $DEFAULT_BUILD_NAME.
--check checks layout, patch compatibility and retained link inputs; it does
not compile or verify that a Mac can link the result. The original is untouched.
The updater never deletes an existing directory or downloads dependencies.
HELP
}

# Accept the path as an argument, or paste/drag an unquoted Finder path at the prompt.
choose_build() {
    if [ "$#" -gt 0 ]; then
        printf '%s\n' "$1"
    elif [ -d "$HOME/Downloads/TLOU_Mac_Build" ]; then
        printf '%s\n' "$HOME/Downloads/TLOU_Mac_Build"
    else
        local p
        printf 'Enter the full path of your existing build folder (not eboot.app): ' >&2
        IFS= read -r p || fail "No build folder provided."
        # Finder may paste shell-escaped spaces or surround the path in quotes.
        p="${p% }"
        p="${p#\"}"; p="${p%\"}"; p="${p#\'}"; p="${p%\'}"
        p="${p//\\ / }"
        case "$p" in "~/"*) p="$HOME/${p#\~/}";; esac
        printf '%s\n' "$p"
    fi
}

default_output() {
    printf '%s/%s\n' "$(dirname "$1")" "$DEFAULT_BUILD_NAME"
}

require_regular() {
    [ -f "$1" ] && [ ! -L "$1" ] || fail "Missing or linked file: $1"
}
require_dir() {
    [ -d "$1" ] && [ ! -L "$1" ] || fail "Missing or linked directory: $1"
}

# Check the known Ninja graph. Only explicit object inputs are used for relinking;
# implicit static libraries remain in the original linker flags and must exist there.
link_inputs() {
    awk '
        /^build ps4_app: link_bin / {
            count++
            for (i=4; i<=NF && $i!="|" && $i!="||"; i++) print $i
        }
        END { if (count!=1) exit 1 }
    ' "$1"
}
verify_graph() {
    local dir="$1" state="$2" inputs p game_count=0 mouse_count=0 target rule
    inputs="$(link_inputs "$dir/build.ninja")" || fail "Unsupported Ninja link target; expected exactly one ps4_app link rule."
    [ -n "$inputs" ] || fail "No linker inputs found."
    while IFS= read -r p; do
        # The supported generator uses relative object paths, not shell/Ninja-escaped names.
        case "$p" in
            /*|../*|*/../*|*/..|*'$'*|*':'*) fail "Unsupported object path in build.ninja: $p";;
            *.o) ;;
            *) fail "Unexpected linker input: $p";;
        esac
        if [ "$p" = "$MOUSE_OBJ" ]; then
            mouse_count=$((mouse_count+1))
        else
            require_regular "$dir/$p"
        fi
        case "$p" in code_*.o) game_count=$((game_count+1));; esac
    done <<< "$inputs"
    [ "$game_count" -gt 0 ] || fail "No recompiled game objects found; an app alone cannot be updated."
    [ "$mouse_count" -le 1 ] || fail "Duplicate mouse object in link rule."
    # All pre-existing changed runtime files must have exactly the expected compile edges.
    for target in "${TARGETS[@]}"; do
        if [ "$target" = "$MOUSE_OBJ" ]; then continue; fi
        case "$target" in
            */ps4_mouse.o|*/ps4_settings_file.o|*/ps4_settings_text.o) rule="compile_c ${target%.o}.c";;
            *) rule="compile_m ${target%.o}.m";;
        esac
        [ "$(grep -Fxc "build $target: $rule" "$dir/build.ninja" || true)" = 1 ] ||
            fail "Unsupported compile rule for $target."
        grep -Fx "$target" <<< "$inputs" >/dev/null || fail "Missing link input for $target."
    done
    if [ "$mouse_count" = 1 ]; then
        [ "$(grep -Fxc "build $MOUSE_OBJ: compile_c $MOUSE_SRC" "$dir/build.ninja" || true)" = 1 ] ||
            fail "Mouse compile edge is missing or duplicated."
        [ "$state" = applied ] || [ "$state" = legacy ] || fail "Ninja and runtime are inconsistent (partially updated build)."
    else
        if grep -F "build $MOUSE_OBJ:" "$dir/build.ninja" >/dev/null; then
            fail "Mouse object exists in the graph but is not linked."
        fi
    fi
    printf 'Found %s retained game object files.\n' "$game_count"
}

patch_state() {
    local dir="$1" p
    for p in "$PATCH" "$PATCH_V1" "$PATCH_V2"; do require_regular "$p"; done
    # Git apply in a subdirectory of a checkout may ignore paths outside its prefix.
    # A retained build should be separate from the source checkout.
    if git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        fail "The build must be outside a Git checkout. Move/copy it to a separate folder first."
    fi
    if git -C "$dir" apply --check "$PATCH" >/dev/null 2>&1; then
        printf 'pending\n'
    elif git -C "$dir" apply --reverse --check "$PATCH" >/dev/null 2>&1; then
        printf 'applied\n'
    elif git -C "$dir" apply --reverse --check "$PATCH_V1" >/dev/null 2>&1 &&
         git -C "$dir" apply --check "$PATCH_V2" >/dev/null 2>&1; then
        printf 'legacy\n'
    else
        git -C "$dir" apply --check "$PATCH" >&2 || true
        fail "Runtime version does not match this update. Do not force the patch; keep your old build."
    fi
}

preflight() {
    local dir="$1" state links p
    require_regular "$dir/build.ninja"
    require_dir "$dir/runtime"
    require_dir "$dir/eboot.app"
    require_dir "$dir/eboot.app/Contents"
    require_dir "$dir/eboot.app/Contents/MacOS"
    require_dir "$dir/eboot.app/Contents/Frameworks"
    require_dir "$dir/eboot.app/Contents/SharedSupport"
    require_regular "$dir/eboot.app/Contents/MacOS/eboot"
    require_regular "$dir/eboot.app/Contents/Info.plist"
    # No runtime or output symlinks: a cloned symlink could redirect writes to the original.
    links="$(find "$dir/runtime" -type l -print -quit)"
    [ -z "$links" ] || fail "Runtime contains a symlink: $links"
    for p in ps4_app .ninja_log .ninja_deps; do
        [ ! -L "$dir/$p" ] || fail "Linked build output: $p"
    done
    state="$(patch_state "$dir")" || exit 1
    verify_graph "$dir" "$state" >&2
    printf '%s\n' "$state"
}

# Add the new compile edge and exactly one explicit link input, preserving existing
# objects, implicit libraries and compiler/linker flags. Works on already-patched graphs.
update_manifest() {
    local manifest="$1" temp
    temp="$(mktemp "$manifest.XXXXXX")"
    awk -v obj="$MOUSE_OBJ" -v src="$MOUSE_SRC" '
        /^build / && $2==obj":" { edge++ }
        /^build ps4_app: link_bin / {
            links++
            has=0
            for (i=4; i<=NF && $i!="|" && $i!="||"; i++) if ($i==obj) has++
            if (has>1) exit 1
            if (!has) {
                print "build " obj ": compile_c " src
                sub(/^build ps4_app: link_bin /, "build ps4_app: link_bin " obj " ")
                added=1
            }
        }
        { print }
        END { if (links!=1 || edge+added!=1) exit 1 }
    ' "$manifest" > "$temp" || fail "Could not update Ninja graph."
    mv "$temp" "$manifest"
}

main() {
    local check=0 src dst parent state link app bin dep base raw_deps p tmp
    case "${1:-}" in -h|--help) usage; return;; --check) check=1; shift;; esac
    [ "$#" -le 2 ] || { usage; exit 2; }
    [ "$check" = 0 ] || [ "$#" -le 1 ] || fail "--check does not take an output directory."
    if [ "$check" = 0 ]; then
        [ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] ||
            fail "The updater requires an Apple Silicon Mac."
        for tool in git ninja clang xcode-select codesign otool install_name_tool perl; do
            command -v "$tool" >/dev/null || fail "Missing $tool. Complete the README prerequisites."
        done
        xcode-select -p >/dev/null 2>&1 || fail "Apple developer tools are missing."
    else
        command -v git >/dev/null || fail "Git is required for compatibility checks."
    fi
    src="$(choose_build "$@")" || exit 1
    [ -d "$src" ] || fail "Build directory not found: $src"
    src="$(cd "$src" && pwd -P)"
    say "Checking the existing build"
    state="$(preflight "$src")" || exit 1
    printf 'Runtime mouse patch: %s\n' "$state"
    if [ "$check" = 1 ]; then
        echo "Compatibility checks passed. No files were modified. Actual linking is not tested."
        return
    fi

    dst="${2:-$(default_output "$src")}"
    parent="$(dirname "$dst")"
    [ -d "$parent" ] || fail "Output parent directory does not exist: $parent"
    dst="$(cd "$parent" && pwd -P)/$(basename "$dst")"
    case "$dst/" in "$src/"*) fail "Output must be outside the original build.";; esac
    [ ! -e "$dst" ] && [ ! -L "$dst" ] || fail "Output already exists: $dst. Choose a different name."

    say "Copying to $dst"
    echo "APFS clones share disk blocks where available; other file systems may need a full copy."
    cp -cRp "$src" "$dst"
    # A failure leaves the separate directory for diagnosis, never changes the source.
    [ "$(preflight "$dst")" = "$state" ] || fail "Copied runtime failed validation."
    cd "$dst"
    if [ "$state" = pending ]; then
        git apply "$PATCH"
    elif [ "$state" = legacy ]; then
        git apply "$PATCH_V2"
    fi
    [ "$(patch_state "$dst")" = applied ] || fail "Copied patch did not verify."
    # Rewrite references to the original build only in the copied manifest. Standard
    # generated build rules use relative object paths. Keep original third-party flags.
    tmp="$(mktemp build.ninja.XXXXXX)"
    SRC="$src" DST="$dst" perl -pe 's/\Q$ENV{SRC}\E/$ENV{DST}/g' build.ninja > "$tmp"
    mv "$tmp" build.ninja
    update_manifest build.ninja
    verify_graph "$dst" applied

    if [ "${TLOU_TEST_COPY:-0}" = 1 ]; then
        prepare_probe "$dst" "$src"
    fi
    say "Compiling ${#TARGETS[@]} runtime objects"
    # Force these seven objects to be rebuilt even if the copied Ninja log says
    # they are current. Do not remove any retained game object.
    rm -f -- "${TARGETS[@]}"
    ninja -v "${TARGETS[@]}"
    for p in "${TARGETS[@]}"; do require_regular "$p"; done

    say "Relinking your existing game objects (no game recompilation)"
    # Ninja -t commands expands the known graph but does not run the game compile
    # commands. Execute only its final link command, retaining the original flags.
    link="$(ninja -t commands ps4_app | tail -n 1)"
    case "$link" in
        clang\ *" -o ps4_app") bash -c "$link";;
        *) fail "Unexpected linker command. Original app remains unchanged.";;
    esac
    require_regular ps4_app

    say "Packaging and signing the updated app"
    app="$dst/eboot.app"
    bin="$app/Contents/MacOS/eboot"
    require_regular "$bin"
    cp ps4_app "$bin"
    chmod +x "$bin"
    # Restore the bundled library references used by the original PS4Recomp app.
    raw_deps="$(otool -L "$bin")"
    while IFS= read -r dep; do
        [ -n "$dep" ] || continue
        base="$(basename "$dep")"
        if [ -f "$app/Contents/Frameworks/$base" ] && [ "$dep" != "@rpath/$base" ]; then
            install_name_tool -change "$dep" "@rpath/$base" "$bin"
        fi
    done < <(printf '%s\n' "$raw_deps" | tail -n +2 | awk '{print $1}')
    if ! otool -l "$bin" | grep -F 'path @executable_path/../Frameworks' >/dev/null; then
        install_name_tool -add_rpath '@executable_path/../Frameworks' "$bin"
    fi
    codesign --force --sign - "$bin"
    codesign --force --sign - "$app"
    codesign --verify "$app"

    if [ "${TLOU_TEST_COPY:-0}" = 1 ]; then
        say "Test copy signed at $dst. Launch only through test_720p.sh for isolated saves."
        return 0
    fi
    say "Update $BUILD_VERSION built and signed"
    printf 'Original app (unchanged): %s/eboot.app\n' "$src"
    printf 'Updated app: %s\n' "$app"
    echo "Test it before deleting anything. Both builds share your existing PS4Recomp saves."
    echo "Double-click eboot.app. Mouse controls are enabled by default; change them in Command+, Settings."
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    main "$@"
fi
