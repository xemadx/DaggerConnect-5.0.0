#!/usr/bin/env bash
umask 077
BUNDLE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)" || exit 1
OFFLINE_RUNTIME_ROOT="/usr/local/lib/DaggerConnect-core-v5.0.0"
OFFLINE_WRAPPER_SHA256="8da689f9fe74759e21db6f8e5e9ef5cf34437ee3dfacaa9e64656f2fff47e4d8"
OFFLINE_CORE_SHA256="00faafdbac0fe0c202c5440335a0665c0bc959a63a322962b6c50d769f6e4eb7"
OFFLINE_RUNTIME_SHA256="4a330bd6b3a5a1e2f2c397c13d113c4b989a941fe59e1a8c8ebd463e0b81c1ec"
OFFLINE_RUNTIME_FILES='{"ld-linux-x86-64.so.2":"41daf7836f7fce21a40ca63a00c5caf21b05a35a76ccc075d86f1716212cdf01","libBrokenLocale.so.1":"cd8b8d5ab686d2bc9f323dd0ae6504a6bfd86156ec9e678efa7ac1857e3be9d7","libanl.so.1":"29bb120cd7e124602be9db4dd76bdf63d698d9e28547024042f96ddebb695730","libc.so.6":"b2cf6c33b74d2f22543b7a469a75b538911e690f769d0b238843a49465b83793","libc_malloc_debug.so.0":"3be457f3e74a6aea73dab81ab9a0493693f7ecfe98f895615c59acdcd55083ed","libdl.so.2":"3eaaa4aefd9c28f3867c96a427c3cbec9191cb61c4c9d0a2cb4a765d66064499","libm.so.6":"3dd5511ae94785c9f921429b0f2b2f7aabb461b6f0e6de6dfdbef15f24bdfee6","libmemusage.so":"9240d8cfcabe80558d27d160f3727f6bdbb666a9314cc0059b93ce5cb9a8507a","libmvec.so.1":"44e31b0cd6dcb6f8147ffc820f51e7140c429a6e0e7724dd00ad0ea4d18f4f51","libnsl.so.1":"9e8d8d2da0389c857e68c999562550200231c77b0cb8407208d9976c9e6f2903","libnss_compat.so.2":"95b9179b7b0051a2b21814dbd98879f50d1fc33e5c1b4956f8e7c1b9a852ecc9","libnss_dns.so.2":"10c3e1560711a52e4ec36b1e3220ae1c43e9a1638f449c3734b71c113e331dbb","libnss_files.so.2":"18e1c21547f4b955ae8c08ae8460d7bf665ca74ace4af215678008cd764ffd67","libnss_hesiod.so.2":"e8eaed792623b84bb76a6a9bd5b3e0d4f2ba530e78be67af7532d090fe2b721a","libpcprofile.so":"47713092a67e7e2663ed7edaa8310c26db84d74bf5473996c76b149db77956e1","libpthread.so.0":"fbed9505adacada2abb37c6b43be2df6de81e742712c6025694ba48de62c7e78","libresolv.so.2":"7230adfc1d3676f2485bec78f2d5c916d6becb15bc554ff95901f46800215194","librt.so.1":"5f20d34fb3bb4d84b4edeb6ca11fa5b48c705207253741619acab7cc758185fb","libthread_db.so.1":"a11bca0edf692281aeb5f837e5647585fb63ae036f27b6182fa462207b821454","libutil.so.1":"ee98a316fe33727cf23cc81d3a7f9628350d6ef75e905c7b713e5f5e68e177dc"}'
[[ "$(uname -s)" = Linux && "$(uname -m)" = x86_64 ]] || { echo "Linux amd64 is required." >&2; exit 1; }

RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[1;33m'
CYAN=$'\033[0;36m'
MAGENTA=$'\033[0;35m'
BLUE=$'\033[0;34m'
WHITE=$'\033[0;37m'
DIM=$'\033[2m'
BOLD=$'\033[1m'
NC=$'\033[0m'

UI_COLOR=1
UI_256=0
UI_UTF8=0
if [ ! -t 1 ] || [ "${TERM:-dumb}" = dumb ] || [ -n "${NO_COLOR+x}" ]; then
    UI_COLOR=0
    RED='' GREEN='' YELLOW='' CYAN='' MAGENTA='' BLUE='' WHITE='' DIM='' BOLD='' NC=''
fi

if [ "$UI_COLOR" -eq 1 ]; then
    _tcolors=0
    if command -v tput >/dev/null 2>&1; then
        _tcolors=$(tput colors 2>/dev/null || echo 0)
    fi
    case "${TERM:-}" in
        *256color*|*xterm*|*screen*|*tmux*|*kitty*|*alacritty*|*wezterm*|*foot*|*rxvt*)
            [ "$_tcolors" -ge 256 ] 2>/dev/null && UI_256=1
            [ -n "${COLORTERM:-}" ] && UI_256=1
            case "${TERM:-}" in *256color*) UI_256=1 ;; esac
            ;;
    esac
    [ -n "${COLORTERM:-}" ] && UI_256=1
    unset _tcolors
fi

if [ "$UI_COLOR" -eq 0 ]; then
    C_BORDER='' C_ACCENT='' C_ACCENT2='' C_GOLD='' C_OK='' C_WARN='' C_ERR='' C_MUTED='' C_TITLE='' C_WHITE=''
    LOGO_D1='' LOGO_D2='' LOGO_D3='' LOGO_D4='' LOGO_D5='' LOGO_D6=''
    LOGO_T1='' LOGO_T2='' LOGO_T3='' LOGO_T4='' LOGO_T5='' LOGO_T6=''
elif [ "$UI_256" -eq 1 ]; then
    C_BORDER=$'\033[38;5;60m'
    C_ACCENT=$'\033[38;5;45m'
    C_ACCENT2=$'\033[38;5;141m'
    C_GOLD=$'\033[38;5;220m'
    C_OK=$'\033[38;5;82m'
    C_WARN=$'\033[38;5;214m'
    C_ERR=$'\033[38;5;196m'
    C_MUTED=$'\033[38;5;244m'
    C_TITLE=$'\033[1;38;5;51m'
    C_WHITE=$'\033[1;38;5;255m'
    LOGO_D1=$'\033[1;38;5;51m'
    LOGO_D2=$'\033[1;38;5;45m'
    LOGO_D3=$'\033[1;38;5;39m'
    LOGO_D4=$'\033[1;38;5;75m'
    LOGO_D5=$'\033[1;38;5;135m'
    LOGO_D6=$'\033[1;38;5;171m'
    LOGO_T1=$'\033[1;38;5;255m'
    LOGO_T2=$'\033[1;38;5;195m'
    LOGO_T3=$'\033[1;38;5;159m'
    LOGO_T4=$'\033[1;38;5;123m'
    LOGO_T5=$'\033[1;38;5;87m'
    LOGO_T6=$'\033[1;38;5;44m'
else
    C_BORDER=$'\033[0;36m'
    C_ACCENT=$'\033[1;36m'
    C_ACCENT2=$'\033[1;35m'
    C_GOLD=$'\033[1;33m'
    C_OK=$'\033[1;32m'
    C_WARN=$'\033[1;33m'
    C_ERR=$'\033[1;31m'
    C_MUTED=$'\033[2m'
    C_TITLE=$'\033[1;36m'
    C_WHITE=$'\033[1;37m'
    LOGO_D1=$'\033[1;36m'
    LOGO_D2=$'\033[1;36m'
    LOGO_D3=$'\033[1;34m'
    LOGO_D4=$'\033[1;34m'
    LOGO_D5=$'\033[1;35m'
    LOGO_D6=$'\033[1;35m'
    LOGO_T1=$'\033[1;37m'
    LOGO_T2=$'\033[1;37m'
    LOGO_T3=$'\033[1;36m'
    LOGO_T4=$'\033[1;36m'
    LOGO_T5=$'\033[0;36m'
    LOGO_T6=$'\033[0;36m'
fi

_charmap=""
command -v locale >/dev/null 2>&1 && _charmap=$(locale charmap 2>/dev/null || true)
case "${_charmap}:${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
    *UTF-8*|*utf8*|*UTF8*) UI_UTF8=1 ;;
esac
unset _charmap

if [ "$UI_UTF8" -eq 1 ]; then
    BOX_TL='╭' BOX_TR='╮' BOX_BL='╰' BOX_BR='╯'
    BOX_H='─' BOX_V='│' BOX_LT='├' BOX_RT='┤' BOX_DH='━'
    SYM_OK='✓' SYM_WARN='!' SYM_ERR='✗' SYM_PTR='▸'
    SYM_ON='●' SYM_ACT='◐' SYM_OFF='○' SYM_DIA='◆' SYM_STAR='★' SYM_SEP='·'
else
    BOX_TL='+' BOX_TR='+' BOX_BL='+' BOX_BR='+'
    BOX_H='-' BOX_V='|' BOX_LT='+' BOX_RT='+' BOX_DH='='
    SYM_OK='+' SYM_WARN='!' SYM_ERR='x' SYM_PTR='>'
    SYM_ON='*' SYM_ACT='~' SYM_OFF='o' SYM_DIA='*' SYM_STAR='*' SYM_SEP='-'
fi

LAUNCHER="/usr/local/bin/DaggerLauncher"
PAQET_BIN="/usr/local/bin/quantom-paqet-x"
OFFLINE_PAQET_SHA256="edb5d928443b3d47e5c7c86ae394dbac117826e7ddb7c27355fbd2cdd9ee1791"
PAQET_RAW_URL="${DAGGER_REPO_BASE:-https://raw.githubusercontent.com/xemadx/DaggerConnect-5.0.0/main/DaggerConnect-5.0.0}/quantom-paqet-x"
SETUP_SCRIPT_URL="${DAGGER_SETUP_URL:-https://raw.githubusercontent.com/xemadx/DaggerConnect-5.0.0/main/setup.sh}"
TRANSPORT_MIN_VERSION="v5.0.0"
LAUNCHER_LATEST_URL="https://github.com/itsFLoKi/daggerConnect/releases/latest/download/DaggerLauncher"
CONFIG_DIR="${CONFIG_DIR:-/etc/DaggerConnect}"
SYSTEMD_DIR="${SYSTEMD_DIR:-/etc/systemd/system}"
TLS_DIR="${TLS_DIR:-/etc/daggerconnect/tls}"
CERTBOT_HOOK_DIR="${CERTBOT_HOOK_DIR:-/etc/letsencrypt/renewal-hooks/deploy}"
CRON_RESTART_HELPER="${DAGGER_CRON_HELPER:-/usr/local/sbin/dagger-cron-restart}"
AUTO_RESTART_HOURS=0
CONFIG=""
CONFIG_FMT=""
SERVICE_NAME=""
SERVICE_FILE=""
TRANSPORT=""
XHTTP_CDN="false"
XHTTP_CDN_HOST=""
XHTTP_CDN_PORT="443"
XHTTP_CDN_IPS=""
XHTTP_INSECURE="true"
XHTTP_ORIGIN_PORT="8443"
XHTTP_PEER_IP=""
XHTTP_PUBLIC_IP=""
XHTTP_CDN_POOL="6"
XHTTP_UP_MAX_BYTES="65536"
XHTTP_BUFFER_BYTES="32768"
XHTTP_PROBE_MS="8000"
XHTTP_SOCKET_BUF_BYTES="131072"
CHANNEL=""
VERSION=""
SERVER_PUBLIC_IP=""
SSL_MODE=""
DOMAIN=""
CERT_FILE=""
KEY_FILE=""
PAQET_IFACE=""
PAQET_LOCAL_IP=""
PAQET_GW_IP=""
PAQET_ROUTER_MAC=""
PAQET_PEER_IP=""
PAQET_MODE="fast"
PAQET_BLOCK="aes-128-gcm"
PAQET_MTU="1350"
PAQET_CONN="6"

_UI_W=76
_UI_SPACES=""
_UI_HS=""
_UI_DHS=""
_UI_COLS_CACHE=""

shopt -s checkwinsize 2>/dev/null || true

ui_init_cache() {
    local cols="${COLUMNS:-}"
    if [ -z "$cols" ]; then
        if [ -n "$_UI_COLS_CACHE" ]; then
            cols="$_UI_COLS_CACHE"
        elif command -v tput >/dev/null 2>&1; then
            cols=$(tput cols 2>/dev/null || echo 80)
            _UI_COLS_CACHE="$cols"
        fi
    fi
    case "$cols" in
        ''|*[!0-9]*) cols=80 ;;
    esac
    if [ "$cols" -lt 76 ]; then
        _UI_W=74
    elif [ "$cols" -gt 86 ]; then
        _UI_W=80
    else
        _UI_W=$((cols - 4))
    fi
    if [ -z "$_UI_SPACES" ]; then
        printf -v _UI_SPACES '%*s' 120 ''
        _UI_HS="${_UI_SPACES// /$BOX_H}"
        _UI_DHS="${_UI_SPACES// /$BOX_DH}"
    fi
}

ui_init_cache

ui_width() {
    printf '%d\n' "$_UI_W"
}

ui_repeat() {
    local ch="$1" count="$2"
    [ "$count" -le 0 ] && return 0
    if [ "$ch" = " " ] && [ "$count" -le 120 ]; then
        printf '%s' "${_UI_SPACES:0:$count}"
    elif [ "$ch" = "$BOX_H" ] && [ "$count" -le 120 ]; then
        printf '%s' "${_UI_HS:0:$count}"
    elif [ "$ch" = "$BOX_DH" ] && [ "$count" -le 120 ]; then
        printf '%s' "${_UI_DHS:0:$count}"
    else
        local out="" i=0
        while [ "$i" -lt "$count" ]; do
            out+="$ch"
            i=$((i + 1))
        done
        printf '%s' "$out"
    fi
}

_ui_set_vlen() {
    local s="$1" out="" esc=$'\033'
    while [[ "$s" == *"${esc}["* ]]; do
        out+="${s%%"${esc}["*}"
        s="${s#*"${esc}["}"
        s="${s#*m}"
    done
    out+="$s"
    _UI_PLAIN="$out"
    _UI_VLEN=${#out}
}

ui_strip_ansi() {
    _ui_set_vlen "$1"
    printf '%s' "$_UI_PLAIN"
}

ui_vis_len() {
    _ui_set_vlen "$1"
    printf '%d' "$_UI_VLEN"
}

ui_pad_visible() {
    local text="$1" target="$2" pad
    _ui_set_vlen "$text"
    pad=$((target - _UI_VLEN))
    if [ "$pad" -gt 0 ]; then
        printf '%s%s' "$text" "${_UI_SPACES:0:$pad}"
    else
        printf '%s' "$text"
    fi
}

ui_box_top() {
    local title="${1:-}" badge="${2:-}" inner="$((_UI_W - 2))"
    if [ -n "$title" ] && [ -n "$badge" ]; then
        local t_txt=" ${SYM_DIA} ${title} " b_txt=" ${badge} "
        local mid_fill=$((inner - 3 - ${#t_txt} - ${#b_txt}))
        [ "$mid_fill" -lt 1 ] && mid_fill=1
        printf '  %b%s%s%b%s%b%s%b%s%b%s%b\n' \
            "$C_BORDER" "$BOX_TL" "${_UI_HS:0:2}" \
            "$C_TITLE" "$t_txt" \
            "$C_BORDER" "${_UI_HS:0:$mid_fill}" \
            "$C_MUTED" "$b_txt" \
            "$C_BORDER" "${BOX_H}${BOX_TR}" "$NC"
    elif [ -n "$title" ]; then
        local t_txt=" ${SYM_DIA} ${title} "
        local right_fill=$((inner - 2 - ${#t_txt}))
        [ "$right_fill" -lt 1 ] && right_fill=1
        printf '  %b%s%s%b%s%b%s%s%b\n' \
            "$C_BORDER" "$BOX_TL" "${_UI_HS:0:2}" \
            "$C_TITLE" "$t_txt" \
            "$C_BORDER" "${_UI_HS:0:$right_fill}" "$BOX_TR" "$NC"
    else
        printf '  %b%s%s%s%b\n' "$C_BORDER" "$BOX_TL" "${_UI_HS:0:$inner}" "$BOX_TR" "$NC"
    fi
}

ui_box_sep() {
    local title="${1:-}" inner="$((_UI_W - 2))"
    if [ -n "$title" ]; then
        local t_txt=" ${title} "
        local fill=$((inner - 2 - ${#t_txt}))
        [ "$fill" -lt 1 ] && fill=1
        printf '  %b%s%s%b%s%b%s%s%b\n' \
            "$C_BORDER" "$BOX_LT" "${_UI_HS:0:2}" \
            "$C_ACCENT2" "$t_txt" \
            "$C_BORDER" "${_UI_HS:0:$fill}" "$BOX_RT" "$NC"
    else
        printf '  %b%s%s%s%b\n' "$C_BORDER" "$BOX_LT" "${_UI_HS:0:$inner}" "$BOX_RT" "$NC"
    fi
}

ui_box_bottom() {
    local inner="$((_UI_W - 2))"
    printf '  %b%s%s%s%b\n' "$C_BORDER" "$BOX_BL" "${_UI_HS:0:$inner}" "$BOX_BR" "$NC"
}

ui_box_line() {
    local content="${1:-}" inner="$((_UI_W - 4))" pad
    _ui_set_vlen "$content"
    pad=$((inner - _UI_VLEN))
    [ "$pad" -lt 0 ] && pad=0
    printf '  %s%s%s %s%s %s%s%s\n' \
        "$C_BORDER" "$BOX_V" "$NC" \
        "$content" "${_UI_SPACES:0:$pad}" \
        "$C_BORDER" "$BOX_V" "$NC"
}

ui_box_center() {
    local content="${1:-}" inner="$((_UI_W - 4))" left_pad right_pad
    _ui_set_vlen "$content"
    left_pad=$(( (inner - _UI_VLEN) / 2 ))
    [ "$left_pad" -lt 0 ] && left_pad=0
    right_pad=$((inner - _UI_VLEN - left_pad))
    [ "$right_pad" -lt 0 ] && right_pad=0
    printf '  %s%s%s %s%s%s %s%s%s\n' \
        "$C_BORDER" "$BOX_V" "$NC" \
        "${_UI_SPACES:0:$left_pad}" "$content" "${_UI_SPACES:0:$right_pad}" \
        "$C_BORDER" "$BOX_V" "$NC"
}

ui_box_kv() {
    local key="$1" val="$2" val_color="${3:-$C_WHITE}" kw="${4:-14}"
    local k_fmt max_val vlen
    printf -v k_fmt '%-*s' "$kw" "$key"
    max_val=$(( _UI_W - 4 - kw - 3 ))
    vlen=${#val}
    if [ "$max_val" -gt 8 ] && [ "$vlen" -gt "$max_val" ]; then
        val="...${val:$((vlen - max_val + 3))}"
    fi
    ui_box_line "${C_MUTED}${k_fmt}${NC} ${C_BORDER}:${NC} ${val_color}${val}${NC}"
}

ui_accent_bar() {
    local label="${1:-}"
    if [ -n "$label" ]; then
        local txt=" ${SYM_DIA} ${label} "
        local rest=$((_UI_W - 3 - ${#txt}))
        [ "$rest" -lt 1 ] && rest=1
        printf '  %b%s%b%s%b%s%b\n' "$C_ACCENT" "${_UI_DHS:0:3}" "$C_TITLE" "$txt" "$C_ACCENT" "${_UI_DHS:0:$rest}" "$NC"
    else
        printf '  %b%s%b\n' "$C_ACCENT" "${_UI_DHS:0:$_UI_W}" "$NC"
    fi
}

show_patch_notice() {
    printf '  %b%s%b %bPatched By @CyberPatcher%b\n' "$C_ACCENT2" "$SYM_DIA" "$NC" "$C_MUTED" "$NC"
}

show_branding() {
    printf '  %b%s DAGGER TUNNEL%b %bv5.0.0%b  %b|%b  %bPatched By @CyberPatcher%b\n' \
        "$C_TITLE" "$SYM_DIA" "$NC" "$C_ACCENT" "$NC" "$C_MUTED" "$NC" "$C_ACCENT2" "$NC"
}

info()  { printf '  %b%s%b %s\n' "$C_MUTED" "$SYM_PTR" "$NC" "$*"; }
ok()    { printf '  %b%s%b  %s\n' "$C_OK" "$SYM_OK" "$NC" "$*"; }
warn()  { printf '  %b%s%b  %b%s%b\n' "$C_WARN" "$SYM_WARN" "$NC" "$YELLOW" "$*" "$NC"; }
step()  { printf '\n  %b%s %s%b\n' "$C_TITLE" "$SYM_PTR" "$*" "$NC"; }

error() {
    if [ -t 2 ] && [ "${TERM:-dumb}" != dumb ] && [ -z "${NO_COLOR+x}" ]; then
        printf '  %b%s Error:%b %s\n' "$C_ERR" "$SYM_ERR" "$NC" "$*" >&2
    else
        printf '  x Error: %s\n' "$*" >&2
    fi
    exit 1
}

hr() {
    echo ""
    ui_box_top "DAGGER TUNNEL" "@CyberPatcher ${SYM_SEP} v5.0.0"
    ui_box_line "${C_WHITE}${*}${NC}"
    ui_box_bottom
    echo ""
}

have_libpcap() {
    if command -v ldconfig >/dev/null 2>&1 && ldconfig -p 2>/dev/null | grep -q 'libpcap\.so'; then
        return 0
    fi
    local d
    for d in /usr/lib /usr/lib64 /lib /lib64 /usr/lib/x86_64-linux-gnu /usr/lib/aarch64-linux-gnu              /lib/x86_64-linux-gnu /lib/aarch64-linux-gnu /usr/local/lib; do
        compgen -G "${d}/libpcap.so*" >/dev/null 2>&1 && return 0
    done
    return 1
}

install_packages() {
    local -a apt=() rpm=() apk=() pac=()
    local mode=apt arg
    for arg in "$@"; do
        if [ "$arg" = "--" ]; then
            case "$mode" in apt) mode=rpm ;; rpm) mode=apk ;; apk) mode=pac ;; esac
            continue
        fi
        case "$mode" in apt) apt+=("$arg") ;; rpm) rpm+=("$arg") ;; apk) apk+=("$arg") ;; pac) pac+=("$arg") ;; esac
    done
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -qq >/dev/null 2>&1
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${apt[@]}" >/dev/null 2>&1
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q "${rpm[@]}" >/dev/null 2>&1
    elif command -v yum >/dev/null 2>&1; then
        yum install -y -q "${rpm[@]}" >/dev/null 2>&1
    elif command -v zypper >/dev/null 2>&1; then
        zypper --non-interactive install "${rpm[@]}" >/dev/null 2>&1
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache "${apk[@]}" >/dev/null 2>&1
    elif command -v pacman >/dev/null 2>&1; then
        pacman -Sy --noconfirm --needed "${pac[@]}" >/dev/null 2>&1
    else
        return 1
    fi
}

ensure_runtime_dependencies() {
    local missing=0 cmd
    for cmd in curl od cmp wc python3 iptables ip; do
        command -v "$cmd" >/dev/null 2>&1 || missing=1
    done
    have_libpcap || missing=1
    [ "$missing" -eq 0 ] && return 0

    info "Installing required system packages..."
    if ! install_packages ca-certificates curl coreutils python3 iptables iproute2 --             ca-certificates curl coreutils python3 iptables iproute --             ca-certificates curl coreutils python3 iptables iproute2 --             ca-certificates curl coreutils python gawk iptables iproute2; then
        command -v curl >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 ||
            error "Missing curl/coreutils/python3 and no supported package manager was found."
    fi
    if ! have_libpcap; then
        install_packages libpcap0.8t64 -- libpcap -- libpcap -- libpcap ||
            install_packages libpcap0.8 -- libpcap -- libpcap -- libpcap || true
    fi
    for cmd in curl od cmp wc python3; do
        command -v "$cmd" >/dev/null 2>&1 || error "Required command is still missing after installation: ${cmd}"
    done
    command -v iptables >/dev/null 2>&1 || warn "iptables is not installed: raw transports may disconnect soon after they connect."
    command -v ip >/dev/null 2>&1 || warn "iproute2 (ip) is not installed: the tun transport cannot create its device."
    have_libpcap || warn "libpcap is not installed: install it (libpcap0.8 / libpcap) before starting the service."
}

ask() {
    local var="$1" prompt="$2" default="$3" input
    while true; do
        if [ -n "$default" ]; then
            printf '  %b?%b  %b%s%b %b[%s]%b: ' "$C_ACCENT" "$NC" "$C_WHITE" "$prompt" "$NC" "$C_GOLD" "$default" "$NC"
        else
            printf '  %b?%b  %b%s%b: ' "$C_ACCENT" "$NC" "$C_WHITE" "$prompt" "$NC"
        fi
        if ! read -r input; then
            printf '\n' >&2
            exit 130
        fi
        [ -z "$input" ] && [ -n "$default" ] && input="$default"
        case "$prompt" in
            *'(y/n)'*)
                case "${input,,}" in
                    y|yes) input=y ;;
                    n|no) input=n ;;
                    *) warn "Enter y or n."; continue ;;
                esac ;;
            *'(yes/no)'*)
                case "${input,,}" in
                    yes) input=yes ;;
                    no) input=no ;;
                    *) warn "Enter yes or no."; continue ;;
                esac ;;
        esac
        break
    done
    printf -v "$var" '%s' "$input"
}

ask_required() {
    local var="$1" prompt="$2"
    while true; do
        ask "$var" "$prompt" ""
        [ -n "${!var}" ] && break
        warn "This field cannot be empty."
    done
}

validate_label() {
    echo "$1" | grep -qE '^[A-Za-z0-9_-]+$'
}

service_name_taken_by_system() {
    local f="${SYSTEMD_DIR}/$1.service"
    if [ -f "/lib/systemd/system/$1.service" ] || [ -f "/usr/lib/systemd/system/$1.service" ]; then
        return 0
    fi
    [ -f "$f" ] && ! grep -qE 'DaggerConnect|DaggerLauncher' "$f"
}

ask_psk() {
    while true; do
        ask_required PSK "$1"
        case "$PSK" in
            *\"*|*\\*) warn "The PSK cannot contain double quotes or backslashes." ;;
            *) break ;;
        esac
    done
}

ask_service_name() {
    local default_name="${1:-}" fmt="${2:-json}" svc_name svc_file

    while true; do
        ask LABEL "Service name" "$default_name"
        if [ -z "$LABEL" ]; then
            warn "Service Name cannot be empty."
            continue
        fi
        if ! validate_label "$LABEL"; then
            warn "Only letters, numbers, - and _ are allowed."
            continue
        fi
        if service_name_taken_by_system "$LABEL"; then
            warn "A system service is already called ${LABEL}. Choose another name."
            continue
        fi

        svc_name="${LABEL}"
        svc_file="${SYSTEMD_DIR}/${svc_name}.service"

        if [ -f "$svc_file" ] || \
           [ -f "${CONFIG_DIR}/${svc_name}.json" ] || \
           [ -f "${CONFIG_DIR}/${svc_name}.yaml" ]; then
            echo ""
            warn "Already exists: ${svc_name}"
            ask OVERWRITE "Overwrite? (y/n)" "n"
            if [ "$OVERWRITE" = "y" ] || [ "$OVERWRITE" = "Y" ]; then
                break
            fi
            info "Enter a different service name."
            echo ""
            continue
        fi

        break
    done

    CONFIG_FMT="$fmt"
    SERVICE_NAME="${LABEL}"
    SERVICE_FILE="${SYSTEMD_DIR}/${SERVICE_NAME}.service"
    CONFIG="${CONFIG_DIR}/${SERVICE_NAME}.${CONFIG_FMT}"

    echo ""
    ui_box_top "Service Identity"
    ui_box_kv "Service Name" "${SERVICE_NAME}" "$C_OK" 14
    ui_box_kv "Config File" "${CONFIG}" "$C_MUTED" 14
    ui_box_bottom
}

detect_server_public_ip() {
    if [ -n "$DC_SERVER_PUBLIC_IP" ] && validate_public_ip "$DC_SERVER_PUBLIC_IP"; then
        echo "$DC_SERVER_PUBLIC_IP"
        return 0
    fi

    local ip
    ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<NF;i++) if($i=="src") {print $(i+1); exit}}')
    if validate_public_ip "$ip"; then
        echo "$ip"
        return 0
    fi

    return 1
}

