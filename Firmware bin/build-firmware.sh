#!/usr/bin/env bash
# Build the Klipper firmware for the Sovol SV04 (STM32F103 and GD32F103 mainboards).
#
# The firmware has to match the Klipper version on the Raspberry Pi exactly,
# otherwise Klipper warns about a version mismatch. Use -p to read the version
# straight from the Pi via SSH.
#
# Examples:
#   ./build-firmware.sh -p pi@sv04.local      # same version as on the Pi
#   ./build-firmware.sh -r v0.14.0            # a specific tag/commit
#   ./build-firmware.sh -p pi@sv04.local -v gd32
#
# Output (next to this script, unless -o is given):
#   firmware.bin       STM32F103 mainboard
#   firmware_GD32.bin  GigaDevice GD32F103 mainboard
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_REPO="https://github.com/Klipper3d/klipper.git"
WORK_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/sv04-klipper-build"
IMAGE="sv04-klipper-builder:bookworm"

REF=""
REPO=""
PI=""
PI_KLIPPER_DIR="~/klipper"
VARIANT="all"
OUT_DIR="$SCRIPT_DIR"
MODE="auto"

usage() {
    cat <<EOF
Usage: $(basename "$0") [options]

  -p USER@HOST   Read Klipper version and repository from the Pi via SSH
  -d DIR         Klipper directory on the Pi (default: ~/klipper)
  -r REF         Klipper tag, commit or 'git describe' string (e.g. v0.14.0-1-g7558e8c2f)
  -u URL         Klipper git repository (default: $DEFAULT_REPO)
  -v VARIANT     stm32, gd32 or all (default: all)
  -o DIR         Output directory (default: $SCRIPT_DIR)
  -n             Build natively (needs arm-none-eabi-gcc, make, python3, git)
  -c             Build in a container (podman or docker)
  -h             Show this help

Without -p and -r the script uses ~/klipper on this machine if present
(e.g. when run on the Pi itself), otherwise the latest Klipper master.
EOF
}

die() { echo "ERROR: $*" >&2; exit 1; }
info() { echo "==> $*"; }

while getopts "p:d:r:u:v:o:nch" opt; do
    case "$opt" in
        p) PI="$OPTARG" ;;
        d) PI_KLIPPER_DIR="$OPTARG" ;;
        r) REF="$OPTARG" ;;
        u) REPO="$OPTARG" ;;
        v) VARIANT="$OPTARG" ;;
        o) OUT_DIR="$OPTARG" ;;
        n) MODE="native" ;;
        c) MODE="container" ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

case "$VARIANT" in
    stm32) VARIANTS=(stm32) ;;
    gd32) VARIANTS=(gd32) ;;
    all) VARIANTS=(stm32 gd32) ;;
    *) die "unknown variant '$VARIANT' (stm32, gd32 or all)" ;;
esac

# --- Determine which Klipper version to build -------------------------------
if [[ -n "$PI" ]]; then
    info "Reading Klipper version from $PI"
    pi_info="$(ssh "$PI" "cd $PI_KLIPPER_DIR && git describe --tags --always --long --dirty && git remote get-url origin")" \
        || die "could not read Klipper version from $PI:$PI_KLIPPER_DIR"
    pi_version="$(sed -n 1p <<<"$pi_info")"
    pi_repo="$(sed -n 2p <<<"$pi_info")"
    echo "    Pi runs $pi_version ($pi_repo)"
    if [[ "$pi_version" == *-dirty ]]; then
        echo "    WARNING: Klipper on the Pi has local changes; the firmware will not contain them." >&2
    fi
    [[ -z "$REF" ]] && REF="${pi_version%-dirty}"
    [[ -z "$REPO" ]] && REPO="$pi_repo"
elif [[ -z "$REF" && -d "$HOME/klipper/.git" ]]; then
    REF="$(git -C "$HOME/klipper" describe --tags --always --long)"
    [[ -z "$REPO" ]] && REPO="$(git -C "$HOME/klipper" remote get-url origin)"
    info "Using version of local ~/klipper: $REF"
fi
REPO="${REPO:-$DEFAULT_REPO}"

# --- Fetch Klipper sources ---------------------------------------------------
mkdir -p "$WORK_DIR"
SRC="$WORK_DIR/klipper"
if [[ ! -d "$SRC/.git" ]]; then
    info "Cloning $REPO"
    git clone -q "$REPO" "$SRC"
else
    git -C "$SRC" remote set-url origin "$REPO"
    info "Updating Klipper sources"
    git -C "$SRC" fetch -q --tags --force origin
fi
if [[ -z "$REF" ]]; then
    REF="origin/$(git -C "$SRC" symbolic-ref --short refs/remotes/origin/HEAD | sed 's#^origin/##')"
    echo "    No version given, using latest $REF"
fi
git -C "$SRC" -c advice.detachedHead=false checkout -q --force "$REF" \
    || die "version '$REF' not found in $REPO"
git -C "$SRC" clean -qfdx
EXPECTED_VERSION="$(git -C "$SRC" describe --tags --always --long --dirty)"
info "Building Klipper $EXPECTED_VERSION"

