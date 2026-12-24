#!/usr/bin/env bash
set -euo pipefail

# OpenPGP key used to protect user private keys.
GPG_FINGERPRINT="${GPG_FINGERPRINT:-57B947A6375A93BFE0489ACFC71894C085934296}"

TEMP_DIR=""

cleanup() {
    if [[ -n "$TEMP_DIR" && -d "$TEMP_DIR" ]]; then
        rm -rf "$TEMP_DIR"
    fi
}
trap cleanup EXIT

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2
}

error() {
    log "ERROR: $*"
    exit 1
}

usage() {
    local exit_code="${1:-1}"
    cat <<EOF
Usage: $(basename "$0") <username>

Generate an Age keypair for a user, encrypt a backup with GPG, and install
it to ~/.config/sops/age/keys.txt if run by that user.

Files are stored in:
  secrets/users/<username>/

Environment:
  GPG_FINGERPRINT  Override the default GPG recipient fingerprint

Example:
  $(basename "$0") sh4dow
EOF
    exit "$exit_code"
}

resolve_repo_root() {
    if command -v git >/dev/null 2>&1 && git rev-parse --show-toplevel >/dev/null 2>&1; then
        git rev-parse --show-toplevel
    else
        pwd
    fi
}

check_dependencies() {
    local missing=()

    command -v gpg >/dev/null 2>&1 || missing+=("gnupg")
    command -v age-keygen >/dev/null 2>&1 || missing+=("age")
    command -v mktemp >/dev/null 2>&1 || missing+=("coreutils")
    command -v install >/dev/null 2>&1 || missing+=("coreutils")

    if [[ ${#missing[@]} -gt 0 ]]; then
        error "Missing required dependencies: ${missing[*]}"
    fi
}

check_gpg_key() {
    log "Checking GPG key..."

    if ! gpg --list-keys "$GPG_FINGERPRINT" >/dev/null 2>&1; then
        error "Could not find GPG key: $GPG_FINGERPRINT"
    fi

    log "✓ Found GPG key: $GPG_FINGERPRINT"
}

generate_user_key() {
    local username="$1"
    local user_dir="$2"

    local encrypted_file="$user_dir/age_key.gpg"
    local public_file="$user_dir/age_key.pub"

    # Never overwrite an existing encrypted user key.
    if [[ -f "$encrypted_file" ]]; then
        log "✓ Already exists: $encrypted_file"
        if [[ -f "$public_file" ]]; then
            log "✓ Age recipient: $(cat "$public_file")"
        fi
        return 0
    fi

    TEMP_DIR="$(mktemp -d)"
    local temp_key="$TEMP_DIR/keys.txt"
    local temp_encrypted="$TEMP_DIR/age_key.gpg"
    local temp_pub="$TEMP_DIR/age_key.pub"

    log "Generating Age keypair for user: $username"

    if ! age-keygen -o "$temp_key" 2>/dev/null; then
        error "Failed to generate Age key for $username"
    fi

    local pub_key
    pub_key="$(age-keygen -y "$temp_key")"
    printf '%s\n' "$pub_key" >"$temp_pub"

    log "✓ Generated Age keypair"
    log "Encrypting Age private key with Nitrokey GPG key"

    if ! gpg \
        --batch \
        --yes \
        --recipient "$GPG_FINGERPRINT" \
        --output "$temp_encrypted" \
        --encrypt \
        "$temp_key"; then
        error "Failed to encrypt Age key for $username"
    fi

    install -m 0600 "$temp_encrypted" "$encrypted_file"
    install -m 0644 "$temp_pub" "$public_file"

    # If generating for the current active user, install to ~/.config/sops/age/keys.txt
    if [[ "$username" == "$(id -un)" ]]; then
        local local_age_dir="${XDG_CONFIG_HOME:-$HOME/.config}/sops/age"
        local local_key_file="$local_age_dir/keys.txt"

        install -d -m 0700 "$local_age_dir"

        if [[ ! -f "$local_key_file" ]]; then
            install -m 0600 "$temp_key" "$local_key_file"
            log "✓ Installed active key to: $local_key_file"
        else
            log "✓ Local key already present at: $local_key_file (not overwritten)"
        fi
    fi

    log "✓ Encrypted backup: $encrypted_file"
    log "✓ Public key file:  $public_file"
    log "✓ Age recipient:    $pub_key"
}

main() {
    if [[ $# -ne 1 ]]; then
        usage 1
    fi

    case "$1" in
    -h | --help)
        usage 0
        ;;
    esac

    local username="$1"

    if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
        error "Invalid username: $username"
    fi

    local repo_root user_dir
    repo_root="$(resolve_repo_root)"
    user_dir="$repo_root/secrets/users/$username"

    log "Starting Age key generation for user: $username"

    check_dependencies
    check_gpg_key

    mkdir -p "$user_dir"
    generate_user_key "$username" "$user_dir"

    log "Successfully generated user Age key for: $username"
}

main "$@"