validate_ip() {
    local value="$1" part
    [[ "$value" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] || return 1
    local -a octets
    IFS=. read -r -a octets <<< "$value"
    for part in "${octets[@]}"; do
        [[ "$part" = "0" || "$part" != 0* ]] || return 1
        (( 10#$part <= 255 )) || return 1
    done
}

validate_public_ip() {
    validate_ip "$1" || return 1
    local a b c d
    IFS=. read -r a b c d <<< "$1"
    (( a > 0 && a < 224 && a != 10 && a != 127 )) || return 1
    (( a != 100 || b < 64 || b > 127 )) || return 1
    (( a != 169 || b != 254 )) || return 1
    (( a != 172 || b < 16 || b > 31 )) || return 1
    (( a != 192 || b != 168 )) || return 1
    (( a != 198 || (b != 18 && b != 19) )) || return 1
    (( a != 192 || b != 0 || (c != 0 && c != 2) )) || return 1
    (( a != 198 || b != 51 || c != 100 )) || return 1
    (( a != 203 || b != 0 || c != 113 )) || return 1
    return 0
}

_dc_alloc_py() {
    local act="$1"
    shift
    DC_ALLOC_ACT="$act" \
    DC_ALLOC_CFG_DIR="${CONFIG_DIR:-/etc/DaggerConnect}" \
    DC_ALLOC_SKIP_SVC="${SERVICE_NAME:-}" \
    python3 - "$@" <<'PY'
import glob, ipaddress, json, os, random, re, socket, subprocess, sys

act = os.environ.get("DC_ALLOC_ACT", "")
cfg_dir = os.environ.get("DC_ALLOC_CFG_DIR", "/etc/DaggerConnect")
skip_svc = (os.environ.get("DC_ALLOC_SKIP_SVC", "") or "").strip()

def add_port_from_addr(val, bucket, owner=""):
    if not val:
        return
    s = str(val).strip()
    m = re.search(r":(\d{1,5})$", s)
    if m:
        p = int(m.group(1))
        if 1 <= p <= 65535:
            bucket.setdefault(p, owner)

def collect_os_ports():
    busy = set()
    for kind, pth in (("tcp", "/proc/net/tcp"), ("tcp", "/proc/net/tcp6"), ("udp", "/proc/net/udp"), ("udp", "/proc/net/udp6")):
        try:
            with open(pth, encoding="utf-8", errors="ignore") as f:
                lines = f.readlines()[1:]
            for ln in lines:
                cols = ln.split()
                if len(cols) < 4:
                    continue
                local_hex, state = cols[1], cols[3]
                if ":" not in local_hex:
                    continue
                port = int(local_hex.rsplit(":", 1)[1], 16)
                if port <= 0:
                    continue
                if kind == "tcp" and state == "0A":
                    busy.add(port)
                elif kind == "udp":
                    busy.add(port)
        except OSError:
            pass
    return busy

def collect_cfg_resources():
    ports = {}
    tun_ips = {}
    tun_names = {}
    if not cfg_dir or not os.path.isdir(cfg_dir):
        return ports, tun_ips, tun_names
    files = sorted(glob.glob(os.path.join(cfg_dir, "*.json")) + glob.glob(os.path.join(cfg_dir, "*.yaml")))
    for fp in files:
        svc = os.path.splitext(os.path.basename(fp))[0]
        if skip_svc and svc == skip_svc:
            continue
        try:
            txt = open(fp, encoding="utf-8", errors="ignore").read()
        except OSError:
            continue
        doc = None
        if fp.endswith(".json") or txt.lstrip().startswith("{"):
            try:
                doc = json.loads(txt)
            except Exception:
                doc = None
        if isinstance(doc, dict):
            tr = str(doc.get("transport", ""))
            for lst in (doc.get("listeners") or []):
                if not isinstance(lst, dict):
                    continue
                addr = str(lst.get("addr", ""))
                add_port_from_addr(addr, ports, f"service {svc}")
                m = re.search(r":(\d{1,5})$", addr)
                if m and tr == "quantum+":
                    ports.setdefault(min(65535, int(m.group(1)) + 10000), f"service {svc} (quantum+ UDP)")
                for mp in (lst.get("maps") or []):
                    if isinstance(mp, dict):
                        add_port_from_addr(mp.get("bind"), ports, f"service {svc} map")
            s5 = doc.get("socks5")
            if isinstance(s5, dict) and s5.get("enabled"):
                add_port_from_addr(s5.get("bind"), ports, f"service {svc} socks5")
            xh = doc.get("xhttp") or {}
            if isinstance(xh, dict):
                cdn = xh.get("cdn") or {}
                if isinstance(cdn, dict) and cdn.get("enabled"):
                    add_port_from_addr(cdn.get("origin_bind"), ports, f"service {svc} origin")
            ipx = doc.get("ipx") or {}
            if isinstance(ipx, dict) and ipx.get("l4_port"):
                try:
                    p = int(ipx["l4_port"])
                    if 1 <= p <= 65535:
                        ports.setdefault(p, f"service {svc} tun")
                except Exception:
                    pass
            tun = doc.get("tun") or {}
            if isinstance(tun, dict):
                for k in ("local_addr", "remote_addr"):
                    ip_v = str(tun.get(k, "")).split("/")[0].strip()
                    if ip_v:
                        tun_ips.setdefault(ip_v, f"service {svc}")
                tname = str(tun.get("name", "")).strip()
                if tname:
                    tun_names.setdefault(tname, svc)
        else:
            # YAML scan (paqet / yaml configs)
            for m in re.finditer(r'(?m)^\s*(?:listen|origin_bind):\s*"?([^"\n]+)"?\s*$', txt):
                add_port_from_addr(m.group(1), ports, f"service {svc}")
            for m in re.finditer(r'(?m)^\s*-\s*listen:\s*"?([^"\n]+)"?\s*$', txt):
                add_port_from_addr(m.group(1), ports, f"service {svc} forward")
            in_listen = False
            for ln in txt.splitlines():
                if re.match(r'^listen:\s*$', ln):
                    in_listen = True
                    continue
                if in_listen:
                    m = re.match(r'^\s+addr:\s*"?([^"\s]+)"?', ln)
                    if m:
                        add_port_from_addr(m.group(1), ports, f"service {svc}")
                        in_listen = False
                    elif not ln.startswith((" ", "\t")):
                        in_listen = False
            for m in re.finditer(r'(?m)^\s*(?:local_addr|remote_addr):\s*"?(\d+\.\d+\.\d+\.\d+)', txt):
                tun_ips.setdefault(m.group(1), f"service {svc}")
            m = re.search(r'(?m)^\s*l4_port:\s*(\d+)', txt)
            if m:
                p = int(m.group(1))
                if 1 <= p <= 65535:
                    ports.setdefault(p, f"service {svc} tun")
            in_tun = False
            for ln in txt.splitlines():
                if re.match(r'^tun:\s*$', ln):
                    in_tun = True
                    continue
                if in_tun:
                    m = re.match(r'^\s+name:\s*"?([A-Za-z0-9_-]{1,15})"?', ln)
                    if m:
                        tun_names.setdefault(m.group(1), svc)
                        in_tun = False
                    elif not ln.startswith((" ", "\t")):
                        in_tun = False
    return ports, tun_ips, tun_names

def collect_os_net():
    gw_ips = set()
    if_ips = {}
    routes = []
    if_names = set()
    try:
        if_names.update(os.listdir("/sys/class/net"))
    except OSError:
        pass
    try:
        out = subprocess.check_output(["ip", "-4", "route", "show"], stderr=subprocess.DEVNULL, text=True, timeout=2)
        for ln in out.splitlines():
            toks = ln.split()
            if "via" in toks and toks.index("via") + 1 < len(toks):
                gw_ips.add(toks[toks.index("via") + 1])
            if toks and "/" in toks[0]:
                try:
                    routes.append(ipaddress.IPv4Network(toks[0], strict=False))
                except ValueError:
                    pass
            elif toks and re.match(r"^\d+\.\d+\.\d+\.\d+$", toks[0]):
                routes.append(ipaddress.IPv4Network(toks[0] + "/32", strict=False))
    except Exception:
        pass
    try:
        out = subprocess.check_output(["ip", "-4", "-o", "addr", "show"], stderr=subprocess.DEVNULL, text=True, timeout=2)
        for ln in out.splitlines():
            cols = ln.split()
            if len(cols) >= 4:
                dev = cols[1]
                ip_part = cols[3].split("/")[0]
                if dev not in ("lo",) and not dev.startswith(("dc", "dagger")):
                    if_ips.setdefault(ip_part, dev)
                elif dev.startswith(("dc", "dagger")):
                    if_ips.setdefault(ip_part, dev)
                try:
                    routes.append(ipaddress.IPv4Network(cols[3], strict=False))
                except ValueError:
                    pass
    except Exception:
        pass
    return gw_ips, if_ips, routes, if_names

def can_bind_port(p):
    for fam, sock_t in ((socket.AF_INET, socket.SOCK_STREAM), (socket.AF_INET, socket.SOCK_DGRAM)):
        try:
            s = socket.socket(fam, sock_t)
            s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            s.bind(("0.0.0.0", p))
            s.close()
        except OSError:
            return False
    return True

def is_port_free(p, os_ports, cfg_ports, excl, mode):
    if p < 1 or p > 65535 or p in excl or p in os_ports or p in cfg_ports:
        return False
    if p == 22:
        return False
    if mode in ("paqet", "test") and p in (80, 443):
        return False
    if mode == "test":
        qplus = min(65535, p + 10000)
        if qplus in excl or qplus in os_ports or qplus in cfg_ports:
            return False
        if not can_bind_port(qplus):
            return False
    return can_bind_port(p)

args = sys.argv[1:]
if act == "port":
    pref = int(args[0]) if len(args) > 0 and args[0].isdigit() else 8443
    excl = {int(x) for x in (args[1].split(",") if len(args) > 1 and args[1] else []) if x.isdigit()}
    mode = args[2] if len(args) > 2 else "normal"
    os_ports = collect_os_ports()
    cfg_ports, _, _ = collect_cfg_resources()
    cands = [pref]
    if mode == "cf":
        cands += [8443, 2053, 2083, 2087, 2096, 443]
    for c in cands:
        if is_port_free(c, os_ports, cfg_ports, excl, mode):
            print(c)
            sys.exit(0)
    rng_hi = 54000 if mode == "test" else 61000
    for _ in range(120):
        p = random.randint(10000, rng_hi)
        if is_port_free(p, os_ports, cfg_ports, excl, mode):
            print(p)
            sys.exit(0)
    for p in range(10000, 65000):
        if is_port_free(p, os_ports, cfg_ports, excl, mode):
            print(p)
            sys.exit(0)
    print(pref)
elif act == "check_port":
    p = int(args[0])
    os_ports = collect_os_ports()
    cfg_ports, _, _ = collect_cfg_resources()
    if p in cfg_ports:
        print(f"configured in {cfg_ports[p]}")
        sys.exit(1)
    if p in os_ports or not can_bind_port(p):
        print("currently listening/bound on this host")
        sys.exit(1)
    sys.exit(0)
elif act == "tun_pair":
    _, tun_ips, _ = collect_cfg_resources()
    gw_ips, if_ips, routes, _ = collect_os_net()
    busy = set(tun_ips.keys()) | gw_ips | set(if_ips.keys())
    def pair_free(a, b):
        if a in busy or b in busy:
            return False
        ip_a, ip_b = ipaddress.IPv4Address(a), ipaddress.IPv4Address(b)
        for net in routes:
            if net.prefixlen >= 8 and (ip_a in net or ip_b in net):
                return False
        return True
    for second in (254, 253, 252, 251):
        for third in range(254, 0, -1):
            a, b = f"10.{second}.{third}.1", f"10.{second}.{third}.2"
            if pair_free(a, b):
                print(f"{a} {b}")
                sys.exit(0)
    for _ in range(100):
        second, third = random.randint(200, 250), random.randint(1, 254)
        a, b = f"10.{second}.{third}.1", f"10.{second}.{third}.2"
        if pair_free(a, b):
            print(f"{a} {b}")
            sys.exit(0)
    print("10.254.254.1 10.254.254.2")
elif act == "check_tun":
    la, ra = args[0], args[1]
    _, tun_ips, _ = collect_cfg_resources()
    gw_ips, if_ips, _, _ = collect_os_net()
    if la in gw_ips or ra in gw_ips:
        gw = la if la in gw_ips else ra
        print(f"default gateway ({gw})")
        sys.exit(1)
    if la in if_ips or ra in if_ips:
        ip_h = la if la in if_ips else ra
        print(f"local interface {if_ips[ip_h]} ({ip_h})")
        sys.exit(1)
    if la in tun_ips or ra in tun_ips:
        ip_h = la if la in tun_ips else ra
        print(f"existing {tun_ips[ip_h]} ({ip_h})")
        sys.exit(1)
    sys.exit(0)
elif act == "tun_name":
    pref = re.sub(r"[^A-Za-z0-9_-]", "", args[0] if args else "dc0")[:15] or "dc0"
    _, _, tun_names = collect_cfg_resources()
    _, _, _, if_names = collect_os_net()
    busy_names = set(tun_names.keys()) | if_names
    if pref not in busy_names:
        print(pref)
        sys.exit(0)
    base = pref[:12]
    for idx in range(2, 999):
        cand = f"{base}{idx}"[:15]
        if cand not in busy_names:
            print(cand)
            sys.exit(0)
    print(pref)
PY
}

pick_smart_port() {
    local pref="${1:-8443}" excl="${2:-}" mode="${3:-normal}" out=""
    out=$(_dc_alloc_py port "$pref" "$excl" "$mode" 2>/dev/null || true)
    case "$out" in
        ''|*[!0-9]*) out="$pref" ;;
    esac
    printf '%s\n' "$out"
}

check_port_occupied() {
    local port="$1"
    if _DC_PORT_REASON=$(_dc_alloc_py check_port "$port" 2>/dev/null); then
        return 1
    fi
    return 0
}

ask_free_port() {
    local _afp_var="$1" _afp_prompt="$2" _afp_pref="$3" _afp_lo="${4:-1}" _afp_hi="${5:-65535}" _afp_mode="${6:-normal}" _afp_excl="${7:-}"
    local _afp_def _afp_val _afp_busy
    _afp_def=$(pick_smart_port "$_afp_pref" "$_afp_excl" "$_afp_mode")
    if [ "$_afp_def" != "$_afp_pref" ]; then
        info "Port ${_afp_pref} is occupied — suggesting free port ${_afp_def}."
    fi
    while true; do
        ask_num_range _afp_val "$_afp_prompt" "$_afp_def" "$_afp_lo" "$_afp_hi"
        if check_port_occupied "$_afp_val"; then
            warn "Port ${_afp_val} is already in use (${_DC_PORT_REASON:-busy on host})."
            ask _afp_busy "Use occupied port ${_afp_val} anyway? (y/n)" "n"
            [ "$_afp_busy" = "y" ] || [ "$_afp_busy" = "Y" ] || continue
        fi
        printf -v "$_afp_var" '%s' "$_afp_val"
        return 0
    done
}

pick_smart_tun_pair() {
    local out=""
    out=$(_dc_alloc_py tun_pair 2>/dev/null || true)
    if [[ "$out" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+[[:space:]]+[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        printf '%s\n' "$out"
    else
        printf '10.254.254.1 10.254.254.2\n'
    fi
}

pick_smart_tun_name() {
    local pref="${1:-dc0}" out=""
    out=$(_dc_alloc_py tun_name "$pref" 2>/dev/null || true)
    if [[ "$out" =~ ^[A-Za-z0-9_-]{1,15}$ ]]; then
        printf '%s\n' "$out"
    else
        printf '%s\n' "${pref:0:15}"
    fi
}

check_tun_addr_collision() {
    local la="$1" ra="$2" hit=""
    if ! hit=$(_dc_alloc_py check_tun "$la" "$ra" 2>/dev/null); then
        if [ -n "$hit" ]; then
            warn "TUN point-to-point IP (${la} <-> ${ra}) collides with ${hit} — starting this TUN can disrupt networking!"
            return 1
        fi
    fi
    return 0
}

ask_server_public_ip() {
    echo ""
    local detected
    detected=$(detect_server_public_ip)

    if [ -n "$detected" ]; then
        info "Server IP : ${detected}  (local configuration)"
        ask USE_DETECTED "Use this IP? (y/n)" "y"
        if [ "$USE_DETECTED" = "y" ] || [ "$USE_DETECTED" = "Y" ]; then
            SERVER_PUBLIC_IP="$detected"
            return
        fi
    else
        warn "No public IPv4 found in local routing. Behind NAT, enter the mapped public IP."
    fi

    while true; do
        ask SERVER_PUBLIC_IP "Enter server public IP manually" "$detected"
        if [ -z "$SERVER_PUBLIC_IP" ]; then
            warn "IP cannot be empty."
            continue
        fi
        if validate_public_ip "$SERVER_PUBLIC_IP"; then
            break
        fi
        warn "Enter a public IPv4 address, not a private, loopback or reserved address."
    done
    info "Public IP : ${SERVER_PUBLIC_IP}  (manual)"
}

ask_transport() {
    echo ""
    QM_PROFILE=""
    ui_box_top "Select Transport Protocol" "1-14 or name"
    ui_box_line "${C_ACCENT}Standard & Web / TLS${NC}"
    ui_box_line "  ${C_GOLD} 1)${NC} ${C_WHITE}tcp${NC}            ${C_MUTED}Direct raw TCP${NC}       ${C_GOLD} 2)${NC} ${C_WHITE}ws${NC}      ${C_MUTED}WebSocket${NC}"
    ui_box_line "  ${C_GOLD} 3)${NC} ${C_WHITE}wss${NC}            ${C_MUTED}WebSocket + TLS${NC}      ${C_GOLD} 4)${NC} ${C_WHITE}http${NC}    ${C_MUTED}HTTP mask${NC}"
    ui_box_line "  ${C_GOLD} 5)${NC} ${C_WHITE}https${NC}          ${C_MUTED}HTTPS mask + TLS${NC}     ${C_GOLD} 9)${NC} ${C_WHITE}xhttp${NC}   ${C_MUTED}Split-HTTP${NC}"
    ui_box_line "  ${C_GOLD}10)${NC} ${C_WHITE}xhttps${NC}         ${C_MUTED}Split-HTTP + TLS / Cloudflare CDN${NC}"
    ui_box_sep
    ui_box_line "${C_ACCENT2}Anti-DPI / High-Throughput / Raw${NC}"
    ui_box_line "  ${C_GOLD} 6)${NC} ${C_WHITE}quantum${NC}        ${C_MUTED}Multi-carrier raw${NC}    ${C_GOLD} 7)${NC} ${C_WHITE}quantum+${NC} ${C_MUTED}UDP+knock${NC}"
    ui_box_line "  ${C_GOLD}12)${NC} ${C_WHITE}quantum-gaming${NC} ${C_MUTED}Low-latency gaming${NC}   ${C_GOLD}13)${NC} ${C_WHITE}nova${NC}    ${C_MUTED}Fast stream${NC}"
    ui_box_line "  ${C_GOLD}14)${NC} ${C_WHITE}quantom-paqet-x${NC} ${C_MUTED}Raw KCP/Pcap packet tunnel${NC}"
    ui_box_sep
    ui_box_line "${C_OK}Layer-3 & IPv6${NC}"
    ui_box_line "  ${C_GOLD} 8)${NC} ${C_WHITE}tun${NC}            ${C_MUTED}L3 TUN (IPX/DCPI)${NC}    ${C_GOLD}11)${NC} ${C_WHITE}dc6${NC}     ${C_MUTED}IPv6 tunnel${NC}"
    ui_box_bottom
    echo ""
    while true; do
        ask T_CHOICE "Transport" "1"
        case "$T_CHOICE" in
            1|tcp)     TRANSPORT="tcp";     break ;;
            2|ws)      TRANSPORT="ws";      break ;;
            3|wss)     TRANSPORT="wss";     break ;;
            4|http)    TRANSPORT="http";    break ;;
            5|https)   TRANSPORT="https";   break ;;
            6|quantum) TRANSPORT="quantum"; break ;;
            7|quantum+|quantumplus|qplus) TRANSPORT="quantum+"; break ;;
            8|tun)     TRANSPORT="tun";     break ;;
            9|xhttp)   TRANSPORT="xhttp";   break ;;
            10|xhttps) TRANSPORT="xhttps";  break ;;
            11|dc6) TRANSPORT="dc6"; break ;;
            12|quantum-gaming|quantumgaming|qgaming)
                TRANSPORT="quantum"; QM_PROFILE="gaming"
                info "Quantum Gaming is Quantum with quantum.profile=gaming. Use it on BOTH endpoints."
                break ;;
            13|nova) TRANSPORT="nova"; break ;;
            14|quantom-paqet-x|paqet-x|paqet)
                TRANSPORT="quantom-paqet-x"
                info "quantom-paqet-x uses raw TCP/KCP packets (auto-detects interface, local IP, gateway MAC, and applies iptables rules)."
                break ;;
            *) warn "Please enter 1-14 or transport name." ;;
        esac
    done
    case "$TRANSPORT" in
        tcp|ws|wss|http|https|xhttp|xhttps)
            info "If this does not stay connected on your route, use quantum, nova or tun instead." ;;
    esac
}

select_transport_release() {
    CHANNEL="offline"; VERSION="v5.0.0"
    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        if [ -x "$PAQET_BIN" ]; then
            VERSION=$("$PAQET_BIN" version 2>/dev/null | awk '/^Version:/ {print $2; exit}')
        fi
        VERSION="${VERSION:-latest}"
        info "quantom-paqet-x (${VERSION}): raw-packet KCP tunnel; use matching key/mode/cipher/MTU on BOTH peers."
        return 0
    fi
    local min="$TRANSPORT_MIN_VERSION"
    case "$TRANSPORT" in
        nova|quantum|quantum+) info "${TRANSPORT}: the same version (${min}+) is needed on BOTH endpoints." ;;
    esac
    ask_version "$1" "$min" "$min"
    info "Version : ${VERSION} (${CHANNEL})"
}

version_at_least() {
    python3 -c '
import re, sys
def version(s):
    if not re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+", s): raise ValueError()
    return tuple(map(int, s[1:].split(".")))
try:
    sys.exit(0 if version(sys.argv[1]) >= version(sys.argv[2]) else 1)
except ValueError:
    sys.exit(1)
' "$1" "$2"
}

config_needs_new_transport_core() {
    python3 -c '
import json, re, sys
targets = tuple(sys.argv[2].split(",")) if len(sys.argv) > 2 and sys.argv[2] else ("dc6",)
try:
    text = open(sys.argv[1], encoding="utf-8").read()
    try:
        doc = json.loads(text)
        nodes = [doc] + doc.get("paths", []) + doc.get("listeners", [])
        found = any(n.get("transport") in targets for n in nodes)
    except (ValueError, TypeError, AttributeError):
        found = re.search(r"(?m)^\s*(?:-\s*)?transport\s*:\s*[\x22\x27]?(?:" + "|".join(map(re.escape, targets)) + r")[\x22\x27]?\s*(?:#.*)?$", text) is not None
    sys.exit(0 if found else 1)
except OSError:
    sys.exit(1)
' "$1" "${2:-}"
}

validate_transport_ip() {
    python3 -c '
import ipaddress, sys
try:
    value, family, side = sys.argv[1:]
    if "%" in value: raise ValueError()
    ip = ipaddress.ip_address(value)
    valid = ip.version == int(family) and not ip.is_multicast and not ip.is_loopback and not ip.is_link_local
    if ip.version == 6:
        valid = valid and ip.ipv4_mapped is None and (not ip.is_unspecified or side == "server")
    else:
        valid = valid and not ip.is_unspecified and str(ip) != "255.255.255.255"
    sys.exit(0 if valid else 1)
except ValueError:
    sys.exit(1)
' "$1" "$2" "$3"
}

local_has_transport_ip() {
    ip -j addr show 2>/dev/null | python3 -c '
import ipaddress, json, sys
try:
    wanted = ipaddress.ip_address(sys.argv[1])
    found = any(ipaddress.ip_address(a["local"]) == wanted
                for iface in json.load(sys.stdin) for a in iface.get("addr_info", []) if "local" in a)
    sys.exit(0 if found else 1)
except (ValueError, KeyError):
    sys.exit(1)
' "$1"
}

ask_dc6_address() {
    local side="$1" value default=""
    [ "$side" = "server" ] && default="::"
    info "IPv4 for licensing; IPv6 for the tunnel."
    while true; do
        if [ "$side" = "server" ]; then
            ask value "Local IPv6 to listen on (:: = all IPv6 interfaces, no port)" "$default"
        else
            ask_required value "Server IPv6 for tunnel traffic (address only, no port)"
        fi
        value="${value#[}"; value="${value%]}"
        if ! validate_transport_ip "$value" 6 "$side"; then
            warn "Enter an IPv6 unicast address; no IPv4, zone, link-local address or port."
            continue
        fi
        if [ "$side" = "server" ] && [ "$value" != "::" ] && ! local_has_transport_ip "$value"; then
            warn "That IPv6 is not assigned locally. Choose a local address or ::."
            continue
        fi
        DC6_IPV6="$value"
        break
    done
}

lane_tcp_port() {
    local p="$1"
    if [ $((p + 256)) -le 65535 ]; then echo $((p + 256)); else echo $((p - 257)); fi
}

show_firewall_note() {
    local port="$1" lane knock
    lane=$(lane_tcp_port "$port")
    knock=$((port + 10000)); [ "$knock" -gt 65535 ] && knock=$((port - 1000))
    case "$TRANSPORT" in
        tcp|ws|wss|http|https)
            echo -e "  ${DIM}Firewall: TCP ${port}.${NC}" ;;
        xhttp|xhttps)
            [ "$XHTTP_CDN" = "true" ] || echo -e "  ${DIM}Firewall: TCP ${port}.${NC}" ;;
        quantum+)
            echo -e "  ${YELLOW}Firewall: UDP ${port}, UDP ${knock} (knock) and TCP ${lane} (lane, used where UDP is cut).${NC}" ;;
        quantum)
            echo -e "  ${YELLOW}Firewall: TCP ${port}..$((port + 255)) (raw range) and TCP ${lane} (lane).${NC}" ;;
        nova)
            echo -e "  ${YELLOW}Firewall: TCP ${port}..$((port + 255)) (raw range) and TCP ${lane} (lane).${NC}"
            echo -e "  ${DIM}Client side: TCP ${lane} in is optional; the lanes pick whichever side opens them faster.${NC}" ;;
        tun)
            echo -e "  ${YELLOW}Firewall: TCP $(lane_tcp_port "${TUN_L4_PORT:-443}") (lane; the raw wire needs no port).${NC}" ;;
        quantom-paqet-x)
            echo -e "  ${YELLOW}Firewall: TCP ${port} (raw/mangle iptables NOTRACK & RST-DROP rules applied automatically by systemd).${NC}" ;;
    esac
}

show_new_transport_summary() {
    local side="$1" port
    if [ "$side" = "server" ]; then port="$PORT"; else port="$SERVER_PORT"; fi
    case "$TRANSPORT" in
        dc6)
            info "IPv6 tunnel endpoint : [${DC6_IPV6}]:${port}"
            info "License IPv4 : ${SERVER_PUBLIC_IP:-${SERVER_IP}}"
            warn "Allow TCP and UDP on the tunnel port in the server's IPv6 firewall; both hosts need working IPv6 routing."
            ;;
    esac
    return 0
}

