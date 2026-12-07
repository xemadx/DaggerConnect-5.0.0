#!/usr/bin/env bash
set -euo pipefail

REPO_RAW_BASE="${DAGGER_REPO_BASE:-https://raw.githubusercontent.com/xemadx/DaggerConnect-5.0.0/main/DaggerConnect-5.0.0}"
INSTALL_DIR="${DAGGER_BUNDLE_DIR:-/opt/DaggerConnect-5.0.0}"
FILES=(
    "install.sh"
    "tester.py"
    "DaggerConnect"
    "quantom-paqet-x"
    "runtime-manifest.json"
    "runtime.tar.gz"
)

log()  { printf '  %s\n' "$*"; }
ok()   { printf '  [OK] %s\n' "$*"; }
fail() { printf '  [ERR] %s\n' "$*" >&2; exit 1; }

download_file() {
    local url="$1" dest="$2"
    if command -v curl >/dev/null 2>&1; then
        curl --fail --silent --show-error --location \
            --retry 3 --retry-delay 2 --connect-timeout 15 \
            -o "$dest" "$url"
    elif command -v wget >/dev/null 2>&1; then
        wget -q -O "$dest" "$url"
    else
        return 1
    fi
}

ensure_downloader() {
    if command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1; then
        command -v sha256sum >/dev/null 2>&1 && return 0
    fi
    log "Installing curl/coreutils..."
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -qq >/dev/null 2>&1 && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ca-certificates curl coreutils >/dev/null 2>&1
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q ca-certificates curl coreutils >/dev/null 2>&1
    elif command -v yum >/dev/null 2>&1; then
        yum install -y -q ca-certificates curl coreutils >/dev/null 2>&1
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache ca-certificates curl coreutils >/dev/null 2>&1
    elif command -v pacman >/dev/null 2>&1; then
        pacman -Sy --noconfirm --needed ca-certificates curl coreutils >/dev/null 2>&1
    fi
    { command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1; } || fail "curl or wget is required."
    command -v sha256sum >/dev/null 2>&1 || fail "sha256sum is required."
}

file_matches_manifest() {
    local file="$1" manifest="$2" expected actual
    [ -f "$INSTALL_DIR/$file" ] || return 1
    expected=$(awk -v f="$file" '$2 == f {print tolower($1); exit}' "$manifest")
    [ -n "$expected" ] || return 1
    actual=$(sha256sum "$INSTALL_DIR/$file" | awk '{print tolower($1)}')
    [ "$actual" = "$expected" ]
}

main() {
    if [ "$(uname -s)" != "Linux" ] || [ "$(uname -m)" != "x86_64" ]; then
        fail "Linux x86_64 (amd64) is required."
    fi
    if [ "${EUID:-$(id -u)}" -ne 0 ]; then
        fail "Run as root: sudo bash <(curl -fsSL https://raw.githubusercontent.com/xemadx/DaggerConnect-5.0.0/main/setup.sh)"
    fi

    ensure_downloader
    mkdir -p "$INSTALL_DIR"
    chmod 700 "$INSTALL_DIR"

    local stage
    stage="$(mktemp -d "${INSTALL_DIR}/.download.XXXXXX")"
    trap 'rm -rf -- "$stage"' EXIT

    log "Checking DaggerConnect v5.0.0 bundle..."
    if download_file "${REPO_RAW_BASE}/SHA256SUMS" "${stage}/SHA256SUMS"; then
        local f expected actual
        for f in "${FILES[@]}"; do
            if file_matches_manifest "$f" "${stage}/SHA256SUMS"; then
                continue
            fi
            log "Fetching ${f}..."
            download_file "${REPO_RAW_BASE}/${f}" "${stage}/${f}" || fail "Failed to download ${f}"
            expected=$(awk -v f="$f" '$2 == f {print tolower($1); exit}' "${stage}/SHA256SUMS")
            actual=$(sha256sum "${stage}/${f}" | awk '{print tolower($1)}')
            [ -n "$expected" ] && [ "$actual" = "$expected" ] || fail "Checksum mismatch for ${f}"
            mv -f "${stage}/${f}" "${INSTALL_DIR}/${f}"
        done
        mv -f "${stage}/SHA256SUMS" "${INSTALL_DIR}/SHA256SUMS"
    elif [ ! -f "$INSTALL_DIR/SHA256SUMS" ]; then
        fail "Failed to download SHA256SUMS"
    fi

    (cd "$INSTALL_DIR" && sha256sum -c SHA256SUMS >/dev/null 2>&1) || fail "Checksum verification failed."
    rm -rf -- "$stage"
    trap - EXIT
    ok "Bundle ready in ${INSTALL_DIR}."

    chmod 755 "$INSTALL_DIR/install.sh" "$INSTALL_DIR/tester.py" "$INSTALL_DIR/DaggerConnect" "$INSTALL_DIR/quantom-paqet-x"
    chmod 644 "$INSTALL_DIR/runtime-manifest.json" "$INSTALL_DIR/runtime.tar.gz" "$INSTALL_DIR/SHA256SUMS"

    mkdir -p /usr/local/bin
    cat > /usr/local/bin/dagger <<EOF
#!/usr/bin/env bash
if [ "\${EUID:-\$(id -u)}" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
    exec sudo bash "$INSTALL_DIR/install.sh" "\$@"
fi
exec bash "$INSTALL_DIR/install.sh" "\$@"
EOF
    chmod 755 /usr/local/bin/dagger
    ok "Command ready: dagger"

    if [ "${DAGGER_UPDATE_ONLY:-0}" = "1" ]; then
        return 0
    fi

    cd "$INSTALL_DIR"
    if [ ! -t 0 ] && [ -r /dev/tty ]; then
        exec bash "$INSTALL_DIR/install.sh" "$@" </dev/tty
    else
        exec bash "$INSTALL_DIR/install.sh" "$@"
    fi
}

main "$@"
