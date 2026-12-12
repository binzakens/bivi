#!/usr/bin/env bash
# Install the bivi Vim config on Linux. Run as your normal user, not with sudo.
set -euo pipefail

REPO="https://github.com/binzakens/bivi.git"
PLUG_URL="https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim"
STAMP="$(date +%Y%m%d-%H%M%S)"

die() { echo "Error: $*" >&2; exit 1; }

if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ]; then
    die "run this without sudo, or the config lands in root's home."
fi

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
    command -v sudo >/dev/null || die "sudo not found; run as root or install sudo."
    SUDO="sudo"
fi

echo "==> Installing packages"
if command -v apt-get >/dev/null; then          # Debian, Ubuntu, Mint
    $SUDO apt-get update
    $SUDO apt-get install -y git curl vim fzf ripgrep cmake build-essential
elif command -v dnf >/dev/null; then            # Fedora, RHEL, Rocky, Alma
    # RHEL-based distros need EPEL for fzf and ripgrep
    if ! grep -q '^ID=fedora' /etc/os-release; then
        $SUDO dnf install -y epel-release || echo "Warning: could not enable EPEL"
    fi
    $SUDO dnf install -y git curl vim-enhanced fzf ripgrep cmake gcc gcc-c++ make
elif command -v pacman >/dev/null; then         # Arch, Manjaro
    $SUDO pacman -Syu --needed --noconfirm git curl vim fzf ripgrep cmake base-devel
elif command -v zypper >/dev/null; then         # openSUSE
    $SUDO zypper --non-interactive install git curl vim fzf ripgrep cmake gcc gcc-c++ make
elif command -v apk >/dev/null; then            # Alpine
    $SUDO apk add git curl vim fzf ripgrep cmake build-base
else
    die "unsupported package manager. Install git, curl, vim, fzf, ripgrep, cmake and a C++ compiler manually. Sorry ><"
fi

echo "==> Backing up any existing config from ~/.vim or ~/.vimrc"
for path in "$HOME/.vim" "$HOME/.vimrc"; do
    if [ -e "$path" ] || [ -L "$path" ]; then
        mv "$path" "$path.bak-$STAMP"
        echo "    $path -> $path.bak-$STAMP"
    fi
done

echo "==> Cloning bivi from binzakens's master branch"
git clone --recurse-submodules "$REPO" "$HOME/.vim"

if [ ! -f "$HOME/.vim/autoload/plug.vim" ]; then
    echo "==> Downloading vim-plug"
    curl -fLo "$HOME/.vim/autoload/plug.vim" --create-dirs "$PLUG_URL"
fi

echo "==> Installing vim plugins"
vim +'PlugInstall --sync' +qa

echo "Done. Run 'vim' to check whether any error occur."
