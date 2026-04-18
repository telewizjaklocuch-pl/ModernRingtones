#!/bin/bash
# ============================================================
# EncoreInfinitum — Multi-Architecture Build Script
# Builds rootful (arm64), rootless (arm64), and rootless (arm64e)
# ============================================================
set -e

export THEOS="${THEOS:-/opt/theos}"
export PATH="$THEOS/bin:$PATH"

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_BASE="/tmp/encoreinfinitum_build"
RES_DIR="$SRC_DIR/resources"
OUTPUT_DIR="$SRC_DIR/packages"

# Verify resources exist
if [ ! -d "$RES_DIR/Ringtones" ] || [ ! -d "$RES_DIR/AlertTones" ]; then
    echo "ERROR: resources/ folder not found or incomplete."
    echo "Expected: resources/Ringtones/, resources/AlertTones/, resources/Vibrations/, resources/TL-EncoreInfinitum.loctable"
    exit 1
fi

mkdir -p "$OUTPUT_DIR"

# ============================================================
# Prepare layout (shared across all builds)
# ============================================================
prepare_layout() {
    local layout_dir="$1"
    local ei_dir="$layout_dir/Library/EncoreInfinitum"

    # Ringtones (.m4r)
    local ringtones_dir="$ei_dir/Ringtones"
    mkdir -p "$ringtones_dir"
    cp "$RES_DIR/Ringtones/"*.m4r "$ringtones_dir/"
    echo "  Ringtones: $(ls -1 "$ringtones_dir/"*.m4r 2>/dev/null | wc -l)"

    # Alert tones (.m4r)
    local alerttones_dir="$ei_dir/AlertTones"
    mkdir -p "$alerttones_dir"
    cp "$RES_DIR/AlertTones/"*.m4r "$alerttones_dir/"
    echo "  Alert tones: $(ls -1 "$alerttones_dir/"*.m4r 2>/dev/null | wc -l)"

    # Vibration plists
    local vibrations_dir="$ei_dir/Vibrations"
    mkdir -p "$vibrations_dir"
    cp "$RES_DIR/Vibrations/"*.plist "$vibrations_dir/"
    echo "  Vibrations: $(ls -1 "$vibrations_dir/"*.plist 2>/dev/null | wc -l)"

    # Also deploy to system Synchronized path for native ringtone vibration support
    # (rootful only — on rootless /System is read-only)
    local sync_dir="$layout_dir/System/Library/PrivateFrameworks/ToneLibrary.framework/Vibrations/Synchronized"
    mkdir -p "$sync_dir"
    cp "$RES_DIR/Vibrations/"*-EncoreInfinitum.plist "$sync_dir/"
    echo "  Synchronized: $(ls -1 "$sync_dir/"*.plist 2>/dev/null | wc -l)"

    # Loctable (localized names)
    cp "$RES_DIR/TL-EncoreInfinitum.loctable" "$ei_dir/"
    echo "  Loctable: OK"
}

# ============================================================
# Build one variant
# ============================================================
build_variant() {
    local variant_name="$1"
    local archs="$2"
    local scheme="$3"  # "" for rootful, "rootless" for rootless

    echo ""
    echo "========================================="
    echo "Building: $variant_name (ARCHS=$archs, SCHEME=$scheme)"
    echo "========================================="

    local build_dir="$BUILD_BASE/$variant_name"
    rm -rf "$build_dir"
    mkdir -p "$build_dir"

    # Copy tweak source
    cp "$SRC_DIR"/EIToneData.h "$build_dir/"
    cp "$SRC_DIR"/EIToneData.m "$build_dir/"
    cp "$SRC_DIR"/EIPickerHooks.x "$build_dir/"
    cp "$SRC_DIR"/EISystemHooks.x "$build_dir/"
    cp "$SRC_DIR/Makefile" "$build_dir/"
    cp "$SRC_DIR/control" "$build_dir/"
    cp "$SRC_DIR/EncoreInfinitum.plist" "$build_dir/"
    sed -i 's/\r$//' "$build_dir/control" "$build_dir"/EI*.h "$build_dir"/EI*.m "$build_dir"/EI*.x "$build_dir/Makefile"

    # Prepare layout
    echo "Preparing layout..."
    prepare_layout "$build_dir/layout"

    # Build
    cd "$build_dir"
    local make_args="ARCHS=$archs"
    if [ -n "$scheme" ]; then
        make_args="$make_args THEOS_PACKAGE_SCHEME=$scheme"
    fi
    echo "Running: make package $make_args"
    make package $make_args 2>&1

    # Collect output
    local deb_file
    deb_file=$(ls -t "$build_dir/packages/"*.deb 2>/dev/null | head -1)
    if [ -z "$deb_file" ]; then
        echo "ERROR: Build failed for $variant_name — no .deb produced"
        return 1
    fi

    local out_name="EncoreInfinitum-${variant_name}.deb"
    cp "$deb_file" "$OUTPUT_DIR/$out_name"
    echo "OK: $out_name ($(du -h "$OUTPUT_DIR/$out_name" | cut -f1))"
}

# ============================================================
# Main
# ============================================================
echo "=== EncoreInfinitum Multi-Arch Build ==="
echo "Source: $SRC_DIR"
echo "Output: $OUTPUT_DIR"

build_variant "rootful-arm64"   "arm64"   ""
build_variant "rootless-arm64"  "arm64"   "rootless"
build_variant "rootless-arm64e" "arm64e"  "rootless"

echo ""
echo "========================================="
echo "BUILD COMPLETE"
echo "========================================="
ls -lh "$OUTPUT_DIR"/EncoreInfinitum-*.deb
