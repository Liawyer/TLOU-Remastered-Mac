#!/bin/bash
# build_tlou.sh - one-command helper for beginners.
# It checks your Mac, builds the PS4Recomp tool, and builds your own copy of the game as an app
# (Steps 5 to 7 of the README). Do Steps 1 to 4 of the README first.
#
# How to run it (from inside this folder):   bash build_tlou.sh
# Optional:  bash build_tlou.sh "/path/to/your/game/folder"

set -eu
set -o pipefail
trap 'printf "\nSomething went wrong. Read the red/last lines above, then see the Troubleshooting section of the README\n" >&2' ERR

cd "$(cd "$(dirname "$0")" && pwd)"

OUT="$HOME/Downloads/TLOU_Mac_Build"
DEFAULT_GAME="$HOME/Downloads/TLOU_Decrypted/CUSA00552"
MIN_GO="1.27.1"

say()  { printf '\n== %s ==\n' "$1"; }
ok()   { printf '   OK: %s\n' "$1"; }
fail() { printf '\nSTOP: %s\n' "$1" >&2; exit 1; }
ask()  { local a; read -r -p "$1 [y/N] " a; case "$a" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac; }

# true if the installed Go is at least 1.27.1
go_ok() {
  local v major minor patch
  v="$(go version | sed -E 's/.*go([0-9]+)\.([0-9]+)(\.([0-9]+))?.*/\1 \2 \4/')"
  # shellcheck disable=SC2086
  set -- $v
  major="${1:-0}"; minor="${2:-0}"; patch="${3:-0}"
  case "$major$minor$patch" in *[!0-9]*) return 1 ;; esac
  [ "$major" -gt 1 ] && return 0
  [ "$major" -lt 1 ] && return 1
  [ "$minor" -gt 27 ] && return 0
  [ "$minor" -lt 27 ] && return 1
  [ "$patch" -ge 1 ]
}

# turns what Terminal gives you when you drag a folder in ("My\ Folder ") into a normal path
clean_path() {
  local p="$1"
  p="${p#"${p%%[![:space:]]*}"}"    # leading spaces
  p="${p%"${p##*[![:space:]]}"}"    # trailing spaces
  p="${p//\\ / }"                    # "\ " -> " "
  p="${p#\'}"; p="${p%\'}"           # quotes
  p="${p#\"}"; p="${p%\"}"
  case "$p" in "~"*) p="$HOME${p#\~}" ;; esac
  printf '%s' "$p"
}

say "Step 1 of 4: checking your Mac"
[ "$(uname -s)" = "Darwin" ] || fail "This only works on a Mac."
[ "$(uname -m)" = "arm64" ]  || fail "This needs a Mac with an Apple chip (M1, M2, M3, M4...). Intel Macs do not work."
ok "Apple Silicon Mac"
xcode-select -p >/dev/null 2>&1 || fail "Apple's developer tools are missing. Run:  xcode-select --install   then run this script again."
ok "Apple developer tools"
command -v brew >/dev/null 2>&1 || fail "Homebrew is missing. Install it from https://brew.sh (see Step 1 of the README), close and reopen Terminal, then run this script again."
ok "Homebrew"

MISSING=""
for p in cmake ninja freetype ffmpeg; do
  brew list --formula "$p" >/dev/null 2>&1 || MISSING="$MISSING $p"
done
command -v go >/dev/null 2>&1 || MISSING="$MISSING go"
if [ -n "$MISSING" ]; then
  echo "   These tools are missing:$MISSING"
  ask "   Install them now with Homebrew?" || fail "Please run:  brew install$MISSING   then run this script again."
  # shellcheck disable=SC2086
  brew install $MISSING
fi
if ! go_ok; then
  echo "   Your Go version is too old (need $MIN_GO or newer): $(go version)"
  ask "   Update Go now with Homebrew?" || fail "Please run:  brew upgrade go   then run this script again."
  brew upgrade go || brew install go
  go_ok || fail "Go is still older than $MIN_GO. Check the Troubleshooting section of the README."
fi
ok "Go $(go version | sed -E 's/.*go([0-9.]+).*/\1/')"
ok "cmake, ninja, freetype, ffmpeg"

say "Step 2 of 4: where is your game?"
GAME_DIR="${1:-}"
if [ -z "$GAME_DIR" ] && [ -d "$DEFAULT_GAME" ]; then
  GAME_DIR="$DEFAULT_GAME"
  echo "   Using the game folder from Step 4: $GAME_DIR"
fi
if [ -z "$GAME_DIR" ]; then
  echo "   Drag the folder that contains your game's files (the one with eboot.bin inside)"
  echo "   into this Terminal window, then press Enter."
  read -r -p "   Game folder: " GAME_DIR
fi
GAME_DIR="$(clean_path "$GAME_DIR")"
[ -d "$GAME_DIR" ] || fail "I can't find a folder called: $GAME_DIR"
FOUND="$(find "$GAME_DIR" -maxdepth 3 -name eboot.bin 2>/dev/null | head -1 || true)"
[ -n "$FOUND" ] || fail "There is no eboot.bin inside that folder. Pick the folder that contains it."
ok "found $FOUND"

say "Step 3 of 4: building the tool (the first time this can take 10 to 30 minutes)"
./scripts/build.sh

say "Step 4 of 4: building your game app (this can take a while too)"
./bin/ps4-recomp build "$GAME_DIR" -o "$OUT" --standalone

APP="$(find "$OUT" -maxdepth 1 -name '*.app' 2>/dev/null | head -1 || true)"
echo
echo "All done!"
if [ -n "$APP" ]; then
  echo "Your game is here: $APP"
  echo "Double-click it to play. Controls and tips are in the Playing section of the README."
  open -R "$APP" 2>/dev/null || true
else
  echo "The build finished, but I could not find the app. Look inside: $OUT"
fi