ask_xhttp() {
    local side="$1"
    echo ""
    ui_box_top "xhttp Settings"
    ui_box_line "${C_MUTED}Configure the HTTP path (must match the remote peer).${NC}"
    ui_box_bottom
    echo ""
    ask XHTTP_PATH "URL path  (must match the other side)" "/api/v2"
    case "$XHTTP_PATH" in
        /*) ;;
        *) XHTTP_PATH="/$XHTTP_PATH" ;;
    esac

    if [ "$side" = "client" ]; then
        echo ""
        ui_box_top "Upload Mode" "1-3"
        ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}auto${NC}       ${C_MUTED}(recommended - adaptive)${NC}"
        ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}streaming${NC}  ${C_MUTED}(single stream-up)${NC}"
        ui_box_line "  ${C_GOLD}3)${NC} ${C_WHITE}sequenced${NC}  ${C_MUTED}(packet-up chunks)${NC}"
        ui_box_bottom
        echo ""
        while true; do
            ask XHTTP_MODE_CHOICE "Upload mode" "1"
            case "$XHTTP_MODE_CHOICE" in
                1|auto) XHTTP_MODE="auto"; break ;;
                2|stream|streaming|stream-up) XHTTP_MODE="stream-up"; break ;;
                3|packet|sequenced|packet-up) XHTTP_MODE="packet-up"; break ;;
                *) warn "Choose 1-3." ;;
            esac
        done
    else
        XHTTP_MODE="auto"
    fi
}

ask_xhttp_cdn() {
    local side="$1"
    XHTTP_CDN="false"
    XHTTP_CDN_HOST=""
    XHTTP_CDN_PORT="443"
    XHTTP_CDN_IPS=""
    XHTTP_INSECURE="true"
    XHTTP_ORIGIN_PORT="8443"
    XHTTP_PEER_IP=""
    XHTTP_PUBLIC_IP=""

    echo ""
    echo -e "  ${YELLOW}Answer the same on both sides.${NC}"
    echo ""
    ask XHTTP_CDN_CHOICE "Use Cloudflare (y/n)" "n"
    case "$XHTTP_CDN_CHOICE" in
        y|Y|yes) ;;
        *) return ;;
    esac

    XHTTP_CDN="true"
    XHTTP_INSECURE="false"

    if [ "$side" = "client" ]; then
        echo ""
        echo -e "  ${BOLD}This side is the origin${NC}"
        echo -e "  ${DIM}Cloudflare connects to THIS machine. Point your domain's DNS record${NC}"
        echo -e "  ${DIM}here, orange cloud on, and open the port below in the firewall.${NC}"
        echo ""
        ask_free_port XHTTP_ORIGIN_PORT "Origin port" 8443 1 65535 normal

        echo ""
        local mine
        mine=$(detect_server_public_ip)
        while true; do
            ask XHTTP_PUBLIC_IP "Client IP  (blank = skip)" "$mine"
            [ -z "$XHTTP_PUBLIC_IP" ] && break
            validate_ip "$XHTTP_PUBLIC_IP" && break
            warn "That is not an IP address."
        done
        return
    fi

    ask_required XHTTP_CDN_HOST "Your Cloudflare-proxied domain  (e.g. cdn.example.com)"
    echo ""
    echo -e "  ${YELLOW}That domain's DNS record must point at the FOREIGN server,${NC}"
    echo -e "  ${YELLOW}not at this one, with the orange cloud on.${NC}"
    echo ""
    echo -e "  ${DIM}Cloudflare forwards these HTTPS ports only:${NC}"
    echo -e "  ${DIM}443, 2053, 2083, 2087, 2096, 8443${NC}"
    echo -e "  ${DIM}Use the same port the far side waits on.${NC}"
    ask_num_range XHTTP_CDN_PORT "Port" 443 1 65535
    echo ""
    echo -e "  ${BOLD}Edge IPv4 addresses (comma-separated)${NC}"
    echo ""
    while true; do
        ask_required XHTTP_CDN_IPS "Edge addresses"
        if validate_edge_ips "$XHTTP_CDN_IPS"; then
            break
        fi
    done
    XHTTP_CDN_IPS="$(normalize_edge_ips "$XHTTP_CDN_IPS")"
    ok "Edge addresses: ${XHTTP_CDN_IPS}"

    echo ""
    echo ""
    ask_num_range XHTTP_CDN_POOL "Connections" 6 1 64

    echo ""
    while true; do
        ask XHTTP_PEER_IP "Client IPv4 (blank = any)" ""
        [ -z "$XHTTP_PEER_IP" ] && break
        validate_ip "$XHTTP_PEER_IP" && break
        warn "Enter a valid IPv4 address."
    done
    [ -n "$XHTTP_PEER_IP" ] && ok "Only ${XHTTP_PEER_IP} will be accepted"
    return 0
}

validate_edge_ips() {
    local list="$1" ip bad=0 count=0
    IFS=',' read -ra _VIPS <<< "$list"
    for ip in "${_VIPS[@]}"; do
        ip="$(echo "$ip" | xargs)"
        [ -z "$ip" ] && continue
        count=$((count + 1))
        if ! [[ "$ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
            warn "\"${ip}\" is not an IP address."
            bad=1
            continue
        fi
        local o
        for o in ${ip//./ }; do
            if [ "$o" -gt 255 ] 2>/dev/null; then
                warn "\"${ip}\" is not a valid IP address (${o} is above 255)."
                bad=1
                break
            fi
        done
    done
    if [ "$count" -eq 0 ]; then
        warn "Enter at least one address."
        return 1
    fi
    [ "$bad" -eq 0 ]
}

normalize_edge_ips() {
    local list="$1" out="" ip
    local -a _NIPS
    IFS=',' read -ra _NIPS <<< "$list"
    for ip in "${_NIPS[@]}"; do
        ip="$(echo "$ip" | xargs)"
        [ -z "$ip" ] && continue
        case ",${out}," in *",${ip},"*) continue ;; esac
        [ -n "$out" ] && out="${out},"
        out="${out}${ip}"
    done
    printf '%s' "$out"
}

build_edge_ips_json() {
    local ips="$1" out="" ip
    [ -z "$ips" ] && { printf ''; return; }
    IFS=',' read -ra _EIPS <<< "$ips"
    for ip in "${_EIPS[@]}"; do
        ip="$(echo "$ip" | xargs)"
        [ -z "$ip" ] && continue
        [ -n "$out" ] && out="${out}, "
        out="${out}\"${ip}\""
    done
    printf '%s' "$out"
}

build_edge_ips_yaml() {
    printf '[%s]' "$(build_edge_ips_json "$1")"
}

install_certbot() {
    if command -v certbot &>/dev/null; then
        ok "certbot already installed."
        return
    fi
    info "Installing certbot..."
    if command -v apt-get &>/dev/null; then
        apt-get update -qq
        apt-get install -y -qq certbot
    elif command -v yum &>/dev/null; then
        yum install -y -q certbot
    elif command -v dnf &>/dev/null; then
        dnf install -y -q certbot
    else
        error "Cannot install certbot — package manager not found. Install it manually."
    fi
    ok "certbot installed."
}

obtain_cert_auto() {
    local domain="$1"
    local cert_dir="/etc/letsencrypt/live/${domain}"

    install_certbot

    if ss -tlnp 2>/dev/null | grep -q ':80 '; then
        error "Port 80 is busy. Free it before requesting a certificate."
    fi

    info "Obtaining SSL certificate for: ${domain}"
    if certbot certonly \
        --standalone \
        --non-interactive \
        --agree-tos \
        --register-unsafely-without-email \
        -d "$domain" \
        --http-01-port 80; then
        ok "Certificate obtained successfully."
    else
        error "certbot failed. Make sure port 80 is open and domain points to this server."
    fi

    CERT_FILE="${cert_dir}/fullchain.pem"
    KEY_FILE="${cert_dir}/privkey.pem"

    if [ ! -f "$CERT_FILE" ] || [ ! -f "$KEY_FILE" ]; then
        error "Certificate files not found at ${cert_dir}"
    fi

    ok "Cert : ${CERT_FILE}"
    ok "Key  : ${KEY_FILE}"

    local hook_dir="${CERTBOT_HOOK_DIR}"
    mkdir -p "$hook_dir"
    cat > "${hook_dir}/daggerconnect-${SERVICE_NAME}.sh" << EOF
#!/bin/bash
systemctl restart ${SERVICE_NAME} 2>/dev/null || true
EOF
    chmod +x "${hook_dir}/daggerconnect-${SERVICE_NAME}.sh"
    ok "Auto-renew hook installed."
}

install_openssl() {
    command -v openssl &>/dev/null && return
    info "Installing openssl..."
    if command -v apt-get &>/dev/null; then
        apt-get update -qq && apt-get install -y -qq openssl
    elif command -v yum &>/dev/null; then
        yum install -y -q openssl
    elif command -v dnf &>/dev/null; then
        dnf install -y -q openssl
    else
        error "Cannot install openssl — package manager not found. Install it manually."
    fi
}

make_self_signed_cert() {
    local domain="$1"
    local dir="${TLS_DIR}"

    install_openssl
    mkdir -p "$dir"
    CERT_FILE="${dir}/${SERVICE_NAME}.crt"
    KEY_FILE="${dir}/${SERVICE_NAME}.key"

    info "Creating a self-signed certificate for ${domain} ..."
    if ! openssl req -x509 -newkey rsa:2048 -sha256 -days 3650 -nodes \
            -keyout "$KEY_FILE" -out "$CERT_FILE" \
            -subj "/CN=${domain}" \
            -addext "subjectAltName=DNS:${domain}" >/dev/null 2>&1; then
        openssl req -x509 -newkey rsa:2048 -sha256 -days 3650 -nodes \
            -keyout "$KEY_FILE" -out "$CERT_FILE" \
            -subj "/CN=${domain}" >/dev/null 2>&1 \
            || error "openssl could not create the certificate."
    fi
    chmod 600 "$KEY_FILE"
    chmod 644 "$CERT_FILE"
    ok "Cert : ${CERT_FILE}"
    ok "Key  : ${KEY_FILE}"
    ok "Valid for 10 years. Set Cloudflare's SSL mode to \"Full\"."
}

ask_ssl_cert() {
    echo ""
    ui_box_top "TLS Certificate" "1-3"
    ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}Self-signed${NC}    ${C_OK}(recommended - instant 10-yr cert)${NC}"
    ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}Let's Encrypt${NC}  ${C_MUTED}(requires DNS + TCP port 80)${NC}"
    ui_box_line "  ${C_GOLD}3)${NC} ${C_WHITE}Custom${NC}         ${C_MUTED}(existing .pem / .crt & .key)${NC}"
    ui_box_bottom
    echo ""
    while true; do
        ask SSL_CHOICE "Certificate" "1"
        case "$SSL_CHOICE" in
            1|self|selfsigned) SSL_MODE="self";   break ;;
            2|auto|letsencrypt) SSL_MODE="auto";  break ;;
            3|custom)          SSL_MODE="custom"; break ;;
            *) warn "Please enter 1, 2 or 3." ;;
        esac
    done

    case "$SSL_MODE" in
        self)
            echo ""
            local def_domain="${XHTTP_CDN_HOST:-daggerconnect.local}"
            ask DOMAIN "Domain name" "$def_domain"
            echo ""
            make_self_signed_cert "$DOMAIN"
            ;;
        auto)
            echo ""
            info "DNS must point here and TCP port 80 must be reachable."
            ask_required DOMAIN "Domain name  (e.g. tunnel.example.com)"
            echo ""
            obtain_cert_auto "$DOMAIN"
            ;;
        custom)
            echo ""
            while true; do
                ask_required CERT_FILE "Certificate file path  (e.g. /etc/ssl/certs/cert.pem)"
                [ -f "$CERT_FILE" ] && break
                warn "File not found: ${CERT_FILE}"
            done
            while true; do
                ask_required KEY_FILE "Private key file path  (e.g. /etc/ssl/private/key.pem)"
                [ -f "$KEY_FILE" ] && break
                warn "File not found: ${KEY_FILE}"
            done
            echo ""
            ok "Cert : ${CERT_FILE}"
            ok "Key  : ${KEY_FILE}"
            ;;
    esac
}

tune_network() {
    info "This core tunes kernel buffer/queue ceilings automatically at tunnel startup."
    info "Existing sysctl files, congestion control and interface queues are preserved."
}

download_latest_launcher() {
    local source="$BUNDLE_DIR/DaggerConnect" installed_source actual version wrapper=""
    [ -f "$source" ] || { warn "Keep install.sh beside DaggerConnect from this bundle."; return 1; }
    actual=$(sha256sum "$source" | awk '{print $1}')
    [ "$actual" = "$OFFLINE_WRAPPER_SHA256" ] || { warn "Bundle checksum mismatch; nothing installed."; return 1; }
    installed_source="$source"
    version=$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}')
    if ! python3 -c 'import sys; v=tuple(map(int,sys.argv[1].split(".")));sys.exit(0 if v >= (2,34) else 1)' "$version"; then
        info "Installing a private compatibility runtime."
        offline_install_runtime || return 1
        wrapper=$(mktemp "$BUNDLE_DIR/.dagger-wrapper.XXXXXX") || return 1
        {
            printf '#!/usr/bin/env bash\nexport DAGGER_RUNTIME_DIR=%q\n' "$OFFLINE_RUNTIME_ROOT/lib"
            tail -n +2 "$source"
        } > "$wrapper" || { rm -f "$wrapper"; return 1; }
        installed_source="$wrapper"
    fi
    mkdir -p "$(dirname "$LAUNCHER")" || { [ -z "$wrapper" ] || rm -f "$wrapper"; return 1; }
    if [ -f "$LAUNCHER" ] && cmp -s "$installed_source" "$LAUNCHER"; then
        [ -z "$wrapper" ] || rm -f "$wrapper"
        info "This build is already installed."
        return 0
    fi
    if [ -e "$LAUNCHER" ]; then
        cp -p "$LAUNCHER" "${LAUNCHER}.backup-$(date -u +%Y%m%dT%H%M%S)-$$" || { [ -z "$wrapper" ] || rm -f "$wrapper"; return 1; }
    fi
    install -m 755 "$installed_source" "${LAUNCHER}.new" && mv -f "${LAUNCHER}.new" "$LAUNCHER"
    local rc=$?
    [ -z "$wrapper" ] || rm -f "$wrapper"
    return "$rc"
}



ensure_launcher() {
    info "Checking bundled offline build v5.0.0..."
    download_latest_launcher || error "Bundled core installation failed."
    ok "Offline core ready: ${LAUNCHER}"
}

ensure_paqet_binary() {
    local src="$BUNDLE_DIR/quantom-paqet-x" tmp actual
    if [ ! -f "$src" ]; then
        info "Fetching quantom-paqet-x binary..."
        tmp=$(mktemp "${BUNDLE_DIR}/.paqet.XXXXXX" 2>/dev/null || mktemp "/tmp/.paqet.XXXXXX") || error "Cannot create temp file."
        if command -v curl >/dev/null 2>&1; then
            curl --fail --silent --show-error --location --retry 3 --retry-delay 2 --connect-timeout 15 -o "$tmp" "$PAQET_RAW_URL" || { rm -f "$tmp"; error "Failed to download quantom-paqet-x binary."; }
        elif command -v wget >/dev/null 2>&1; then
            wget -q -O "$tmp" "$PAQET_RAW_URL" || { rm -f "$tmp"; error "Failed to download quantom-paqet-x binary."; }
        else
            rm -f "$tmp"
            error "curl or wget is required to fetch quantom-paqet-x."
        fi
        chmod 755 "$tmp"
        mv -f "$tmp" "$src" || error "Cannot save quantom-paqet-x into ${BUNDLE_DIR}."
    fi
    if [ -n "$OFFLINE_PAQET_SHA256" ]; then
        actual=$(sha256sum "$src" | awk '{print tolower($1)}')
        [ "$actual" = "$OFFLINE_PAQET_SHA256" ] || error "quantom-paqet-x checksum mismatch."
    fi
    mkdir -p "$(dirname "$PAQET_BIN")" || error "Cannot create $(dirname "$PAQET_BIN")."
    if [ ! -x "$PAQET_BIN" ] || ! cmp -s "$src" "$PAQET_BIN"; then
        if [ -e "$PAQET_BIN" ]; then
            cp -p "$PAQET_BIN" "${PAQET_BIN}.backup-$(date -u +%Y%m%dT%H%M%S)-$$" 2>/dev/null || true
        fi
        install -m 755 "$src" "${PAQET_BIN}.new" && mv -f "${PAQET_BIN}.new" "$PAQET_BIN" || error "Cannot install ${PAQET_BIN}."
    fi
    ok "quantom-paqet-x ready: ${PAQET_BIN}"
}

update_launcher() {
    hr "Install bundled offline core"
    echo ""

    step "Installing bundled offline core..."
    if ! download_latest_launcher; then
        error "Bundled installation failed. ${LAUNCHER} was left untouched."
    fi
    ok "DaggerLauncher updated : ${LAUNCHER}"
    if [ -f "$BUNDLE_DIR/quantom-paqet-x" ] || [ -x "$PAQET_BIN" ]; then
        ensure_paqet_binary
    fi

    mapfile -t SERVICES < <(list_services)
    local running=()
    for svc in "${SERVICES[@]}"; do
        systemctl is-active --quiet "$svc" && running+=("$svc")
    done

    if [ ${#running[@]} -eq 0 ]; then
        info "No running services to restart. The new launcher will be used the next time a service starts."
        return 0
    fi

    echo ""
    echo -e "  ${DIM}A running service keeps using the OLD launcher process in memory until${NC}"
    echo -e "  ${DIM}it restarts -- the file on disk alone isn't enough.${NC}"
    echo "    Currently running: ${running[*]}"
    echo ""
    ask RESTART_NOW "Restart these now so the update takes effect? (y/n)" "y"
    if [ "$RESTART_NOW" = "y" ] || [ "$RESTART_NOW" = "Y" ]; then
        for svc in "${running[@]}"; do
            step "Restarting ${svc} ..."
            systemctl restart "$svc"
            sleep 2
            if systemctl is-active --quiet "$svc"; then ok "Running."; else warn "Failed to start -- check: journalctl -u ${svc}"; fi
        done
    else
        warn "Not restarted -- the update won't take effect until you restart manually (menu option 4, or 'systemctl restart <service>')."
    fi
}

update_panel() {
    hr "Update Panel & Core"
    echo ""
    step "Checking GitHub for updates..."
    local tmp_setup old_inst="" new_inst="" old_sums="" new_sums=""
    tmp_setup=$(mktemp "/tmp/.dc-setup.XXXXXX") || { warn "Cannot create temp file."; return 0; }

    local dl_ok=0
    if command -v curl >/dev/null 2>&1; then
        curl --fail --silent --show-error --location --retry 3 --retry-delay 2 --connect-timeout 15 -o "$tmp_setup" "$SETUP_SCRIPT_URL" && dl_ok=1
    elif command -v wget >/dev/null 2>&1; then
        wget -q -O "$tmp_setup" "$SETUP_SCRIPT_URL" && dl_ok=1
    else
        rm -f -- "$tmp_setup"
        warn "curl or wget is required to update."
        return 0
    fi

    if [ "$dl_ok" -ne 1 ] || [ ! -s "$tmp_setup" ] || ! bash -n "$tmp_setup" 2>/dev/null; then
        rm -f -- "$tmp_setup"
        warn "Failed to download a valid update script from GitHub."
        return 0
    fi

    [ -f "$BUNDLE_DIR/install.sh" ] && old_inst=$(sha256sum "$BUNDLE_DIR/install.sh" 2>/dev/null | awk '{print $1}')
    [ -f "$BUNDLE_DIR/SHA256SUMS" ] && old_sums=$(sha256sum "$BUNDLE_DIR/SHA256SUMS" 2>/dev/null | awk '{print $1}')

    local upd_rc=0
    DAGGER_UPDATE_ONLY=1 DAGGER_BUNDLE_DIR="$BUNDLE_DIR" bash "$tmp_setup" || upd_rc=$?
    rm -f -- "$tmp_setup"
    if [ "$upd_rc" -ne 0 ]; then
        warn "Update failed (exit ${upd_rc}). Existing installation was kept."
        return 0
    fi

    if [ -f "$BUNDLE_DIR/quantom-paqet-x" ] && { [ ! -x "$PAQET_BIN" ] || ! cmp -s "$BUNDLE_DIR/quantom-paqet-x" "$PAQET_BIN"; }; then
        install -m 755 "$BUNDLE_DIR/quantom-paqet-x" "${PAQET_BIN}.new" && mv -f "${PAQET_BIN}.new" "$PAQET_BIN" && ok "quantom-paqet-x synced: ${PAQET_BIN}"
    fi
    if [ -f "$BUNDLE_DIR/DaggerConnect" ] && [ -f "$LAUNCHER" ]; then
        download_latest_launcher >/dev/null 2>&1 || true
    fi

    [ -f "$BUNDLE_DIR/install.sh" ] && new_inst=$(sha256sum "$BUNDLE_DIR/install.sh" 2>/dev/null | awk '{print $1}')
    [ -f "$BUNDLE_DIR/SHA256SUMS" ] && new_sums=$(sha256sum "$BUNDLE_DIR/SHA256SUMS" 2>/dev/null | awk '{print $1}')

    if [ "$old_inst" != "$new_inst" ] || [ "$old_sums" != "$new_sums" ]; then
        echo ""
        ok "DaggerConnect updated to the latest version!"
        info "Reloading into the updated panel..."
        pause
        exec bash "$BUNDLE_DIR/install.sh"
    else
        echo ""
        ok "Already up to date (all bundle files verified)."
    fi
}

parse_version_list() {
    python3 -c '
import json, re, sys
try:
    data = json.load(sys.stdin)
    if not isinstance(data, dict) or data.get("ok") is False:
        raise ValueError("version service returned an error")
    channels = data.get("channels", data)
    if not isinstance(channels, dict):
        raise ValueError("invalid channels object")
    rows = []
    for channel in ("release", "beta"):
        entry = channels.get(channel, [])
        versions = entry.get("versions", []) if isinstance(entry, dict) else entry
        if not isinstance(versions, list):
            raise ValueError("invalid versions array")
        for version in versions:
            if isinstance(version, str) and re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+", version):
                row = channel + "\t" + version
                if row not in rows:
                    rows.append(row)
    print("\n".join(rows))
except (ValueError, TypeError) as exc:
    print("Cannot parse version list: " + str(exc), file=sys.stderr)
    sys.exit(1)
'
}

ask_version() {
    CHANNEL="offline"; VERSION="v5.0.0"
    info "Pinned offline build v5.0.0; use the same build on BOTH peers."
}

ask_channel_manual() {
    local required_min="${1:-}" release_min="${2:-${1:-}}"
    echo ""
    echo -e "  ${BOLD}Release Channel:${NC}"
    echo "    1)  release"
    echo "    2)  beta"
    echo ""
    while true; do
        ask CH_CHOICE "Channel" "1"
        case "$CH_CHOICE" in
            1|release) CHANNEL="release"; break ;;
            2|beta)    CHANNEL="beta";    break ;;
            *) warn "Please enter 1 (release) or 2 (beta)." ;;
        esac
    done
    info "Channel : ${CHANNEL}"
    [ "$CHANNEL" != release ] || required_min="$release_min"

    echo ""
    if [ -n "$required_min" ]; then
        info "Enter a published version >= ${required_min}; 'latest' cannot be verified here."
    else
        info "Enter vN.N.N, or leave empty to track latest on ${CHANNEL}."
    fi
    while true; do
        ask VER_INPUT "Version${required_min:+ (minimum ${required_min})}" ""
        if [ -z "$VER_INPUT" ] && [ -z "$required_min" ]; then
            VERSION="latest"
            break
        fi
        if echo "$VER_INPUT" | grep -qE '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
            if [ -n "$required_min" ] && ! version_at_least "$VER_INPUT" "$required_min"; then
                warn "This transport requires ${required_min} or newer."
                continue
            fi
            VERSION="$VER_INPUT"
            break
        fi
        warn "Use vN.N.N${required_min:+ at or above ${required_min}}."
    done
    info "Version : ${VERSION}"
}

switch_channel() {
    hr "Core Version & Bundle Info"
    local pqv="not installed" lstatus="not installed"
    [ -x "$LAUNCHER" ] && lstatus="installed (${LAUNCHER})"
    if [ -x "$PAQET_BIN" ]; then
        pqv=$("$PAQET_BIN" version 2>/dev/null | awk '/^Version:/ {print $2; exit}')
        pqv="${pqv:-installed} (${PAQET_BIN})"
    fi
    ui_box_top "Pinned Offline Bundle" "v5.0.0 ${SYM_SEP} amd64"
    ui_box_kv "Build Channel" "offline (pinned v5.0.0)" "$C_WHITE" 16
    ui_box_kv "DaggerLauncher" "$lstatus" "$C_OK" 16
    ui_box_kv "quantom-paqet-x" "$pqv" "$C_ACCENT" 16
    ui_box_kv "Bundle Dir" "$BUNDLE_DIR" "$C_MUTED" 16
    ui_box_sep
    ui_box_line "${C_MUTED}Use the same reviewed bundle on BOTH peers for full compatibility.${NC}"
    ui_box_bottom
}

ask_ports() {
    local default_type=tcp ptype _p parsed normalized previous duplicate
    local -a _parts
    echo ""
    info "Port mappings: 8080 or 8080=80, separated by commas. Blank to finish."
    PORTS=()
    while true; do
        ask P "Port" ""
        [ -z "$P" ] && break
        while true; do
            ask ptype "Type for '$P' - tcp or udp" "$default_type"
            ptype="$(echo "$ptype" | tr '[:upper:]' '[:lower:]')"
            case "$ptype" in
                tcp|udp) break ;;
                *) warn "Please type 'tcp' or 'udp'." ;;
            esac
        done
        IFS="," read -ra _parts <<< "$P"
        for _p in "${_parts[@]}"; do
            _p="${_p// /}"
            [ -z "$_p" ] && continue
            [[ "$_p" == */* ]] || _p="${_p}/${ptype}"
            if ! parsed=$(parse_port_entry "$_p"); then
                warn "Invalid mapping: $_p. Use ports 1-65535 and tcp/udp/both."
                continue
            fi
            local protocol bind target _use_busy_map
            IFS='|' read -r protocol bind target <<< "$parsed"
            normalized="${bind}=${target}/${protocol}"
            duplicate=false
            for previous in "${PORTS[@]}"; do
                if [ "$previous" = "$normalized" ]; then duplicate=true; break; fi
                if [[ "$previous" == "$bind="* ]] &&
                   { [[ "$previous" == */both ]] || [ "$protocol" = both ] || [[ "$previous" == */"$protocol" ]]; }; then
                    warn "Port ${bind}/${protocol} already has a mapping."
                    duplicate=true
                    break
                fi
            done
            if [ "$duplicate" = false ] && check_port_occupied "$bind"; then
                warn "Local bind port ${bind} is already in use (${_DC_PORT_REASON:-busy on host})."
                ask _use_busy_map "Add occupied port ${bind} anyway? (y/n)" "n"
                [ "$_use_busy_map" = "y" ] || [ "$_use_busy_map" = "Y" ] || duplicate=true
            fi
            [ "$duplicate" = true ] || PORTS+=("$normalized")
        done
    done
    if [ ${#PORTS[@]} -eq 0 ]; then
        info "No port mappings."
    fi
}

parse_port_entry() {
    local entry="$1" ptype="tcp" pbind ptarget
    if [[ "$entry" == */* ]]; then
        ptype="${entry##*/}"
        entry="${entry%/*}"
        ptype="$(echo "$ptype" | tr '[:upper:]' '[:lower:]')"
        case "$ptype" in
            tcp|udp|both) ;;
            any) ptype=both ;;
            *) return 1 ;;
        esac
    fi
    if [[ "$entry" == *=* ]]; then
        pbind="${entry%%=*}"
        ptarget="${entry#*=}"
    else
        pbind="$entry"
        ptarget="$entry"
    fi
    [[ "$pbind" =~ ^[0-9]{1,5}$ && "$ptarget" =~ ^[0-9]{1,5}$ ]] || return 1
    pbind=$((10#$pbind)); ptarget=$((10#$ptarget))
    (( pbind >= 1 && pbind <= 65535 && ptarget >= 1 && ptarget <= 65535 )) || return 1
    printf '%s|%s|%s\n' "$ptype" "$pbind" "$ptarget"
}

build_ports_json() {
    local first=1 p ptype pbind ptarget parsed
    for p in "$@"; do
        parsed=$(parse_port_entry "$p") || return 1
        IFS='|' read -r ptype pbind ptarget <<< "$parsed"
        if [ "$first" = "1" ]; then
            printf '    { "type": "%s", "bind": "0.0.0.0:%s", "target": "127.0.0.1:%s" }' "$ptype" "$pbind" "$ptarget"
            first=0
        else
            printf ',
    { "type": "%s", "bind": "0.0.0.0:%s", "target": "127.0.0.1:%s" }' "$ptype" "$pbind" "$ptarget"
        fi
    done
    echo ""
}

build_ports_yaml() {
    local p ptype pbind ptarget parsed
    for p in "$@"; do
        parsed=$(parse_port_entry "$p") || return 1
        IFS='|' read -r ptype pbind ptarget <<< "$parsed"
        printf '      - type: "%s"
        bind: "0.0.0.0:%s"
        target: "127.0.0.1:%s"
' "$ptype" "$pbind" "$ptarget"
    done
}

SOCKS5_ENABLED="false"
SOCKS5_BIND=""

CLIENT_CONN_POOL="6"

ask_connection_pool() {
    local default_pool=6
    echo ""
    ui_box_top "Connection Pool" "1-64"
    ui_box_line "${C_MUTED}MINIMUM carriers per path (core keeps >= 3, scales up to 16).${NC}"
    ui_box_line "${C_MUTED}Extra idle carriers close automatically after a few minutes.${NC}"
    ui_box_bottom
    echo ""
    ask_num_range CLIENT_CONN_POOL "Minimum connections per path" "$default_pool" 1 64
}

ask_socks5() {
    local smart_s5_port smart_s5_def s5_port _use_busy_s5
    smart_s5_port=$(pick_smart_port 6060)
    smart_s5_def="127.0.0.1:${smart_s5_port}"
    echo ""
    ui_box_top "Standalone SOCKS5 Proxy" "Optional"
    ui_box_line "${C_MUTED}Expose a local SOCKS5 proxy over this tunnel (suggested ${smart_s5_def}).${NC}"
    ui_box_bottom
    echo ""
    ask SOCKS5_CHOICE "Enable SOCKS5 proxy? (y/n)" "n"
    if [ "$SOCKS5_CHOICE" = "y" ] || [ "$SOCKS5_CHOICE" = "Y" ]; then
        SOCKS5_ENABLED="true"
        while true; do
            ask SOCKS5_BIND "SOCKS5 bind address  (keep on 127.0.0.1 unless you add auth)" "$smart_s5_def"
            if [[ "$SOCKS5_BIND" =~ :([0-9]{1,5})$ ]]; then
                s5_port=$((10#${BASH_REMATCH[1]}))
                if [ "$s5_port" -lt 1 ] || [ "$s5_port" -gt 65535 ]; then
                    warn "Port must be between 1 and 65535."
                    continue
                fi
                if check_port_occupied "$s5_port"; then
                    warn "SOCKS5 port ${s5_port} is already in use (${_DC_PORT_REASON:-busy on host})."
                    ask _use_busy_s5 "Use occupied port ${s5_port} anyway? (y/n)" "n"
                    [ "$_use_busy_s5" = "y" ] || [ "$_use_busy_s5" = "Y" ] || continue
                fi
                break
            fi
            warn "Use IP:port format, e.g. ${smart_s5_def}."
        done
    else
        SOCKS5_ENABLED="false"
        SOCKS5_BIND=""
    fi
}

ask_num_range() {
    local __var="$1" prompt="$2" def="$3" lo="$4" hi="$5" val
    while true; do
        ask val "$prompt" "$def"
        case "$val" in
            ''|*[!0-9]*) warn "Enter a whole number." ; continue ;;
        esac
        if [ "${#val}" -gt 9 ]; then
            warn "Number is too large."
            continue
        fi
        val=$((10#$val))
        if [ "$val" -lt "$lo" ] || [ "$val" -gt "$hi" ]; then
            warn "Out of range — expected ${lo}..${hi}."
            continue
        fi
        printf -v "$__var" '%s' "$val"
        return
    done
}

ask_tun_encapsulation() {
    local side="${1:-server}"
    echo ""
    ui_box_top "TUN Encapsulation Profile" "1-6"
    ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}tcp${NC}   ${C_MUTED}TCP-framed IPX${NC}       ${C_GOLD}4)${NC} ${C_WHITE}gre${NC}   ${C_MUTED}GRE protocol 47${NC}"
    ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}udp${NC}   ${C_MUTED}UDP-framed IPX${NC}       ${C_GOLD}5)${NC} ${C_WHITE}ipip${NC}  ${C_MUTED}IP-in-IP protocol 4${NC}"
    ui_box_line "  ${C_GOLD}3)${NC} ${C_WHITE}icmp${NC}  ${C_MUTED}ICMP echo tunnel${NC}     ${C_GOLD}6)${NC} ${C_WHITE}bip${NC}   ${C_MUTED}BIP encapsulation${NC}"
    ui_box_bottom
    echo ""
    while true; do
        ask TUN_PROFILE_CHOICE "Profile (match both ends)" 1
        case "$TUN_PROFILE_CHOICE" in
            1|tcp) TUN_PROFILE=tcp; break ;;
            2|udp) TUN_PROFILE=udp; break ;;
            3|icmp) TUN_PROFILE=icmp; break ;;
            4|gre) TUN_PROFILE=gre; break ;;
            5|ipip) TUN_PROFILE=ipip; break ;;
            6|bip) TUN_PROFILE=bip; break ;;
            *) warn "Choose 1-6." ;;
        esac
    done
    TUN_ENCAP=ipx
    TUN_L4_PORT=""
    case "$TUN_PROFILE" in
        tcp|udp)
            if [ "$side" = "server" ]; then
                ask_free_port TUN_L4_PORT "Service port (match both ends)" 443 1 65535 normal
            else
                ask_num_range TUN_L4_PORT "Service port (match Server)" 443 1 65535
            fi
            ;;
    esac
    return 0
}

quantum_profile_json() {
    if [ "${QM_PROFILE:-}" = gaming ]; then
        printf ',\n    "profile": "gaming"'
    fi
    return 0
}

quantum_profile_yaml() {
    if [ "${QM_PROFILE:-}" = gaming ]; then
        printf '\n  profile: gaming'
    fi
    return 0
}

ask_quantum_settings() {
    ask_num_range QM_MTU "MTU" 1350 512 9000
    while true; do
        ask QM_BLOCK "Header cipher (aes/salsa20/none; match both ends)" aes
        case "$QM_BLOCK" in
            aes|salsa20|none) break ;;
            *) warn "Choose aes, salsa20 or none." ;;
        esac
    done
}

ask_server_endpoint() {
    while true; do
        ask SERVER_ADDR "Server IPv4:port" ""
        SERVER_IP="${SERVER_ADDR%%:*}"
        SERVER_PORT="${SERVER_ADDR##*:}"
        if ! validate_ip "$SERVER_IP" || ! [[ "$SERVER_PORT" =~ ^[0-9]{1,5}$ ]] ||
           [ "$SERVER_IP" = "$SERVER_PORT" ] || [ "$SERVER_PORT" -lt 1 ] || [ "$SERVER_PORT" -gt 65535 ]; then
            warn "Use IPv4:port, with a port between 1 and 65535."
            continue
        fi
        if [ "$TRANSPORT" = dc6 ] && ! validate_transport_ip "$SERVER_IP" 4 client; then
            warn "Enter a unicast IPv4 address."
            continue
        fi
        SERVER_PORT=$((10#$SERVER_PORT))
        break
    done
}

ask_tun_liveness() {
    info "Preserve /var/lib/DaggerConnect/.tun-nonce-v1 across upgrades."
    info "If nonce state is deleted or rolled back, replace the pair PSK on BOTH peers."
    local device_default smart_name
    device_default="dc$(printf '%s' "$SERVICE_NAME" | cksum | awk '{print $1}')"
    device_default=$(pick_smart_tun_name "$device_default")
    while true; do
        ask TUN_NAME "TUN device name (unique for this profile)" "$device_default"
        if ! [[ "$TUN_NAME" =~ ^[A-Za-z0-9_-]{1,15}$ ]]; then
            warn "Use 1-15 letters, digits, underscores or hyphens."
            continue
        fi
        smart_name=$(pick_smart_tun_name "$TUN_NAME")
        if [ "$smart_name" != "$TUN_NAME" ]; then
            warn "Interface ${TUN_NAME} already exists on this host or in another service (free suggestion: ${smart_name})."
            local _use_busy_tun
            ask _use_busy_tun "Use ${TUN_NAME} anyway? (y/n)" "n"
            [ "$_use_busy_tun" = "y" ] || [ "$_use_busy_tun" = "Y" ] || continue
        fi
        break
    done
    ask_num_range TUN_HEARTBEAT_SEC "Heartbeat interval (sec)" 10 1 60
    local min_idle=$((TUN_HEARTBEAT_SEC * 3))
    local default_idle=90
    [ "$default_idle" -lt "$min_idle" ] && default_idle=$min_idle
    ask_num_range TUN_IDLE_TIMEOUT_SEC "Peer silence before confirmation (sec)" "$default_idle" "$min_idle" 3600
}

validate_mac() {
    [[ "$1" =~ ^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$ ]] && [[ "${1,,}" != "00:00:00:00:00:00" ]]
}

detect_paqet_network() {
    local target_ip="${1:-1.1.1.1}" parsed
    PAQET_IFACE=""
    PAQET_LOCAL_IP=""
    PAQET_GW_IP=""
    PAQET_ROUTER_MAC=""
    parsed=$(python3 - "$target_ip" <<'PY'
import re, shlex, shutil, socket, subprocess, sys

target = sys.argv[1] or "1.1.1.1"
mac_re = re.compile(r"^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$")
iface = local_ip = gw_ip = mac = ""

for probe in (target, "1.1.1.1"):
    try:
        out = subprocess.check_output(["ip", "-4", "route", "get", probe], stderr=subprocess.DEVNULL, text=True, timeout=3)
        toks = out.split()
        if "dev" in toks and toks.index("dev") + 1 < len(toks):
            iface = toks[toks.index("dev") + 1]
        if "src" in toks and toks.index("src") + 1 < len(toks):
            local_ip = toks[toks.index("src") + 1]
        if "via" in toks and toks.index("via") + 1 < len(toks):
            gw_ip = toks[toks.index("via") + 1]
        if iface:
            break
    except Exception:
        pass

if iface and not local_ip:
    try:
        out = subprocess.check_output(["ip", "-4", "-o", "addr", "show", "dev", iface, "scope", "global"], stderr=subprocess.DEVNULL, text=True, timeout=3)
        m = re.search(r"\binet\s+(\d+\.\d+\.\d+\.\d+)/", out)
        if m:
            local_ip = m.group(1)
    except Exception:
        pass

def read_neigh(ip_addr):
    if not ip_addr or not iface:
        return ""
    try:
        out = subprocess.check_output(["ip", "-4", "neigh", "show", ip_addr, "dev", iface], stderr=subprocess.DEVNULL, text=True, timeout=3)
        for ln in out.splitlines():
            low = ln.lower()
            if "failed" in low or "incomplete" in low:
                continue
            m = re.search(r"\blladdr\s+([0-9a-fA-F]{2}(?::[0-9a-fA-F]{2}){5})\b", ln)
            if m and m.group(1).lower() != "00:00:00:00:00:00":
                return m.group(1).lower()
    except Exception:
        pass
    try:
        with open("/proc/net/arp", encoding="utf-8") as f:
            for ln in f.read().splitlines()[1:]:
                cols = ln.split()
                if len(cols) >= 6 and cols[0] == ip_addr and cols[5] == iface:
                    cand = cols[3].lower()
                    if mac_re.match(cand) and cand != "00:00:00:00:00:00":
                        return cand
    except OSError:
        pass
    return ""

def trigger_arp(ip_addr):
    if not ip_addr:
        return
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.settimeout(0.2)
            s.sendto(b"\x00", (ip_addr, 53))
    except Exception:
        pass
    if shutil.which("ping"):
        try:
            subprocess.run(["ping", "-c", "1", "-W", "1", ip_addr], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2)
        except Exception:
            pass
    if shutil.which("arping") and iface:
        try:
            subprocess.run(["arping", "-c", "1", "-w", "1", "-I", iface, ip_addr], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2)
        except Exception:
            pass

arp_ip = gw_ip or target
mac = read_neigh(arp_ip)
if not mac and arp_ip:
    trigger_arp(arp_ip)
    mac = read_neigh(arp_ip)
if not mac and gw_ip and target and target != gw_ip:
    trigger_arp(target)
    mac = read_neigh(target)

print(f"PAQET_IFACE={shlex.quote(iface)}")
print(f"PAQET_LOCAL_IP={shlex.quote(local_ip)}")
print(f"PAQET_GW_IP={shlex.quote(gw_ip)}")
print(f"PAQET_ROUTER_MAC={shlex.quote(mac)}")
PY
) || true
    eval "$parsed"
}

ask_paqet_network() {
    local side="$1" target_ip="${2:-1.1.1.1}"
    detect_paqet_network "$target_ip"
    echo ""
    ui_box_top "Auto-detected Network (quantom-paqet-x)"
    ui_box_kv "Interface" "${PAQET_IFACE:-not found}" "$C_WHITE" 14
    ui_box_kv "Local IP" "${PAQET_LOCAL_IP:-not found}" "$C_ACCENT" 14
    ui_box_kv "Gateway IP" "${PAQET_GW_IP:-on-link}" "$C_MUTED" 14
    ui_box_kv "Gateway MAC" "${PAQET_ROUTER_MAC:-not found}" "$C_GOLD" 14
    ui_box_bottom
    echo ""

    local use_auto="n"
    if [ -n "$PAQET_IFACE" ] && ip link show dev "$PAQET_IFACE" >/dev/null 2>&1 && \
       validate_ip "$PAQET_LOCAL_IP" && validate_mac "$PAQET_ROUTER_MAC"; then
        ask use_auto "Use auto-detected network settings? (y/n)" "y"
    else
        warn "Some network details could not be auto-detected; please verify below."
    fi

    if [ "$use_auto" != "y" ] && [ "$use_auto" != "Y" ]; then
        while true; do
            ask PAQET_IFACE "Network interface (e.g. eth0, ens3)" "$PAQET_IFACE"
            if [ -n "$PAQET_IFACE" ] && [ "${#PAQET_IFACE}" -le 15 ] && ip link show dev "$PAQET_IFACE" >/dev/null 2>&1; then
                break
            fi
            warn "Interface not found or exceeds 15 characters."
        done
        while true; do
            ask PAQET_LOCAL_IP "Local IPv4 on ${PAQET_IFACE}" "$PAQET_LOCAL_IP"
            validate_ip "$PAQET_LOCAL_IP" && break
            warn "Enter a valid IPv4 address."
        done
        while true; do
            ask PAQET_ROUTER_MAC "Gateway/router MAC (aa:bb:cc:dd:ee:ff)" "$PAQET_ROUTER_MAC"
            validate_mac "$PAQET_ROUTER_MAC" && break
            warn "Enter a valid non-zero MAC address (aa:bb:cc:dd:ee:ff)."
        done
    fi
}

ask_paqet_settings() {
    local side="$1" choice
    echo ""
    ui_box_top "quantom-paqet-x KCP Mode" "1-4"
    ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}normal${NC}  ${C_MUTED}conservative${NC}"
    ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}fast${NC}    ${C_OK}(balanced, recommended)${NC}"
    ui_box_line "  ${C_GOLD}3)${NC} ${C_WHITE}fast2${NC}   ${C_MUTED}aggressive / lower latency${NC}"
    ui_box_line "  ${C_GOLD}4)${NC} ${C_WHITE}fast3${NC}   ${C_MUTED}most aggressive / lowest latency${NC}"
    ui_box_bottom
    echo ""
    while true; do
        ask choice "KCP mode (match both ends)" "2"
        case "$choice" in
            1|normal) PAQET_MODE="normal"; break ;;
            2|fast)   PAQET_MODE="fast";   break ;;
            3|fast2)  PAQET_MODE="fast2";  break ;;
            4|fast3)  PAQET_MODE="fast3";  break ;;
            *) warn "Choose 1-4." ;;
        esac
    done

    echo ""
    ui_box_top "quantom-paqet-x Encryption Cipher" "1-6"
    ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}aes-128-gcm${NC}  ${C_OK}(recommended)${NC}    ${C_GOLD}4)${NC} ${C_WHITE}salsa20${NC}"
    ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}aes${NC}                            ${C_GOLD}5)${NC} ${C_WHITE}none${NC}"
    ui_box_line "  ${C_GOLD}3)${NC} ${C_WHITE}aes-128${NC}                        ${C_GOLD}6)${NC} ${C_WHITE}null${NC}"
    ui_box_bottom
    echo ""
    while true; do
        ask choice "Encryption cipher (match both ends)" "1"
        case "$choice" in
            1|aes-128-gcm) PAQET_BLOCK="aes-128-gcm"; break ;;
            2|aes)         PAQET_BLOCK="aes";         break ;;
            3|aes-128)     PAQET_BLOCK="aes-128";     break ;;
            4|salsa20)     PAQET_BLOCK="salsa20";     break ;;
            5|none)        PAQET_BLOCK="none";        break ;;
            6|null)        PAQET_BLOCK="null";        break ;;
            *) warn "Choose 1-6." ;;
        esac
    done

    ask_num_range PAQET_MTU "KCP MTU (50-1500, match both ends)" 1350 50 1500
    if [ "$side" = "server" ]; then
        ask_num_range PAQET_CONN "KCP connections (1-64)" 6 1 64
    else
        PAQET_CONN="1"
    fi
}

write_server_config_quantom_paqet_x() {
    local peer_ip="$1" peer_port="$2" psk="$3" iface="$4" local_ip="$5" router_mac="$6"
    local mode="$7" block="$8" mtu="$9" conn="${10}"
    shift 10
    local ports_json
    ports_json=$(build_ports_json "$@") || error "Invalid port mapping; config unchanged."
    mkdir -p "$CONFIG_DIR"
    PQ_CFG="$CONFIG" \
    PQ_PID="${PAIR_PROFILE_ID:-default}" \
    PQ_PEER="${peer_ip}:${peer_port}" \
    PQ_PSK="$psk" \
    PQ_IFACE="$iface" \
    PQ_LOCAL_IP="$local_ip" \
    PQ_MAC="$router_mac" \
    PQ_MODE="$mode" \
    PQ_BLOCK="$block" \
    PQ_MTU="$mtu" \
    PQ_CONN="$conn" \
    PQ_SOCKS5="$SOCKS5_ENABLED" \
    PQ_SOCKS5_BIND="$SOCKS5_BIND" \
    PQ_MAPS="[$ports_json]" \
    python3 - <<'PY'
import json, os

e = os.environ
maps = json.loads(e["PQ_MAPS"])
forwards = []
for m in maps:
    proto = m["type"]
    protos = ("tcp", "udp") if proto == "both" else (proto,)
    for p in protos:
        forwards.append({"listen": m["bind"], "target": m["target"], "protocol": p})

lines = [
    f'# DaggerConnect quantom-paqet-x | profile_id: {e["PQ_PID"]}',
    'role: "client"',
    'log:',
    '  level: "info"',
]
if e["PQ_SOCKS5"] == "true" and e["PQ_SOCKS5_BIND"]:
    lines += [
        'socks5:',
        f'  - listen: {json.dumps(e["PQ_SOCKS5_BIND"])}',
    ]
if forwards:
    lines.append('forward:')
    for f in forwards:
        lines += [
            f'  - listen: {json.dumps(f["listen"])}',
            f'    target: {json.dumps(f["target"])}',
            f'    protocol: {json.dumps(f["protocol"])}',
        ]
lines += [
    'network:',
    f'  interface: {json.dumps(e["PQ_IFACE"])}',
    '  ipv4:',
    f'    addr: {json.dumps(e["PQ_LOCAL_IP"] + ":0")}',
    f'    router_mac: {json.dumps(e["PQ_MAC"])}',
    '  tcp:',
    '    local_flag: ["PA"]',
    '    remote_flag: ["PA"]',
    '  pcap:',
    '    sockbuf: 4194304',
    'server:',
    f'  addr: {json.dumps(e["PQ_PEER"])}',
    'transport:',
    '  protocol: "kcp"',
    f'  conn: {int(e["PQ_CONN"])}',
    '  kcp:',
    f'    mode: {json.dumps(e["PQ_MODE"])}',
    f'    mtu: {int(e["PQ_MTU"])}',
    '    rcvwnd: 1024',
    '    sndwnd: 512',
    f'    block: {json.dumps(e["PQ_BLOCK"])}',
    f'    key: {json.dumps(e["PQ_PSK"])}',
    '    smuxbuf: 4194304',
    '    streambuf: 2097152',
    '    smuxkalive: 2',
    '    smuxktimeout: 8',
]
with open(e["PQ_CFG"], "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
PY
}

write_client_config_quantom_paqet_x() {
    local listen_port="$1" psk="$2" iface="$3" local_ip="$4" router_mac="$5"
    local mode="$6" block="$7" mtu="$8"
    mkdir -p "$CONFIG_DIR"
    PQ_CFG="$CONFIG" \
    PQ_PID="${PAIR_PROFILE_ID:-default}" \
    PQ_PORT="$listen_port" \
    PQ_PSK="$psk" \
    PQ_IFACE="$iface" \
    PQ_LOCAL_IP="$local_ip" \
    PQ_MAC="$router_mac" \
    PQ_MODE="$mode" \
    PQ_BLOCK="$block" \
    PQ_MTU="$mtu" \
    python3 - <<'PY'
import json, os

e = os.environ
port = int(e["PQ_PORT"])
lines = [
    f'# DaggerConnect quantom-paqet-x | profile_id: {e["PQ_PID"]}',
    'role: "server"',
    'log:',
    '  level: "info"',
    'listen:',
    f'  addr: ":{port}"',
    'network:',
    f'  interface: {json.dumps(e["PQ_IFACE"])}',
    '  ipv4:',
    f'    addr: {json.dumps(e["PQ_LOCAL_IP"] + ":" + str(port))}',
    f'    router_mac: {json.dumps(e["PQ_MAC"])}',
    '  tcp:',
    '    local_flag: ["PA"]',
    '  pcap:',
    '    sockbuf: 8388608',
    'transport:',
    '  protocol: "kcp"',
    '  conn: 1',
    '  kcp:',
    f'    mode: {json.dumps(e["PQ_MODE"])}',
    f'    mtu: {int(e["PQ_MTU"])}',
    '    rcvwnd: 1024',
    '    sndwnd: 1024',
    f'    block: {json.dumps(e["PQ_BLOCK"])}',
    f'    key: {json.dumps(e["PQ_PSK"])}',
    '    smuxbuf: 4194304',
    '    streambuf: 2097152',
    '    smuxkalive: 2',
    '    smuxktimeout: 8',
]
with open(e["PQ_CFG"], "w", encoding="utf-8") as out:
    out.write("\n".join(lines) + "\n")
PY
}

build_socks5_json() {
    printf '  "socks5": {
    "enabled": %s,
    "bind": "%s"
  },
' "$SOCKS5_ENABLED" "$SOCKS5_BIND"
}

build_socks5_yaml() {
    printf "socks5:
  enabled: %s
  bind: \"%s\"

" "$SOCKS5_ENABLED" "$SOCKS5_BIND"
}

build_dc_json() {
    printf '  "profile_id": "%s"\n' "${PAIR_PROFILE_ID:-default}"
}

