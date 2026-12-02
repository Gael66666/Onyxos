#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "${GITHUB_ACTIONS:-}" != "true" ]]; then
    printf 'La construction ISO est réservée à GitHub Actions.\n' >&2
    exit 1
fi

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${RUNNER_TEMP:?RUNNER_TEMP doit être fourni par GitHub Actions}"
RESULT_DIR="${GITHUB_WORKSPACE:?GITHUB_WORKSPACE doit être fourni par GitHub Actions}/build-output/onyxos-refonte-legere-candidate"
DIAGNOSTICS_DIR="${ONYXOS_DIAGNOSTICS_DIR:-$GITHUB_WORKSPACE/build-diagnostics}"
OUTPUT_NAME="OnyxOS-refonte-legere-candidate-live-x86_64.iso"
NETINST_NAME="Fedora-Everything-netinst-x86_64-45-1.4.iso"
NETINST_URL="https://download.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/iso/$NETINST_NAME"
NETINST_ISO="$WORK_DIR/$NETINST_NAME"
KS_FILE="$WORK_DIR/onyxos-refonte-light.ks"

collect_failure_logs() {
    local status=$?
    trap - EXIT
    if (( status == 0 )); then
        return
    fi

    mkdir -p "$DIAGNOSTICS_DIR"
    printf 'Builder exit status: %s\n' "$status" > "$DIAGNOSTICS_DIR/build-status.txt"

    local root log_file relative_path destination
    for root in "$GITHUB_WORKSPACE" "$WORK_DIR" /tmp /var/tmp; do
        [[ -d "$root" ]] || continue
        while IFS= read -r -d '' log_file; do
            [[ "$log_file" == "$DIAGNOSTICS_DIR/"* ]] && continue
            relative_path="${log_file#/}"
            destination="$DIAGNOSTICS_DIR/$relative_path"
            mkdir -p "$(dirname "$destination")"
            if ! tail -c 20M -- "$log_file" > "$destination"; then
                printf 'Could not copy diagnostic log: %s\n' "$log_file" >&2
            fi
        done < <(find "$root" -maxdepth 6 -type f \( -name '*.log' -o -name 'anaconda*.txt' \) -print0 2>/dev/null)
    done
    printf 'Failure diagnostics saved under %s\n' "$DIAGNOSTICS_DIR" >&2
    find "$DIAGNOSTICS_DIR" -type f -print >&2
}
trap collect_failure_logs EXIT

for tool in curl ksvalidator livemedia-creator sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || {
        printf 'Outil manquant dans le runner Fedora: %s\n' "$tool" >&2
        exit 1
    }
done

if [[ -e "$RESULT_DIR" ]]; then
    printf 'Le dossier de résultats doit être absent avant le build: %s\n' "$RESULT_DIR" >&2
    exit 1
fi
mkdir -p "$WORK_DIR" "$(dirname "$RESULT_DIR")"

commit="${GITHUB_SHA:-}"
if [[ ! "$commit" =~ ^[[:xdigit:]]{40}$ ]]; then
    printf 'GITHUB_SHA doit contenir le commit complet à intégrer au candidat.\n' >&2
    exit 1
fi
sed "s/@ONYXOS_SOURCE_COMMIT@/$commit/g" \
    "$BASE_DIR/config/onyxos-refonte-light.ks" > "$KS_FILE"
ksvalidator -v F45 "$KS_FILE"

if [[ ! -s "$NETINST_ISO" ]]; then
    curl --fail --location --retry 5 --retry-delay 5 \
        --output "$NETINST_ISO" "$NETINST_URL"
fi

creator_args=(
    --make-iso
    "--iso=$NETINST_ISO"
    "--ks=$KS_FILE"
    --iso-only
    "--iso-name=$OUTPUT_NAME"
    "--resultdir=$RESULT_DIR"
    "--logfile=$GITHUB_WORKSPACE/livemedia-creator.log"
    --project=OnyxOS
    --releasever=45
    --variant=KDE
    --volid=ONYXOS_LIVE
    --rootfs-type=erofs
    --timeout=120
    --ram=4096
    --vcpus=4
)
if [[ ! -c /dev/kvm ]]; then
    printf 'KVM indisponible; le candidat utilisera l’émulation QEMU logicielle.\n'
    creator_args+=(--no-kvm)
fi

livemedia-creator "${creator_args[@]}"

iso_path="$RESULT_DIR/$OUTPUT_NAME"
if [[ ! -s "$iso_path" ]]; then
    printf 'livemedia-creator n’a pas produit %s\n' "$iso_path" >&2
    exit 1
fi
(
    cd "$RESULT_DIR"
    sha256sum "$OUTPUT_NAME" > "$OUTPUT_NAME.sha256"
)
printf 'ISO candidate: %s (%s)\n' "$iso_path" "$(du -h "$iso_path" | cut -f1)"
