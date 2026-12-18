#!/usr/bin/env bash

# Exit after errors
set -eo pipefail

# Name the user for shells that skip a login
export USER="${USER:-$(id -un)}"

# Find the flake from this script
DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Display this informative message
function help {
    echo "     help  display this informative message"
    echo "  install  download tooling for dependencies"
    echo "   switch  change to the latest declarations"
    echo "uninstall  remove the packages configured"
}

# Download tooling for dependencies
function install {
    if [ "$(id -u)" -eq 0 ] && ! getent group nixbld >/dev/null; then
        groupadd --system nixbld
        for n in $(seq 1 8); do
            useradd --system --no-create-home --home-dir /var/empty --gid nixbld --groups nixbld --shell /usr/sbin/nologin "nixbld$n"
        done
    fi
    if [ "$(id -u)" -eq 0 ] && [ ! -f /etc/nix/nix.conf ]; then
        mkdir -p /etc/nix
        printf "experimental-features = nix-command flakes\nsandbox = false\n" >/etc/nix/nix.conf
    fi
    if ! command -v nix >/dev/null; then
        sh <(curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install) --no-daemon --yes
    fi
    # shellcheck disable=SC1091
    . "$HOME/.nix-profile/etc/profile.d/nix.sh"
    nix run --extra-experimental-features 'nix-command flakes' home-manager/master -- switch -b backup --extra-experimental-features 'nix-command flakes' --flake "$DOTFILES#jobs"
}

# Change to the latest declarations
function switch {
    home-manager switch -b backup --flake "$DOTFILES#jobs"
}

# Remove the packages configured
function uninstall {
    home-manager uninstall
    rm -rf "$HOME/.nix-profile" "$HOME/.nix-defexpr" "$HOME/.nix-channels" /nix
}

# Hint if no command is provided
if [ -z "$1" ]; then
    printf "\x1b[1mEnter a command!\x1b[0;2m $ setup.sh switch\x1b[0m\n"
    help
    return 2>/dev/null
    exit 0
fi

# Run the provided command if found
if [[ "$1" ]] && declare -f "$1" >/dev/null; then
    "$@"
else
    printf "\x1b[1mCommand \x1b[2m%s\x1b[0;1m not found! Try one of the following:\x1b[0m\n" "$1"
    help
    return 1 2>/dev/null
    exit 1
fi