build_dc_yaml() {
    printf 'profile_id: "%s"\n' "${PAIR_PROFILE_ID:-default}"
}

write_native_dc_config() {
    local role="$1" transport="$2" endpoint="$3" license_addr="$4" ipv6_addr="$5" psk="$6"
    shift 6
    local common maps socks tmp
    common="{$(build_dc_json)}"
    maps=$(build_ports_json "$@") || error "Invalid port mapping; config unchanged."
    maps="[$maps]"
    socks="{$(build_socks5_json)\"_end\":0}"
    if [ ! -d "$CONFIG_DIR" ]; then
        mkdir -p "$CONFIG_DIR" || error "Cannot create config directory."
    fi
    tmp=$(umask 077; mktemp "${CONFIG}.XXXXXX") || error "Cannot create temporary config."
    if ! python3 -c '
import ipaddress, json, sys
role, transport, endpoint, license_addr, ipv6_addr, psk, common, maps, socks, pool = sys.argv[1:]
def address(value, family, wildcard=False):
    host, port = value.rsplit(":", 1)
    if family == 6:
        if not (host.startswith("[") and host.endswith("]")): raise ValueError("IPv6 brackets required")
        host = host[1:-1]
    ip = ipaddress.ip_address(host)
    if ("%" in host or ip.version != family or ip.is_multicast or ip.is_loopback or ip.is_link_local
        or (ip.is_unspecified and not wildcard) or (family == 6 and ip.ipv4_mapped is not None)
        or str(ip) == "255.255.255.255" or not port.isascii() or not port.isdigit() or not 1 <= int(port) <= 65535):
        raise ValueError("invalid transport endpoint")
    return int(port)
if role not in ("server", "client") or transport != "dc6" or not psk:
    raise ValueError("invalid transport configuration")
port = address(endpoint, 6 if transport == "dc6" else 4, role == "server" and transport == "dc6")
doc = json.loads(common)
doc.update(mode=role, transport=transport, psk=psk, log_level="info")
if role == "server":
    mappings = json.loads(maps)
    for m in mappings:
        for key in ("bind", "target"):
            mp = m[key].rsplit(":", 1)[-1]
            if not mp.isascii() or not mp.isdigit() or not 1 <= int(mp) <= 65535:
                raise ValueError("mapped ports must be 1..65535")
    doc["listeners"] = [dict(addr=endpoint, transport=transport, maps=mappings)]
    doc["socks5"] = json.loads(socks)["socks5"]
else:
    address(license_addr, 4)
    pool = int(pool)
    if not 1 <= pool <= 64: raise ValueError("invalid connection pool")
    path = dict(transport=transport, addr=license_addr, connection_pool=pool, retry_interval=3, dial_timeout=10)
    if transport == "dc6":
        address(ipv6_addr, 6)
        path["ipv6_addr"] = ipv6_addr
    doc["paths"] = [path]
print(json.dumps(doc, indent=2))
' "$role" "$transport" "$endpoint" "$license_addr" "$ipv6_addr" "$psk" \
        "$common" "$maps" "$socks" "${CLIENT_CONN_POOL:-2}" > "$tmp"; then
        rm -f "$tmp"
        error "Invalid transport configuration; existing config left unchanged."
    fi
    mv -f "$tmp" "$CONFIG" || error "Cannot install configuration."
}

write_server_config_dc6() {
    local port="$1" psk="$2" ipv6="$3"
    shift 3
    write_native_dc_config server dc6 "[${ipv6}]:${port}" "" "" "$psk" "$@"
}

write_client_config_dc6() {
    write_native_dc_config client dc6 "[$4]:$2" "$1:$2" "[$4]:$2" "$3"
}



write_server_config_tcp() {
    local port="$1" psk="$2"
    shift 2
    local ports_json ports_yaml
    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "server",
  "transport": "tcp",
  "psk": "%s",
  "log_level": "info",
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "transport": "tcp",
      "maps": [
%s
      ]
    }
  ],
' "$psk" "$port" "$ports_json"; build_socks5_json; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: server
transport: tcp
psk: "%s"
log_level: info
listeners:
  - addr: "0.0.0.0:%s"
    transport: tcp
    maps:
%s
' "$psk" "$port" "$ports_yaml"; build_socks5_yaml; build_dc_yaml; } > "$CONFIG"
    fi
}

finalize_nova_config() {
    python3 - "$CONFIG" "$CONFIG_FMT" <<'PY'
import json, re, sys
file, fmt = sys.argv[1:]
text = open(file, encoding="utf-8").read()
if fmt == "json":
    data = json.loads(text)
    data["transport"] = "nova"
    for entry in data.get("listeners", []) + data.get("paths", []):
        entry["transport"] = "nova"
    text = json.dumps(data, indent=2) + "\n"
else:
    text = re.sub(r'(?m)^(\s*(?:- )?transport:)\s*"?tcp"?\s*$', r'\1 nova', text)
with open(file, "w", encoding="utf-8") as out:
    out.write(text)
PY
}

write_server_config_nova() { write_server_config_tcp "$@" && finalize_nova_config; }
write_client_config_nova() { write_client_config_tcp "$@" && finalize_nova_config; }

write_client_config_tcp() {
    local server_ip="$1" server_port="$2" psk="$3"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "client",
  "transport": "tcp",
  "psk": "%s",
  "log_level": "info",
  "paths": [
    {
      "transport": "tcp",
      "addr": "%s:%s",
      "connection_pool": %s,
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL"; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: client
transport: tcp
psk: "%s"
log_level: info
paths:
  - transport: tcp
    addr: "%s:%s"
    connection_pool: %s
    retry_interval: 3
    dial_timeout: 10

' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL"; build_dc_yaml; } > "$CONFIG"
    fi
}

write_server_config_ws() {
    local port="$1" psk="$2" ws_path="$3"
    shift 3
    local ports_json ports_yaml
    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "server",
  "transport": "ws",
  "psk": "%s",
  "log_level": "info",
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "transport": "ws",
      "maps": [
%s
      ]
    }
  ],
  "ws_settings": {
    "path": "%s"
  },
' "$psk" "$port" "$ports_json" "$ws_path"; build_socks5_json; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: server
transport: ws
psk: "%s"
log_level: info
listeners:
  - addr: "0.0.0.0:%s"
    transport: ws
    maps:
%s
ws_settings:
  path: "%s"

' "$psk" "$port" "$ports_yaml" "$ws_path"; build_socks5_yaml; build_dc_yaml; } > "$CONFIG"
    fi
}

write_client_config_ws() {
    local server_ip="$1" server_port="$2" psk="$3" ws_path="$4"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "client",
  "transport": "ws",
  "psk": "%s",
  "log_level": "info",
  "paths": [
    {
      "transport": "ws",
      "addr": "%s:%s",
      "connection_pool": %s,
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
  "ws_settings": {
    "path": "%s"
  },
' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$ws_path"; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: client
transport: ws
psk: "%s"
log_level: info
paths:
  - transport: ws
    addr: "%s:%s"
    connection_pool: %s
    retry_interval: 3
    dial_timeout: 10

ws_settings:
  path: "%s"

' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$ws_path"; build_dc_yaml; } > "$CONFIG"
    fi
}

write_server_config_wss() {
    local port="$1" psk="$2" ws_path="$3" cert="$4" key="$5"
    shift 5
    local ports_json ports_yaml
    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "server",
  "transport": "wss",
  "psk": "%s",
  "log_level": "info",
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "transport": "wss",
      "cert_file": "%s",
      "key_file": "%s",
      "maps": [
%s
      ]
    }
  ],
  "ws_settings": {
    "path": "%s"
  },
' "$psk" "$port" "$cert" "$key" "$ports_json" "$ws_path"; build_socks5_json; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: server
transport: wss
psk: "%s"
log_level: info
listeners:
  - addr: "0.0.0.0:%s"
    transport: wss
    cert_file: "%s"
    key_file: "%s"
    maps:
%s
ws_settings:
  path: "%s"

' "$psk" "$port" "$cert" "$key" "$ports_yaml" "$ws_path"; build_socks5_yaml; build_dc_yaml; } > "$CONFIG"
    fi
}

write_client_config_wss() {
    local server_ip="$1" server_port="$2" psk="$3" ws_path="$4"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "client",
  "transport": "wss",
  "psk": "%s",
  "log_level": "info",
  "paths": [
    {
      "transport": "wss",
      "addr": "%s:%s",
      "connection_pool": %s,
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
  "ws_settings": {
    "path": "%s"
  },
' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$ws_path"; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: client
transport: wss
psk: "%s"
log_level: info
paths:
  - transport: wss
    addr: "%s:%s"
    connection_pool: %s
    retry_interval: 3
    dial_timeout: 10

ws_settings:
  path: "%s"


' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$ws_path"; build_dc_yaml; } > "$CONFIG"
    fi
}

write_server_config_http() {
    local port="$1" psk="$2" http_domain="$3" http_path="$4"
    shift 4
    local ports_json ports_yaml
    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "server",
  "transport": "http",
  "psk": "%s",
  "log_level": "info",
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "transport": "http",
      "maps": [
%s
      ]
    }
  ],
  "http_settings": {
    "fake_domain": "%s",
    "path": "%s"
  },
' "$psk" "$port" "$ports_json" "$http_domain" "$http_path"; build_socks5_json; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: server
transport: http
psk: "%s"
log_level: info
listeners:
  - addr: "0.0.0.0:%s"
    transport: http
    maps:
%s
http_settings:
  fake_domain: "%s"
  path: "%s"

' "$psk" "$port" "$ports_yaml" "$http_domain" "$http_path"; build_socks5_yaml; build_dc_yaml; } > "$CONFIG"
    fi
}

write_server_config_xhttp() {
    local port="$1" psk="$2" path="$3" secure="$4" cert="$5" key="$6"
    local cdn="$7" cdn_host="$8" cdn_port="$9" cdn_ips="${10}" insecure="${11}"
    local pool="${12}" peer_ip="${13}"
    shift 13
    local ports_json ports_yaml transport edge_json edge_yaml peer_json peer_yaml up_concurrency
    local cert_json cert_yaml

    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    edge_json=$(build_edge_ips_json "$cdn_ips")
    edge_yaml=$(build_edge_ips_yaml "$cdn_ips")
    peer_json=$(build_edge_ips_json "$peer_ip")
    peer_yaml=$(build_edge_ips_yaml "$peer_ip")

    transport="xhttp"
    [ "$secure" = "true" ] && transport="xhttps"
    [ -z "$pool" ] && pool=6
    up_concurrency=2
    [ "$cdn" = "true" ] && up_concurrency=8

    cert_json=""
    cert_yaml=""
    if [ "$cdn" != "true" ] && [ "$secure" = "true" ]; then
        cert_json=$(printf '\n  "cert_file": "%s",\n  "key_file": "%s",' "$cert" "$key")
        cert_yaml=$(printf '\ncert_file: "%s"\nkey_file: "%s"' "$cert" "$key")
    fi

    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {
        if [ "$cdn" = "true" ]; then
            printf '{
  "mode": "server",
  "transport": "%s",
  "psk": "%s",
  "log_level": "info",
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "connection_pool": %s,
      "peer_ips": [%s],
      "maps": [
%s
      ]
    }
  ],
  "xhttp": {
    "path": "%s",
    "mode": "auto",
    "up_max_bytes": %s,
    "up_concurrency": %s,
    "buffer_bytes": %s,
    "separate_conns": true,
    "probe_ms": %s,
    "socket_buf_bytes": %s,
    "allow_insecure_tls": %s,
    "cdn": {
      "enabled": true,
      "host": "%s",
      "port": %s,
      "edge_ips": [%s]
    }
  },
' "$transport" "$psk" "$port" "$pool" "$peer_json" "$ports_json" \
  "$path" "$XHTTP_UP_MAX_BYTES" "$up_concurrency" "$XHTTP_BUFFER_BYTES" "$XHTTP_PROBE_MS" "$XHTTP_SOCKET_BUF_BYTES" \
  "$insecure" "$cdn_host" "$cdn_port" "$edge_json"
        else
            printf '{
  "mode": "server",
  "transport": "%s",
  "psk": "%s",
  "log_level": "info",%s
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "maps": [
%s
      ]
    }
  ],
  "xhttp": {
    "path": "%s",
    "mode": "auto",
    "up_max_bytes": %s,
    "up_concurrency": %s,
    "buffer_bytes": %s,
    "separate_conns": true,
    "probe_ms": %s,
    "socket_buf_bytes": %s
  },
' "$transport" "$psk" "$cert_json" "$port" "$ports_json" "$path" \
  "$XHTTP_UP_MAX_BYTES" "$up_concurrency" "$XHTTP_BUFFER_BYTES" "$XHTTP_PROBE_MS" "$XHTTP_SOCKET_BUF_BYTES"
        fi
        build_socks5_json; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {
        if [ "$cdn" = "true" ]; then
            printf 'mode: server
transport: %s
psk: "%s"
log_level: info
listeners:
  - addr: "0.0.0.0:%s"
    connection_pool: %s
    peer_ips: %s
    maps:
%s
xhttp:
  path: "%s"
  mode: auto
  up_max_bytes: %s
  up_concurrency: %s
  buffer_bytes: %s
  separate_conns: true
  probe_ms: %s
  socket_buf_bytes: %s
  allow_insecure_tls: %s
  cdn:
    enabled: true
    host: "%s"
    port: %s
    edge_ips: %s

' "$transport" "$psk" "$port" "$pool" "$peer_yaml" "$ports_yaml" \
  "$path" "$XHTTP_UP_MAX_BYTES" "$up_concurrency" "$XHTTP_BUFFER_BYTES" "$XHTTP_PROBE_MS" "$XHTTP_SOCKET_BUF_BYTES" \
  "$insecure" "$cdn_host" "$cdn_port" "$edge_yaml"
        else
            printf 'mode: server
transport: %s
psk: "%s"
log_level: info%s
listeners:
  - addr: "0.0.0.0:%s"
    maps:
%s
xhttp:
  path: "%s"
  mode: auto
  up_max_bytes: %s
  up_concurrency: %s
  buffer_bytes: %s
  separate_conns: true
  probe_ms: %s
  socket_buf_bytes: %s

' "$transport" "$psk" "$cert_yaml" "$port" "$ports_yaml" "$path" \
  "$XHTTP_UP_MAX_BYTES" "$up_concurrency" "$XHTTP_BUFFER_BYTES" "$XHTTP_PROBE_MS" "$XHTTP_SOCKET_BUF_BYTES"
        fi
        build_socks5_yaml; build_dc_yaml; } > "$CONFIG"
    fi
}

