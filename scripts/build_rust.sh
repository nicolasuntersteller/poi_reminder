#!/usr/bin/env bash
# build_rust.sh — Compile the Rust crate for Linux / macOS / Android / iOS
# and copy the resulting library into the Flutter project.
#
# Usage:
#   ./scripts/build_rust.sh                  # Debug, current host
#   ./scripts/build_rust.sh --release        # Release, current host
#   ./scripts/build_rust.sh --android        # Cross-compile for Android
#   ./scripts/build_rust.sh --ios            # Cross-compile for iOS

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
RUST_DIR="$PROJECT_ROOT/rust"

RELEASE=false
ANDROID=false
IOS=false

for arg in "$@"; do
  case $arg in
    --release) RELEASE=true ;;
    --android) ANDROID=true ;;
    --ios)     IOS=true ;;
    *)         echo "Unknown arg: $arg"; exit 1 ;;
  esac
done

PROFILE="debug"
CARGO_FLAGS=""
if $RELEASE; then
  PROFILE="release"
  CARGO_FLAGS="--release"
fi

step() { echo -e "\n\033[1;36m==> $1\033[0m"; }

# ---------------------------------------------------------------------------
# Host (Linux / macOS)
# ---------------------------------------------------------------------------
build_host() {
  step "Building Rust crate for host ($OSTYPE)..."
  cd "$RUST_DIR"
  cargo build $CARGO_FLAGS

  if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    SRC="$RUST_DIR/target/$PROFILE/libpoi_reminder_core.so"
    DEST="$PROJECT_ROOT/linux/runner/"
    cp "$SRC" "$DEST"
    echo "  Copied .so -> $DEST"

    # Also copy into bundle lib dir if it exists
    BUNDLE_LIB="$PROJECT_ROOT/build/linux/x64/$PROFILE/bundle/lib"
    if [ -d "$(dirname "$BUNDLE_LIB")" ]; then
      mkdir -p "$BUNDLE_LIB"
      cp "$SRC" "$BUNDLE_LIB/"
      echo "  Copied .so -> $BUNDLE_LIB"
    fi

  elif [[ "$OSTYPE" == "darwin"* ]]; then
    SRC="$RUST_DIR/target/$PROFILE/libpoi_reminder_core.dylib"
    DEST="$PROJECT_ROOT/macos/Runner/"
    cp "$SRC" "$DEST"
    echo "  Copied .dylib -> $DEST"
  fi
}

# ---------------------------------------------------------------------------
# Android
# ---------------------------------------------------------------------------
build_android() {
  step "Building Rust crate for Android (cargo-ndk)..."

  if ! command -v cargo-ndk &>/dev/null; then
    echo "  Installing cargo-ndk..."
    cargo install cargo-ndk
  fi

  for target in aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android; do
    rustup target add "$target" 2>/dev/null || true
  done

  cd "$RUST_DIR"
  cargo ndk \
    -t arm64-v8a \
    -t armeabi-v7a \
    -t x86_64 \
    -t x86 \
    -o "$PROJECT_ROOT/android/app/src/main/jniLibs" \
    build $CARGO_FLAGS

  step "Android .so libraries:"
  find "$PROJECT_ROOT/android/app/src/main/jniLibs" -name "*.so" | sort
}

# ---------------------------------------------------------------------------
# iOS (static library — linked via Xcode)
# ---------------------------------------------------------------------------
build_ios() {
  step "Building Rust crate for iOS..."

  for target in aarch64-apple-ios x86_64-apple-ios aarch64-apple-ios-sim; do
    rustup target add "$target" 2>/dev/null || true
  done

  cd "$RUST_DIR"
  cargo build $CARGO_FLAGS --target aarch64-apple-ios
  cargo build $CARGO_FLAGS --target aarch64-apple-ios-sim

  # Create a universal static lib
  DEVICE_LIB="$RUST_DIR/target/aarch64-apple-ios/$PROFILE/libpoi_reminder_core.a"
  SIM_LIB="$RUST_DIR/target/aarch64-apple-ios-sim/$PROFILE/libpoi_reminder_core.a"
  DEST="$PROJECT_ROOT/ios/Runner/libpoi_reminder_core.a"

  cp "$DEVICE_LIB" "$DEST"
  echo "  Copied static lib -> $DEST"
  echo "  (For simulator, use: $SIM_LIB)"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
if $ANDROID; then
  build_android
elif $IOS; then
  build_ios
else
  build_host
fi

echo -e "\n\033[1;32mRust build complete.\033[0m\n"
