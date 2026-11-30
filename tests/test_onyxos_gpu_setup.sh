#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$SCRIPT_DIR/scripts/onyxos-gpu-setup"

tmp_dir="$(mktemp -d)"
trap 'rm -rf -- "$tmp_dir"' EXIT

add_gpu() {
    local name="$1" class="$2" vendor="$3"
    mkdir -p "$tmp_dir/pci/$name"
    printf '%s\n' "$class" > "$tmp_dir/pci/$name/class"
    printf '%s\n' "$vendor" > "$tmp_dir/pci/$name/vendor"
}

add_gpu "0000:01:00.0" 0x030000 0x10de
add_gpu "0000:02:00.0" 0x030200 0x8086
add_gpu "0000:03:00.0" 0x038000 0x1002
add_gpu "0000:04:00.0" 0x020000 0x10de
add_gpu "0000:05:00.0" 0x030000 0x1234

expected="$(printf 'amd\nintel\nnvidia')"
actual="$(detect_gpu_vendors "$tmp_dir/pci")"
[[ "$actual" == "$expected" ]] || {
    printf 'Expected GPU vendors:\n%s\nGot:\n%s\n' "$expected" "$actual" >&2
    exit 1
}

mkdir -p "$tmp_dir/bin"
cat > "$tmp_dir/bin/mokutil" <<'EOF'
#!/usr/bin/env bash
case "${MOCK_SECURE_BOOT_STATE:-unknown}" in
    enabled) echo 'SecureBoot enabled' ;;
    disabled) echo 'SecureBoot disabled' ;;
    *) echo 'EFI variables are not supported on this system' ;;
esac
EOF
chmod +x "$tmp_dir/bin/mokutil"
PATH="$tmp_dir/bin:$PATH"
export PATH

[[ "$(MOCK_SECURE_BOOT_STATE=enabled secure_boot_state)" == enabled ]]
[[ "$(MOCK_SECURE_BOOT_STATE=disabled secure_boot_state)" == disabled ]]
[[ "$(MOCK_SECURE_BOOT_STATE=unknown secure_boot_state)" == unknown ]]
if nvidia_model_supported 'NVIDIA Corporation AD104 [GeForce RTX 4070]'; then
    :
else
    printf 'A current GeForce RTX model should be recognized.\n' >&2
    exit 1
fi
if nvidia_model_supported 'NVIDIA Corporation GP104 [GeForce GTX 1080]'; then
    printf 'A legacy GPU must not be assigned the current driver branch.\n' >&2
    exit 1
fi

printf 'GPU detection and Secure Boot checks passed.\n'