write_client_config_xhttp() {
    local server_ip="$1" server_port="$2" psk="$3" path="$4" mode="$5" secure="$6"
    local insecure="$7" cdn="$8" cdn_host="$9" cdn_port="${10}" cdn_ips="${11}"
    local origin_port="${12}" cert="${13}" key="${14}" public_ip="${15}"
    local transport addr peer_json peer_yaml cert_json cert_yaml up_concurrency

    transport="xhttp"
    [ "$secure" = "true" ] && transport="xhttps"
    up_concurrency=2
    [ "$cdn" = "true" ] && up_concurrency=8

    addr="${server_ip}:${server_port}"
    peer_json=$(build_edge_ips_json "$(echo "$server_ip" | xargs)")
    peer_yaml=$(build_edge_ips_yaml "$(echo "$server_ip" | xargs)")

    cert_json=""
    cert_yaml=""
    if [ "$cdn" = "true" ] && [ -n "$cert" ] && [ -n "$key" ]; then
        cert_json=$(printf '\n  "cert_file": "%s",\n  "key_file": "%s",' "$cert" "$key")
        cert_yaml=$(printf '\ncert_file: "%s"\nkey_file: "%s"' "$cert" "$key")
    fi

    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {
        if [ "$cdn" = "true" ]; then
            printf '{
  "mode": "client",
  "transport": "%s",
  "psk": "%s",
  "log_level": "info",%s
  "paths": [
    {
      "addr": "%s",
      "peer_ips": [%s],
      "public_ip": "%s",
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
  "xhttp": {
    "path": "%s",
    "mode": "%s",
    "up_max_bytes": %s,
    "up_concurrency": %s,
    "buffer_bytes": %s,
    "separate_conns": true,
    "probe_ms": %s,
    "socket_buf_bytes": %s,
    "cdn": {
      "enabled": true,
      "origin_bind": "0.0.0.0:%s"
    }
  },
' "$transport" "$psk" "$cert_json" "$addr" "$peer_json" "$public_ip" \
  "$path" "$mode" "$XHTTP_UP_MAX_BYTES" "$up_concurrency" "$XHTTP_BUFFER_BYTES" "$XHTTP_PROBE_MS" "$XHTTP_SOCKET_BUF_BYTES" "$origin_port"
        else
            printf '{
  "mode": "client",
  "transport": "%s",
  "psk": "%s",
  "log_level": "info",
  "paths": [
    {
      "addr": "%s",
      "connection_pool": %s,
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
  "xhttp": {
    "path": "%s",
    "mode": "%s",
    "up_max_bytes": %s,
    "up_concurrency": %s,
    "buffer_bytes": %s,
    "separate_conns": true,
    "probe_ms": %s,
    "socket_buf_bytes": %s,
    "allow_insecure_tls": %s
  },
' "$transport" "$psk" "$addr" "$CLIENT_CONN_POOL" "$path" "$mode" \
  "$XHTTP_UP_MAX_BYTES" "$up_concurrency" "$XHTTP_BUFFER_BYTES" "$XHTTP_PROBE_MS" "$XHTTP_SOCKET_BUF_BYTES" "$insecure"
        fi
        build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {
        if [ "$cdn" = "true" ]; then
            printf 'mode: client
transport: %s
psk: "%s"
log_level: info%s
paths:
  - addr: "%s"
    peer_ips: %s
    public_ip: "%s"
    retry_interval: 3
    dial_timeout: 10

xhttp:
  path: "%s"
  mode: "%s"
  up_max_bytes: %s
  up_concurrency: %s
  buffer_bytes: %s
  separate_conns: true
  probe_ms: %s
  socket_buf_bytes: %s
  cdn:
    enabled: true
    origin_bind: "0.0.0.0:%s"

' "$transport" "$psk" "$cert_yaml" "$addr" "$peer_yaml" "$public_ip" \
  "$path" "$mode" "$XHTTP_UP_MAX_BYTES" "$up_concurrency" "$XHTTP_BUFFER_BYTES" "$XHTTP_PROBE_MS" "$XHTTP_SOCKET_BUF_BYTES" "$origin_port"
        else
            printf 'mode: client
transport: %s
psk: "%s"
log_level: info
paths:
  - addr: "%s"
    connection_pool: %s
    retry_interval: 3
    dial_timeout: 10

xhttp:
  path: "%s"
  mode: "%s"
  up_max_bytes: %s
  up_concurrency: %s
  buffer_bytes: %s
  separate_conns: true
  probe_ms: %s
  socket_buf_bytes: %s
  allow_insecure_tls: %s

' "$transport" "$psk" "$addr" "$CLIENT_CONN_POOL" "$path" "$mode" \
  "$XHTTP_UP_MAX_BYTES" "$up_concurrency" "$XHTTP_BUFFER_BYTES" "$XHTTP_PROBE_MS" "$XHTTP_SOCKET_BUF_BYTES" "$insecure"
        fi
        build_dc_yaml; } > "$CONFIG"
    fi
}

write_server_config_https() {
    local port="$1" psk="$2" http_domain="$3" http_path="$4" cert="$5" key="$6"
    shift 6
    local ports_json ports_yaml
    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "server",
  "transport": "https",
  "psk": "%s",
  "log_level": "info",
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "transport": "https",
      "cert_file": "%s",
      "key_file": "%s",
      "maps": [
%s
      ]
    }
  ],
  "http_settings": {
    "fake_domain": "%s",
    "path": "%s"
  },
' "$psk" "$port" "$cert" "$key" "$ports_json" "$http_domain" "$http_path"; build_socks5_json; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: server
transport: https
psk: "%s"
log_level: info
listeners:
  - addr: "0.0.0.0:%s"
    transport: https
    cert_file: "%s"
    key_file: "%s"
    maps:
%s
http_settings:
  fake_domain: "%s"
  path: "%s"

' "$psk" "$port" "$cert" "$key" "$ports_yaml" "$http_domain" "$http_path"; build_socks5_yaml; build_dc_yaml; } > "$CONFIG"
    fi
}

write_client_config_https() {
    local server_ip="$1" server_port="$2" psk="$3" http_domain="$4" http_path="$5"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "client",
  "transport": "https",
  "psk": "%s",
  "log_level": "info",
  "paths": [
    {
      "transport": "https",
      "addr": "%s:%s",
      "connection_pool": %s,
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
  "http_settings": {
    "fake_domain": "%s",
    "path": "%s"
  },
' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$http_domain" "$http_path"; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: client
transport: https
psk: "%s"
log_level: info
paths:
  - transport: https
    addr: "%s:%s"
    connection_pool: %s
    retry_interval: 3
    dial_timeout: 10

http_settings:
  fake_domain: "%s"
  path: "%s"


' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$http_domain" "$http_path"; build_dc_yaml; } > "$CONFIG"
    fi
}

write_server_config_quantum() {
    local port="$1" psk="$2" mtu="$3" block="$4"
    shift 4
    local ports_json ports_yaml
    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "server",
  "transport": "quantum",
  "psk": "%s",
  "log_level": "info",
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "transport": "quantum",
      "maps": [
%s
      ]
    }
  ],
  "quantum": {
    "mtu": %s,
    "block": "%s"%s
  },
' "$psk" "$port" "$ports_json" "$mtu" "$block" "$(quantum_profile_json)"; build_socks5_json; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: server
transport: quantum
psk: "%s"
log_level: info
listeners:
  - addr: "0.0.0.0:%s"
    transport: quantum
    maps:
%s
quantum:
  mtu: %s
  block: "%s"%s

' "$psk" "$port" "$ports_yaml" "$mtu" "$block" "$(quantum_profile_yaml)"; build_socks5_yaml; build_dc_yaml; } > "$CONFIG"
    fi
}

write_client_config_quantum() {
    local server_ip="$1" server_port="$2" psk="$3" mtu="$4" block="$5"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "client",
  "transport": "quantum",
  "psk": "%s",
  "log_level": "info",
  "paths": [
    {
      "transport": "quantum",
      "addr": "%s:%s",
      "connection_pool": %s,
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
  "quantum": {
    "mtu": %s,
    "block": "%s"%s
  },
' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$mtu" "$block" "$(quantum_profile_json)"; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: client
transport: quantum
psk: "%s"
log_level: info
paths:
  - transport: quantum
    addr: "%s:%s"
    connection_pool: %s
    retry_interval: 3
    dial_timeout: 10

quantum:
  mtu: %s
  block: "%s"%s

' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$mtu" "$block" "$(quantum_profile_yaml)"; build_dc_yaml; } > "$CONFIG"
    fi
}

write_server_config_quantumplus() {
    local port="$1" psk="$2"
    shift 2
    local ports_json ports_yaml
    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "server",
  "transport": "quantum+",
  "psk": "%s",
  "log_level": "info",
  "listeners": [
    {
      "addr": "0.0.0.0:%s",
      "transport": "quantum+",
      "maps": [
%s
      ]
    }
  ],
' "$psk" "$port" "$ports_json"; build_socks5_json; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: server
transport: "quantum+"
psk: "%s"
log_level: info
listeners:
  - addr: "0.0.0.0:%s"
    transport: "quantum+"
    maps:
%s
' "$psk" "$port" "$ports_yaml"; build_socks5_yaml; build_dc_yaml; } > "$CONFIG"
    fi
}

write_client_config_quantumplus() {
    local server_ip="$1" server_port="$2" psk="$3"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "client",
  "transport": "quantum+",
  "psk": "%s",
  "log_level": "info",
  "paths": [
    {
      "transport": "quantum+",
      "addr": "%s:%s",
      "connection_pool": %s,
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL"; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: client
transport: "quantum+"
psk: "%s"
log_level: info
paths:
  - transport: "quantum+"
    addr: "%s:%s"
    connection_pool: %s
    retry_interval: 3
    dial_timeout: 10

' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL"; build_dc_yaml; } > "$CONFIG"
    fi
}

write_client_config_http() {
    local server_ip="$1" server_port="$2" psk="$3" http_domain="$4" http_path="$5"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {         printf '{
  "mode": "client",
  "transport": "http",
  "psk": "%s",
  "log_level": "info",
  "paths": [
    {
      "transport": "http",
      "addr": "%s:%s",
      "connection_pool": %s,
      "retry_interval": 3,
      "dial_timeout": 10
    }
  ],
  "http_settings": {
    "fake_domain": "%s",
    "path": "%s"
  },
' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$http_domain" "$http_path"; build_dc_json; printf '}\n'; } > "$CONFIG"
    else
        {         printf 'mode: client
transport: http
psk: "%s"
log_level: info
paths:
  - transport: http
    addr: "%s:%s"
    connection_pool: %s
    retry_interval: 3
    dial_timeout: 10

http_settings:
  fake_domain: "%s"
  path: "%s"

' "$psk" "$server_ip" "$server_port" "$CLIENT_CONN_POOL" "$http_domain" "$http_path"; build_dc_yaml; } > "$CONFIG"
    fi
}

write_server_config_tun() {
    local port="$1" psk="$2" listen_ip="$3" dst_ip="$4" local_addr="$5" remote_addr="$6"
    local encap="$7" profile="$8" iface="$9" spoof_src="${10}" spoof_dst="${11}" dcpi="${12}" tun_name="${13}"
    local heartbeat_sec="${14}" idle_timeout_sec="${15}"
    shift 15
    local ports_json ports_yaml
    ports_json=$(build_ports_json "$@")
    ports_yaml=$(build_ports_yaml "$@")
    [ -z "$tun_name" ] && tun_name="dagger0"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {
            printf '{
'
            printf '  "mode": "server",
'
            printf '  "transport": "tun",
'
            printf '  "psk": "%s",
'       "$psk"
            printf '  "log_level": "info",
'
            printf '  "listeners": [
'
            printf '    {
'
            printf '      "addr": "0.0.0.0:%s",\n' "$port"
            printf '      "transport": "tun",
'
            printf '      "maps": [
'
            printf '%s
'                   "$ports_json"
            printf '      ]
'
            printf '    }
'
            printf '  ],
'
            printf '  "tun": {
'
            printf '    "encapsulation": "%s",
' "$encap"
            printf '    "name": "%s",
'           "$tun_name"
            printf '    "local_addr": "%s",
'     "$local_addr"
            printf '    "remote_addr": "%s",
'    "$remote_addr"
            printf '    "encrypt": true,
'
            printf '    "heartbeat_sec": %s,
' "$heartbeat_sec"
            printf '    "idle_timeout_sec": %s
' "$idle_timeout_sec"
            printf '  },
'
            printf '  "ipx": {
'
            printf '    "mode": "server",
'
            printf '    "profile": "%s",
'        "$profile"
            { [ "$profile" = "tcp" ] || [ "$profile" = "udp" ]; } && [ -n "$TUN_L4_PORT" ] && printf '    "l4_port": %s,
' "$TUN_L4_PORT"
            printf '    "listen_ip": "%s",
'      "$listen_ip"
            printf '    "dst_ip": "%s",
'         "$dst_ip"
            [ -n "$iface"     ] && printf '    "interface": "%s",
'   "$iface"
            [ "$dcpi" = "yes" ] && printf '    "dcpi_mode": true,
'
            [ -n "$spoof_src" ] && printf '    "spoof_src_ip": "%s",
' "$spoof_src"
            [ -n "$spoof_dst" ] && printf '    "spoof_dst_ip": "%s",
' "$spoof_dst"
            printf '    "sock_buf": %s
' 0
            printf '  },
'
            build_socks5_json
            build_dc_json
            printf '}
'
        } > "$CONFIG"
    else
        {
            printf 'mode: server
'
            printf 'transport: tun
'
            printf 'psk: "%s"
'        "$psk"
            printf 'log_level: info
'
            printf 'listeners:
'
            printf '  - addr: "0.0.0.0:%s"\n' "$port"
            printf '    transport: tun
'
            if [ -n "$ports_yaml" ]; then
            printf '    maps:
'
            printf '%s
'               "$ports_yaml"
            else
                printf '    maps: []\n'
            fi
            printf 'tun:
'
            printf '  encapsulation: "%s"
' "$encap"
            printf '  name: "%s"
'          "$tun_name"
            printf '  local_addr: "%s"
'    "$local_addr"
            printf '  remote_addr: "%s"
'   "$remote_addr"
            printf '  encrypt: true
'
            printf '  heartbeat_sec: %s
' "$heartbeat_sec"
            printf '  idle_timeout_sec: %s

' "$idle_timeout_sec"
            printf 'ipx:
'
            printf '  mode: server
'
            printf '  profile: "%s"
'       "$profile"
            { [ "$profile" = "tcp" ] || [ "$profile" = "udp" ]; } && [ -n "$TUN_L4_PORT" ] && printf '  l4_port: %s
' "$TUN_L4_PORT"
            printf '  listen_ip: "%s"
'     "$listen_ip"
            printf '  dst_ip: "%s"
'        "$dst_ip"
            [ -n "$iface"     ] && printf '  interface: "%s"
'   "$iface"
            [ "$dcpi" = "yes" ] && printf '  dcpi_mode: true
'
            [ -n "$spoof_src" ] && printf '  spoof_src_ip: "%s"
' "$spoof_src"
            [ -n "$spoof_dst" ] && printf '  spoof_dst_ip: "%s"
' "$spoof_dst"
            printf '  sock_buf: %s

' 0
            build_socks5_yaml
            build_dc_yaml
        } > "$CONFIG"
    fi
}

write_client_config_tun() {
    local server_port="$1" psk="$2" listen_ip="$3" dst_ip="$4" local_addr="$5" remote_addr="$6"
    local encap="$7" profile="$8" iface="$9" spoof_src="${10}" spoof_dst="${11}" dcpi="${12}" tun_name="${13}"
    local heartbeat_sec="${14}" idle_timeout_sec="${15}"
    [ -z "$tun_name" ] && tun_name="dagger0"
    mkdir -p "$CONFIG_DIR"
    if [ "$CONFIG_FMT" = "json" ]; then
        {
            printf '{
'
            printf '  "mode": "client",
'
            printf '  "transport": "tun",
'
            printf '  "psk": "%s",
'        "$psk"
            printf '  "log_level": "info",
'
            printf '  "paths": [
'
            printf '    {
'
            printf '      "transport": "tun",
'
            printf '      "addr": "%s:%s",\n' "$dst_ip" "$server_port"

            printf '      "retry_interval": 3,
'
            printf '      "dial_timeout": 30
'
            printf '    }
'
            printf '  ],
'
            printf '  "tun": {
'
            printf '    "encapsulation": "%s",
' "$encap"
            printf '    "name": "%s",
'           "$tun_name"
            printf '    "local_addr": "%s",
'     "$local_addr"
            printf '    "remote_addr": "%s",
'    "$remote_addr"
            printf '    "encrypt": true,
'
            printf '    "heartbeat_sec": %s,
' "$heartbeat_sec"
            printf '    "idle_timeout_sec": %s
' "$idle_timeout_sec"
            printf '  },
'
            printf '  "ipx": {
'
            printf '    "mode": "client",
'
            printf '    "profile": "%s",
'        "$profile"
            { [ "$profile" = "tcp" ] || [ "$profile" = "udp" ]; } && [ -n "$TUN_L4_PORT" ] && printf '    "l4_port": %s,
' "$TUN_L4_PORT"
            printf '    "listen_ip": "%s",
'      "$listen_ip"
            printf '    "dst_ip": "%s",
'         "$dst_ip"
            [ -n "$iface"     ] && printf '    "interface": "%s",
'   "$iface"
            [ "$dcpi" = "yes" ] && printf '    "dcpi_mode": true,
'
            [ -n "$spoof_src" ] && printf '    "spoof_src_ip": "%s",
' "$spoof_src"
            [ -n "$spoof_dst" ] && printf '    "spoof_dst_ip": "%s",
' "$spoof_dst"
            printf '    "sock_buf": %s
' 0
            printf '  },
'
            build_dc_json
            printf '}
'
        } > "$CONFIG"
    else
        {
            printf 'mode: client
'
            printf 'transport: tun
'
            printf 'psk: "%s"
'         "$psk"
            printf 'log_level: info
'
            printf 'paths:
'
            printf '  - transport: tun
'
            printf '    addr: "%s:%s"\n' "$dst_ip" "$server_port"

            printf '    retry_interval: 3
'
            printf '    dial_timeout: 30

'
            printf 'tun:
'
            printf '  encapsulation: "%s"
' "$encap"
            printf '  name: "%s"
'          "$tun_name"
            printf '  local_addr: "%s"
'    "$local_addr"
            printf '  remote_addr: "%s"
'   "$remote_addr"
            printf '  encrypt: true
'
            printf '  heartbeat_sec: %s
' "$heartbeat_sec"
            printf '  idle_timeout_sec: %s

' "$idle_timeout_sec"
            printf 'ipx:
'
            printf '  mode: client
'
            printf '  profile: "%s"
'       "$profile"
            { [ "$profile" = "tcp" ] || [ "$profile" = "udp" ]; } && [ -n "$TUN_L4_PORT" ] && printf '  l4_port: %s
' "$TUN_L4_PORT"
            printf '  listen_ip: "%s"
'     "$listen_ip"
            printf '  dst_ip: "%s"
'        "$dst_ip"
            [ -n "$iface"     ] && printf '  interface: "%s"
'   "$iface"
            [ "$dcpi" = "yes" ] && printf '  dcpi_mode: true
'
            [ -n "$spoof_src" ] && printf '  spoof_src_ip: "%s"
' "$spoof_src"
            [ -n "$spoof_dst" ] && printf '  spoof_dst_ip: "%s"
' "$spoof_dst"
            printf '  sock_buf: %s

' 0
            build_dc_yaml
        } > "$CONFIG"
    fi
}

config_write_begin() {
    CONFIG_UMASK=$(umask)
    umask 077
    rm -f "${CONFIG}.prev"
    if [ -f "$CONFIG" ]; then
        cp -p "$CONFIG" "${CONFIG}.prev"
    fi
}

config_write_end() {
    umask "$CONFIG_UMASK"
}

install_service() {
    if [ "$CONFIG_FMT" = "yaml" ]; then
        if ! python3 - "$CONFIG" <<'PY' >/dev/null 2>&1
import os, sys
p = sys.argv[1]
txt = open(p, encoding="utf-8").read()
assert txt.strip() and "\t" not in txt
assert "role:" in txt and "network:" in txt and "transport:" in txt
PY
        then
            if [ -f "${CONFIG}.prev" ]; then
                mv -f "${CONFIG}.prev" "$CONFIG"
            else
                rm -f "$CONFIG"
            fi
            error "Invalid YAML configuration; service and config unchanged."
        fi
    else
        if ! python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$CONFIG" >/dev/null 2>&1; then
            if [ -f "${CONFIG}.prev" ]; then
                mv -f "${CONFIG}.prev" "$CONFIG"
            else
                rm -f "$CONFIG"
            fi
            error "Invalid JSON configuration; service and config unchanged. Check quoted input values."
        fi
    fi
    rm -f "${CONFIG}.prev"
    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        local pq_meta pq_role pq_port pq_peer
        pq_meta=$(python3 - "$CONFIG" <<'PY'
import re, shlex, sys
txt = open(sys.argv[1], encoding="utf-8").read()
role = ""
m = re.search(r'(?m)^role:\s*"?([a-z]+)"?', txt)
if m:
    role = m.group(1)
port = ""
peer = ""
if role == "server":
    m = re.search(r'(?ms)^listen:\s*\n\s*addr:\s*"?:([0-9]+)"?', txt)
    if m:
        port = m.group(1)
else:
    m = re.search(r'(?ms)^server:\s*\n\s*addr:\s*"?([0-9.]+):([0-9]+)"?', txt)
    if m:
        peer, port = m.group(1), m.group(2)
print(f"pq_role={shlex.quote(role)}")
print(f"pq_port={shlex.quote(port)}")
print(f"pq_peer={shlex.quote(peer)}")
PY
) || error "Cannot parse quantom-paqet-x config."
        eval "$pq_meta"
        local pre_cmds="" post_cmd=""
        if [ "$pq_role" = "server" ] && [ -n "$pq_port" ]; then
            pre_cmds=$(cat <<EOF
ExecStartPre=-/bin/sh -c 'iptables -t raw -C PREROUTING -p tcp --dport ${pq_port} -j NOTRACK 2>/dev/null || iptables -t raw -A PREROUTING -p tcp --dport ${pq_port} -j NOTRACK'
ExecStartPre=-/bin/sh -c 'iptables -t raw -C OUTPUT -p tcp --sport ${pq_port} -j NOTRACK 2>/dev/null || iptables -t raw -A OUTPUT -p tcp --sport ${pq_port} -j NOTRACK'
ExecStartPre=-/bin/sh -c 'iptables -t mangle -C OUTPUT -p tcp --sport ${pq_port} --tcp-flags RST RST -j DROP 2>/dev/null || iptables -t mangle -A OUTPUT -p tcp --sport ${pq_port} --tcp-flags RST RST -j DROP'
EOF
)
            post_cmd="ExecStopPost=-/bin/sh -c 'iptables -t raw -D PREROUTING -p tcp --dport ${pq_port} -j NOTRACK 2>/dev/null || true; iptables -t raw -D OUTPUT -p tcp --sport ${pq_port} -j NOTRACK 2>/dev/null || true; iptables -t mangle -D OUTPUT -p tcp --sport ${pq_port} --tcp-flags RST RST -j DROP 2>/dev/null || true'"
        elif [ "$pq_role" = "client" ] && [ -n "$pq_peer" ] && [ -n "$pq_port" ]; then
            pre_cmds=$(cat <<EOF
ExecStartPre=-/bin/sh -c 'iptables -t raw -C PREROUTING -s ${pq_peer} -p tcp --sport ${pq_port} -j NOTRACK 2>/dev/null || iptables -t raw -A PREROUTING -s ${pq_peer} -p tcp --sport ${pq_port} -j NOTRACK'
ExecStartPre=-/bin/sh -c 'iptables -t raw -C OUTPUT -d ${pq_peer} -p tcp --dport ${pq_port} -j NOTRACK 2>/dev/null || iptables -t raw -A OUTPUT -d ${pq_peer} -p tcp --dport ${pq_port} -j NOTRACK'
ExecStartPre=-/bin/sh -c 'iptables -t mangle -C OUTPUT -d ${pq_peer} -p tcp --dport ${pq_port} --tcp-flags RST RST -j DROP 2>/dev/null || iptables -t mangle -A OUTPUT -d ${pq_peer} -p tcp --dport ${pq_port} --tcp-flags RST RST -j DROP'
EOF
)
            post_cmd="ExecStopPost=-/bin/sh -c 'iptables -t raw -D PREROUTING -s ${pq_peer} -p tcp --sport ${pq_port} -j NOTRACK 2>/dev/null || true; iptables -t raw -D OUTPUT -d ${pq_peer} -p tcp --dport ${pq_port} -j NOTRACK 2>/dev/null || true; iptables -t mangle -D OUTPUT -d ${pq_peer} -p tcp --dport ${pq_port} --tcp-flags RST RST -j DROP 2>/dev/null || true'"
        fi
        cat > "$SERVICE_FILE" << EOF
[Unit]
Description=DaggerConnect v5.0.0 (${SERVICE_NAME}) - quantom-paqet-x
Documentation=https://github.com/hanselime/paqet https://github.com/xemadx/DaggerConnect-5.0.0
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=0

[Service]
Type=simple
Environment=PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
${pre_cmds}
ExecStart=${PAQET_BIN} run -c ${CONFIG}
${post_cmd}
Restart=always
RestartSec=5
TimeoutStopSec=15
KillSignal=SIGTERM
LimitNOFILE=1048576
StandardOutput=journal
StandardError=journal
SyslogIdentifier=DaggerConnect-paqet-x

[Install]
WantedBy=multi-user.target
EOF
        systemctl daemon-reload
        systemctl enable "$SERVICE_NAME" > /dev/null 2>&1
        ok "Service installed: ${SERVICE_NAME}"
        return 0
    fi
    local extra_env="" tun_pre="" tun_post=""
    if [ -n "$SERVER_PUBLIC_IP" ]; then
        extra_env="Environment=DC_SERVER_PUBLIC_IP=${SERVER_PUBLIC_IP}"
    fi
    if [ "$TRANSPORT" = "tun" ]; then
        local tun_spoof_meta tun_m="" tun_prof="" tun_l4="" tun_sd=""
        tun_spoof_meta=$(python3 - "$CONFIG" <<'PY'
import json, shlex, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    sys.exit(0)
ipx = d.get("ipx") or {}
print(f"tun_m={shlex.quote(str(d.get('mode', '')))}")
print(f"tun_prof={shlex.quote(str(ipx.get('profile', '')))}")
print(f"tun_l4={shlex.quote(str(ipx.get('l4_port', '')))}")
print(f"tun_sd={shlex.quote(str(ipx.get('spoof_dst_ip', '')))}")
PY
) || true
        eval "$tun_spoof_meta"
        if [ "$tun_prof" = "tcp" ] && [ -n "$tun_sd" ] && [[ "$tun_l4" =~ ^[0-9]+$ ]] && validate_ip "$tun_sd"; then
            local pflag="--dport"
            [ "$tun_m" = "server" ] && pflag="--sport"
            tun_pre="ExecStartPre=-/bin/sh -c 'iptables -t filter -C OUTPUT -d ${tun_sd}/32 -p tcp ${pflag} ${tun_l4} --tcp-flags RST RST -m comment --comment \"daggerconnect-spoof:${SERVICE_NAME}\" -j DROP 2>/dev/null || iptables -t filter -A OUTPUT -d ${tun_sd}/32 -p tcp ${pflag} ${tun_l4} --tcp-flags RST RST -m comment --comment \"daggerconnect-spoof:${SERVICE_NAME}\" -j DROP'"
            tun_post="ExecStopPost=-/bin/sh -c 'iptables -t filter -D OUTPUT -d ${tun_sd}/32 -p tcp ${pflag} ${tun_l4} --tcp-flags RST RST -m comment --comment \"daggerconnect-spoof:${SERVICE_NAME}\" -j DROP 2>/dev/null || true'"
        fi
    fi
    cat > "$SERVICE_FILE" << EOF
[Unit]
Description=DaggerConnect v5.0.0 (${SERVICE_NAME}) - Patched By @CyberPatcher
Documentation=https://t.me/CyberPatcher https://github.com/itsFLoKi/daggerConnect
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=0

[Service]
Type=simple
Environment=DC_CHANNEL=${CHANNEL:-release}
Environment=DC_VERSION=${VERSION:-latest}
${extra_env}
${tun_pre}
ExecStart=${LAUNCHER} -c ${CONFIG}
${tun_post}
Restart=always
RestartSec=10
RestartPreventExitStatus=78
TimeoutStopSec=20
KillSignal=SIGTERM
LimitNOFILE=1048576
StandardOutput=journal
StandardError=journal
SyslogIdentifier=DaggerConnect-CyberPatcher

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable "$SERVICE_NAME" > /dev/null 2>&1
    ok "Service installed: ${SERVICE_NAME}"
}

SERVICE_STARTED="false"
start_service() {
    local waited=0
    SERVICE_STARTED="false"
    systemctl restart "$SERVICE_NAME"
    while [ "$waited" -lt 3 ]; do
        sleep 1
        waited=$((waited + 1))
        systemctl is-active --quiet "$SERVICE_NAME" || break
    done
    if systemctl is-active --quiet "$SERVICE_NAME"; then
        SERVICE_STARTED="true"
        ok "Service is running."
    else
        warn "Service failed to start. Logs:"
        journalctl -u "$SERVICE_NAME" -n 20 --no-pager
    fi
}

show_install_result() {
    echo ""
    ui_box_top "Deployment Status" "$1"
    if [ "$SERVICE_STARTED" = "true" ]; then
        ui_box_line "${C_OK}${SYM_OK}  $1 installed and running successfully.${NC}"
    else
        ui_box_line "${C_WARN}${SYM_WARN}  $1 installed, but service is not active yet (auto-retrying).${NC}"
    fi
    ui_box_bottom
}

list_services() {
    local found=()
    for cfg in "${CONFIG_DIR}"/*.json "${CONFIG_DIR}"/*.yaml; do
        [ -f "$cfg" ] || continue
        local name
        name=$(basename "$cfg")
        name="${name%.*}"
        [ -f "${SYSTEMD_DIR}/${name}.service" ] && found+=("${name}.service")
    done
    [ ${#found[@]} -eq 0 ] && return 0
    printf '%s\n' "${found[@]}" | sort -u
}

ask_pair_profile_id() {
    local default_id="${1:-}"
    info "Match the profile ID on both ends; use a different ID for each tunnel."
    while true; do
        if [ -n "$default_id" ]; then
            ask PAIR_PROFILE_ID "Pairing profile ID" "$default_id"
        else
            ask_required PAIR_PROFILE_ID "Pairing profile ID"
        fi
        if [[ "$PAIR_PROFILE_ID" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$ ]]; then
            break
        fi
        warn "Use 1-64 ASCII letters, digits, dots, underscores or hyphens."
    done
}


offline_install_runtime() {
    python3 - "$BUNDLE_DIR/runtime.tar.gz" "$OFFLINE_RUNTIME_ROOT/lib" "$OFFLINE_RUNTIME_SHA256" "$OFFLINE_RUNTIME_FILES" <<'PY'
import hashlib,json,os,pathlib,sys,tarfile,tempfile
archive,target,want,expected=sys.argv[1:];expected=json.loads(expected)
p=pathlib.Path(archive);data=p.read_bytes()
if hashlib.sha256(data).hexdigest()!=want: raise SystemExit('Compatibility runtime checksum mismatch')
payload={}
with tarfile.open(p,'r:gz') as tar:
    members=tar.getmembers()
    if len(members)!=len(expected) or {x.name for x in members}!=set(expected):raise SystemExit('Invalid runtime entries')
    for m in members:
        if not m.isfile() or pathlib.PurePosixPath(m.name).name!=m.name:raise SystemExit('Unsafe runtime entry')
        body=tar.extractfile(m).read()
        if hashlib.sha256(body).hexdigest()!=expected[m.name]:raise SystemExit('Runtime member checksum mismatch')
        payload[m.name]=body
root=pathlib.Path(target)
if root.is_symlink() or root.parent.is_symlink():raise SystemExit('Runtime destination must not be a symlink')
root.mkdir(parents=True,exist_ok=True,mode=0o755)
for name,body in payload.items():
    dst=root/name
    if dst.is_symlink():raise SystemExit('Runtime member destination must not be a symlink')
    if dst.is_file() and hashlib.sha256(dst.read_bytes()).hexdigest()==expected[name]:continue
    fd,temp=tempfile.mkstemp(prefix='.runtime-',dir=root)
    try:
        with os.fdopen(fd,'wb') as f:f.write(body);f.flush();os.fsync(f.fileno())
        os.chmod(temp,0o755);os.replace(temp,dst)
    finally:
        if os.path.exists(temp):os.unlink(temp)
PY
}

offline_ask_psk() {
    if [ "$1" = server ]; then
        PSK=$(python3 -c 'import secrets; print(secrets.token_hex(32))') || error "Cannot generate PSK."
        ok "Auto-generated Pair PSK: ${PSK}"
        info "Keep this key private and use it on the other peer."
        return 0
    fi
    while true; do
        ask_required PSK "Private pair PSK from the other peer"
        [[ "$PSK" =~ ^[A-Za-z0-9_-]{32,256}$ ]] && break
        warn "Use 32-256 letters, numbers, underscores or hyphens."
    done
}

install_server() {
    hr "Install Server"
    ensure_launcher server
    tune_network
    echo ""

    ask_service_name
    ask_pair_profile_id
    echo ""

    ask_server_public_ip
    echo ""

    ask_transport
    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        ensure_paqet_binary
        CONFIG_FMT="yaml"
        CONFIG="${CONFIG_DIR}/${SERVICE_NAME}.yaml"
    fi
    select_transport_release server || return 1
    echo ""

    if [ "$TRANSPORT" = "tun" ]; then
        PORT="8443"
    elif [ "$TRANSPORT" = "xhttp" ] || [ "$TRANSPORT" = "xhttps" ]; then
        :
    elif [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        local _pq_def
        _pq_def=$(pick_smart_port 8888 "" paqet)
        while true; do
            ask_num_range PORT "Remote Client listen port (avoid 22/80/443)" "$_pq_def" 1 65535
            if [ "$PORT" = "22" ]; then
                warn "Port 22 is SSH — quantom-paqet-x iptables NOTRACK/RST rules will disrupt SSH!"
                ask _PAQET_P22 "Use a different port? (y/n)" "y"
                [ "$_PAQET_P22" = "n" ] || [ "$_PAQET_P22" = "N" ] || continue
            elif [ "$PORT" = "80" ] || [ "$PORT" = "443" ]; then
                warn "Standard ports 80/443 are not recommended for quantom-paqet-x due to iptables NOTRACK/RST rules."
            fi
            break
        done
        echo ""
    else
        ask_free_port PORT "Listen port" 8443 1 65535 normal
        echo ""
    fi

    offline_ask_psk server
    echo ""

    case "$TRANSPORT" in
        quantom-paqet-x)
            while true; do
                ask_required PAQET_PEER_IP "Remote Client IPv4 (Foreign server running quantom-paqet-x listener)"
                validate_ip "$PAQET_PEER_IP" && break
                warn "Enter a valid IPv4 address."
            done
            ask_paqet_network server "$PAQET_PEER_IP"
            ask_paqet_settings server
            echo ""
            ;;
        dc6) ask_dc6_address server ;;
        ws|wss)
            ask WS_PATH "WebSocket path" "/ws"
            case "$WS_PATH" in
                /*) ;;
                *) WS_PATH="/$WS_PATH" ;;
            esac
            echo ""
            ;;
        http|https)
            ask HTTP_DOMAIN "Fake domain  (e.g. www.google.com)" "www.google.com"
            ask HTTP_PATH   "Fake path    (e.g. /search)" "/search"
            echo ""
            ;;
        xhttp|xhttps)
            ask_xhttp server
            if [ "$TRANSPORT" = "xhttps" ]; then
                ask_xhttp_cdn server
            else
                XHTTP_CDN="false"; XHTTP_CDN_HOST=""; XHTTP_CDN_PORT="80"
                XHTTP_CDN_IPS=""; XHTTP_INSECURE="true"; XHTTP_ORIGIN_PORT="8443"
                XHTTP_PEER_IP=""; XHTTP_PUBLIC_IP=""; XHTTP_CDN_POOL="6"
            fi
            if [ "$XHTTP_CDN" = "true" ]; then
                PORT="$XHTTP_CDN_PORT"
            else
                echo ""
                ask_free_port PORT "Listen port" 8443 1 65535 normal
            fi
            echo ""
            ;;
        quantum)
            ask_quantum_settings
            echo ""
            ;;
        tun)
            ask_tun_encapsulation server
            echo ""
            _DEFAULT_IP=$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}' | head -1)
            while true; do
                ask TUN_LOCAL_IP "Server real IP" "${_DEFAULT_IP}"
                validate_ip "$TUN_LOCAL_IP" && break
                warn "Enter a valid IPv4 address."
            done
            while true; do
                ask_required TUN_PEER_IP "Client real IP"
                if validate_ip "$TUN_PEER_IP" && [ "$TUN_PEER_IP" != "$TUN_LOCAL_IP" ]; then
                    break
                fi
                warn "Enter a valid IPv4 address different from Server real IP."
            done
            echo ""
            local _tun_def_la _tun_def_ra
            read -r _tun_def_la _tun_def_ra < <(pick_smart_tun_pair)
            while true; do
                while true; do
                    ask TUN_LOCAL_ADDR "TUN local IP   (server side, e.g. ${_tun_def_la})" "${_tun_def_la}"
                    TUN_LOCAL_ADDR="${TUN_LOCAL_ADDR%%/*}"
                    validate_ip "$TUN_LOCAL_ADDR" && break
                    warn "Enter a valid IPv4 address (no CIDR needed)."
                done
                while true; do
                    ask TUN_REMOTE_ADDR "TUN remote IP  (client side, e.g. ${_tun_def_ra})" "${_tun_def_ra}"
                    TUN_REMOTE_ADDR="${TUN_REMOTE_ADDR%%/*}"
                    if validate_ip "$TUN_REMOTE_ADDR" && [ "$TUN_REMOTE_ADDR" != "$TUN_LOCAL_ADDR" ]; then
                        break
                    fi
                    warn "Enter a valid IPv4 address different from TUN local IP."
                done
                if check_tun_addr_collision "$TUN_LOCAL_ADDR" "$TUN_REMOTE_ADDR"; then
                    break
                fi
                ask _TUN_USE_COLLIDE "Use these TUN IPs anyway? (y/n)" "n"
                [ "$_TUN_USE_COLLIDE" = "y" ] && break
            done
            echo ""
            ask TUN_IFACE "Network interface  (leave empty for auto-detect)" ""
            ask_tun_liveness
            echo ""
            ask TUN_DCPI_CHOICE "Enable DCPI (IPv4/proto58) (y/n)" "n"
            [ "$TUN_DCPI_CHOICE" = "y" ] || [ "$TUN_DCPI_CHOICE" = "Y" ] && TUN_DCPI="yes" || TUN_DCPI="no"
            TUN_SPOOF_CHOICE="n"
            if [ "$TUN_DCPI" != "yes" ]; then
                ask TUN_SPOOF_CHOICE "Enable IP Spoof (y/n)" "n"
            fi
            if [ "$TUN_SPOOF_CHOICE" = "y" ] || [ "$TUN_SPOOF_CHOICE" = "Y" ]; then
                info "Spoof sends raw packets with Spoof Source IP (requires datacenter/ISP without BCP38 egress drop)."
                while true; do
                    ask TUN_SPOOF_SRC "Spoof Source IP (blank = none)" ""
                    [ -z "$TUN_SPOOF_SRC" ] && break
                    validate_ip "$TUN_SPOOF_SRC" && break
                    warn "Enter a valid IPv4 address."
                done
                while true; do
                    ask TUN_SPOOF_DST "Spoof Dest IP   (blank = none)" ""
                    [ -z "$TUN_SPOOF_DST" ] && break
                    if validate_ip "$TUN_SPOOF_DST" && [ "$TUN_SPOOF_DST" != "$TUN_SPOOF_SRC" ]; then
                        break
                    fi
                    warn "Enter a valid IPv4 address different from Spoof Source IP."
                done
                if [ -z "$TUN_SPOOF_SRC" ] && [ -z "$TUN_SPOOF_DST" ]; then
                    warn "Both Spoof IPs were left blank; IP Spoof disabled."
                fi
            else
                TUN_SPOOF_SRC="" TUN_SPOOF_DST=""
            fi
            echo ""
            ;;
    esac

    if [ "$TRANSPORT" = "wss" ] || [ "$TRANSPORT" = "https" ] ||
       { [ "$TRANSPORT" = "xhttps" ] && [ "$XHTTP_CDN" != "true" ]; }; then
        ask_ssl_cert
        echo ""
    fi

    ask_ports
    echo ""

    ask_socks5
    echo ""

    info "Bandwidth, buffers, windows, carrier counts : automatic (the core measures the path)"
    echo ""

    config_write_begin
    if [ "$CONFIG_FMT" = "yaml" ]; then
        rm -f "${CONFIG_DIR}/${SERVICE_NAME}.json"
    else
        rm -f "${CONFIG_DIR}/${SERVICE_NAME}.yaml"
    fi
    case "$TRANSPORT" in
        dc6)     write_server_config_dc6 "$PORT" "$PSK" "$DC6_IPV6" "${PORTS[@]}" ;;
        nova)    write_server_config_nova "$PORT" "$PSK" "${PORTS[@]}" || return 1 ;;
        tcp)     write_server_config_tcp     "$PORT" "$PSK" "${PORTS[@]}" ;;
        ws)      write_server_config_ws      "$PORT" "$PSK" "$WS_PATH" "${PORTS[@]}" ;;
        wss)     write_server_config_wss     "$PORT" "$PSK" "$WS_PATH" "$CERT_FILE" "$KEY_FILE" "${PORTS[@]}" ;;
        http)    write_server_config_http    "$PORT" "$PSK" "$HTTP_DOMAIN" "$HTTP_PATH" "${PORTS[@]}" ;;
        https)   write_server_config_https   "$PORT" "$PSK" "$HTTP_DOMAIN" "$HTTP_PATH" "$CERT_FILE" "$KEY_FILE" "${PORTS[@]}" ;;
        quantum) write_server_config_quantum "$PORT" "$PSK" "$QM_MTU" "$QM_BLOCK" "${PORTS[@]}" ;;
        quantum+) write_server_config_quantumplus "$PORT" "$PSK" "${PORTS[@]}" ;;
        xhttp)   write_server_config_xhttp   "$PORT" "$PSK" "$XHTTP_PATH" "false" "" "" \
                     "$XHTTP_CDN" "$XHTTP_CDN_HOST" "$XHTTP_CDN_PORT" "$XHTTP_CDN_IPS" "$XHTTP_INSECURE" \
                     "$XHTTP_CDN_POOL" "$XHTTP_PEER_IP" "${PORTS[@]}" ;;
        xhttps)  write_server_config_xhttp   "$PORT" "$PSK" "$XHTTP_PATH" "true" "$CERT_FILE" "$KEY_FILE" \
                     "$XHTTP_CDN" "$XHTTP_CDN_HOST" "$XHTTP_CDN_PORT" "$XHTTP_CDN_IPS" "$XHTTP_INSECURE" \
                     "$XHTTP_CDN_POOL" "$XHTTP_PEER_IP" "${PORTS[@]}" ;;
        tun)     write_server_config_tun     "$PORT" "$PSK" "$TUN_LOCAL_IP" "$TUN_PEER_IP" "$TUN_LOCAL_ADDR" "$TUN_REMOTE_ADDR" "$TUN_ENCAP" "$TUN_PROFILE" "$TUN_IFACE" "$TUN_SPOOF_SRC" "$TUN_SPOOF_DST" "$TUN_DCPI" "$TUN_NAME" "$TUN_HEARTBEAT_SEC" "$TUN_IDLE_TIMEOUT_SEC" "${PORTS[@]}" ;;
        quantom-paqet-x) write_server_config_quantom_paqet_x "$PAQET_PEER_IP" "$PORT" "$PSK" "$PAQET_IFACE" "$PAQET_LOCAL_IP" "$PAQET_ROUTER_MAC" "$PAQET_MODE" "$PAQET_BLOCK" "$PAQET_MTU" "$PAQET_CONN" "${PORTS[@]}" ;;
    esac
    config_write_end
    chmod 0600 "$CONFIG"
    ok "Config written: ${CONFIG}"

    install_service
    start_service
    ask_service_cron_restart "$SERVICE_NAME"

    show_install_result Server
    echo ""
    ui_box_top "Server Summary" "${SERVICE_NAME}"
    ui_box_kv "Service" "${SERVICE_NAME}" "$C_WHITE" 13
    ui_box_kv "Channel" "${CHANNEL} (${VERSION})" "$C_MUTED" 13
    ui_box_kv "Public IP" "${SERVER_PUBLIC_IP}" "$C_ACCENT" 13
    ui_box_kv "Transport" "${TRANSPORT}${QM_PROFILE:+ (${QM_PROFILE})}" "$C_ACCENT2" 13
    ui_box_kv "Port" "${PORT}" "$C_GOLD" 13
    ui_box_kv "PSK" "${PSK}" "$C_OK" 13
    ui_box_kv "Config" "${CONFIG}" "$C_MUTED" 13
    if [ "${AUTO_RESTART_HOURS:-0}" -gt 0 ] 2>/dev/null; then
        ui_box_kv "Schedule" "Every ${AUTO_RESTART_HOURS}h (at :00) + cache clear" "$C_GOLD" 13
    fi
    if [ "$SOCKS5_ENABLED" = "true" ]; then
        ui_box_kv "SOCKS5" "${SOCKS5_BIND}" "$C_ACCENT" 13
    fi
    ui_box_kv "Logs" "journalctl -u ${SERVICE_NAME} -f" "$C_MUTED" 13
    ui_box_bottom
    echo ""
    show_new_transport_summary server
    [ "$TRANSPORT" = "ws"  ] && info "WS Path   : ${WS_PATH}"
    if [ "$TRANSPORT" = "wss" ]; then
        info "WS Path   : ${WS_PATH}"
        info "SSL Mode  : ${SSL_MODE}"
        [ "$SSL_MODE" = "auto" ] && info "Domain    : ${DOMAIN}"
        info "Cert      : ${CERT_FILE}"
        info "Key       : ${KEY_FILE}"
    fi
    if [ "$TRANSPORT" = "http" ]; then
        info "Fake Domain : ${HTTP_DOMAIN}"
        info "Fake Path   : ${HTTP_PATH}"
    fi
    if [ "$TRANSPORT" = "https" ]; then
        info "Fake Domain : ${HTTP_DOMAIN}"
        info "Fake Path   : ${HTTP_PATH}"
        info "SSL Mode    : ${SSL_MODE}"
        [ "$SSL_MODE" = "auto" ] && info "Domain      : ${DOMAIN}"
        info "Cert        : ${CERT_FILE}"
        info "Key         : ${KEY_FILE}"
    fi
    if [ "$TRANSPORT" = "quantum" ]; then
        info "Interface : auto-detect | MTU ${QM_MTU} | Block ${QM_BLOCK}${QM_PROFILE:+ | Profile ${QM_PROFILE}}"
    fi
    show_firewall_note "$PORT"
    if [ "$TRANSPORT" = "xhttp" ] || [ "$TRANSPORT" = "xhttps" ]; then
        info "URL path  : ${XHTTP_PATH}  (the other side must use the same one)"
        if [ "$XHTTP_CDN" = "true" ]; then
            info "Cloudflare: on — this side dials OUT (${XHTTP_CDN_HOST}:${XHTTP_CDN_PORT})"
            info "Edge IPs  : ${XHTTP_CDN_IPS}"
            info "Nothing needs opening in this firewall — this side only dials out."
        fi
        if [ "$TRANSPORT" = "xhttps" ] && [ "$XHTTP_CDN" != "true" ]; then
            info "SSL Mode  : ${SSL_MODE} | Cert: ${CERT_FILE}"
        fi
    fi
    if [ "$TRANSPORT" = "tun" ]; then
        info "TUN       : ${TUN_NAME} (${TUN_ENCAP}/${TUN_PROFILE}) ${TUN_LOCAL_ADDR} <-> ${TUN_REMOTE_ADDR}"
        info "Wire IP   : ${TUN_LOCAL_IP} -> ${TUN_PEER_IP}"
    fi
    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        info "Peer      : ${PAQET_PEER_IP}:${PORT}"
        info "Interface : ${PAQET_IFACE} (${PAQET_LOCAL_IP}) | GW MAC: ${PAQET_ROUTER_MAC}"
        info "KCP       : ${PAQET_MODE} | ${PAQET_BLOCK} | MTU ${PAQET_MTU} | conn ${PAQET_CONN}"
    fi
    echo ""
    print_pair_command
}

install_client() {
    SERVER_PUBLIC_IP=""
    hr "Install Client"
    ensure_launcher client
    tune_network
    echo ""

    ask_service_name
    ask_pair_profile_id
    echo ""

    ask_transport
    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        ensure_paqet_binary
        CONFIG_FMT="yaml"
        CONFIG="${CONFIG_DIR}/${SERVICE_NAME}.yaml"
    fi
    select_transport_release client || return 1
    echo ""

    if [ "$TRANSPORT" != "tun" ] && [ "$TRANSPORT" != "xhttp" ] && [ "$TRANSPORT" != "xhttps" ] && [ "$TRANSPORT" != "quantom-paqet-x" ]; then
        ask_connection_pool
    fi

    if [ "$TRANSPORT" = "tun" ]; then
        SERVER_PORT="8443"
    elif [ "$TRANSPORT" = "xhttp" ] || [ "$TRANSPORT" = "xhttps" ]; then
        :
    elif [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        while true; do
            ask_free_port PORT "Listen port (must match Server; avoid 22/80/443)" 8888 1 65535 paqet
            if [ "$PORT" = "22" ]; then
                warn "Port 22 is SSH — quantom-paqet-x iptables NOTRACK/RST rules will disrupt SSH!"
                ask _PAQET_P22 "Use a different port? (y/n)" "y"
                [ "$_PAQET_P22" = "n" ] || [ "$_PAQET_P22" = "N" ] || continue
            elif [ "$PORT" = "80" ] || [ "$PORT" = "443" ]; then
                warn "Standard ports 80/443 are not recommended for quantom-paqet-x due to iptables NOTRACK/RST rules."
            fi
            break
        done
        SERVER_PORT="$PORT"
        echo ""
    else
        [ "$TRANSPORT" = "dc6" ] && info "Enter the server's LICENSED IPv4 and tunnel port here. IPv6 is requested separately."
        ask_server_endpoint
        echo ""
    fi

    offline_ask_psk client
    echo ""

    case "$TRANSPORT" in
        quantom-paqet-x)
            ask_paqet_network client
            SERVER_IP="${PAQET_LOCAL_IP}"
            ask_paqet_settings client
            echo ""
            ;;
        dc6) ask_dc6_address client ;;
        ws|wss)
            ask WS_PATH "WebSocket path  (must match server)" "/ws"
            case "$WS_PATH" in
                /*) ;;
                *) WS_PATH="/$WS_PATH" ;;
            esac
            echo ""
            ;;
        http|https)
            ask HTTP_DOMAIN "Fake domain  (must match server)" "www.google.com"
            ask HTTP_PATH   "Fake path    (must match server)" "/search"
            echo ""
            ;;
        xhttp|xhttps)
            ask_xhttp client
            if [ "$TRANSPORT" = "xhttps" ]; then
                ask_xhttp_cdn client
            else
                XHTTP_CDN="false"; XHTTP_CDN_HOST=""; XHTTP_CDN_PORT="80"
                XHTTP_CDN_IPS=""; XHTTP_INSECURE="true"; XHTTP_ORIGIN_PORT="8443"
                XHTTP_PEER_IP=""; XHTTP_PUBLIC_IP=""; XHTTP_CDN_POOL="6"
            fi
            if [ "$XHTTP_CDN" = "true" ]; then
                echo ""
                while true; do
                    ask_required SERVER_IP "Server IP"
                    if ! validate_ip "$SERVER_IP"; then
                        warn "That is not an IP address."
                        continue
                    fi
                    if [ -n "$XHTTP_PUBLIC_IP" ] && [ "$SERVER_IP" = "$XHTTP_PUBLIC_IP" ]; then
                        warn "That is the same as the Client IP (${XHTTP_PUBLIC_IP})."
                        warn "These are two different servers — one of the two is wrong."
                        continue
                    fi
                    break
                done
                echo ""
                ok "Client IP : ${XHTTP_PUBLIC_IP:-not stated}"
                ok "Server IP : ${SERVER_IP}"
                SERVER_PORT="$XHTTP_ORIGIN_PORT"
                CLIENT_CONN_POOL=6

                echo ""
                echo -e "  ${BOLD}Certificate for Cloudflare to connect to${NC}"
                ask_ssl_cert
            else
                echo ""
                ask_connection_pool
                ask_server_endpoint
            fi
            echo ""
            ;;
        quantum)
            ask_quantum_settings
            echo ""
            ;;
        tun)
            ask_tun_encapsulation client
            echo ""
            _DEFAULT_IP=$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}' | head -1)
            while true; do
                ask TUN_LOCAL_IP "Client real IP" "${_DEFAULT_IP}"
                validate_ip "$TUN_LOCAL_IP" && break
                warn "Enter a valid IPv4 address."
            done
            while true; do
                ask_required TUN_PEER_IP "Server real IP"
                if validate_ip "$TUN_PEER_IP" && [ "$TUN_PEER_IP" != "$TUN_LOCAL_IP" ]; then
                    break
                fi
                warn "Enter a valid IPv4 address different from Client real IP."
            done
            echo ""
            local _tun_def_ra _tun_def_la
            read -r _tun_def_ra _tun_def_la < <(pick_smart_tun_pair)
            while true; do
                while true; do
                    ask TUN_LOCAL_ADDR "TUN local IP   (client side, e.g. ${_tun_def_la})" "${_tun_def_la}"
                    TUN_LOCAL_ADDR="${TUN_LOCAL_ADDR%%/*}"
                    validate_ip "$TUN_LOCAL_ADDR" && break
                    warn "Enter a valid IPv4 address (no CIDR needed)."
                done
                while true; do
                    ask TUN_REMOTE_ADDR "TUN remote IP  (server side, e.g. ${_tun_def_ra})" "${_tun_def_ra}"
                    TUN_REMOTE_ADDR="${TUN_REMOTE_ADDR%%/*}"
                    if validate_ip "$TUN_REMOTE_ADDR" && [ "$TUN_REMOTE_ADDR" != "$TUN_LOCAL_ADDR" ]; then
                        break
                    fi
                    warn "Enter a valid IPv4 address different from TUN local IP."
                done
                if check_tun_addr_collision "$TUN_LOCAL_ADDR" "$TUN_REMOTE_ADDR"; then
                    break
                fi
                ask _TUN_USE_COLLIDE "Use these TUN IPs anyway? (y/n)" "n"
                [ "$_TUN_USE_COLLIDE" = "y" ] && break
            done
            echo ""
            ask TUN_IFACE "Network interface  (leave empty for auto-detect)" ""
            ask_tun_liveness
            echo ""
            ask TUN_DCPI_CHOICE "Enable DCPI (IPv4/proto58) (y/n)" "n"
            [ "$TUN_DCPI_CHOICE" = "y" ] || [ "$TUN_DCPI_CHOICE" = "Y" ] && TUN_DCPI="yes" || TUN_DCPI="no"
            TUN_SPOOF_CHOICE="n"
            if [ "$TUN_DCPI" != "yes" ]; then
                ask TUN_SPOOF_CHOICE "Enable IP Spoof (y/n)" "n"
            fi
            if [ "$TUN_SPOOF_CHOICE" = "y" ] || [ "$TUN_SPOOF_CHOICE" = "Y" ]; then
                info "Spoof sends raw packets with Spoof Source IP (must be swapped vs Server)."
                while true; do
                    ask TUN_SPOOF_SRC "Spoof Source IP (blank = none)" ""
                    [ -z "$TUN_SPOOF_SRC" ] && break
                    validate_ip "$TUN_SPOOF_SRC" && break
                    warn "Enter a valid IPv4 address."
                done
                while true; do
                    ask TUN_SPOOF_DST "Spoof Dest IP   (blank = none)" ""
                    [ -z "$TUN_SPOOF_DST" ] && break
                    if validate_ip "$TUN_SPOOF_DST" && [ "$TUN_SPOOF_DST" != "$TUN_SPOOF_SRC" ]; then
                        break
                    fi
                    warn "Enter a valid IPv4 address different from Spoof Source IP."
                done
                if [ -z "$TUN_SPOOF_SRC" ] && [ -z "$TUN_SPOOF_DST" ]; then
                    warn "Both Spoof IPs were left blank; IP Spoof disabled."
                fi
            else
                TUN_SPOOF_SRC="" TUN_SPOOF_DST=""
            fi
            echo ""
            ;;
    esac

    if [ "$TRANSPORT" = "wss" ] || [ "$TRANSPORT" = "https" ]; then
        echo ""
    fi

    info "Bandwidth, buffers, windows, carrier counts : automatic (the core measures the path)"
    echo ""

    config_write_begin
    if [ "$CONFIG_FMT" = "yaml" ]; then
        rm -f "${CONFIG_DIR}/${SERVICE_NAME}.json"
    else
        rm -f "${CONFIG_DIR}/${SERVICE_NAME}.yaml"
    fi
    case "$TRANSPORT" in
        dc6)     write_client_config_dc6 "$SERVER_IP" "$SERVER_PORT" "$PSK" "$DC6_IPV6" ;;
        nova)    write_client_config_nova "$SERVER_IP" "$SERVER_PORT" "$PSK" || return 1 ;;
        tcp)     write_client_config_tcp     "$SERVER_IP" "$SERVER_PORT" "$PSK" ;;
        ws)      write_client_config_ws      "$SERVER_IP" "$SERVER_PORT" "$PSK" "$WS_PATH" ;;
        wss)     write_client_config_wss     "$SERVER_IP" "$SERVER_PORT" "$PSK" "$WS_PATH" ;;
        http)    write_client_config_http    "$SERVER_IP" "$SERVER_PORT" "$PSK" "$HTTP_DOMAIN" "$HTTP_PATH" ;;
        https)   write_client_config_https   "$SERVER_IP" "$SERVER_PORT" "$PSK" "$HTTP_DOMAIN" "$HTTP_PATH" ;;
        quantum) write_client_config_quantum "$SERVER_IP" "$SERVER_PORT" "$PSK" "$QM_MTU" "$QM_BLOCK" ;;
        quantum+) write_client_config_quantumplus "$SERVER_IP" "$SERVER_PORT" "$PSK" ;;
        xhttp)   write_client_config_xhttp   "$SERVER_IP" "$SERVER_PORT" "$PSK" "$XHTTP_PATH" "$XHTTP_MODE" "false" \
                     "$XHTTP_INSECURE" "$XHTTP_CDN" "$XHTTP_CDN_HOST" "$XHTTP_CDN_PORT" "$XHTTP_CDN_IPS" \
                     "$XHTTP_ORIGIN_PORT" "$CERT_FILE" "$KEY_FILE" "$XHTTP_PUBLIC_IP" ;;
        xhttps)  write_client_config_xhttp   "$SERVER_IP" "$SERVER_PORT" "$PSK" "$XHTTP_PATH" "$XHTTP_MODE" "true" \
                     "$XHTTP_INSECURE" "$XHTTP_CDN" "$XHTTP_CDN_HOST" "$XHTTP_CDN_PORT" "$XHTTP_CDN_IPS" \
                     "$XHTTP_ORIGIN_PORT" "$CERT_FILE" "$KEY_FILE" "$XHTTP_PUBLIC_IP" ;;
        tun)     write_client_config_tun     "$SERVER_PORT" "$PSK" "$TUN_LOCAL_IP" "$TUN_PEER_IP" "$TUN_LOCAL_ADDR" "$TUN_REMOTE_ADDR" "$TUN_ENCAP" "$TUN_PROFILE" "$TUN_IFACE" "$TUN_SPOOF_SRC" "$TUN_SPOOF_DST" "$TUN_DCPI" "$TUN_NAME" "$TUN_HEARTBEAT_SEC" "$TUN_IDLE_TIMEOUT_SEC" ;;
        quantom-paqet-x) write_client_config_quantom_paqet_x "$SERVER_PORT" "$PSK" "$PAQET_IFACE" "$PAQET_LOCAL_IP" "$PAQET_ROUTER_MAC" "$PAQET_MODE" "$PAQET_BLOCK" "$PAQET_MTU" ;;
    esac
    config_write_end
    chmod 0600 "$CONFIG"
    ok "Config written: ${CONFIG}"

    install_service
    start_service

    show_install_result Client
    echo ""
    ui_box_top "Client Summary" "${SERVICE_NAME}"
    ui_box_kv "Service" "${SERVICE_NAME}" "$C_WHITE" 13
    ui_box_kv "Channel" "${CHANNEL} (${VERSION})" "$C_MUTED" 13
    ui_box_kv "Transport" "${TRANSPORT}${QM_PROFILE:+ (${QM_PROFILE})}" "$C_ACCENT2" 13
    if [ "$TRANSPORT" = "tun" ]; then
        ui_box_kv "Server" "${TUN_PEER_IP} (tun — no listen port)" "$C_ACCENT" 13
    elif [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        ui_box_kv "Listener" "0.0.0.0:${SERVER_PORT} (${PAQET_IFACE} ${PAQET_LOCAL_IP})" "$C_ACCENT" 13
        ui_box_kv "GW MAC" "${PAQET_ROUTER_MAC}" "$C_GOLD" 13
        ui_box_kv "KCP" "${PAQET_MODE} | ${PAQET_BLOCK} | MTU ${PAQET_MTU}" "$C_WHITE" 13
    else
        ui_box_kv "Server" "${SERVER_IP}:${SERVER_PORT}" "$C_ACCENT" 13
    fi
    ui_box_kv "PSK" "${PSK}" "$C_OK" 13
    ui_box_kv "Config" "${CONFIG}" "$C_MUTED" 13
    ui_box_kv "Logs" "journalctl -u ${SERVICE_NAME} -f" "$C_MUTED" 13
    ui_box_bottom
    echo ""
    show_new_transport_summary client
    [ "$TRANSPORT" = "ws"  ] && info "WS Path   : ${WS_PATH}"
    [ "$TRANSPORT" = "wss" ] && info "WS Path   : ${WS_PATH}"
    if [ "$TRANSPORT" = "http" ] || [ "$TRANSPORT" = "https" ]; then
        info "Fake Domain : ${HTTP_DOMAIN} | Path: ${HTTP_PATH}"
    fi
    if [ "$TRANSPORT" = "quantum" ]; then
        info "Interface : auto-detect | MTU ${QM_MTU} | Block ${QM_BLOCK}${QM_PROFILE:+ | Profile ${QM_PROFILE}}"
    fi
    if [ "$TRANSPORT" = "xhttp" ] || [ "$TRANSPORT" = "xhttps" ]; then
        info "URL path  : ${XHTTP_PATH} | Upload: ${XHTTP_MODE}"
        if [ "$XHTTP_CDN" = "true" ]; then
            info "Route     : Cloudflare — this side is the ORIGIN (0.0.0.0:${XHTTP_ORIGIN_PORT})"
            warn "Point the proxied DNS record here and allow TCP ${XHTTP_ORIGIN_PORT}."
        else
            info "Route     : direct to the server"
        fi
    fi
    echo ""
}

get_service_config_path() {
    local svc_name="${1%.service}" cfg=""
    cfg=$(sed -n 's/^ExecStart=.* -c //p' "${SYSTEMD_DIR}/${svc_name}.service" 2>/dev/null | head -1)
    cfg="${cfg#"${cfg%%[![:space:]]*}"}"
    cfg="${cfg%"${cfg##*[![:space:]]}"}"
    if [[ "$cfg" == \"*\" ]] || [[ "$cfg" == \'*\' ]]; then
        cfg="${cfg:1:${#cfg}-2}"
    fi
    if [ -n "$cfg" ] && [ -f "$cfg" ]; then
        printf '%s\n' "$cfg"
        return 0
    fi
    if [ -f "${CONFIG_DIR}/${svc_name}.yaml" ]; then
        printf '%s\n' "${CONFIG_DIR}/${svc_name}.yaml"
        return 0
    fi
    if [ -f "${CONFIG_DIR}/${svc_name}.json" ]; then
        printf '%s\n' "${CONFIG_DIR}/${svc_name}.json"
        return 0
    fi
    return 1
}

get_service_state() {
    local svc="$1" raw
    raw=$(systemctl is-active "$svc" 2>/dev/null || true)
    case "$raw" in
        active)       printf 'running\n' ;;
        activating)   printf 'activating\n' ;;
        deactivating) printf 'stopping\n' ;;
        failed)       printf 'failed\n' ;;
        *)            printf 'stopped\n' ;;
    esac
}

format_service_badge() {
    case "$1" in
        running)    printf '%s' "${C_OK}${SYM_ON} running${NC}   " ;;
        activating) printf '%s' "${C_WARN}${SYM_ACT} activating${NC}" ;;
        stopping)   printf '%s' "${C_WARN}${SYM_ACT} stopping${NC}  " ;;
        failed)     printf '%s' "${C_ERR}${SYM_ERR} failed${NC}    " ;;
        *)          printf '%s' "${C_ERR}${SYM_OFF} stopped${NC}   " ;;
    esac
}

describe_services_meta_batch() {
    [ "$#" -gt 0 ] || return 0
    local svc sname cfg unit payload=""
    for svc in "$@"; do
        sname="${svc%.service}"
        cfg=$(get_service_config_path "$sname" 2>/dev/null || true)
        unit="${SYSTEMD_DIR}/${sname}.service"
        payload+="${cfg}"$'\t'"${unit}"$'\n'
    done
    DC_META_PAYLOAD="$payload" python3 - <<'PY'
import json, os, re, sys

def clean(val):
    s = str(val if val is not None else "-").replace("\t", " ").replace("\r", " ").replace("\n", " ").strip()
    return s or "-"

def strip_comment(line):
    in_sq = False
    in_dq = False
    esc = False
    for idx, ch in enumerate(line):
        if esc:
            esc = False
            continue
        if in_dq and ch == "\\":
            esc = True
            continue
        if ch == "'" and not in_dq:
            in_sq = not in_sq
        elif ch == '"' and not in_sq:
            in_dq = not in_dq
        elif ch == "#" and not in_sq and not in_dq:
            if idx == 0 or line[idx - 1].isspace():
                return line[:idx]
    return line

def parse_scalar(val):
    val = val.strip()
    if not val:
        return None
    if len(val) >= 2 and val[0] == '"' and val[-1] == '"':
        try:
            return json.loads(val)
        except ValueError:
            return val[1:-1]
    if len(val) >= 2 and val[0] == "'" and val[-1] == "'":
        return val[1:-1].replace("''", "'")
    if val == "[]":
        return []
    if val == "{}":
        return {}
    if val.startswith("[") and val.endswith("]"):
        try:
            return json.loads(val)
        except ValueError:
            return val
    low = val.lower()
    if low == "true":
        return True
    if low == "false":
        return False
    if low in ("null", "~"):
        return None
    if re.fullmatch(r"-?[0-9]+", val):
        return int(val)
    return val

def split_kv(s):
    in_sq = False
    in_dq = False
    esc = False
    for idx, ch in enumerate(s):
        if esc:
            esc = False
            continue
        if in_dq and ch == "\\":
            esc = True
            continue
        if ch == "'" and not in_dq:
            in_sq = not in_sq
        elif ch == '"' and not in_sq:
            in_dq = not in_dq
        elif ch == ":" and not in_sq and not in_dq:
            if idx + 1 == len(s) or s[idx + 1].isspace():
                return s[:idx].strip().strip('"').strip("'"), s[idx + 1:].strip()
    return None, None

def parse_simple_yaml(raw_text):
    tokens = []
    for raw_line in raw_text.splitlines():
        no_cmt = strip_comment(raw_line)
        stripped = no_cmt.strip()
        if not stripped:
            continue
        indent = len(no_cmt) - len(no_cmt.lstrip(" "))
        tokens.append((indent, stripped))
    if not tokens:
        return {}

    def parse_block(idx, min_indent):
        if idx >= len(tokens):
            return {}, idx
        first_indent, first_txt = tokens[idx]
        if first_txt.startswith("- ") or first_txt == "-":
            arr = []
            list_indent = first_indent
            while idx < len(tokens):
                ind, txt = tokens[idx]
                if ind < list_indent or ind < min_indent:
                    break
                if ind > list_indent:
                    break
                if not (txt.startswith("- ") or txt == "-"):
                    break
                rest = txt[1:].strip()
                idx += 1
                if not rest:
                    if idx < len(tokens) and tokens[idx][0] > list_indent:
                        sub, idx = parse_block(idx, list_indent + 1)
                        arr.append(sub)
                    else:
                        arr.append(None)
                else:
                    k, v = split_kv(rest)
                    if k is not None:
                        item = {}
                        if v == "":
                            if idx < len(tokens) and tokens[idx][0] > list_indent:
                                sub, idx = parse_block(idx, list_indent + 1)
                                item[k] = sub
                            else:
                                item[k] = None
                        else:
                            item[k] = parse_scalar(v)
                        if idx < len(tokens) and tokens[idx][0] > list_indent:
                            extra, idx = parse_block(idx, list_indent + 1)
                            if isinstance(extra, dict):
                                item.update(extra)
                        arr.append(item)
                    else:
                        arr.append(parse_scalar(rest))
            return arr, idx

        obj = {}
        map_indent = first_indent
        while idx < len(tokens):
            ind, txt = tokens[idx]
            if ind < map_indent or ind < min_indent:
                break
            if ind > map_indent:
                break
            if txt.startswith("- ") or txt == "-":
                break
            k, v = split_kv(txt)
            if k is None:
                idx += 1
                continue
            idx += 1
            if v == "":
                if idx < len(tokens) and (
                    tokens[idx][0] > map_indent
                    or (tokens[idx][0] == map_indent and (tokens[idx][1].startswith("- ") or tokens[idx][1] == "-"))
                ):
                    sub, idx = parse_block(idx, map_indent)
                    obj[k] = sub
                else:
                    obj[k] = None
            else:
                obj[k] = parse_scalar(v)
        return obj, idx

    parsed, _ = parse_block(0, 0)
    return parsed if isinstance(parsed, dict) else None

def extract_dc_meta(doc):
    r = doc.get("mode") or "-"
    tr = doc.get("transport") or "-"
    ep = "-"
    if tr == "quantum" and isinstance(doc.get("quantum"), dict) and doc["quantum"].get("profile") == "gaming":
        tr = "quantum-gaming"
    if r == "server":
        xhttp = doc.get("xhttp") if isinstance(doc.get("xhttp"), dict) else {}
        cdn = xhttp.get("cdn") if isinstance(xhttp.get("cdn"), dict) else {}
        if tr in ("xhttp", "xhttps") and cdn.get("enabled"):
            host = cdn.get("host", "")
            port = cdn.get("port", "")
            ep = f"CF {host}:{port}" if host else f"CF :{port}"
        elif tr == "tun":
            ipx = doc.get("ipx") if isinstance(doc.get("ipx"), dict) else {}
            li = ipx.get("listen_ip", "")
            di = ipx.get("dst_ip", "")
            prof = ipx.get("profile", "tun")
            if li or di:
                ep = f"{li}->{di} ({prof})"
            else:
                listeners = doc.get("listeners") if isinstance(doc.get("listeners"), list) else []
                if listeners and isinstance(listeners[0], dict):
                    ep = listeners[0].get("addr") or "-"
        else:
            listeners = doc.get("listeners") if isinstance(doc.get("listeners"), list) else []
            if listeners and isinstance(listeners[0], dict):
                ep = listeners[0].get("addr") or "-"
    elif r == "client":
        xhttp = doc.get("xhttp") if isinstance(doc.get("xhttp"), dict) else {}
        cdn = xhttp.get("cdn") if isinstance(xhttp.get("cdn"), dict) else {}
        if tr in ("xhttp", "xhttps") and cdn.get("enabled"):
            ep = f"origin {cdn.get('origin_bind', '-')}"
        elif tr == "tun":
            ipx = doc.get("ipx") if isinstance(doc.get("ipx"), dict) else {}
            di = ipx.get("dst_ip", "-")
            prof = ipx.get("profile", "tun")
            ep = f"-> {di} ({prof})"
        else:
            paths = doc.get("paths") if isinstance(doc.get("paths"), list) else []
            if paths and isinstance(paths[0], dict):
                addr_val = paths[0].get("ipv6_addr") or paths[0].get("addr") or "-"
                ep = f"-> {addr_val}" if addr_val != "-" else "-"
    return r, tr, ep

def inspect_one(cfg_path, unit_path):
    role = "-"
    transport = "-"
    endpoint = "-"
    unit_txt = ""
    if unit_path and os.path.isfile(unit_path):
        try:
            with open(unit_path, encoding="utf-8", errors="replace") as f:
                unit_txt = f.read()
        except OSError:
            pass
    if not cfg_path or not os.path.isfile(cfg_path):
        return role, transport, endpoint
    try:
        with open(cfg_path, encoding="utf-8", errors="replace") as f:
            text = f.read()
    except OSError:
        return role, transport, endpoint

    is_json_ext = cfg_path.lower().endswith(".json")
    parsed_json = None
    if is_json_ext or text.lstrip().startswith("{"):
        try:
            doc = json.loads(text)
            if isinstance(doc, dict):
                parsed_json = doc
        except ValueError:
            if is_json_ext:
                return "-", "invalid-json", "-"

    if parsed_json is not None:
        return extract_dc_meta(parsed_json)

    parsed_yaml = None
    try:
        parsed_yaml = parse_simple_yaml(text)
    except Exception:
        parsed_yaml = None

    is_paqet = (
        "quantom-paqet-x" in text
        or "quantom-paqet-x" in unit_txt
        or (isinstance(parsed_yaml, dict) and "role" in parsed_yaml and isinstance(parsed_yaml.get("transport"), dict) and parsed_yaml["transport"].get("protocol") == "kcp")
        or (re.search(r'(?m)^role:\s*', text) is not None and re.search(r'(?m)^\s*protocol:\s*["\x27]?kcp["\x27]?', text) is not None)
    )
    if is_paqet:
        transport = "quantom-paqet-x"
        srv_addr = None
        lst_addr = None
        pq_role = None
        if isinstance(parsed_yaml, dict):
            if isinstance(parsed_yaml.get("server"), dict):
                srv_addr = parsed_yaml["server"].get("addr")
            if isinstance(parsed_yaml.get("listen"), dict):
                lst_addr = parsed_yaml["listen"].get("addr")
            pq_role = parsed_yaml.get("role")
        if srv_addr:
            role = "server"
            endpoint = f"-> {srv_addr}"
        elif lst_addr:
            role = "client"
            endpoint = f"listen {lst_addr}"
        else:
            m_srv = re.search(r'(?ms)^server:[^\n]*\n\s+addr:\s*["\x27]?([^"\x27\n#]+)["\x27]?', text)
            m_lst = re.search(r'(?ms)^listen:[^\n]*\n\s+addr:\s*["\x27]?([^"\x27\n#]+)["\x27]?', text)
            m_role = re.search(r'(?m)^role:\s*["\x27]?([A-Za-z0-9_-]+)["\x27]?', text)
            if m_srv:
                role = "server"
                endpoint = "-> " + m_srv.group(1).strip()
            elif m_lst:
                role = "client"
                endpoint = "listen " + m_lst.group(1).strip()
            elif pq_role or m_role:
                r = str(pq_role or m_role.group(1)).strip()
                role = "server" if r == "client" else ("client" if r == "server" else r)
    elif isinstance(parsed_yaml, dict) and (parsed_yaml.get("mode") or parsed_yaml.get("transport")):
        role, transport, endpoint = extract_dc_meta(parsed_yaml)
    else:
        m_mode = re.search(r'(?m)^mode:\s*["\x27]?([A-Za-z0-9_-]+)["\x27]?', text)
        m_tr = re.search(r'(?m)^transport:\s*["\x27]?([^"\x27\n#]+)["\x27]?', text)
        if m_mode:
            role = m_mode.group(1).strip()
        if m_tr:
            transport = m_tr.group(1).strip()
        m_addr = re.search(r'(?m)^\s*(?:-\s*)?addr:\s*["\x27]?([^"\x27\n#]+)["\x27]?', text)
        if m_addr:
            addr = m_addr.group(1).strip()
            endpoint = f"-> {addr}" if role == "client" else addr
    return role, transport, endpoint

for line in os.environ.get("DC_META_PAYLOAD", "").splitlines():
    parts = line.split("\t", 1)
    cfg_p = parts[0] if len(parts) > 0 else ""
    unit_p = parts[1] if len(parts) > 1 else ""
    r, t, e = inspect_one(cfg_p, unit_p)
    print(f"{clean(r)}\t{clean(t)}\t{clean(e)}")
PY
}

describe_service_meta() {
    describe_services_meta_batch "$1"
}

ensure_cron_restart_helper() {
    mkdir -p "$(dirname "$CRON_RESTART_HELPER")" || return 1
    cat > "${CRON_RESTART_HELPER}.new" <<'EOF'
#!/usr/bin/env bash
svc="${1:-}"
[ -n "$svc" ] || exit 1
svc="${svc%.service}"
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
systemctl stop "${svc}.service" >/dev/null 2>&1 || true
sync >/dev/null 2>&1 || true
[ -w /proc/sys/vm/drop_caches ] && printf '3\n' > /proc/sys/vm/drop_caches 2>/dev/null || true
ip route flush cache >/dev/null 2>&1 || true
sleep 1
systemctl start "${svc}.service" >/dev/null 2>&1 || systemctl restart "${svc}.service" >/dev/null 2>&1
EOF
    chmod 755 "${CRON_RESTART_HELPER}.new" && mv -f "${CRON_RESTART_HELPER}.new" "$CRON_RESTART_HELPER"
}

ensure_cron_daemon() {
    if ! command -v crontab >/dev/null 2>&1; then
        info "Installing cron..."
        install_packages cron -- cronie -- dcron -- cronie || return 1
    fi
    systemctl enable --now cron >/dev/null 2>&1 || \
        systemctl enable --now crond >/dev/null 2>&1 || \
        service cron start >/dev/null 2>&1 || \
        service crond start >/dev/null 2>&1 || true
    command -v crontab >/dev/null 2>&1
}

get_service_cron_hours() {
    local svc_name="${1%.service}" existing line expr
    command -v crontab >/dev/null 2>&1 || { printf '0\n'; return 0; }
    existing=$(crontab -l 2>/dev/null || true)
    line=$(printf '%s\n' "$existing" | grep -E "# daggerconnect:${svc_name}([[:space:]]|$)" | head -1 || true)
    if [ -z "$line" ]; then
        printf '0\n'
        return 0
    fi
    expr=$(printf '%s\n' "$line" | awk '{print $1" "$2}')
    case "$expr" in
        "0 *")    printf '1\n' ;;
        "0 0")    printf '24\n' ;;
        "0 */"*)  printf '%s\n' "${expr#0 \*/}" ;;
        *)        printf '0\n' ;;
    esac
}

set_service_cron_restart() {
    local svc_name="${1%.service}" hours="${2:-0}" existing filtered cron_expr
    if [ "$hours" -le 0 ] 2>/dev/null; then
        command -v crontab >/dev/null 2>&1 || return 0
        existing=$(crontab -l 2>/dev/null || true)
        [ -n "$existing" ] || return 0
        filtered=$(printf '%s\n' "$existing" | grep -vE "# daggerconnect:${svc_name}([[:space:]]|$)" || true)
        if [ -z "$(printf '%s\n' "$filtered" | tr -d '[:space:]')" ]; then
            crontab -r >/dev/null 2>&1 || true
        else
            printf '%s\n' "$filtered" | crontab -
        fi
        return 0
    fi

    ensure_cron_daemon || { warn "crontab is not installed; could not enable auto-restart."; return 1; }
    ensure_cron_restart_helper || { warn "Could not write ${CRON_RESTART_HELPER}."; return 1; }

    if [ "$hours" -eq 1 ]; then
        cron_expr="0 * * * *"
    elif [ "$hours" -ge 24 ]; then
        cron_expr="0 0 * * *"
        hours=24
    else
        cron_expr="0 */${hours} * * *"
    fi

    existing=$(crontab -l 2>/dev/null || true)
    filtered=$(printf '%s\n' "$existing" | grep -vE "# daggerconnect:${svc_name}([[:space:]]|$)" || true)
    {
        [ -n "$filtered" ] && printf '%s\n' "$filtered"
        printf '%s %s %s # daggerconnect:%s\n' "$cron_expr" "$CRON_RESTART_HELPER" "$svc_name" "$svc_name"
    } | awk 'NF' | crontab -
}

ask_service_cron_restart() {
    local svc_name="${1%.service}" cur_hours
    cur_hours=$(get_service_cron_hours "$svc_name")
    AUTO_RESTART_HOURS=0
    echo ""
    ui_box_top "Scheduled Cache-Clear & Auto-Restart" "cron"
    ui_box_line "${C_MUTED}Clears tunnel memory + OS page & route caches, then restarts on :00.${NC}"
    ui_box_line "${C_MUTED}Enter interval in hours (1-24), or 0 to disable auto-restart.${NC}"
    ui_box_bottom
    echo ""
    ask_num_range AUTO_RESTART_HOURS "Auto-restart every (hours, 0=off)" "${cur_hours:-0}" 0 24
    if set_service_cron_restart "$svc_name" "$AUTO_RESTART_HOURS"; then
        if [ "$AUTO_RESTART_HOURS" -gt 0 ]; then
            ok "Cron scheduled: every ${AUTO_RESTART_HOURS}h (at :00) with cache clear for ${svc_name}"
        else
            info "Scheduled auto-restart: Off"
        fi
    else
        AUTO_RESTART_HOURS=0
    fi
}

delete_single_service() {
    local svc_name="${1%.service}" cfg=""
    cfg=$(get_service_config_path "$svc_name" 2>/dev/null || true)
    set_service_cron_restart "$svc_name" 0 >/dev/null 2>&1 || true
    systemctl stop    "$svc_name" 2>/dev/null || true
    systemctl disable "$svc_name" 2>/dev/null || true
    rm -f "${SYSTEMD_DIR}/${svc_name}.service"
    local cfg_json="${CONFIG_DIR}/${svc_name}.json"
    local cfg_yaml="${CONFIG_DIR}/${svc_name}.yaml"
    [ -f "$cfg_json" ] && rm -f "$cfg_json" && ok "Removed config: ${cfg_json}"
    [ -f "$cfg_yaml" ] && rm -f "$cfg_yaml" && ok "Removed config: ${cfg_yaml}"
    if [ -n "$cfg" ] && [ -f "$cfg" ]; then
        rm -f "$cfg" && ok "Removed config: ${cfg}"
    fi
    rm -f "${cfg_json}.bak" "${cfg_yaml}.bak" "${cfg_json}.prev" "${cfg_yaml}.prev"
    [ -n "$cfg" ] && rm -f "${cfg}.bak" "${cfg}.prev"
    rm -f "${TLS_DIR}/${svc_name}.crt" "${TLS_DIR}/${svc_name}.key"
    rm -f "${CERTBOT_HOOK_DIR}/daggerconnect-${svc_name}.sh" 2>/dev/null || true
    ok "Removed service: ${svc_name}"
}

cleanup_deleted_service_dirs() {
    systemctl daemon-reload 2>/dev/null || true
    [ -d "$CONFIG_DIR" ] && [ -z "$(ls -A "$CONFIG_DIR")" ] && rmdir "$CONFIG_DIR" 2>/dev/null || true
    rmdir "${TLS_DIR}" "$(dirname "${TLS_DIR}")" 2>/dev/null || true
}

edit_service_config() {
    local svc="${1%.service}" cfg=""
    cfg=$(get_service_config_path "$svc" 2>/dev/null || true)
    if [ -z "$cfg" ]; then
        warn "No config file found for ${svc}."
        return 0
    fi

    local ed="${EDITOR:-}"
    if [ -z "$ed" ]; then
        for cand in nano vim vi; do
            command -v "$cand" >/dev/null 2>&1 && { ed="$cand"; break; }
        done
    fi
    if [ -z "$ed" ]; then
        warn "No editor found (nano/vim/vi). Install one: apt install nano"
        return 0
    fi

    local -a ed_cmd=()
    if command -v "$ed" >/dev/null 2>&1; then
        ed_cmd=("$ed")
    else
        read -r -a ed_cmd <<< "$ed"
        if [ ${#ed_cmd[@]} -eq 0 ] || ! command -v "${ed_cmd[0]}" >/dev/null 2>&1; then
            warn "Editor not found: ${ed}"
            return 0
        fi
    fi

    cp -p "$cfg" "${cfg}.bak" 2>/dev/null && info "Backup saved: ${cfg}.bak"
    info "Opening ${cfg} in ${ed} ..."
    "${ed_cmd[@]}" "$cfg"

    echo ""
    ask DORESTART "Restart the service to apply changes? (y/n)" "y"
    if [ "$DORESTART" = "y" ] || [ "$DORESTART" = "Y" ]; then
        step "Restarting ${svc} ..."
        if systemctl restart "${svc}"; then
            sleep 2
        fi
        if systemctl is-active --quiet "${svc}"; then
            ok "Running with new config."
        else
            warn "Service failed to start — config may be invalid."
            if [ -f "${cfg}.bak" ]; then
                ask REVERT "Restore backup and restart? (y/n)" "y"
                if [ "$REVERT" = "y" ] || [ "$REVERT" = "Y" ]; then
                    if cp -p "${cfg}.bak" "$cfg" && systemctl restart "${svc}"; then
                        ok "Reverted to previous config."
                    else
                        warn "Could not restore backup or restart ${svc}."
                    fi
                fi
            fi
        fi
    fi
}

manage_service_menu() {
    local svc_unit="$1"
    local svc_name="${svc_unit%.service}"
    local state badge meta role transport endpoint cfg act confirm

    while true; do
        [ -f "${SYSTEMD_DIR}/${svc_name}.service" ] || return 0
        [ -t 1 ] && { clear 2>/dev/null || true; }
        hr "Service: ${svc_name}"

        state=$(get_service_state "$svc_unit")
        badge=$(format_service_badge "$state")
        meta=$(describe_service_meta "$svc_unit")
        IFS=$'\t' read -r role transport endpoint <<< "$meta"
        cfg=$(get_service_config_path "$svc_name" 2>/dev/null || true)
        local cron_h sched_txt="Off"
        cron_h=$(get_service_cron_hours "$svc_name")
        [ "${cron_h:-0}" -gt 0 ] 2>/dev/null && sched_txt="Every ${cron_h}h (at :00) + cache clear"

        ui_box_top "Service Inspector" "${svc_name}"
        ui_box_line "${C_MUTED}Status    ${NC} ${C_BORDER}:${NC} ${badge}"
        ui_box_kv "Role" "${role}" "$C_WHITE" 10
        ui_box_kv "Transport" "${transport}" "$C_ACCENT2" 10
        ui_box_kv "Endpoint" "${endpoint}" "$C_ACCENT" 10
        ui_box_kv "Config" "${cfg:-not found}" "$C_MUTED" 10
        ui_box_kv "Schedule" "${sched_txt}" "$C_GOLD" 10
        ui_box_bottom
        echo ""
        ui_box_top "Actions" "0-8"
        ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}View Logs${NC}       ${C_MUTED}Recent logs${NC}     ${C_GOLD}5)${NC} ${C_WHITE}Start${NC}"
        ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}Live Logs${NC}       ${C_MUTED}Follow stream${NC}   ${C_GOLD}6)${NC} ${C_WHITE}Stop${NC}"
        ui_box_line "  ${C_GOLD}3)${NC} ${C_WHITE}Edit Config${NC}     ${C_MUTED}Nano / Vim${NC}      ${C_GOLD}8)${NC} ${C_WHITE}Auto-Restart${NC} ${C_MUTED}(cron)${NC}"
        ui_box_line "  ${C_GOLD}4)${NC} ${C_WHITE}Restart${NC}                         ${C_ERR}7)${NC} ${C_ERR}Delete Service${NC}"
        ui_box_sep
        ui_box_line "  ${C_MUTED}0) Back to Service List${NC}"
        ui_box_bottom
        echo ""
        ask act "Action" ""

        case "$act" in
            1)
                echo ""
                hr "Logs: ${svc_name}"
                journalctl -u "$svc_unit" -n 80 --no-pager || warn "Could not read logs for ${svc_unit}."
                pause
                ;;
            2)
                echo ""
                hr "Live Logs: ${svc_name}"
                info "Following ${svc_unit} — press Ctrl+C to stop."
                echo ""
                trap ' ' INT
                journalctl -u "$svc_unit" -n 40 -f --no-pager
                trap - INT
                echo ""
                ok "Stopped following logs."
                pause
                ;;
            3)
                echo ""
                edit_service_config "$svc_unit"
                pause
                ;;
            4)
                step "Restarting ${svc_name} ..."
                if systemctl restart "$svc_unit"; then
                    sleep 2
                fi
                if systemctl is-active --quiet "$svc_unit"; then
                    ok "Running."
                else
                    warn "Failed to start — select View Logs to inspect."
                fi
                pause
                ;;
            5)
                step "Starting ${svc_name} ..."
                if systemctl start "$svc_unit"; then
                    sleep 2
                fi
                if systemctl is-active --quiet "$svc_unit"; then
                    ok "Running."
                else
                    warn "Failed to start — select View Logs to inspect."
                fi
                pause
                ;;
            6)
                step "Stopping ${svc_name} ..."
                systemctl stop "$svc_unit" && ok "Stopped." || warn "Could not stop."
                pause
                ;;
            7)
                echo ""
                warn "Will stop and permanently delete: ${svc_name}"
                ask confirm "Confirm delete? (yes/no)" "no"
                if [ "$confirm" = "yes" ]; then
                    delete_single_service "$svc_unit"
                    cleanup_deleted_service_dirs
                    pause
                    return 0
                else
                    info "Cancelled."
                    pause
                fi
                ;;
            8)
                ask_service_cron_restart "$svc_name"
                pause
                ;;
            0|"")
                return 0
                ;;
            *)
                warn "Invalid action: ${act}"
                pause
                ;;
        esac
    done
}

