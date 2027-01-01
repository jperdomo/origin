#!/bin/bash
# Set up, connect, check and undo an Azure point-to-site VPN that uses
# OpenVPN and a client certificate on a Mac. Every value comes from a private settings
# file that must live outside any Git repository.
set -e

MARKER="# managed by azure-vpn-setup.sh"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"
STATE_DIR="$HOME/Library/Application Support/azure-vpn-setup"
PID_FILE="$STATE_DIR/openvpn.pid"
LOG_FILE="$STATE_DIR/openvpn.log"
FAILED=()

usage() {
    cat << 'EOF'
Usage: azure-vpn-setup.sh install|connect|disconnect|check|undo SETTINGS_FILE

  install     Install OpenVPN with Homebrew, set name lookup for the private
              domain, trust the private certificate authority, connect, check.
  connect     Connect again, for example after a restart.
  disconnect  Disconnect.
  check       With the VPN connected, test routes, names and web pages.
  undo        Disconnect, then remove the lookup file and the certificate.

SETTINGS_FILE holds KEY=value lines, without quotes. Keep it, and the files
it names, outside any Git repository. Relative paths start at its folder.

  VPN_CONFIG=client.ovpn                OpenVPN profile with the certificate
  KEY_VAULT=my-vault                    Key Vault with the key's password
  KEY_PASSWORD_SECRET=vpn-key-password  Its secret name
  VPN_CLIENT_PREFIX=192.0.2.            Start of the VPN client addresses
  DNS_SERVER=198.51.100.4               Private DNS server (optional)
  DNS_DOMAIN=example.internal           Domain it answers (with DNS_SERVER)
  CA_FILE=private-ca.crt                Private CA certificate (optional)
  CA_SHA256=<fingerprint>               Its SHA-256 (with CA_FILE)
  CHECK_URLS=https://app.example.internal https://two.example.internal
EOF
}

die() { echo "ERROR: $*" >&2; exit 1; }
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; FAILED+=("$*"); }

refuse_git() {
    local dir
    dir="$(cd "$(dirname "$1")" && pwd -P)"
    while :; do
        [ ! -e "$dir/.git" ] || die "$1 is inside a Git repository. Move it out first."
        [ "$dir" != "/" ] || break
        dir="$(dirname "$dir")"
    done
}

