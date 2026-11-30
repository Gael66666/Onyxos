#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf -- "$tmp_dir"' EXIT

mkdir -p "$tmp_dir/bin"
exe_file="$tmp_dir/programme de test.exe"
: > "$exe_file"

cat > "$tmp_dir/bin/kdialog" <<'EOF'
#!/usr/bin/env bash
exit "${MOCK_KDIALOG_EXIT:-1}"
EOF
cat > "$tmp_dir/bin/wine" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$WINE_CAPTURE"
EOF
cat > "$tmp_dir/bin/plasma-discover" <<'EOF'
#!/usr/bin/env bash
: > "$DISCOVER_CAPTURE"
EOF
chmod +x "$tmp_dir/bin/kdialog" "$tmp_dir/bin/wine" "$tmp_dir/bin/plasma-discover"

PATH="$tmp_dir/bin:$PATH"
export PATH
export DISPLAY=:test
export WINE_CAPTURE="$tmp_dir/wine-arguments"
export DISCOVER_CAPTURE="$tmp_dir/discover-opened"

MOCK_KDIALOG_EXIT=1 bash "$SCRIPT_DIR/scripts/onyxos-exe-launch" "$exe_file"
[[ "$(cat "$WINE_CAPTURE")" == "$exe_file" ]]

rm -f "$WINE_CAPTURE"
MOCK_KDIALOG_EXIT=2 bash "$SCRIPT_DIR/scripts/onyxos-exe-launch" "$exe_file"
[[ ! -e "$WINE_CAPTURE" ]]

MOCK_KDIALOG_EXIT=0 bash "$SCRIPT_DIR/scripts/onyxos-exe-launch" "$exe_file"
for _ in {1..20}; do
    [[ -e "$DISCOVER_CAPTURE" ]] && break
    sleep 0.1
done
[[ -e "$DISCOVER_CAPTURE" && "$(cat "$WINE_CAPTURE")" == "$exe_file" ]]

printf 'EXE launcher preserves Wine launch and cancel choices.\n'