show_status() {
    local shown_any=0
    while true; do
        mapfile -t SERVICES < <(list_services)

        if [ ${#SERVICES[@]} -eq 0 ]; then
            [ -t 1 ] && { clear 2>/dev/null || true; }
            hr "Service Status"
            if [ "$shown_any" -eq 0 ]; then
                warn "No DaggerConnect services found."
            else
                info "No remaining DaggerConnect services."
            fi
            return 0
        fi

        shown_any=1
        [ -t 1 ] && { clear 2>/dev/null || true; }
        hr "Service Status"

        local -a names=() states=() badges=() roles=() transports=() endpoints=() _raw_states=() _meta_rows=()
        local running_count=0 max_name=12 i svc sname st bdg r t ep idx ep_disp
        local svc_w tr_w ep_w box_inner row_str

        mapfile -t _raw_states < <(systemctl is-active "${SERVICES[@]}" 2>/dev/null || true)
        mapfile -t _meta_rows < <(describe_services_meta_batch "${SERVICES[@]}")

        for i in "${!SERVICES[@]}"; do
            svc="${SERVICES[$i]}"
            sname="${svc%.service}"
            if [ "${#_raw_states[@]}" -eq "${#SERVICES[@]}" ]; then
                case "${_raw_states[$i]}" in
                    active)       st="running" ;;
                    activating)   st="activating" ;;
                    deactivating) st="stopping" ;;
                    failed)       st="failed" ;;
                    *)            st="stopped" ;;
                esac
            else
                st=$(get_service_state "$svc")
            fi
            [ "$st" = "running" ] && running_count=$((running_count + 1))
            bdg=$(format_service_badge "$st")
            IFS=$'\t' read -r r t ep <<< "${_meta_rows[$i]:--	-	-}"
            names+=("$sname")
            states+=("$st")
            badges+=("$bdg")
            roles+=("$r")
            transports+=("$t")
            endpoints+=("$ep")
            [ "${#sname}" -gt "$max_name" ] && max_name="${#sname}"
        done
        [ "$max_name" -gt 16 ] && max_name=16
        svc_w="$max_name"
        tr_w=15
        box_inner=$((_UI_W - 4))
        ep_w=$((box_inner - 5 - svc_w - 2 - 12 - 2 - 6 - 2 - tr_w - 2))
        [ "$ep_w" -lt 10 ] && ep_w=10

        ui_box_top "Registered Tunnels" "${running_count}/${#SERVICES[@]} running"
        row_str=$(printf '%s%-3s  %-*s  %-12s  %-6s  %-*s  %s%s' \
            "$C_MUTED" "#" "$svc_w" "SERVICE" "STATUS" "ROLE" "$tr_w" "TRANSPORT" "ENDPOINT" "$NC")
        ui_box_line "$row_str"
        ui_box_sep
        for i in "${!SERVICES[@]}"; do
            local nm_d="${names[$i]}" tr_d="${transports[$i]}" ep_d="${endpoints[$i]}"
            [ "${#nm_d}" -gt "$svc_w" ] && nm_d="${nm_d:0:$((svc_w - 2))}.."
            [ "${#tr_d}" -gt "$tr_w" ] && tr_d="${tr_d:0:$((tr_w - 2))}.."
            [ "${#ep_d}" -gt "$ep_w" ] && ep_d="${ep_d:0:$((ep_w - 3))}..."
            row_str=$(printf '%s%2d)%s  %s%-*s%s  %s  %-6s  %s%-*s%s  %s%s%s' \
                "$C_GOLD" "$((i+1))" "$NC" \
                "$C_WHITE" "$svc_w" "$nm_d" "$NC" \
                "${badges[$i]}" \
                "${roles[$i]}" \
                "$C_ACCENT" "$tr_w" "$tr_d" "$NC" \
                "$C_MUTED" "$ep_d" "$NC")
            ui_box_line "$row_str"
        done
        ui_box_sep
        ui_box_line "  ${C_MUTED}0) Back to Main Menu   |   Select 1-${#SERVICES[@]} to inspect & manage${NC}"
        ui_box_bottom
        echo ""
        ask idx "Select service" ""

        if [ "$idx" = "0" ] || [ -z "$idx" ]; then
            return 2
        fi
        if ! [[ "$idx" =~ ^[0-9]{1,9}$ ]] || (( 10#$idx < 1 || 10#$idx > ${#SERVICES[@]} )); then
            warn "Invalid selection: ${idx}"
            pause
            continue
        fi

        manage_service_menu "${SERVICES[$((10#$idx - 1))]}"
    done
}

show_logs() {
    hr "Logs"
    pick_service "Logs for" || return 0
    journalctl -u "$PICKED_SVC" -n 80 --no-pager
}

uninstall() {
    hr "Remove"
    echo ""

    mapfile -t SERVICES < <(list_services)

    if [ ${#SERVICES[@]} -eq 0 ]; then
        warn "No DaggerConnect services found."
        return
    fi

    ui_box_top "Installed Services" "${#SERVICES[@]} total"
    for i in "${!SERVICES[@]}"; do
        ui_box_line "  ${C_GOLD}$((i+1)))${NC}  ${C_WHITE}${SERVICES[$i]}${NC}"
    done
    ui_box_sep
    ui_box_line "  ${C_ERR}a)${NC}  ${C_ERR}Remove ALL services & configs${NC}"
    ui_box_bottom
    echo ""
    ask IDX "Select number (or a)" ""

    if [ "$IDX" = "a" ]; then
        TARGETS=("${SERVICES[@]}")
    else
        if ! [[ "$IDX" =~ ^[0-9]{1,9}$ ]] || (( 10#$IDX < 1 || 10#$IDX > ${#SERVICES[@]} )); then
            warn "Invalid selection."
            return 1
        fi
        IDX=$((10#$IDX))
        TARGETS=("${SERVICES[$((IDX-1))]}")
    fi

    echo ""
    warn "Will stop and remove: ${TARGETS[*]}"
    ask CONFIRM "Confirm? (yes/no)" "no"
    [ "$CONFIRM" != "yes" ] && { info "Cancelled."; return; }

    for svc in "${TARGETS[@]}"; do
        delete_single_service "$svc"
    done

    cleanup_deleted_service_dirs
    ok "Done."
}

PICKED_SVC=""
pick_service() {
    PICKED_SVC=""
    local prompt="${1:-Select service}"
    mapfile -t SERVICES < <(list_services)

    if [ ${#SERVICES[@]} -eq 0 ]; then
        warn "No DaggerConnect services found."
        return 1
    fi

    if [ ${#SERVICES[@]} -eq 1 ]; then
        PICKED_SVC="${SERVICES[0]}"
        return 0
    fi

    local i svc sname st bdg r t ep max_name=12 svc_w tr_w ep_w box_inner row_str
    local -a _raw_states=() _meta_rows=()
    for svc in "${SERVICES[@]}"; do
        sname="${svc%.service}"
        [ "${#sname}" -gt "$max_name" ] && max_name="${#sname}"
    done
    [ "$max_name" -gt 16 ] && max_name=16
    svc_w="$max_name"
    tr_w=15
    box_inner=$((_UI_W - 4))
    ep_w=$((box_inner - 5 - svc_w - 2 - 12 - 2 - 6 - 2 - tr_w - 2))
    [ "$ep_w" -lt 10 ] && ep_w=10

    mapfile -t _raw_states < <(systemctl is-active "${SERVICES[@]}" 2>/dev/null || true)
    mapfile -t _meta_rows < <(describe_services_meta_batch "${SERVICES[@]}")

    ui_box_top "Available Services" "${#SERVICES[@]} found"
    for i in "${!SERVICES[@]}"; do
        svc="${SERVICES[$i]}"
        sname="${svc%.service}"
        if [ "${#_raw_states[@]}" -eq "${#SERVICES[@]}" ]; then
            case "${_raw_states[$i]}" in
                active)       st="running" ;;
                activating)   st="activating" ;;
                deactivating) st="stopping" ;;
                failed)       st="failed" ;;
                *)            st="stopped" ;;
            esac
        else
            st=$(get_service_state "$svc")
        fi
        bdg=$(format_service_badge "$st")
        IFS=$'\t' read -r r t ep <<< "${_meta_rows[$i]:--	-	-}"
        [ "${#sname}" -gt "$svc_w" ] && sname="${sname:0:$((svc_w - 2))}.."
        [ "${#t}" -gt "$tr_w" ] && t="${t:0:$((tr_w - 2))}.."
        [ "${#ep}" -gt "$ep_w" ] && ep="${ep:0:$((ep_w - 3))}..."
        row_str=$(printf '%s%2d)%s  %s%-*s%s  %s  %-6s  %s%-*s%s  %s%s%s' \
            "$C_GOLD" "$((i+1))" "$NC" \
            "$C_WHITE" "$svc_w" "$sname" "$NC" \
            "$bdg" "$r" \
            "$C_ACCENT" "$tr_w" "$t" "$NC" \
            "$C_MUTED" "$ep" "$NC")
        ui_box_line "$row_str"
    done
    ui_box_bottom
    echo ""
    ask_num_range IDX "$prompt" 1 1 "${#SERVICES[@]}"
    PICKED_SVC="${SERVICES[$((IDX-1))]}"
    return 0
}

show_logs_live() {
    hr "Live Logs"
    echo ""
    pick_service "Follow logs for" || return 0
    info "Following ${PICKED_SVC} — press Ctrl+C to return to the menu."
    echo ""
    trap ' ' INT
    journalctl -u "$PICKED_SVC" -n 40 -f --no-pager
    trap - INT
    echo ""
    ok "Stopped following logs."
}

service_control() {
    hr "Service Control"
    echo ""
    pick_service "Manage" || return 0
    local svc="$PICKED_SVC"

    echo ""
    local st bdg
    st=$(get_service_state "$svc")
    bdg=$(format_service_badge "$st")
    ui_box_top "Service Control" "${svc}"
    ui_box_line "${C_MUTED}Selected${NC} ${C_BORDER}:${NC} ${C_WHITE}${svc}${NC}   ${bdg}"
    ui_box_sep
    ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}Restart${NC}     ${C_GOLD}2)${NC} ${C_WHITE}Stop${NC}     ${C_GOLD}3)${NC} ${C_WHITE}Start${NC}     ${C_GOLD}4)${NC} ${C_WHITE}Status${NC}     ${C_MUTED}0) Back${NC}"
    ui_box_bottom
    echo ""
    ask ACT "Action" "1"

    case "$ACT" in
        1)
            step "Restarting ${svc} ..."
            systemctl restart "$svc"
            sleep 2
            if systemctl is-active --quiet "$svc"; then ok "Running."; else warn "Failed to start — see logs."; fi
            ;;
        2)
            step "Stopping ${svc} ..."
            systemctl stop "$svc" && ok "Stopped." || warn "Could not stop."
            ;;
        3)
            step "Starting ${svc} ..."
            systemctl start "$svc"
            sleep 2
            if systemctl is-active --quiet "$svc"; then ok "Running."; else warn "Failed to start — see logs."; fi
            ;;
        4)
            systemctl status "$svc" --no-pager --lines=10 2>/dev/null || true
            ;;
        0|"") return 0 ;;
        *) warn "Invalid action." ;;
    esac
}

