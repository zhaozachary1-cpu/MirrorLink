#!/bin/zsh
set -euo pipefail
ROOT_DIR="${0:A:h:h}"
SDL_INCLUDE="$ROOT_DIR/work/native-runtime/install/$(uname -m)/include"
[[ -f "$SDL_INCLUDE/SDL3/SDL.h" ]] || { print -u2 'Run script/build_scrcpy.sh first to prepare the pinned SDL headers.'; exit 2; }
CHECK_DIR="$(mktemp -d "$ROOT_DIR/work/tmp/native-toolbar-checks.XXXXXX")"
cp "$ROOT_DIR/vendor/mirror-window/MirrorWindowToolbar.h" "$CHECK_DIR/mirrorlink_toolbar.h"
clang -fobjc-arc -fblocks -Wno-deprecated-declarations -framework Cocoa -framework Network \
  -framework CoreImage -framework CoreVideo -framework ImageIO -framework SystemConfiguration \
  -I "$CHECK_DIR" -I "$SDL_INCLUDE" "$ROOT_DIR/script/native_toolbar_checks.m" \
  "$ROOT_DIR/vendor/mirror-window/MirrorBrowserShare.m" "$ROOT_DIR/vendor/mirror-window/MirrorShareFrame.m" \
  -L "${SDL_INCLUDE:h}/lib" -lavutil -o "$CHECK_DIR/checks"
"$CHECK_DIR/checks"
clang -fobjc-arc -fblocks -framework Cocoa -framework Network -framework CoreImage -framework CoreVideo \
  -framework ImageIO -framework SystemConfiguration -I "$SDL_INCLUDE" \
  "$ROOT_DIR/script/browser_share_checks.m" "$ROOT_DIR/vendor/mirror-window/MirrorShareFrame.m" \
  -L "${SDL_INCLUDE:h}/lib" -lavutil -o "$CHECK_DIR/browser-checks"
"$CHECK_DIR/browser-checks"