full_path() {
    case "$1" in
        /*) echo "$1" ;;
        *) echo "$SETTINGS_DIR/$1" ;;
    esac
}

load_settings() {
    local line key value mode
    [ -f "$1" ] || die "Settings file not found: $1"
    refuse_git "$1"
    [ -O "$1" ] || die "You do not own the settings file."
    mode="$(stat -f '%Lp' "$1")"
    [ $((0$mode & 022)) -eq 0 ] || die "Other users can change the settings file. Run: chmod 600 on it."
    SETTINGS_DIR="$(cd "$(dirname "$1")" && pwd -P)"

    # Read as data. The file is never run.
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"
        case "$line" in ''|'#'*) continue ;; esac
        key="${line%%=*}"
        value="${line#*=}"
        case "$key" in
            VPN_CONFIG) VPN_CONFIG="$value" ;;
            KEY_VAULT) KEY_VAULT="$value" ;;
            KEY_PASSWORD_SECRET) KEY_PASSWORD_SECRET="$value" ;;
            VPN_CLIENT_PREFIX) VPN_CLIENT_PREFIX="$value" ;;
            DNS_SERVER) DNS_SERVER="$value" ;;
            DNS_DOMAIN) DNS_DOMAIN="$value" ;;
            CA_FILE) CA_FILE="$value" ;;
            CA_SHA256) CA_SHA256="$value" ;;
            CHECK_URLS) CHECK_URLS="$value" ;;
            *) die "Unknown setting: $key" ;;
        esac
    done < "$1"

    [ -n "$VPN_CONFIG" ] || die "VPN_CONFIG is missing."
    [ -n "$KEY_VAULT" ] && [ -n "$KEY_PASSWORD_SECRET" ] || die "KEY_VAULT or KEY_PASSWORD_SECRET is missing."
    [[ "$VPN_CLIENT_PREFIX" =~ ^[0-9]+\.[0-9.]*$ ]] || die "VPN_CLIENT_PREFIX is missing or wrong."
    VPN_CONFIG="$(full_path "$VPN_CONFIG")"

    if [ -n "$DNS_SERVER$DNS_DOMAIN" ]; then
        [[ "$DNS_SERVER" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "DNS_SERVER must be an IPv4 address."
        [[ "$DNS_DOMAIN" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ ]] || die "DNS_DOMAIN is missing or wrong."
        RESOLVER="/etc/resolver/$DNS_DOMAIN"
    fi
    if [ -n "$CA_FILE$CA_SHA256" ]; then
        CA_SHA256="$(echo "$CA_SHA256" | tr -d ': ' | tr 'a-f' 'A-F')"
        [[ "$CA_SHA256" =~ ^[0-9A-F]{64}$ ]] || die "CA_SHA256 must be a SHA-256 fingerprint."
        [ -n "$CA_FILE" ] || die "CA_FILE is missing."
        CA_FILE="$(full_path "$CA_FILE")"
        CA_RECORD="$STATE_DIR/ca-$CA_SHA256"
    fi
}

check_files() {
    [ -f "$VPN_CONFIG" ] || die "VPN profile not found: $VPN_CONFIG"
    refuse_git "$VPN_CONFIG"
    grep -q "BEGIN ENCRYPTED PRIVATE KEY" "$VPN_CONFIG" || die "The key in the VPN profile is not encrypted."
    if [ -n "$CA_FILE" ]; then
        [ -f "$CA_FILE" ] || die "CA certificate not found: $CA_FILE"
        refuse_git "$CA_FILE"
        ! grep -q "PRIVATE KEY" "$CA_FILE" || die "CA_FILE holds a private key. Use the certificate only."
        local found
        found="$(/usr/bin/openssl x509 -in "$CA_FILE" -noout -fingerprint -sha256 | sed 's/^.*=//' | tr -d ':')"
        [ "$found" = "$CA_SHA256" ] || die "The CA certificate does not match CA_SHA256."
    fi
}

ca_in_keychain() {
    security find-certificate -a -Z "$KEYCHAIN" | grep -q "SHA-256 hash: $CA_SHA256"
}

find_tools() {
    local dir
    for dir in /opt/homebrew /usr/local; do
        [ ! -x "$dir/bin/brew" ] || { PATH="$dir/bin:$PATH"; break; }
    done
    command -v brew > /dev/null || die "Homebrew is needed."
    command -v az > /dev/null || die "The Azure command line (az) is needed."
    OPENVPN="$(brew --prefix)/opt/openvpn/sbin/openvpn"
}

install_openvpn() {
    [ -x "$OPENVPN" ] || HOMEBREW_NO_AUTO_UPDATE=1 brew install --quiet openvpn
    [ -x "$OPENVPN" ] || die "OpenVPN did not install."
    pass "OpenVPN is installed"
}

vpn_interface() {
    ifconfig | awk -v want="$VPN_CLIENT_PREFIX" '
        /^[a-z]/ { name = $1; sub(/:$/, "", name) }
        $1 == "inet" && index($2, want) == 1 { print name; exit }'
}

# Everything that can fail without the Mac password is done here, before it is asked for.
prepare_connection() {
    [ -x "$OPENVPN" ] || die "OpenVPN is not installed. Run install first."
    mkdir -p "$STATE_DIR"
    RUN_DIR="$(mktemp -d "$STATE_DIR/run.XXXXXX")"
    trap 'rm -rf "$RUN_DIR"' EXIT
    # Name lookup is handled by /etc/resolver, so the DNS lines are left out.
    grep -vE '^(log|log-append|persist-key|dhcp-option|script-security|up|down)( |$)' "$VPN_CONFIG" > "$RUN_DIR/vpn.ovpn"
    az keyvault secret show --vault-name "$KEY_VAULT" --name "$KEY_PASSWORD_SECRET" \
        --query value --output tsv > "$RUN_DIR/password" || die "Could not read the key's password. Sign in with az, then try again."
    [ -s "$RUN_DIR/password" ] || die "The key's password is empty."
}

start_connection() {
    local tries=0
    if [ -n "$(vpn_interface)" ]; then pass "The VPN is already connected"; return; fi
    : > "$LOG_FILE"
    : > "$PID_FILE"
    echo "Connecting. Your Mac password may be needed."
    sudo "$OPENVPN" --config "$RUN_DIR/vpn.ovpn" --askpass "$RUN_DIR/password" --dns-updown disable \
        --ping 10 --daemon --log "$LOG_FILE" --writepid "$PID_FILE" || { tail -5 "$LOG_FILE"; die "OpenVPN did not start."; }
    while [ "$tries" -lt 30 ]; do
        if grep -q "Initialization Sequence Completed" "$LOG_FILE"; then pass "The VPN is connected"; return; fi
        sleep 1
        tries=$((tries + 1))
    done
    grep -v "Opening utun" "$LOG_FILE" | tail -8
    stop_connection
    die "The VPN did not connect."
}

stop_connection() {
    local pid=""
    [ ! -s "$PID_FILE" ] || pid="$(tr -cd '0-9' < "$PID_FILE")"
    if [ -n "$pid" ] && ps -p "$pid" -o comm= | grep -q openvpn; then
        sudo kill "$pid"
        pass "Disconnected"
    else
        echo "NOTE  No connection from this script is running."
    fi
    : > "$PID_FILE" 2> /dev/null || true
}

install_resolver() {
    [ -n "$RESOLVER" ] || return 0
    if [ -e "$RESOLVER" ] && ! grep -qxF "$MARKER" "$RESOLVER"; then
        fail "$RESOLVER already exists and is not from this script. It was left alone."
        return
    fi
    echo "Setting name lookup for $DNS_DOMAIN. Your Mac password may be needed."
    sudo mkdir -p /etc/resolver
    sudo chmod 755 /etc/resolver
    printf '%s\nnameserver %s\n' "$MARKER" "$DNS_SERVER" | sudo tee "$RESOLVER" > /dev/null
    sudo chmod 644 "$RESOLVER"
    if grep -qxF "nameserver $DNS_SERVER" "$RESOLVER"; then
        pass "Only $DNS_DOMAIN names use $DNS_SERVER"
    else
        fail "$RESOLVER was not written"
    fi
}

install_ca() {
    [ -n "$CA_FILE" ] || return 0
    if ca_in_keychain && [ ! -f "$CA_RECORD" ]; then
        pass "The CA certificate was already in your keychain. It was left alone."
        return
    fi
    mkdir -p "$STATE_DIR"
    # Recorded first, so undo also covers a cancelled trust prompt.
    touch "$CA_RECORD"
    echo "Trusting the CA certificate for web pages. macOS will ask you to confirm."
    if security add-trusted-cert -r trustRoot -p ssl -k "$KEYCHAIN" "$CA_FILE"; then
        pass "The CA certificate is trusted for your account"
    else
        fail "The CA certificate was not trusted. Run install again."
    fi
}

do_install() {
    check_files
    install_openvpn
    prepare_connection
    echo "Type your Mac password if asked. Nothing shows as you type."
    sudo -v || die "The Mac password was not accepted. Nothing was changed."
    install_resolver
    start_connection
    install_ca
    do_check
}

do_connect() {
    check_files
    prepare_connection
    start_connection
    do_check
}

do_disconnect() { stop_connection; }

interface_for() {
    route -n get "$1" 2> /dev/null | awk '/interface:/ { print $2 }'
}

do_check() {
    local vpn url host address code curl_ca
    vpn="$(vpn_interface)"
    if [ -n "$vpn" ]; then
        pass "The VPN is connected on $vpn"
    else
        fail "The VPN is not connected. Run connect."
        return
    fi

    case "$(interface_for default)" in
        utun*|ipsec*|ppp*) echo "NOTE  Another VPN carries all your traffic. Turn it off if a test below fails." ;;
    esac

    if [ -n "$RESOLVER" ]; then
        if grep -qsxF "nameserver $DNS_SERVER" "$RESOLVER"; then
            pass "$DNS_DOMAIN uses $DNS_SERVER"
        else
            fail "Name lookup for $DNS_DOMAIN is not set. Run install again."
        fi
    fi

    curl_ca=()
    [ -z "$CA_FILE" ] || curl_ca=(--cacert "$CA_FILE")
    for url in $CHECK_URLS; do
        host="${url#*://}"
        host="${host%%/*}"
        host="${host%%:*}"
        address="$(dscacheutil -q host -a name "$host" | awk '/^ip_address:/ { print $2; exit }')"
        if [ -z "$address" ]; then
            fail "$host has no address"
            continue
        fi
        pass "$host is $address"
        if [ "$(interface_for "$address")" = "$vpn" ]; then
            pass "$host goes through the VPN"
        else
            fail "$host does not go through the VPN"
            continue
        fi
        if security verify-cert "$url" > /dev/null 2>&1; then
            pass "$host has a certificate this Mac trusts"
        else
            fail "$host did not show a certificate this Mac trusts"
        fi
        code="$(curl --silent --noproxy '*' --max-time 15 "${curl_ca[@]+"${curl_ca[@]}"}" \
            --output /dev/null --write-out '%{http_code}' "$url" || true)"
        case "$code" in
            2??|3??) pass "$url answered with $code" ;;
            *) fail "$url did not open (code $code)" ;;
        esac
    done
}

do_undo() {
    stop_connection
    if [ -n "$RESOLVER" ] && [ -e "$RESOLVER" ]; then
        if grep -qxF "$MARKER" "$RESOLVER"; then
            sudo rm "$RESOLVER"
            pass "Removed $RESOLVER"
        else
            echo "NOTE  $RESOLVER is not from this script. It was left alone."
        fi
    fi
    if [ -n "$CA_RECORD" ] && [ -f "$CA_RECORD" ]; then
        if ! ca_in_keychain || security delete-certificate -Z "$CA_SHA256" -t "$KEYCHAIN"; then
            rm "$CA_RECORD"
            pass "The CA certificate is no longer in your keychain"
        else
            fail "The CA certificate could not be removed"
        fi
    fi
    echo "OpenVPN stays installed. Delete your private files when done."
}

if [ "$#" -ne 2 ]; then
    usage >&2
    exit 2
fi
case "$1" in
    install|connect|disconnect|check|undo) ;;
    *) usage >&2; exit 2 ;;
esac
[ "$(uname)" = "Darwin" ] || die "This script is for macOS."
[ "$(id -u)" -ne 0 ] || die "Run this as yourself, not with sudo."

umask 077
VPN_CONFIG="" KEY_VAULT="" KEY_PASSWORD_SECRET="" OPENVPN="" RUN_DIR="" VPN_CLIENT_PREFIX="" DNS_SERVER="" DNS_DOMAIN=""
CA_FILE="" CA_SHA256="" CHECK_URLS="" RESOLVER="" CA_RECORD=""
load_settings "$2"
find_tools
"do_$1"

if [ "${#FAILED[@]}" -gt 0 ]; then
    echo
    echo "${#FAILED[@]} problem(s):"
    printf '  - %s\n' "${FAILED[@]}"
    exit 1
fi