edit_config() {
    hr "Edit Config"
    echo ""
    pick_service "Edit config for" || return 0
    edit_service_config "$PICKED_SVC"
}

LINKTEST_PROFILE_ID="DC-TEST"
LINKTEST_TMP_CFG=""
LT_PSK=""
LT_PROFILE=""

linktest_cleanup() {
    if [ -n "$LINKTEST_TMP_CFG" ]; then
        rm -f -- "$LINKTEST_TMP_CFG"
        LINKTEST_TMP_CFG=""
    fi
}

linktest_installed_profiles() {
    python3 - "$CONFIG_DIR" <<'PY'
import glob, json, os, sys
for p in sorted(glob.glob(os.path.join(sys.argv[1], "*.json"))):
    try:
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
    except (OSError, ValueError):
        continue
    if isinstance(d, dict) and d.get("psk") and d.get("mode") in ("server", "client"):
        print("%s\t%s\t%s" % (p, d["mode"], d.get("profile_id") or "default"))
PY
}

linktest_read_field() {
    python3 - "$1" "$2" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as f:
        v = json.load(f).get(sys.argv[2])
except (OSError, ValueError):
    v = None
print("" if v is None else v)
PY
}

linktest_pick_pairing() {
    local role="${1:-client}"
    LT_PSK=""; LT_PROFILE="$LINKTEST_PROFILE_ID"
    local files=() labels=() f m p c i
    while IFS=$'\t' read -r f m p; do
        [ -n "$f" ] || continue
        files+=("$f")
        labels+=("$(basename "$f" .json)  (${m})")
    done < <(linktest_installed_profiles)

    if [ "$role" = "server" ]; then
        if [ "${#files[@]}" -gt 0 ]; then
            info "Choose a test PSK (auto-generate a random key, or reuse an existing config PSK)."
            echo ""
            echo "    1) Auto-generate random PSK"
            for i in "${!labels[@]}"; do
                printf '    %d) Use the PSK of %s\n' "$((i + 2))" "${labels[$i]}"
            done
            echo ""
            ask c "Choice" "1"
            if [[ "$c" =~ ^[0-9]{1,3}$ ]] && [ "$c" -ge 2 ] && [ "$c" -le "$(( ${#files[@]} + 1 ))" ]; then
                f="${files[$((c - 2))]}"
                LT_PSK=$(linktest_read_field "$f" psk)
                ok "Using the PSK of ${labels[$((c - 2))]}"
                return 0
            fi
        fi
        LT_PSK=$(python3 -c 'import secrets; print(secrets.token_hex(16))') || error "Cannot generate test PSK."
        ok "Auto-generated Test PSK: ${LT_PSK}"
        info "Enter this exact PSK on the Client side."
        return 0
    fi

    info "Enter the exact Test PSK shown on the Server side."
    if [ "${#files[@]}" -gt 0 ]; then
        echo ""
        for i in "${!labels[@]}"; do
            printf '    %d) Use the PSK of %s\n' "$((i + 1))" "${labels[$i]}"
        done
        printf '    %d) Enter PSK from Server\n' "$(( ${#labels[@]} + 1 ))"
        echo ""
        ask c "Choice" "$(( ${#labels[@]} + 1 ))"
        if [[ "$c" =~ ^[0-9]{1,3}$ ]] && [ "$c" -ge 1 ] && [ "$c" -le "${#files[@]}" ]; then
            f="${files[$((c - 1))]}"
            LT_PSK=$(linktest_read_field "$f" psk)
            ok "Using the PSK of ${labels[$((c - 1))]}"
            return 0
        fi
    fi
    ask_required LT_PSK "Test PSK (from Server)"
}

linktest_write_config() {
    local role="$1" peer="${2:-}" old_umask
    old_umask=$(umask)
    umask 077
    LINKTEST_TMP_CFG=$(mktemp --suffix=.json /var/tmp/dc-linktest.XXXXXX) || { umask "$old_umask"; error "Cannot create a temporary config."; }
    umask "$old_umask"
    if ! LT_PSK="$LT_PSK" LT_PROFILE="$LT_PROFILE" LT_PEER="$peer" python3 - "$role" "$LINKTEST_TMP_CFG" <<'PY'
import json, os, sys
role, path = sys.argv[1], sys.argv[2]
psk, profile, peer = os.environ["LT_PSK"], os.environ["LT_PROFILE"], os.environ.get("LT_PEER", "")
if role == "server":
    cfg = {"mode": "server", "psk": psk, "profile_id": profile,
           "listeners": [{"addr": "0.0.0.0:20000", "transport": "tcp", "maps": []}]}
else:
    cfg = {"mode": "client", "psk": psk, "profile_id": profile,
           "paths": [{"transport": "tcp", "addr": peer + ":20000"}]}
with open(path, "w", encoding="utf-8") as f:
    json.dump(cfg, f)
PY
    then
        linktest_cleanup
        error "Could not write the temporary test config."
    fi
    chmod 600 "$LINKTEST_TMP_CFG"
}

linktest_run_core() {
    local role="$1"; shift
    local log rc attempt
    log=$(mktemp /var/tmp/dc-linktest-log.XXXXXX) || error "Cannot create a temporary log."
    for attempt in 1 2; do
        : > "$log"
        env DC_CHANNEL="${CHANNEL:-release}" DC_VERSION="${VERSION:-latest}" \
            ${SERVER_PUBLIC_IP:+DC_SERVER_PUBLIC_IP="$SERVER_PUBLIC_IP"} \
            "$LAUNCHER" -c "$LINKTEST_TMP_CFG" "$@" 2> >(tee "$log" >&2)
        rc=$?
        sleep 0.3
        if [ "$rc" -ne 0 ] && grep -q "flag provided but not defined" "$log"; then
            echo ""
            warn "The core version the launcher fetched does not include Link Test."
            if [ "$attempt" -eq 1 ]; then
                info "Pick stable v4.2.8+ or beta v5.0.0+."
                ask_version "$role" "v5.0.0" "v4.2.8"
                continue
            fi
        fi
        break
    done
    rm -f -- "$log"
    return "$rc"
}

linktest_run() {
    local role="$1" peer="${2:-}" quick="${3:-}" rc args=()
    CHANNEL="${DC_CHANNEL:-release}"; VERSION="${DC_VERSION:-latest}"
    ensure_launcher "$role"
    echo ""
    linktest_pick_pairing "$role"
    SERVER_PUBLIC_IP=""
    if [ "$role" = "server" ]; then
        ask_server_public_ip
        echo ""
        info "On the other server choose Tester > Client and enter:"
        info "  Server IP : ${SERVER_PUBLIC_IP}"
        info "  Test PSK  : ${LT_PSK}"
        info "Allow the test ports (TCP and UDP) in this server's firewall while testing."
    fi
    trap linktest_cleanup EXIT
    trap 'linktest_cleanup; exit 130' INT TERM
    linktest_write_config "$role" "$peer"
    echo ""
    if [ "$role" = "server" ]; then
        args=(-linktest listen)
    else
        args=(-linktest probe -lt-peer "$peer")
        [ "$quick" = "quick" ] && args+=(-lt-quick)
    fi
    rc=0
    linktest_run_core "$role" "${args[@]}" || rc=$?
    linktest_cleanup
    return "$rc"
}

build_pair_link() {
    local dc6_target="${DC6_IPV6:-}"
    if [ "$TRANSPORT" = "dc6" ] && [ "$dc6_target" = "::" ]; then
        dc6_target=$(ip -6 -j addr show scope global 2>/dev/null | python3 -c '
import ipaddress, json, sys
try:
    for iface in json.load(sys.stdin):
        for a in iface.get("addr_info", []):
            ip = ipaddress.ip_address(a.get("local", ""))
            if ip.version == 6 and not ip.is_link_local and not ip.is_loopback and not ip.is_multicast:
                print(str(ip)); sys.exit(0)
except Exception:
    pass
' 2>/dev/null || true)
    fi
    PAIR_SVC="$SERVICE_NAME" \
    PAIR_PID="${PAIR_PROFILE_ID:-default}" \
    PAIR_TR="$TRANSPORT" \
    PAIR_IP="$SERVER_PUBLIC_IP" \
    PAIR_PORT="$PORT" \
    PAIR_PSK="$PSK" \
    PAIR_POOL="${CLIENT_CONN_POOL:-6}" \
    PAIR_WS_PATH="${WS_PATH:-/ws}" \
    PAIR_HTTP_DOMAIN="${HTTP_DOMAIN:-www.google.com}" \
    PAIR_HTTP_PATH="${HTTP_PATH:-/search}" \
    PAIR_QM_MTU="${QM_MTU:-1350}" \
    PAIR_QM_BLOCK="${QM_BLOCK:-aes}" \
    PAIR_QM_PROFILE="${QM_PROFILE:-}" \
    PAIR_XHTTP_PATH="${XHTTP_PATH:-/api/v2}" \
    PAIR_XHTTP_MODE="${XHTTP_MODE:-auto}" \
    PAIR_XHTTP_CDN="${XHTTP_CDN:-false}" \
    PAIR_XHTTP_CDN_HOST="${XHTTP_CDN_HOST:-}" \
    PAIR_XHTTP_CDN_PORT="${XHTTP_CDN_PORT:-443}" \
    PAIR_XHTTP_CDN_IPS="${XHTTP_CDN_IPS:-}" \
    PAIR_XHTTP_INSECURE="${XHTTP_INSECURE:-true}" \
    PAIR_XHTTP_ORIGIN_PORT="${XHTTP_ORIGIN_PORT:-8443}" \
    PAIR_XHTTP_PUBLIC_IP="${XHTTP_PUBLIC_IP:-}" \
    PAIR_TUN_ENCAP="${TUN_ENCAP:-ipx}" \
    PAIR_TUN_PROFILE="${TUN_PROFILE:-tcp}" \
    PAIR_TUN_L4_PORT="${TUN_L4_PORT:-443}" \
    PAIR_TUN_DCPI="${TUN_DCPI:-no}" \
    PAIR_TUN_LOCAL_IP="${TUN_LOCAL_IP:-}" \
    PAIR_TUN_LOCAL_ADDR="${TUN_LOCAL_ADDR:-10.0.0.1}" \
    PAIR_TUN_REMOTE_ADDR="${TUN_REMOTE_ADDR:-10.0.0.2}" \
    PAIR_TUN_HB="${TUN_HEARTBEAT_SEC:-10}" \
    PAIR_TUN_IDLE="${TUN_IDLE_TIMEOUT_SEC:-90}" \
    PAIR_TUN_SPOOF_SRC="${TUN_SPOOF_SRC:-}" \
    PAIR_TUN_SPOOF_DST="${TUN_SPOOF_DST:-}" \
    PAIR_DC6_IPV6="$dc6_target" \
    PAIR_PAQET_MODE="${PAQET_MODE:-fast}" \
    PAIR_PAQET_BLOCK="${PAQET_BLOCK:-aes-128-gcm}" \
    PAIR_PAQET_MTU="${PAQET_MTU:-1350}" \
    PAIR_PAQET_CONN="${PAQET_CONN:-6}" \
    python3 -c '
import base64, json, os
e = os.environ
d = {
    "v": 1,
    "svc": e["PAIR_SVC"],
    "pid": e["PAIR_PID"],
    "tr": e["PAIR_TR"],
    "ip": e["PAIR_IP"],
    "port": int(e["PAIR_PORT"]),
    "psk": e["PAIR_PSK"],
    "pool": int(e["PAIR_POOL"]),
}
tr = d["tr"]
if tr in ("ws", "wss"):
    d["ws_path"] = e["PAIR_WS_PATH"]
elif tr in ("http", "https"):
    d["http_domain"] = e["PAIR_HTTP_DOMAIN"]
    d["http_path"] = e["PAIR_HTTP_PATH"]
elif tr == "quantum":
    d["qm_mtu"] = int(e["PAIR_QM_MTU"])
    d["qm_block"] = e["PAIR_QM_BLOCK"]
    if e["PAIR_QM_PROFILE"]:
        d["qm_profile"] = e["PAIR_QM_PROFILE"]
elif tr in ("xhttp", "xhttps"):
    d["x_path"] = e["PAIR_XHTTP_PATH"]
    d["x_mode"] = e["PAIR_XHTTP_MODE"]
    d["x_cdn"] = e["PAIR_XHTTP_CDN"]
    d["x_ins"] = e["PAIR_XHTTP_INSECURE"]
    if d["x_cdn"] == "true":
        d["x_host"] = e["PAIR_XHTTP_CDN_HOST"]
        d["x_cport"] = int(e["PAIR_XHTTP_CDN_PORT"])
        d["x_ips"] = e["PAIR_XHTTP_CDN_IPS"]
        d["x_oport"] = int(e["PAIR_XHTTP_ORIGIN_PORT"])
        d["x_pub"] = e["PAIR_XHTTP_PUBLIC_IP"]
elif tr == "tun":
    d["tun_enc"] = e["PAIR_TUN_ENCAP"]
    d["tun_prof"] = e["PAIR_TUN_PROFILE"]
    d["tun_l4"] = e["PAIR_TUN_L4_PORT"]
    d["tun_dcpi"] = e["PAIR_TUN_DCPI"]
    d["tun_srv_ip"] = e["PAIR_IP"] or e["PAIR_TUN_LOCAL_IP"]
    d["tun_la"] = e["PAIR_TUN_REMOTE_ADDR"]
    d["tun_ra"] = e["PAIR_TUN_LOCAL_ADDR"]
    d["tun_hb"] = int(e["PAIR_TUN_HB"])
    d["tun_idle"] = int(e["PAIR_TUN_IDLE"])
    if e["PAIR_TUN_SPOOF_SRC"] or e["PAIR_TUN_SPOOF_DST"]:
        d["tun_ss"] = e["PAIR_TUN_SPOOF_DST"]
        d["tun_sd"] = e["PAIR_TUN_SPOOF_SRC"]
elif tr == "dc6":
    d["dc6_ip6"] = e["PAIR_DC6_IPV6"]
elif tr == "quantom-paqet-x":
    d["pq_mode"] = e["PAIR_PAQET_MODE"]
    d["pq_block"] = e["PAIR_PAQET_BLOCK"]
    d["pq_mtu"] = int(e["PAIR_PAQET_MTU"])
    d["pq_conn"] = int(e["PAIR_PAQET_CONN"])
raw = json.dumps(d, separators=(",", ":")).encode("utf-8")
tok = base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")
print("dc-pair://" + tok)
'
}

print_pair_command() {
    local pair_link
    pair_link=$(build_pair_link 2>/dev/null) || return 0
    [ -n "$pair_link" ] || return 0
    ui_accent_bar "Auto-Setup on Foreign (Client) Server"
    printf '  %sRun ONE of these commands on the OTHER server to configure & start Client:%s\n\n' "$C_MUTED" "$NC"
    printf '  %s# If dagger is already installed on the other server:%s\n' "$C_OK" "$NC"
    printf '  %sdagger --pair \x27%s\x27%s\n\n' "$C_WHITE" "$pair_link" "$NC"
    printf '  %s# Or on a fresh server (installs + configures in one step):%s\n' "$C_OK" "$NC"
    printf '  %sbash <(curl -fsSL https://raw.githubusercontent.com/xemadx/DaggerConnect-5.0.0/main/setup.sh) --pair \x27%s\x27%s\n' "$C_WHITE" "$pair_link" "$NC"
    ui_accent_bar
    echo ""
}

install_server_from_test() {
    local result_file="$1" pick_key="$2"
    local parsed
    parsed=$(python3 - "$result_file" "$pick_key" <<'PY'
import json, shlex, sys
doc = json.load(open(sys.argv[1], encoding="utf-8"))
item = (doc.get("summary") or {}).get(sys.argv[2])
if not item:
    sys.exit(1)
spec = item.get("spec") or {}
tr = spec.get("transport", "")
cf = spec.get("cf") or {}
vals = {
    "TEST_ID": spec.get("id", tr),
    "TEST_LABEL": item.get("label", tr),
    "TRANSPORT": tr,
    "QM_PROFILE": "gaming" if tr == "quantum-gaming" else "",
    "SERVER_PUBLIC_IP": doc.get("server_ip", ""),
    "PORT": str(doc.get("tunnel_port", 24444)),
    "TUN_LOCAL_IP": doc.get("server_local_ip", ""),
    "TUN_PEER_IP": doc.get("client_ip", ""),
    "PAQET_PEER_IP": doc.get("client_ip", ""),
    "TUN_PROFILE": spec.get("tun_profile", "tcp"),
    "TUN_DCPI": "yes" if spec.get("dcpi") else "no",
    "DC6_IPV6": doc.get("server_ip6", "::") or "::",
    "XHTTP_CDN": "true" if spec.get("cf") else "false",
    "XHTTP_CDN_HOST": cf.get("host", ""),
    "XHTTP_CDN_PORT": str(cf.get("port", 443)),
    "XHTTP_CDN_IPS": cf.get("edge_ip", ""),
    "XHTTP_ORIGIN_PORT": str(cf.get("origin_port", 8443)),
}
if vals["TRANSPORT"] == "quantum-gaming":
    vals["TRANSPORT"] = "quantum"
for k, v in vals.items():
    print(f"{k}={shlex.quote(str(v))}")
PY
) || error "Could not read selected test winner."

    eval "$parsed"
    hr "Auto-Setup Server: ${TEST_LABEL}"
    ensure_launcher server
    tune_network
    echo ""

    CHANNEL="offline"; VERSION="v5.0.0"
    CLIENT_CONN_POOL="6"
    local def_name="dc-${TEST_ID//[^A-Za-z0-9_-]/-}"
    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        ensure_paqet_binary
        ask_service_name "$def_name" "yaml"
    else
        ask_service_name "$def_name"
    fi
    ask_pair_profile_id "$def_name"
    echo ""

    if [ "$TRANSPORT" = "xhttps" ] && [ "$XHTTP_CDN" = "true" ]; then
        PORT="$XHTTP_CDN_PORT"
    elif [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        PORT=$(pick_smart_port "$PORT" "" paqet)
        ask_num_range PORT "Remote Client listen port (avoid 22/80/443)" "$PORT" 1 65535
        echo ""
    elif [ "$TRANSPORT" != "tun" ]; then
        ask_free_port PORT "Listen port" "$PORT" 1 65535 normal
        echo ""
    fi

    offline_ask_psk server
    echo ""

    WS_PATH="/ws"
    HTTP_DOMAIN="www.google.com"
    HTTP_PATH="/search"
    QM_MTU="1350"
    QM_BLOCK="aes"
    XHTTP_PATH="/api/v2"
    XHTTP_MODE="auto"
    XHTTP_INSECURE="true"
    XHTTP_PEER_IP=""
    XHTTP_PUBLIC_IP=""
    XHTTP_CDN_POOL="6"
    SSL_MODE="self"
    DOMAIN="${XHTTP_CDN_HOST:-daggerconnect.local}"
    CERT_FILE=""
    KEY_FILE=""

    if [ "$TRANSPORT" = "wss" ] || [ "$TRANSPORT" = "https" ] ||
       { [ "$TRANSPORT" = "xhttps" ] && [ "$XHTTP_CDN" != "true" ]; }; then
        make_self_signed_cert "$DOMAIN"
        echo ""
    fi

    if [ "$TRANSPORT" = "xhttps" ] && [ "$XHTTP_CDN" = "true" ]; then
        XHTTP_INSECURE="false"
        PORT="$XHTTP_CDN_PORT"
    fi

    if [ "$TRANSPORT" = "tun" ]; then
        TUN_ENCAP="ipx"
        TUN_L4_PORT="$PORT"
        if [ "$TUN_PROFILE" = "tcp" ] || [ "$TUN_PROFILE" = "udp" ]; then
            ask_free_port TUN_L4_PORT "TUN L4 service port (match both ends)" "$PORT" 1 65535 normal
        fi
        read -r TUN_LOCAL_ADDR TUN_REMOTE_ADDR < <(pick_smart_tun_pair)
        TUN_IFACE=""
        TUN_NAME=$(pick_smart_tun_name "dc$(printf '%s' "$SERVICE_NAME" | cksum | awk '{print $1}')")
        TUN_HEARTBEAT_SEC="10"
        TUN_IDLE_TIMEOUT_SEC="90"
        TUN_SPOOF_SRC=""
        TUN_SPOOF_DST=""
        [ -n "$TUN_LOCAL_IP" ] || TUN_LOCAL_IP="$SERVER_PUBLIC_IP"
        while [ -z "$TUN_PEER_IP" ] || ! validate_ip "$TUN_PEER_IP" || [ "$TUN_PEER_IP" = "$TUN_LOCAL_IP" ]; do
            ask_required TUN_PEER_IP "Client real IP"
            if ! validate_ip "$TUN_PEER_IP" || [ "$TUN_PEER_IP" = "$TUN_LOCAL_IP" ]; then
                warn "Enter a valid IPv4 address different from Server real IP."
                TUN_PEER_IP=""
            fi
        done
    fi

    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        PAQET_MODE="fast"
        PAQET_BLOCK="aes-128-gcm"
        PAQET_MTU="1350"
        PAQET_CONN="6"
        if [ -z "$PAQET_PEER_IP" ] || ! validate_ip "$PAQET_PEER_IP"; then
            while true; do
                ask_required PAQET_PEER_IP "Remote Client IPv4 (Foreign server)"
                validate_ip "$PAQET_PEER_IP" && break
                warn "Enter a valid IPv4 address."
            done
        fi
        detect_paqet_network "$PAQET_PEER_IP"
        if [ -z "$PAQET_IFACE" ] || ! validate_ip "$PAQET_LOCAL_IP" || ! validate_mac "$PAQET_ROUTER_MAC"; then
            ask_paqet_network server "$PAQET_PEER_IP"
        else
            ok "Auto-detected network: ${PAQET_IFACE} (${PAQET_LOCAL_IP}) gw MAC ${PAQET_ROUTER_MAC}"
        fi
    fi

    ask_ports
    echo ""
    ask_socks5
    echo ""

    config_write_begin
    if [ "$CONFIG_FMT" = "yaml" ]; then
        rm -f "${CONFIG_DIR}/${SERVICE_NAME}.json"
    else
        rm -f "${CONFIG_DIR}/${SERVICE_NAME}.yaml"
    fi
    case "$TRANSPORT" in
        dc6)     write_server_config_dc6 "$PORT" "$PSK" "$DC6_IPV6" "${PORTS[@]}" ;;
        nova)    write_server_config_nova "$PORT" "$PSK" "${PORTS[@]}" || return 1 ;;
        tcp)     write_server_config_tcp     "$PORT" "$PSK" "${PORTS[@]}" ;;
        ws)      write_server_config_ws      "$PORT" "$PSK" "$WS_PATH" "${PORTS[@]}" ;;
        wss)     write_server_config_wss     "$PORT" "$PSK" "$WS_PATH" "$CERT_FILE" "$KEY_FILE" "${PORTS[@]}" ;;
        http)    write_server_config_http    "$PORT" "$PSK" "$HTTP_DOMAIN" "$HTTP_PATH" "${PORTS[@]}" ;;
        https)   write_server_config_https   "$PORT" "$PSK" "$HTTP_DOMAIN" "$HTTP_PATH" "$CERT_FILE" "$KEY_FILE" "${PORTS[@]}" ;;
        quantum) write_server_config_quantum "$PORT" "$PSK" "$QM_MTU" "$QM_BLOCK" "${PORTS[@]}" ;;
        quantum+) write_server_config_quantumplus "$PORT" "$PSK" "${PORTS[@]}" ;;
        xhttp)   write_server_config_xhttp   "$PORT" "$PSK" "$XHTTP_PATH" "false" "" "" \
                     "$XHTTP_CDN" "$XHTTP_CDN_HOST" "$XHTTP_CDN_PORT" "$XHTTP_CDN_IPS" "$XHTTP_INSECURE" \
                     "$XHTTP_CDN_POOL" "$XHTTP_PEER_IP" "${PORTS[@]}" ;;
        xhttps)  write_server_config_xhttp   "$PORT" "$PSK" "$XHTTP_PATH" "true" "$CERT_FILE" "$KEY_FILE" \
                     "$XHTTP_CDN" "$XHTTP_CDN_HOST" "$XHTTP_CDN_PORT" "$XHTTP_CDN_IPS" "$XHTTP_INSECURE" \
                     "$XHTTP_CDN_POOL" "$XHTTP_PEER_IP" "${PORTS[@]}" ;;
        tun)     write_server_config_tun     "$PORT" "$PSK" "$TUN_LOCAL_IP" "$TUN_PEER_IP" "$TUN_LOCAL_ADDR" "$TUN_REMOTE_ADDR" "$TUN_ENCAP" "$TUN_PROFILE" "$TUN_IFACE" "$TUN_SPOOF_SRC" "$TUN_SPOOF_DST" "$TUN_DCPI" "$TUN_NAME" "$TUN_HEARTBEAT_SEC" "$TUN_IDLE_TIMEOUT_SEC" "${PORTS[@]}" ;;
        quantom-paqet-x) write_server_config_quantom_paqet_x "$PAQET_PEER_IP" "$PORT" "$PSK" "$PAQET_IFACE" "$PAQET_LOCAL_IP" "$PAQET_ROUTER_MAC" "$PAQET_MODE" "$PAQET_BLOCK" "$PAQET_MTU" "$PAQET_CONN" "${PORTS[@]}" ;;
    esac
    config_write_end
    chmod 0600 "$CONFIG"
    ok "Config written: ${CONFIG}"

    install_service
    start_service
    ask_service_cron_restart "$SERVICE_NAME"

    show_install_result Server
    echo ""
    ui_box_top "Auto-Setup Server Summary" "${SERVICE_NAME}"
    ui_box_kv "Service" "${SERVICE_NAME}" "$C_WHITE" 13
    ui_box_kv "Public IP" "${SERVER_PUBLIC_IP}" "$C_ACCENT" 13
    ui_box_kv "Transport" "${TEST_LABEL}" "$C_ACCENT2" 13
    ui_box_kv "Port" "${PORT}" "$C_GOLD" 13
    ui_box_kv "PSK" "${PSK}" "$C_OK" 13
    ui_box_kv "Config" "${CONFIG}" "$C_MUTED" 13
    if [ "${AUTO_RESTART_HOURS:-0}" -gt 0 ] 2>/dev/null; then
        ui_box_kv "Schedule" "Every ${AUTO_RESTART_HOURS}h (at :00) + cache clear" "$C_GOLD" 13
    fi
    ui_box_kv "Logs" "journalctl -u ${SERVICE_NAME} -f" "$C_MUTED" 13
    ui_box_bottom
    echo ""
    show_firewall_note "$PORT"
    echo ""
    print_pair_command
}

