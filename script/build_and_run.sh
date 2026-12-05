#!/bin/zsh
set -euo pipefail

ROOT_DIR="${0:A:h:h}"
CONFIGURATION="release"
VERIFY=0
SHOW_LOGS=0
LAUNCH=1
# Resolve all default outputs from this checkout, including after relocation.
# Keep the checkout outside File Provider-synced Documents/Desktop folders.
OUTPUT_DIR="${MIRRORLINK_OUTPUT_DIR:-$ROOT_DIR/artifacts/Builds}"

while (( $# > 0 )); do
  argument="$1"
  shift
  case "$argument" in
    --debug) CONFIGURATION="debug" ;;
    --verify) VERIFY=1 ;;
    --logs) SHOW_LOGS=1 ;;
    --no-launch) LAUNCH=0 ;;
    --output-dir)
      if (( $# == 0 )); then
        print -u2 "--output-dir 需要一个目录路径。"
        exit 2
      fi
      OUTPUT_DIR="$1"
      shift
      ;;
    *) print -u2 "未知参数：$argument"; exit 2 ;;
  esac
done

# Resolve caller-supplied relative paths before changing the working directory.
OUTPUT_DIR="${OUTPUT_DIR:A}"
cd "$ROOT_DIR"

BUILD_ID="$(date -u +%Y%m%d-%H%M%S)"
if [[ "$CONFIGURATION" == "release" ]]; then
  CONFIGURATION_DIR="Release"
else
  CONFIGURATION_DIR="Debug"
fi
SCRATCH_ARM="$ROOT_DIR/.build-mirrorlink-arm64"
SCRATCH_X86="$ROOT_DIR/.build-mirrorlink-x86_64"
TEMP_BASE="$ROOT_DIR/work/tmp"
mkdir -p "$TEMP_BASE"
STAGE_DIR="$(mktemp -d "$TEMP_BASE/mirrorlink-stage.XXXXXX")"
cleanup_stage() {
  if [[ -n "${STAGE_DIR:-}" && -d "$STAGE_DIR" && ! -L "$STAGE_DIR" && "$STAGE_DIR" == "$TEMP_BASE"/mirrorlink-stage.* ]]; then
    rm -rf -- "$STAGE_DIR"
  fi
}
trap cleanup_stage EXIT
APP_DIR="$STAGE_DIR/MirrorLink.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
OUTPUT_APP="$OUTPUT_DIR/MirrorLink-$BUILD_ID.app"

mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$OUTPUT_DIR"

stop_previous_app() {
  local pids
  pids=(${(f)"$(pgrep -x MirrorLink 2>/dev/null || true)"})
  if (( ${#pids[@]} > 0 )); then
    echo "==> 停止上一个镜连进程"
    kill "${pids[@]}" 2>/dev/null || true
    for _ in {1..30}; do
      pgrep -x MirrorLink >/dev/null 2>&1 || return 0
      sleep 0.1
    done
    kill -9 "${pids[@]}" 2>/dev/null || true
  fi
}

echo "==> 编译 MirrorLink ($CONFIGURATION, arm64)"
swift build -c "$CONFIGURATION" --scratch-path "$SCRATCH_ARM" --triple arm64-apple-macos13 \
  --product MirrorLink

echo "==> 编译 MirrorLink ($CONFIGURATION, x86_64)"
swift build -c "$CONFIGURATION" --scratch-path "$SCRATCH_X86" --triple x86_64-apple-macos13 \
  --product MirrorLink

ARM_BINARY="$SCRATCH_ARM/out/Products/$CONFIGURATION_DIR/MirrorLink"
X86_BINARY="$SCRATCH_X86/out/Products/$CONFIGURATION_DIR/MirrorLink"
# Support both the Xcode-backed SwiftPM layout and the standard SwiftPM layout.
if [[ ! -x "$ARM_BINARY" ]]; then
  ARM_BINARY="$(swift build -c "$CONFIGURATION" --scratch-path "$SCRATCH_ARM" --triple arm64-apple-macos13 --show-bin-path)/MirrorLink"
fi
if [[ ! -x "$X86_BINARY" ]]; then
  X86_BINARY="$(swift build -c "$CONFIGURATION" --scratch-path "$SCRATCH_X86" --triple x86_64-apple-macos13 --show-bin-path)/MirrorLink"
fi
if [[ ! -x "$ARM_BINARY" || ! -x "$X86_BINARY" ]]; then
  print -u2 "SwiftPM 没有生成两个架构的可执行文件。"
  exit 1
fi

lipo -create "$ARM_BINARY" "$X86_BINARY" -output "$MACOS_DIR/MirrorLink"
chmod +x "$MACOS_DIR/MirrorLink"

if [[ "$CONFIGURATION" == "release" ]]; then
  echo "==> 移除发布版调试符号中的本机构建路径"
  # SwiftPM release executables retain linker debug records with absolute
  # source/object paths. Strip only those records from our staged executable,
  # before signing. Keep local/global symbols, Swift metadata and imports;
  # leave Debug builds and the upstream vendor binaries untouched.
  xcrun strip -S "$MACOS_DIR/MirrorLink"
  build_path_scan=0
  LC_ALL=C /usr/bin/grep -aFq -- "$ROOT_DIR/" "$MACOS_DIR/MirrorLink" || build_path_scan=$?
  if [[ "$build_path_scan" == "0" ]]; then
    print -u2 "发布版主程序仍包含本地项目路径，已停止打包。"
    exit 1
  elif [[ "$build_path_scan" != "1" ]]; then
    print -u2 "无法检查发布版主程序中的本地项目路径，已停止打包。"
    exit 1
  fi
fi

echo "==> 构建 scrcpy v4.1 与投屏窗口原生工具栏"
"$ROOT_DIR/script/build_scrcpy.sh"
ARM_TOOLS="$ROOT_DIR/vendor/scrcpy/arm64"
X86_TOOLS="$ROOT_DIR/vendor/scrcpy/x86_64"
PHONE_APP="$CONTENTS_DIR/Helpers/MirrorLinkWindow.app"
mkdir -p "$PHONE_APP/Contents/MacOS" "$PHONE_APP/Contents/Resources"
cp "$ROOT_DIR/vendor/mirror-window/Info.plist" "$PHONE_APP/Contents/Info.plist"
for version_key in CFBundleVersion CFBundleShortVersionString; do
  plutil -replace "$version_key" -string "$(plutil -extract "$version_key" raw "$ROOT_DIR/Sources/MirrorLinkApp/Resources/Info.plist")" "$PHONE_APP/Contents/Info.plist"
done
lipo -create "$ROOT_DIR/work/native-runtime/bin/scrcpy-arm64" "$ROOT_DIR/work/native-runtime/bin/scrcpy-x86_64" -output "$PHONE_APP/Contents/MacOS/scrcpy"
ln -s ../Helpers/MirrorLinkWindow.app/Contents/MacOS/scrcpy "$MACOS_DIR/scrcpy"
# Keep scrcpy's original vendor archives intact, but use the separately pinned
# Platform-Tools update. Native Bonjour replaces the mDNS driver, which was
# observed aborting on this Mac with both 37.0.0 and 37.0.1.
[[ "$(shasum -a 256 "$ROOT_DIR/vendor/platform-tools/adb" | cut -d ' ' -f1)" == 1811e253b21b12cbfda7201ebaf86c10e7ddcb5c606a7a81f7c82b4c429c2d3b ]] || {
  print -u2 'Pinned Platform-Tools ADB checksum mismatch'; exit 1
}
cp "$ROOT_DIR/vendor/platform-tools/adb" "$MACOS_DIR/adb"
cp "$ARM_TOOLS/scrcpy-server" "$RESOURCES_DIR/scrcpy-server"
cp "$ARM_TOOLS/scrcpy.png" "$RESOURCES_DIR/scrcpy.png"
cp "$ARM_TOOLS/disconnected.png" "$RESOURCES_DIR/disconnected.png"
cp "$ARM_TOOLS/LICENSE" "$RESOURCES_DIR/NOTICE-scrcpy.txt"
chmod +x "$MACOS_DIR/scrcpy" "$MACOS_DIR/adb"

cp "$ROOT_DIR/Sources/MirrorLinkApp/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
# Bundle resources explicitly: SwiftPM executables do not automatically embed
# localizations into our separately assembled .app. The same catalogs are used
# by Bundle.module during SwiftPM tests and Bundle.main after installation.
for language in en zh-Hans; do
  ditto "$ROOT_DIR/Sources/MirrorLinkApp/Resources/Localizations/$language.lproj" "$RESOURCES_DIR/$language.lproj"
  ditto "$RESOURCES_DIR/$language.lproj" "$PHONE_APP/Contents/Resources/$language.lproj"
done
cp "$ROOT_DIR/vendor/mirror-window/BrowserViewer.html" "$PHONE_APP/Contents/Resources/BrowserViewer.html"
cp "$ROOT_DIR/README.md" "$RESOURCES_DIR/README.md"
for notice in LICENSE NOTICE THIRD_PARTY_NOTICES.md; do
  cp "$ROOT_DIR/$notice" "$RESOURCES_DIR/$notice"
done
echo "==> 嵌入完整第三方许可与来源清单"
(cd "$ROOT_DIR/vendor/licenses" && shasum -a 256 -c SHA256SUMS.txt)
ditto "$ROOT_DIR/vendor/licenses" "$RESOURCES_DIR/ThirdPartyLicenses"
cp "$ROOT_DIR/vendor/third-party-sources.tsv" "$RESOURCES_DIR/ThirdPartyLicenses/third-party-sources.tsv"

echo "==> 嵌入 Sparkle 安全更新组件"
SPARKLE_ROOT="$SCRATCH_ARM/artifacts/sparkle/Sparkle"
SPARKLE_FRAMEWORK="$SPARKLE_ROOT/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
test -d "$SPARKLE_FRAMEWORK"
mkdir -p "$CONTENTS_DIR/Frameworks"
ditto "$SPARKLE_FRAMEWORK" "$CONTENTS_DIR/Frameworks/Sparkle.framework"
# A dependency cache copied from a synced folder can retain FinderInfo on
# nested .xpc/.app bundles. Clean only this metadata on our staged copy.
# Keep download quarantine, provenance, and all other attributes untouched.
xattr -dr com.apple.FinderInfo "$CONTENTS_DIR/Frameworks/Sparkle.framework" 2>/dev/null || true
cp "$SPARKLE_ROOT/LICENSE" "$RESOURCES_DIR/NOTICE-Sparkle.txt"

echo "==> 生成 MirrorLink 投屏图标"
ICON_SOURCE="$STAGE_DIR/MirrorLinkIcon.png"
swift "$ROOT_DIR/script/generate_icon.swift" --output "$ICON_SOURCE"

ICONSET_DIR="$STAGE_DIR/AppIcon.iconset"
mkdir -p "$ICONSET_DIR"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$ICON_SOURCE" --out "$ICONSET_DIR/icon_${size}x${size}.png" >/dev/null
  doubled=$((size * 2))
  sips -z "$doubled" "$doubled" "$ICON_SOURCE" --out "$ICONSET_DIR/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
cp "$RESOURCES_DIR/AppIcon.icns" "$PHONE_APP/Contents/Resources/AppIcon.icns"

echo "==> 为内置工具及完整应用包添加本地 ad-hoc 签名"
# Sign inside out, after every resource is in place. A linker signature on the
# main executable alone does not seal Info.plist, the icon, or bundled tools.
"$ROOT_DIR/script/sign_bundle.sh" "$APP_DIR" -

if [[ "$VERIFY" == "1" ]]; then
  echo "==> 校验应用包"
  file "$MACOS_DIR/MirrorLink" "$MACOS_DIR/scrcpy" "$MACOS_DIR/adb"
  lipo -info "$MACOS_DIR/MirrorLink"
  lipo -info "$MACOS_DIR/scrcpy"
  for binary in "$MACOS_DIR/MirrorLink" "$MACOS_DIR/scrcpy" "$MACOS_DIR/adb"; do
    lipo -verify_arch arm64 "$binary"
    lipo -verify_arch x86_64 "$binary"
  done
  plutil -lint "$CONTENTS_DIR/Info.plist"
  for language in en zh-Hans; do
    for catalog in Localizable InfoPlist; do
      plutil -lint "$RESOURCES_DIR/$language.lproj/$catalog.strings"
      cmp "$ROOT_DIR/Sources/MirrorLinkApp/Resources/Localizations/$language.lproj/$catalog.strings" "$RESOURCES_DIR/$language.lproj/$catalog.strings"
    done
  done
  test -x "$MACOS_DIR/MirrorLink"
  test -x "$MACOS_DIR/scrcpy"
  test -x "$MACOS_DIR/adb"
  test -f "$RESOURCES_DIR/scrcpy-server"
  test -s "$RESOURCES_DIR/AppIcon.icns"
  for notice in LICENSE NOTICE THIRD_PARTY_NOTICES.md; do
    test -s "$RESOURCES_DIR/$notice"
    cmp "$ROOT_DIR/$notice" "$RESOURCES_DIR/$notice"
  done
  test -s "$RESOURCES_DIR/NOTICE-scrcpy.txt"
  test -s "$RESOURCES_DIR/NOTICE-Sparkle.txt"
  cmp "$ARM_TOOLS/LICENSE" "$RESOURCES_DIR/NOTICE-scrcpy.txt"
  cmp "$SPARKLE_ROOT/LICENSE" "$RESOURCES_DIR/NOTICE-Sparkle.txt"
  (cd "$RESOURCES_DIR/ThirdPartyLicenses" && shasum -a 256 -c SHA256SUMS.txt)
  cmp "$ROOT_DIR/vendor/third-party-sources.tsv" "$RESOURCES_DIR/ThirdPartyLicenses/third-party-sources.tsv"
  for architecture in arm64 x86_64; do
    lipo -verify_arch "$architecture" "$CONTENTS_DIR/Frameworks/Sparkle.framework/Versions/B/Sparkle"
  done
  codesign --verify --deep --strict --verbose=2 "$APP_DIR"
fi

echo "==> 复制到：$OUTPUT_APP"
ditto "$APP_DIR" "$OUTPUT_APP"
# File Provider-backed output folders may attach FinderInfo to the new bundle
# root. Remove only this disallowed metadata, never quarantine/security flags.
xattr -d com.apple.FinderInfo "$OUTPUT_APP" 2>/dev/null || true
if [[ "$VERIFY" == "1" ]]; then
  codesign --verify --deep --strict --verbose=2 "$OUTPUT_APP"
fi

if [[ "$SHOW_LOGS" == "1" ]]; then
  echo "应用包：$OUTPUT_APP"
  echo "构建目录：$STAGE_DIR"
fi

if [[ "$LAUNCH" == "1" ]]; then
  stop_previous_app
  echo "==> 通过 macOS open 启动应用"
  /usr/bin/open -n "$OUTPUT_APP"
  for _ in {1..30}; do
    pgrep -x MirrorLink >/dev/null 2>&1 && break
    sleep 0.1
  done
  if ! pgrep -x MirrorLink >/dev/null 2>&1; then
    print -u2 "应用未能在 3 秒内启动；请使用 --no-launch 保留构建包并检查系统日志。"
    exit 1
  fi
  if [[ "$SHOW_LOGS" == "1" ]]; then
    echo "==> 最近的镜连系统日志"
    /usr/bin/log show --style compact --last 15s --predicate 'process == "MirrorLink"' 2>/dev/null || true
  fi
else
  echo "==> 已跳过启动（--no-launch）"
fi
echo "$OUTPUT_APP"
