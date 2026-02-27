# Makefile — Orchestrates the full build pipeline for poi_reminder.
#
# Usage:
#   make rust          # Compile Rust (debug, host platform)
#   make rust-release  # Compile Rust (release, host platform)
#   make rust-android  # Cross-compile Rust for Android
#   make rust-ios      # Cross-compile Rust for iOS
#   make flutter       # flutter pub get
#   make run           # Build Rust + run Flutter (host)
#   make run-release   # Build Rust release + run Flutter release
#   make run-android   # Build Rust for Android + flutter run android
#   make test-rust     # Run Rust unit tests
#   make clean         # Clean both Rust and Flutter build artefacts
#   make all           # rust + flutter

.PHONY: all rust rust-release rust-android rust-ios flutter run run-release run-android test-rust clean

SCRIPTS_DIR := scripts
RUST_DIR    := rust

# ---- Rust ----------------------------------------------------------------

rust:
	@echo "==> Building Rust crate (debug)..."
	cd $(RUST_DIR) && cargo build

rust-release:
	@echo "==> Building Rust crate (release)..."
	cd $(RUST_DIR) && cargo build --release

rust-android:
	@echo "==> Building Rust crate for Android..."
	bash $(SCRIPTS_DIR)/build_rust.sh --android

rust-ios:
	@echo "==> Building Rust crate for iOS..."
	bash $(SCRIPTS_DIR)/build_rust.sh --ios

test-rust:
	@echo "==> Running Rust tests..."
	cd $(RUST_DIR) && cargo test

# ---- Flutter --------------------------------------------------------------

flutter:
	@echo "==> Resolving Flutter dependencies..."
	flutter pub get

# ---- Run ------------------------------------------------------------------

run: rust flutter
	@echo "==> Launching Flutter app..."
	flutter run

run-release: rust-release flutter
	@echo "==> Launching Flutter app (release)..."
	flutter run --release

run-android: rust-android flutter
	@echo "==> Launching Flutter app on Android..."
	flutter run -d android

# ---- Maintenance -----------------------------------------------------------

clean:
	@echo "==> Cleaning Rust artefacts..."
	cd $(RUST_DIR) && cargo clean
	@echo "==> Cleaning Flutter artefacts..."
	flutter clean

all: rust flutter
	@echo "==> Full build complete."
