#!/usr/bin/env bash
set -euo pipefail

REPO_RAW_BASE="${DAGGER_REPO_BASE:-https://raw.githubusercontent.com/xemadx/DaggerConnect-5.0.0/main/DaggerConnect-5.0.0}"
INSTALL_DIR="${DAGGER_BUNDLE_DIR:-/opt/DaggerConnect-5.0.0}"
FILES=(
    "SHA256SUMS"
    "install.sh"
    "DaggerConnect"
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

bundle_valid() {
    [ -f "$INSTALL_DIR/SHA256SUMS" ] || return 1
    local f
    for f in "${FILES[@]}"; do
        [ -f "$INSTALL_DIR/$f" ] || return 1
    done
    (cd "$INSTALL_DIR" && sha256sum -c SHA256SUMS >/dev/null 2>&1)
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

    if bundle_valid; then
        ok "Existing bundle verified in ${INSTALL_DIR}."
    else
        local stage
        stage="$(mktemp -d "${INSTALL_DIR}/.download.XXXXXX")"
        trap 'rm -rf -- "$stage"' EXIT

        log "Downloading DaggerConnect v5.0.0 bundle into ${INSTALL_DIR}..."
        local f
        for f in "${FILES[@]}"; do
            log "Fetching ${f}..."
            download_file "${REPO_RAW_BASE}/${f}" "${stage}/${f}" || fail "Failed to download ${f}"
        done

        (cd "$stage" && sha256sum -c SHA256SUMS) || fail "Checksum verification failed."

        for f in "${FILES[@]}"; do
            mv -f "${stage}/${f}" "${INSTALL_DIR}/${f}"
        done
        rm -rf -- "$stage"
        trap - EXIT
        ok "Bundle downloaded and verified."
    fi

    chmod 755 "$INSTALL_DIR/install.sh" "$INSTALL_DIR/DaggerConnect"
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

    cd "$INSTALL_DIR"
    if [ ! -t 0 ] && [ -r /dev/tty ]; then
        exec bash "$INSTALL_DIR/install.sh" "$@" </dev/tty
    else
        exec bash "$INSTALL_DIR/install.sh" "$@"
    fi
}

main "$@"