install_client_from_pair() {
    local pair_link="$1" parsed
    hr "Auto-Setup Client from Pair Link"
    ensure_launcher client
    tune_network
    echo ""

    parsed=$(python3 - "$pair_link" <<'PY'
import base64, json, shlex, sys
s = sys.argv[1].strip()
if not s.startswith("dc-pair://"):
    sys.exit(1)
b64 = s[len("dc-pair://"):]
pad = "=" * ((4 - len(b64) % 4) % 4)
d = json.loads(base64.urlsafe_b64decode(b64 + pad).decode("utf-8"))
vals = {
    "LABEL": d["svc"],
    "PAIR_PROFILE_ID": d["pid"],
    "TRANSPORT": d["tr"],
    "SERVER_IP": d["ip"],
    "SERVER_PORT": str(d["port"]),
    "PSK": d["psk"],
    "CLIENT_CONN_POOL": str(d.get("pool", 6)),
    "WS_PATH": d.get("ws_path", "/ws"),
    "HTTP_DOMAIN": d.get("http_domain", "www.google.com"),
    "HTTP_PATH": d.get("http_path", "/search"),
    "QM_MTU": str(d.get("qm_mtu", 1350)),
    "QM_BLOCK": d.get("qm_block", "aes"),
    "QM_PROFILE": d.get("qm_profile", ""),
    "XHTTP_PATH": d.get("x_path", "/api/v2"),
    "XHTTP_MODE": d.get("x_mode", "auto"),
    "XHTTP_CDN": d.get("x_cdn", "false"),
    "XHTTP_INSECURE": d.get("x_ins", "true"),
    "XHTTP_CDN_HOST": d.get("x_host", ""),
    "XHTTP_CDN_PORT": str(d.get("x_cport", 443)),
    "XHTTP_CDN_IPS": d.get("x_ips", ""),
    "XHTTP_ORIGIN_PORT": str(d.get("x_oport", 8443)),
    "XHTTP_PUBLIC_IP": d.get("x_pub", ""),
    "TUN_ENCAP": d.get("tun_enc", "ipx"),
    "TUN_PROFILE": d.get("tun_prof", "tcp"),
    "TUN_L4_PORT": str(d.get("tun_l4", 443)),
    "TUN_DCPI": d.get("tun_dcpi", "no"),
    "TUN_PEER_IP": d.get("tun_srv_ip", ""),
    "TUN_LOCAL_ADDR": d.get("tun_la", "10.0.0.2"),
    "TUN_REMOTE_ADDR": d.get("tun_ra", "10.0.0.1"),
    "TUN_HEARTBEAT_SEC": str(d.get("tun_hb", 10)),
    "TUN_IDLE_TIMEOUT_SEC": str(d.get("tun_idle", 90)),
    "TUN_SPOOF_SRC": d.get("tun_ss", ""),
    "TUN_SPOOF_DST": d.get("tun_sd", ""),
    "DC6_IPV6": d.get("dc6_ip6", ""),
    "PAQET_MODE": d.get("pq_mode", "fast"),
    "PAQET_BLOCK": d.get("pq_block", "aes-128-gcm"),
    "PAQET_MTU": str(d.get("pq_mtu", 1350)),
    "PAQET_CONN": str(d.get("pq_conn", 6)),
}
for k, v in vals.items():
    print(f"{k}={shlex.quote(str(v))}")
PY
) || error "Invalid dc-pair:// link."

    eval "$parsed"
    validate_label "$LABEL" || error "Invalid service name in pair link."
    [[ "$SERVER_PORT" =~ ^[0-9]{1,5}$ ]] && [ "$((10#$SERVER_PORT))" -ge 1 ] && [ "$((10#$SERVER_PORT))" -le 65535 ] || error "Invalid port in pair link."
    SERVER_PORT=$((10#$SERVER_PORT))
    if [ -n "$SERVER_IP" ]; then
        validate_ip "$SERVER_IP" || error "Invalid server IP in pair link."
    fi
    CHANNEL="offline"; VERSION="v5.0.0"; SERVER_PUBLIC_IP=""; CONFIG_FMT="json"
    local cfg_ext="json"
    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        ensure_paqet_binary
        CONFIG_FMT="yaml"
        cfg_ext="yaml"
        VERSION=$("$PAQET_BIN" version 2>/dev/null | awk '/^Version:/ {print $2; exit}')
        VERSION="${VERSION:-latest}"
        if [ "$SERVER_PORT" -eq 22 ]; then
            warn "Pair link uses port 22 (SSH) — quantom-paqet-x iptables NOTRACK/RST rules will disrupt SSH!"
            ask _PAQET_PAIR_P22 "Continue anyway? (y/n)" "n"
            [ "$_PAQET_PAIR_P22" = "y" ] || [ "$_PAQET_PAIR_P22" = "Y" ] || error "Aborted to protect SSH on port 22."
        fi
    fi

    if service_name_taken_by_system "$LABEL"; then
        warn "System service exists with name ${LABEL}; please choose another service name."
        ask_service_name "" "$cfg_ext"
    elif [ -f "${SYSTEMD_DIR}/${LABEL}.service" ] || [ -f "${CONFIG_DIR}/${LABEL}.json" ] || [ -f "${CONFIG_DIR}/${LABEL}.yaml" ]; then
        warn "Service ${LABEL} already exists."
        ask OVERWRITE "Overwrite ${LABEL}? (y/n)" "n"
        if [ "$OVERWRITE" != "y" ] && [ "$OVERWRITE" != "Y" ]; then
            ask_service_name "" "$cfg_ext"
        else
            SERVICE_NAME="${LABEL}"
            SERVICE_FILE="${SYSTEMD_DIR}/${SERVICE_NAME}.service"
            CONFIG="${CONFIG_DIR}/${SERVICE_NAME}.${cfg_ext}"
        fi
    else
        SERVICE_NAME="${LABEL}"
        SERVICE_FILE="${SYSTEMD_DIR}/${SERVICE_NAME}.service"
        CONFIG="${CONFIG_DIR}/${SERVICE_NAME}.${cfg_ext}"
    fi

    CERT_FILE=""; KEY_FILE=""
    if [ "$TRANSPORT" = "xhttps" ] && [ "$XHTTP_CDN" = "true" ]; then
        SERVER_PORT="$XHTTP_ORIGIN_PORT"
        if check_port_occupied "$SERVER_PORT"; then
            warn "Cloudflare origin port ${SERVER_PORT} is already occupied (${_DC_PORT_REASON:-busy on host})."
            local _use_busy_cf
            ask _use_busy_cf "Use port ${SERVER_PORT} anyway? (y/n)" "n"
            [ "$_use_busy_cf" = "y" ] || [ "$_use_busy_cf" = "Y" ] || ask_free_port SERVER_PORT "Origin port on THIS client" "$SERVER_PORT" 1 65535 normal
            XHTTP_ORIGIN_PORT="$SERVER_PORT"
        fi
        [ -n "$XHTTP_PUBLIC_IP" ] || XHTTP_PUBLIC_IP=$(detect_server_public_ip 2>/dev/null || true)
        make_self_signed_cert "${XHTTP_CDN_HOST:-daggerconnect.local}"
    fi

    if [ "$TRANSPORT" = "dc6" ] && [ -z "$DC6_IPV6" ]; then
        warn "Server IPv6 was not included in the pair link."
        ask_dc6_address client
    fi

    if [ "$TRANSPORT" = "tun" ]; then
        [ -n "$TUN_PEER_IP" ] || TUN_PEER_IP="$SERVER_IP"
        validate_ip "$TUN_PEER_IP" || error "Invalid server wire IP in pair link."
        TUN_LOCAL_IP=$(ip -4 route get "$TUN_PEER_IP" 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}' | head -1)
        [ -n "$TUN_LOCAL_IP" ] || TUN_LOCAL_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}' | head -1)
        while [ -z "$TUN_LOCAL_IP" ] || ! validate_ip "$TUN_LOCAL_IP" || [ "$TUN_LOCAL_IP" = "$TUN_PEER_IP" ]; do
            [ "$TUN_LOCAL_IP" = "$TUN_PEER_IP" ] && warn "Client real IP cannot match Server real IP (${TUN_PEER_IP})."
            ask_required TUN_LOCAL_IP "Client real IP"
        done
        TUN_LOCAL_ADDR="${TUN_LOCAL_ADDR%%/*}"
        TUN_REMOTE_ADDR="${TUN_REMOTE_ADDR%%/*}"
        validate_ip "$TUN_LOCAL_ADDR" || error "Invalid TUN local IP in pair link."
        validate_ip "$TUN_REMOTE_ADDR" || error "Invalid TUN remote IP in pair link."
        [ "$TUN_LOCAL_ADDR" != "$TUN_REMOTE_ADDR" ] || error "TUN local and remote IPs in pair link must differ."
        if [ -n "$TUN_SPOOF_SRC" ]; then
            validate_ip "$TUN_SPOOF_SRC" || error "Invalid TUN spoof source IP in pair link."
        fi
        if [ -n "$TUN_SPOOF_DST" ]; then
            validate_ip "$TUN_SPOOF_DST" || error "Invalid TUN spoof destination IP in pair link."
        fi
        if [ -n "$TUN_SPOOF_SRC" ] && [ -n "$TUN_SPOOF_DST" ] && [ "$TUN_SPOOF_SRC" = "$TUN_SPOOF_DST" ]; then
            error "TUN spoof source and destination IPs cannot be identical."
        fi
        if ! check_tun_addr_collision "$TUN_LOCAL_ADDR" "$TUN_REMOTE_ADDR"; then
            ask _TUN_PAIR_COLLIDE "Continue anyway? (y/n)" "n"
            [ "$_TUN_PAIR_COLLIDE" = "y" ] || [ "$_TUN_PAIR_COLLIDE" = "Y" ] || \
                error "Aborted to protect local network routing. Use non-colliding TUN IPs (e.g. 10.254.254.1 / 10.254.254.2) on the Server."
        fi
        if [ -n "$TUN_SPOOF_SRC" ]; then
            warn "Spoof src=${TUN_SPOOF_SRC} active — requires Foreign VPS/ISP without BCP38 anti-spoof egress drops."
        fi
        TUN_IFACE=""
        TUN_NAME=$(pick_smart_tun_name "dc$(printf '%s' "$SERVICE_NAME" | cksum | awk '{print $1}')")
    fi

    if [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        if check_port_occupied "$SERVER_PORT"; then
            warn "Listen port ${SERVER_PORT} is already in use (${_DC_PORT_REASON:-busy on host})."
            local _use_busy_pq
            ask _use_busy_pq "Continue using busy port ${SERVER_PORT}? (y/n)" "n"
            [ "$_use_busy_pq" = "y" ] || [ "$_use_busy_pq" = "Y" ] || error "Aborted — re-run Server with a free port for quantom-paqet-x."
        fi
        detect_paqet_network "${SERVER_IP:-1.1.1.1}"
        if [ -z "$PAQET_IFACE" ] || ! validate_ip "$PAQET_LOCAL_IP" || ! validate_mac "$PAQET_ROUTER_MAC"; then
            ask_paqet_network client "${SERVER_IP:-1.1.1.1}"
        else
            ok "Auto-detected network: ${PAQET_IFACE} (${PAQET_LOCAL_IP}) gw MAC ${PAQET_ROUTER_MAC}"
        fi
    fi

    info "Service   : ${SERVICE_NAME}"
    info "Transport : ${TRANSPORT}${QM_PROFILE:+ (${QM_PROFILE})}"
    if [ "$TRANSPORT" = "tun" ]; then
        info "Server    : ${TUN_PEER_IP} (Wire ${TUN_LOCAL_IP} -> ${TUN_PEER_IP})"
        info "TUN       : ${TUN_NAME} (${TUN_ENCAP}/${TUN_PROFILE}${TUN_DCPI:+ | DCPI:${TUN_DCPI}}) ${TUN_LOCAL_ADDR} <-> ${TUN_REMOTE_ADDR}"
        if [ -n "$TUN_SPOOF_SRC" ] || [ -n "$TUN_SPOOF_DST" ]; then
            info "Spoof     : src=${TUN_SPOOF_SRC:-none}  dst=${TUN_SPOOF_DST:-none} (swapped from server)"
        fi
    elif [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        info "Listener  : 0.0.0.0:${SERVER_PORT} (${PAQET_IFACE} ${PAQET_LOCAL_IP})"
    else
        info "Server    : ${SERVER_IP}:${SERVER_PORT}"
    fi
    info "Profile   : ${PAIR_PROFILE_ID}"
    echo ""

    config_write_begin
    if [ "$CONFIG_FMT" = "yaml" ]; then
        rm -f "${CONFIG_DIR}/${SERVICE_NAME}.json"
    else
        rm -f "${CONFIG_DIR}/${SERVICE_NAME}.yaml"
    fi
    case "$TRANSPORT" in
        dc6)     write_client_config_dc6 "$SERVER_IP" "$SERVER_PORT" "$PSK" "$DC6_IPV6" ;;
        nova)    write_client_config_nova "$SERVER_IP" "$SERVER_PORT" "$PSK" || return 1 ;;
        tcp)     write_client_config_tcp     "$SERVER_IP" "$SERVER_PORT" "$PSK" ;;
        ws)      write_client_config_ws      "$SERVER_IP" "$SERVER_PORT" "$PSK" "$WS_PATH" ;;
        wss)     write_client_config_wss     "$SERVER_IP" "$SERVER_PORT" "$PSK" "$WS_PATH" ;;
        http)    write_client_config_http    "$SERVER_IP" "$SERVER_PORT" "$PSK" "$HTTP_DOMAIN" "$HTTP_PATH" ;;
        https)   write_client_config_https   "$SERVER_IP" "$SERVER_PORT" "$PSK" "$HTTP_DOMAIN" "$HTTP_PATH" ;;
        quantum) write_client_config_quantum "$SERVER_IP" "$SERVER_PORT" "$PSK" "$QM_MTU" "$QM_BLOCK" ;;
        quantum+) write_client_config_quantumplus "$SERVER_IP" "$SERVER_PORT" "$PSK" ;;
        xhttp)   write_client_config_xhttp   "$SERVER_IP" "$SERVER_PORT" "$PSK" "$XHTTP_PATH" "$XHTTP_MODE" "false" \
                     "$XHTTP_INSECURE" "$XHTTP_CDN" "$XHTTP_CDN_HOST" "$XHTTP_CDN_PORT" "$XHTTP_CDN_IPS" \
                     "$XHTTP_ORIGIN_PORT" "$CERT_FILE" "$KEY_FILE" "$XHTTP_PUBLIC_IP" ;;
        xhttps)  write_client_config_xhttp   "$SERVER_IP" "$SERVER_PORT" "$PSK" "$XHTTP_PATH" "$XHTTP_MODE" "true" \
                     "$XHTTP_INSECURE" "$XHTTP_CDN" "$XHTTP_CDN_HOST" "$XHTTP_CDN_PORT" "$XHTTP_CDN_IPS" \
                     "$XHTTP_ORIGIN_PORT" "$CERT_FILE" "$KEY_FILE" "$XHTTP_PUBLIC_IP" ;;
        tun)     write_client_config_tun     "$SERVER_PORT" "$PSK" "$TUN_LOCAL_IP" "$TUN_PEER_IP" "$TUN_LOCAL_ADDR" "$TUN_REMOTE_ADDR" "$TUN_ENCAP" "$TUN_PROFILE" "$TUN_IFACE" "$TUN_SPOOF_SRC" "$TUN_SPOOF_DST" "$TUN_DCPI" "$TUN_NAME" "$TUN_HEARTBEAT_SEC" "$TUN_IDLE_TIMEOUT_SEC" ;;
        quantom-paqet-x) write_client_config_quantom_paqet_x "$SERVER_PORT" "$PSK" "$PAQET_IFACE" "$PAQET_LOCAL_IP" "$PAQET_ROUTER_MAC" "$PAQET_MODE" "$PAQET_BLOCK" "$PAQET_MTU" ;;
        *)       error "Unsupported transport in pair link: ${TRANSPORT}" ;;
    esac
    config_write_end
    chmod 0600 "$CONFIG"
    ok "Config written: ${CONFIG}"

    install_service
    start_service

    show_install_result Client
    echo ""
    ui_box_top "Auto-Paired Client Summary" "${SERVICE_NAME}"
    ui_box_kv "Service" "${SERVICE_NAME}" "$C_WHITE" 13
    ui_box_kv "Transport" "${TRANSPORT}${QM_PROFILE:+ (${QM_PROFILE})}" "$C_ACCENT2" 13
    if [ "$TRANSPORT" = "tun" ]; then
        ui_box_kv "Server" "${TUN_PEER_IP} (${TUN_ENCAP}/${TUN_PROFILE})" "$C_ACCENT" 13
        ui_box_kv "TUN" "${TUN_NAME}: ${TUN_LOCAL_ADDR} <-> ${TUN_REMOTE_ADDR}" "$C_WHITE" 13
        if [ -n "$TUN_SPOOF_SRC" ] || [ -n "$TUN_SPOOF_DST" ]; then
            ui_box_kv "Spoof" "src=${TUN_SPOOF_SRC:-none} dst=${TUN_SPOOF_DST:-none}" "$C_GOLD" 13
        fi
    elif [ "$TRANSPORT" = "quantom-paqet-x" ]; then
        ui_box_kv "Listener" "0.0.0.0:${SERVER_PORT} (${PAQET_IFACE} ${PAQET_LOCAL_IP})" "$C_ACCENT" 13
        ui_box_kv "GW MAC" "${PAQET_ROUTER_MAC}" "$C_GOLD" 13
        ui_box_kv "KCP" "${PAQET_MODE} | ${PAQET_BLOCK} | MTU ${PAQET_MTU}" "$C_WHITE" 13
    else
        ui_box_kv "Server" "${SERVER_IP}:${SERVER_PORT}" "$C_ACCENT" 13
    fi
    ui_box_kv "Config" "${CONFIG}" "$C_MUTED" 13
    ui_box_kv "Logs" "journalctl -u ${SERVICE_NAME} -f" "$C_MUTED" 13
    ui_box_bottom
    echo ""
}

linktest_listen() {
    hr "Tester: Server side (generate Test Link)"
    [ -f "$BUNDLE_DIR/tester.py" ] || error "Missing tester.py beside install.sh."
    ensure_launcher server
    ensure_paqet_binary
    install_openssl
    SERVER_PUBLIC_IP=""
    ask_server_public_ip
    echo ""
    local ctrl_port tunnel_port result_file rc=0
    ask_free_port ctrl_port "Control port (TCP/UDP)" 24443 1 65535 test
    ask_free_port tunnel_port "Tunnel test port" 24444 1 65535 test "$ctrl_port"
    result_file=$(mktemp /var/tmp/dc-test-result.XXXXXX) || error "Cannot create temporary result file."
    python3 "$BUNDLE_DIR/tester.py" server \
        --launcher "$LAUNCHER" \
        --paqet "$PAQET_BIN" \
        --ip "$SERVER_PUBLIC_IP" \
        --ctrl-port "$ctrl_port" \
        --tunnel-port "$tunnel_port" \
        --result-out "$result_file" || rc=$?

    if [ "$rc" -eq 0 ] && [ -s "$result_file" ]; then
        local choices
        choices=$(python3 - "$result_file" <<'PY'
import json, sys
s = (json.load(open(sys.argv[1], encoding="utf-8")).get("summary") or {})
best = s.get("best")
if not best:
    sys.exit(1)
seen = set()
for key, title in (("best", "Recommended Best"), ("fastest", "Highest Speed"), ("gaming", "Best Gaming")):
    item = s.get(key)
    if not item:
        continue
    lbl = item["label"]
    if lbl in seen:
        continue
    seen.add(lbl)
    print(f"{key}\t{title}\t{lbl}\t{item['down_mbps']}\t{item['up_mbps']}\t{item['avg_ms']}\t{item['jitter_ms']}")
PY
) || choices=""
        if [ -n "$choices" ]; then
            echo ""
            ui_box_top "Deploy Winning Protocol on THIS Server?" "Optional"
            local -a pick_keys=()
            local i=1 key title lbl down up avg jit row_str
            while IFS=$'\t' read -r key title lbl down up avg jit; do
                pick_keys+=("$key")
                row_str=$(printf '  %s%d)%s %s%-16s%s : %s%-16s%s %s(D:%s U:%s Mbps | %s ms)%s' \
                    "$C_GOLD" "$i" "$NC" "$C_ACCENT" "$title" "$NC" "$C_WHITE" "$lbl" "$NC" \
                    "$C_MUTED" "$down" "$up" "$avg" "$NC")
                ui_box_line "$row_str"
                i=$((i + 1))
            done <<< "$choices"
            ui_box_sep
            ui_box_line "  ${C_MUTED}0) Back to menu without installing${NC}"
            ui_box_bottom
            echo ""
            local sel
            ask sel "Choice" "1"
            if [[ "$sel" =~ ^[0-9]+$ ]] && [ "$sel" -ge 1 ] && [ "$sel" -le "${#pick_keys[@]}" ]; then
                install_server_from_test "$result_file" "${pick_keys[$((sel - 1))]}" || true
            fi
        fi
    fi
    rm -f -- "$result_file"
    return "$rc"
}

linktest_probe() {
    local link="$1" mode="$2" cf_domain="${3:-}" cf_port="${4:-443}" cf_edge="${5:-}" cf_origin="${6:-8443}" only_ids="${7:-}"
    hr "Tester: Client side (real end-to-end benchmark)"
    [ -f "$BUNDLE_DIR/tester.py" ] || error "Missing tester.py beside install.sh."
    ensure_launcher client
    ensure_paqet_binary
    install_openssl
    local -a args=(client --launcher "$LAUNCHER" --paqet "$PAQET_BIN" --link "$link" --mode "$mode")
    if [ -n "$only_ids" ]; then
        args+=(--only "$only_ids")
    fi
    if [ -n "$cf_domain" ] && [ -n "$cf_edge" ]; then
        args+=(--cf-domain "$cf_domain" --cf-port "$cf_port" --cf-edge-ip "$cf_edge" --cf-origin-port "$cf_origin")
    fi
    python3 "$BUNDLE_DIR/tester.py" "${args[@]}"
}

linktest_menu() {
    hr "End-to-End Tunnel Tester"
    ui_box_top "Tunnel Benchmark Suite" "20 transports"
    ui_box_line "${C_MUTED}Real speed, ping, jitter & stability test between Server and Client.${NC}"
    ui_box_sep
    ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}Server${NC}  ${C_MUTED}Generate Test Link & wait for Client${NC}"
    ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}Client${NC}  ${C_MUTED}Paste Test Link & benchmark protocols${NC}"
    ui_box_line "  ${C_MUTED}0) Back${NC}"
    ui_box_bottom
    echo ""
    local c link mode_choice mode custom_mode="false" sub_mode="" only_ids cf_choice cf_domain cf_port cf_edge cf_origin
    ask c "Choice" ""
    case "$c" in
        1) linktest_listen ;;
        2)
            echo ""
            while true; do
                ask_required link "Paste Test Link (dc-test://...)"
                [[ "$link" == dc-test://* ]] && break
                warn "Invalid link. Copy the full dc-test://... link from the Server."
            done
            echo ""
            ui_box_top "Benchmark Mode" "1-3"
            ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}Full test${NC}    ${C_MUTED}All protocols + speed (~2-3 min)${NC}"
            ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}Quick test${NC}   ${C_MUTED}All protocols, faster (~1 min)${NC}"
            ui_box_line "  ${C_GOLD}3)${NC} ${C_WHITE}Custom test${NC}  ${C_ACCENT}Arrow-key TUI to pick specific protocols${NC}"
            ui_box_bottom
            echo ""
            while true; do
                ask mode_choice "Choice" "1"
                case "$mode_choice" in
                    1) mode="full"; custom_mode="false"; break ;;
                    2) mode="quick"; custom_mode="false"; break ;;
                    3) custom_mode="true"; break ;;
                    *) warn "Please choose 1, 2, or 3." ;;
                esac
            done
            if [ "$custom_mode" = "true" ]; then
                echo ""
                ui_box_top "Custom Test Speed" "1-2"
                ui_box_line "  ${C_GOLD}1)${NC} ${C_WHITE}Full test${NC}   ${C_MUTED}Accurate speed (15 pings, 3.5s, 4 streams)${NC}"
                ui_box_line "  ${C_GOLD}2)${NC} ${C_WHITE}Quick test${NC}  ${C_MUTED}Faster benchmark (8 pings, 1.6s, 2 streams)${NC}"
                ui_box_bottom
                echo ""
                while true; do
                    ask sub_mode "Custom test speed" "1"
                    case "$sub_mode" in
                        1) mode="full"; break ;;
                        2) mode="quick"; break ;;
                        *) warn "Please choose 1 or 2." ;;
                    esac
                done
            fi
            echo ""
            cf_domain="" cf_port="443" cf_edge="" cf_origin="8443" only_ids=""
            ask cf_choice "Also test xhttps via Cloudflare CDN? (y/n)" "n"
            if [ "$cf_choice" = "y" ] || [ "$cf_choice" = "Y" ]; then
                ask_required cf_domain "Cloudflare-proxied domain (pointing to THIS client)"
                ask_num_range cf_port "Cloudflare HTTPS port" 443 1 65535
                while true; do
                    ask_required cf_edge "Cloudflare Edge IPv4"
                    validate_ip "$cf_edge" && break
                    warn "Enter a valid IPv4 address."
                done
                ask_free_port cf_origin "Origin listen port on THIS server" 8443 1 65535 normal
            fi
            if [ "$custom_mode" = "true" ]; then
                [ -f "$BUNDLE_DIR/tester.py" ] || error "Missing tester.py beside install.sh."
                local -a pick_args=(pick --mode "$mode")
                if [ -n "$cf_domain" ] && [ -n "$cf_edge" ]; then
                    pick_args+=(--with-cf)
                fi
                local pick_rc=0
                only_ids=$(python3 "$BUNDLE_DIR/tester.py" "${pick_args[@]}") || pick_rc=$?
                if [ "$pick_rc" -ne 0 ] || [ -z "$only_ids" ]; then
                    warn "Protocol selection cancelled."
                    return 0
                fi
            fi
            linktest_probe "$link" "$mode" "$cf_domain" "$cf_port" "$cf_edge" "$cf_origin" "$only_ids" ;;
        0|"") return 0 ;;
        *) warn "Invalid choice: ${c}" ;;
    esac
}

show_banner() {
    local dash_ip="" svc_total=0 svc_running=0 svc s_state
    local svc_pill core_pill paqet_pill

    dash_ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<NF;i++) if($i=="src") {print $(i+1); exit}}' || true)
    [ -z "$dash_ip" ] && dash_ip="local"

    ui_init_cache
    local -a _svcs=()
    mapfile -t _svcs < <(list_services 2>/dev/null || true)
    svc_total=${#_svcs[@]}
    if [ "$svc_total" -gt 0 ]; then
        while IFS= read -r s_state; do
            [ "$s_state" = "active" ] && svc_running=$((svc_running + 1))
        done < <(systemctl is-active "${_svcs[@]}" 2>/dev/null || true)
    fi

    if [ "$svc_total" -eq 0 ]; then
        svc_pill="${C_MUTED}${SYM_OFF} 0/0${NC}"
    elif [ "$svc_running" -eq "$svc_total" ]; then
        svc_pill="${C_OK}${SYM_ON} ${svc_running}/${svc_total}${NC}"
    else
        svc_pill="${C_WARN}${SYM_ACT} ${svc_running}/${svc_total}${NC}"
    fi

    if [ -x "$LAUNCHER" ]; then
        core_pill="${C_OK}${SYM_OK}${NC}"
    else
        core_pill="${C_MUTED}${SYM_OFF}${NC}"
    fi
    if [ -x "$PAQET_BIN" ]; then
        paqet_pill="${C_OK}${SYM_OK}${NC}"
    else
        paqet_pill="${C_MUTED}${SYM_OFF}${NC}"
    fi

    echo ""
    ui_box_top "CONTROL PANEL" "v5.0.0 ${SYM_SEP} amd64"
    if [ "$UI_UTF8" -eq 1 ]; then
        ui_box_center "${LOGO_D1}██████╗ ${NC}${LOGO_D2} █████╗  ${NC}${LOGO_D3} ██████╗ ${NC}${LOGO_D4} ██████╗ ${NC}${LOGO_D5}███████╗${NC}${LOGO_D6}██████╗ ${NC}"
        ui_box_center "${LOGO_D1}██╔══██╗${NC}${LOGO_D2}██╔══██╗ ${NC}${LOGO_D3}██╔════╝ ${NC}${LOGO_D4}██╔════╝ ${NC}${LOGO_D5}██╔════╝${NC}${LOGO_D6}██╔══██╗${NC}"
        ui_box_center "${LOGO_D1}██║  ██║${NC}${LOGO_D2}███████║ ${NC}${LOGO_D3}██║  ███╗${NC}${LOGO_D4}██║  ███╗${NC}${LOGO_D5}█████╗  ${NC}${LOGO_D6}██████╔╝${NC}"
        ui_box_center "${LOGO_D1}██║  ██║${NC}${LOGO_D2}██╔══██║ ${NC}${LOGO_D3}██║   ██║${NC}${LOGO_D4}██║   ██║${NC}${LOGO_D5}██╔══╝  ${NC}${LOGO_D6}██╔══██╗${NC}"
        ui_box_center "${LOGO_D1}██████╔╝${NC}${LOGO_D2}██║  ██║ ${NC}${LOGO_D3}╚██████╔╝${NC}${LOGO_D4}╚██████╔╝${NC}${LOGO_D5}███████╗${NC}${LOGO_D6}██║  ██║${NC}"
        ui_box_center "${LOGO_D1}╚═════╝ ${NC}${LOGO_D2}╚═╝  ╚═╝ ${NC}${LOGO_D3} ╚═════╝ ${NC}${LOGO_D4} ╚═════╝ ${NC}${LOGO_D5}╚══════╝${NC}${LOGO_D6}╚═╝  ╚═╝${NC}"
    else
        ui_box_center "${LOGO_D1} ___   ${NC}${LOGO_D2}  _   ${NC}${LOGO_D3} ___  ${NC}${LOGO_D4} ___  ${NC}${LOGO_D5}___ ${NC}${LOGO_D6}___  ${NC}"
        ui_box_center "${LOGO_D1}|   \\  ${NC}${LOGO_D2} /_\\  ${NC}${LOGO_D3}/ __| ${NC}${LOGO_D4}/ __| ${NC}${LOGO_D5}| __|${NC}${LOGO_D6}| _ \\ ${NC}"
        ui_box_center "${LOGO_D1}| |) | ${NC}${LOGO_D2}/ _ \\ ${NC}${LOGO_D3}| (_ |${NC}${LOGO_D4}| (_ |${NC}${LOGO_D5}| _| ${NC}${LOGO_D6}|   / ${NC}"
        ui_box_center "${LOGO_D1}|___/  ${NC}${LOGO_D2}/_/ \\_\\${NC}${LOGO_D3}\\___| ${NC}${LOGO_D4}\\___| ${NC}${LOGO_D5}|___|${NC}${LOGO_D6}|_|_\\ ${NC}"
    fi
    ui_box_center "${LOGO_T1}T U N N E L${NC}  ${C_MUTED}${SYM_SEP}${NC}  ${C_ACCENT2}${SYM_DIA} Patched By @CyberPatcher${NC}  ${C_MUTED}${SYM_SEP}${NC}  ${C_ACCENT}v5.0.0${NC}"
    ui_box_sep
    ui_box_center "${C_MUTED}IPv4:${NC} ${C_WHITE}${dash_ip}${NC}  ${C_MUTED}|${NC}  ${C_MUTED}Tunnels:${NC} ${svc_pill}  ${C_MUTED}|${NC}  ${C_MUTED}Core:${NC} ${core_pill}  ${C_MUTED}|${NC}  ${C_MUTED}Paqet:${NC} ${paqet_pill}"
    ui_box_bottom
}

ui_menu_row() {
    local left="$1" right="$2" inner="$((_UI_W - 4))" col_w lpad rpad
    col_w=$(( (inner - 3) / 2 ))
    _ui_set_vlen "$left";  lpad=$((col_w - _UI_VLEN)); [ "$lpad" -lt 0 ] && lpad=0
    _ui_set_vlen "$right"; rpad=$((col_w - _UI_VLEN)); [ "$rpad" -lt 0 ] && rpad=0
    ui_box_line "${left}${_UI_SPACES:0:$lpad} ${C_BORDER}${BOX_V}${NC} ${right}${_UI_SPACES:0:$rpad}"
}

show_menu() {
    {
        echo ""
        ui_box_top "Command Center" "Select 0-12"
        ui_menu_row "${C_ACCENT}${SYM_DIA} DEPLOY${NC}"                                        "${C_GOLD}${SYM_STAR} DIAGNOSE${NC}"
        ui_menu_row "  ${C_GOLD}[ 1]${NC} ${C_WHITE}Install Server${NC}  ${C_MUTED}(Entry)${NC}"  "  ${C_GOLD}[11]${NC} ${C_WHITE}Tunnel Tester${NC}   ${C_ACCENT}(20 protos)${NC}"
        ui_menu_row "  ${C_GOLD}[ 2]${NC} ${C_WHITE}Install Client${NC}  ${C_MUTED}(Exit)${NC}"   "${C_ACCENT2}${SYM_DIA} SYSTEM${NC}"
        ui_menu_row "${C_ACCENT}${SYM_DIA} MANAGE${NC}"                                        "  ${C_GOLD}[ 8]${NC} ${C_WHITE}Remove Service${NC}"
        ui_menu_row "  ${C_GOLD}[ 3]${NC} ${C_WHITE}Service Status${NC}  ${C_MUTED}(Panel)${NC}"  "  ${C_GOLD}[ 9]${NC} ${C_WHITE}Core Version${NC}"
        ui_menu_row "  ${C_GOLD}[ 4]${NC} ${C_WHITE}Service Control${NC}"                         "  ${C_GOLD}[10]${NC} ${C_WHITE}Reinstall Core${NC}"
        ui_menu_row "  ${C_GOLD}[ 5]${NC} ${C_WHITE}Edit Config${NC}"                             "  ${C_GOLD}[12]${NC} ${C_WHITE}Update Panel & Core${NC}"
        ui_menu_row "${C_ACCENT}${SYM_DIA} LOGS${NC}"                                          "${C_MUTED}${SYM_DIA} SESSION${NC}"
        ui_menu_row "  ${C_GOLD}[ 6]${NC} ${C_WHITE}Recent Logs${NC}     ${C_MUTED}(Last 80)${NC}" "  ${C_ERR}[ 0]${NC} ${C_MUTED}Exit Panel${NC}"
        ui_menu_row "  ${C_GOLD}[ 7]${NC} ${C_WHITE}Live Logs${NC}       ${C_MUTED}(Follow)${NC}"  ""
        ui_box_bottom
        echo ""
    }
    ask CHOICE "Select option [0-12]" ""
}

run_action() {
    ( "$@" )
    return 0
}

pause() {
    echo ""
    printf '  %s%s%s Press %s[Enter]%s to return: ' "$C_ACCENT" "$SYM_PTR" "$NC" "$C_WHITE" "$NC"
    read -r _ || exit 130
}

if [ "${BASH_SOURCE[0]}" != "${0}" ]; then
    return 0 2>/dev/null || true
fi

[ "$EUID" -ne 0 ] && { show_branding; echo -e "${RED}[ERR ]${NC}  Run as root: sudo bash install.sh"; exit 1; }
ensure_runtime_dependencies

if [ "${1:-}" = "--pair" ]; then
    show_branding
    [ -n "${2:-}" ] || error "Usage: $0 --pair <dc-pair://...>"
    install_client_from_pair "$2"
    exit $?
fi

while true; do
    clear 2>/dev/null || true
    show_banner
    show_menu

    skip_pause=0
    case "$CHOICE" in
        1) run_action install_server ;;
        2) run_action install_client ;;
        3) ( show_status ); [ $? -eq 2 ] && skip_pause=1 ;;
        4) run_action service_control ;;
        5) run_action edit_config     ;;
        6) run_action show_logs       ;;
        7) run_action show_logs_live  ;;
        8) run_action uninstall       ;;
        9) run_action switch_channel  ;;
        10) run_action update_launcher ;;
        11) run_action linktest_menu ;;
        12) update_panel ;;
        0) echo ""; ok "Goodbye from Dagger Tunnel."; echo ""; exit 0 ;;
        *) warn "Invalid choice: ${CHOICE}" ;;
    esac

    [ "$skip_pause" -eq 1 ] || pause
done