# --- Kconfig for each variant ------------------------------------------------
# Settings taken from the original SV04 firmware: STM32F103, 28KiB bootloader,
# 8MHz crystal, serial on USART1 (PA10/PA9) at 115200 baud.
write_config() {
    cat >"$SRC/config.$1" <<'EOF'
CONFIG_LOW_LEVEL_OPTIONS=y
CONFIG_MACH_STM32=y
CONFIG_MACH_STM32F103=y
CONFIG_STM32_FLASH_START_7000=y
CONFIG_STM32_CLOCK_REF_8M=y
CONFIG_STM32_SERIAL_USART1=y
CONFIG_SERIAL_BAUD=115200
EOF
    if [[ "$1" == gd32 ]]; then
        # GigaDevice clones can't reliably release the debug pins at runtime
        echo "CONFIG_STM32F103GD_DISABLE_SWD=y" >>"$SRC/config.$1"
    fi
}

BUILD_CMD=""
for v in "${VARIANTS[@]}"; do
    write_config "$v"
    BUILD_CMD+="make KCONFIG_CONFIG=config.$v OUT=out-$v/ olddefconfig >/dev/null && "
    BUILD_CMD+="make KCONFIG_CONFIG=config.$v OUT=out-$v/ -j\$(nproc) && "
done
BUILD_CMD+="true"

# --- Build -------------------------------------------------------------------
if [[ "$MODE" == auto ]]; then
    if command -v arm-none-eabi-gcc >/dev/null; then MODE=native; else MODE=container; fi
fi

if [[ "$MODE" == native ]]; then
    command -v arm-none-eabi-gcc >/dev/null || die "arm-none-eabi-gcc not found (use -c for a container build)"
    info "Building natively"
    (cd "$SRC" && bash -c "$BUILD_CMD")
else
    ENGINE="$(command -v podman || command -v docker || true)"
    [[ -n "$ENGINE" ]] || die "neither podman nor docker found; install one or the ARM toolchain (-n)"
    if ! "$ENGINE" image inspect "$IMAGE" >/dev/null 2>&1; then
        info "Creating build container image (one-time)"
        ctx="$(mktemp -d)"
        cat >"$ctx/Containerfile" <<'EOF'
FROM docker.io/library/debian:bookworm
RUN apt-get update && apt-get install -y --no-install-recommends \
        gcc-arm-none-eabi binutils-arm-none-eabi libnewlib-arm-none-eabi \
        binutils cpp make python3 git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
EOF
        "$ENGINE" build -q -t "$IMAGE" -f "$ctx/Containerfile" "$ctx"
        rm -rf "$ctx"
    fi
    user_args=()
    [[ "$(basename "$ENGINE")" == docker ]] && user_args=(-u "$(id -u):$(id -g)")
    info "Building in container ($(basename "$ENGINE"))"
    "$ENGINE" run --rm "${user_args[@]}" -v "$SRC":/klipper:Z -w /klipper \
        -e HOME=/tmp -e GIT_CONFIG_COUNT=1 \
        -e GIT_CONFIG_KEY_0=safe.directory -e GIT_CONFIG_VALUE_0='*' \
        "$IMAGE" bash -c "$BUILD_CMD"
fi

# --- Verify and copy ---------------------------------------------------------
verify() {
    python3 -I - "$1" "$EXPECTED_VERSION" <<'EOF'
import json, struct, sys, zlib
data = open(sys.argv[1], "rb").read()
expected = sys.argv[2]
reset = struct.unpack("<I", data[4:8])[0]
if not 0x08007000 <= reset < 0x08080000:
    sys.exit("reset vector %#x not behind the 28KiB bootloader" % reset)
pos = data.find(b"\x78")
while pos >= 0:
    try:
        info = json.loads(zlib.decompressobj().decompress(data[pos:]))
        break
    except Exception:
        pos = data.find(b"\x78", pos + 1)
else:
    sys.exit("no Klipper data dictionary found")
cfg = info["config"]
problems = []
if info["version"] != expected:
    problems.append("version %s != %s" % (info["version"], expected))
if cfg.get("MCU") != "stm32f103xe":
    problems.append("MCU %s" % cfg.get("MCU"))
if cfg.get("SERIAL_BAUD") != 115200:
    problems.append("baud %s" % cfg.get("SERIAL_BAUD"))
if problems:
    sys.exit(", ".join(problems))
print("    ok: %s, %s, %d Hz, %d baud" % (info["version"], cfg["MCU"],
                                         cfg["CLOCK_FREQ"], cfg["SERIAL_BAUD"]))
EOF
}

mkdir -p "$OUT_DIR"
for v in "${VARIANTS[@]}"; do
    bin="$SRC/out-$v/klipper.bin"
    [[ -f "$bin" ]] || die "build for $v produced no klipper.bin"
    case "$v" in
        stm32) name="firmware.bin" ;;
        gd32) name="firmware_GD32.bin" ;;
    esac
    info "Checking $name"
    verify "$bin" || die "$name failed verification"
    cp "$bin" "$OUT_DIR/$name"
    echo "    -> $OUT_DIR/$name"
done

info "Done. Copy the file for your mainboard to a FAT32 SD card as firmware.bin"
echo "    (if the printer ignores it, use a new name such as firmware2.bin)."
