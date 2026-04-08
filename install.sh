#!/usr/bin/env bash
# =============================================================================
# Neovim Config Installer
# Supports: Arch Linux (primary), Debian/Ubuntu, Fedora/RHEL, openSUSE
# =============================================================================
set -euo pipefail

# ── Colour helpers ────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

info()    { printf "${BLUE}  --> ${NC}%s\n" "$*"; }
success() { printf "${GREEN}  [ok] ${NC}%s\n" "$*"; }
warn()    { printf "${YELLOW}  [!] ${NC}%s\n" "$*"; }
error()   { printf "${RED}  [err] ${NC}%s\n" "$*" >&2; exit 1; }
header()  { printf "\n${BOLD}==> %s${NC}\n" "$*"; }

# ── Sanity checks ─────────────────────────────────────────────────────────────
if [[ "${EUID}" -eq 0 ]]; then
    error "Do not run this script as root. It will call sudo when needed."
fi

if ! command -v git &>/dev/null; then
    error "git is required to run this installer. Install it first."
fi

# ── Distro detection ──────────────────────────────────────────────────────────
DISTRO=""
DISTRO_LIKE=""

if [[ -f /etc/os-release ]]; then
    # shellcheck source=/dev/null
    source /etc/os-release
    DISTRO="${ID:-unknown}"
    DISTRO_LIKE="${ID_LIKE:-}"
fi

detect_family() {
    case "${DISTRO}" in
        arch | manjaro | endeavouros | garuda | cachyos) echo "arch" ;;
        debian | ubuntu | linuxmint | pop | elementary | kali | zorin) echo "debian" ;;
        fedora | rhel | centos | almalinux | rocky) echo "fedora" ;;
        opensuse* | sles) echo "opensuse" ;;
        *)
            # Fall back to ID_LIKE
            case "${DISTRO_LIKE}" in
                *arch*)    echo "arch"    ;;
                *debian*)  echo "debian"  ;;
                *fedora* | *rhel*) echo "fedora" ;;
                *suse*)    echo "opensuse" ;;
                *)         echo "unknown" ;;
            esac
            ;;
    esac
}

FAMILY="$(detect_family)"

if [[ "${FAMILY}" == "unknown" ]]; then
    warn "Distro '${DISTRO}' not recognised. Attempting Arch-style install."
    FAMILY="arch"
fi

info "Detected distro: ${DISTRO} (family: ${FAMILY})"

# ── Privilege helper ──────────────────────────────────────────────────────────
elevate() { sudo "$@"; }

# ── Package managers ──────────────────────────────────────────────────────────

install_arch() {
    header "Installing packages (pacman)"
    elevate pacman -Syu --needed --noconfirm \
        git curl wget \
        base-devel \
        unzip \
        ripgrep \
        fd \
        nodejs npm \
        python python-pip \
        stylua \
        ruff \
        lazygit \
        tmux \
        xclip xsel

    success "Core packages installed"

    # Optional: offer neovim-nightly from AUR
    if command -v yay &>/dev/null || command -v paru &>/dev/null; then
        local aur
        aur="$(command -v paru || command -v yay)"
        info "AUR helper found: ${aur}"
        info "Installing neovim-nightly-bin and taplo-cli from AUR..."
        "${aur}" -S --needed --noconfirm neovim-nightly-bin taplo-cli 2>/dev/null \
            || warn "AUR packages skipped (neovim-nightly-bin / taplo-cli) — install manually if needed"
    else
        warn "No AUR helper (paru/yay) found. Skipping neovim-nightly-bin."
        warn "To get nightly Neovim on Arch: install paru/yay then run:"
        warn "  paru -S neovim-nightly-bin"
    fi
}

install_debian() {
    header "Installing packages (apt)"
    elevate apt-get update -q
    elevate apt-get install -y \
        git curl wget \
        build-essential \
        unzip \
        ripgrep \
        python3 python3-pip python3-venv \
        nodejs npm \
        tmux \
        xclip xsel

    # fd: packaged as fd-find on Debian/Ubuntu; binary is fdfind
    if apt-cache show fd-find &>/dev/null 2>&1; then
        elevate apt-get install -y fd-find
        # Create the standard `fd` symlink if not already present
        if ! command -v fd &>/dev/null; then
            mkdir -p "${HOME}/.local/bin"
            ln -sf "$(command -v fdfind)" "${HOME}/.local/bin/fd"
            info "Symlinked fdfind -> ~/.local/bin/fd"
        fi
    fi

    success "Core apt packages installed"

    # Neovim: check version; if < 0.12 fall back to AppImage
    install_nvim_debian

    # stylua — not in apt; download binary from GitHub releases
    install_github_binary "JohnnyMorganz/StyLua" "stylua" "stylua-linux-x86_64.zip" "stylua"

    # ruff
    pip3 install --user --quiet ruff 2>/dev/null \
        || warn "pip3 install ruff failed — install manually: pip3 install --user ruff"

    # lazygit
    install_lazygit

    # taplo
    install_github_binary "tamasfe/taplo" "taplo" "taplo-full-linux-x86_64.gz" "taplo" "gz"
}

install_fedora() {
    header "Installing packages (dnf)"
    elevate dnf install -y \
        git curl wget \
        gcc make \
        unzip \
        ripgrep \
        fd-find \
        nodejs npm \
        python3 python3-pip \
        tmux \
        xclip xsel

    # Neovim from official repos (Fedora ships a recent version)
    elevate dnf install -y neovim || install_nvim_appimage

    success "Core dnf packages installed"

    install_github_binary "JohnnyMorganz/StyLua" "stylua" "stylua-linux-x86_64.zip" "stylua"

    pip3 install --user --quiet ruff 2>/dev/null \
        || warn "pip3 install ruff failed — install manually: pip3 install --user ruff"

    install_lazygit

    install_github_binary "tamasfe/taplo" "taplo" "taplo-full-linux-x86_64.gz" "taplo" "gz"
}

install_opensuse() {
    header "Installing packages (zypper)"
    elevate zypper install -y \
        neovim \
        git curl wget \
        gcc make \
        unzip \
        ripgrep \
        fd \
        nodejs npm \
        python3 python3-pip \
        tmux \
        xclip xsel

    success "Core zypper packages installed"

    install_github_binary "JohnnyMorganz/StyLua" "stylua" "stylua-linux-x86_64.zip" "stylua"

    pip3 install --user --quiet ruff 2>/dev/null \
        || warn "pip3 install ruff failed — install manually: pip3 install --user ruff"

    install_lazygit

    install_github_binary "tamasfe/taplo" "taplo" "taplo-full-linux-x86_64.gz" "taplo" "gz"
}

# ── Neovim helpers ────────────────────────────────────────────────────────────

# Minimum required Neovim version (major.minor)
NVIM_MIN_MAJOR=0
NVIM_MIN_MINOR=12

nvim_version_ok() {
    if ! command -v nvim &>/dev/null; then return 1; fi
    local ver major minor
    ver="$(nvim --version | head -1 | grep -oP '\d+\.\d+' | head -1)"
    major="${ver%%.*}"
    minor="${ver##*.}"
    [[ "${major}" -gt "${NVIM_MIN_MAJOR}" ]] || \
        { [[ "${major}" -eq "${NVIM_MIN_MAJOR}" ]] && [[ "${minor}" -ge "${NVIM_MIN_MINOR}" ]]; }
}

install_nvim_appimage() {
    header "Installing Neovim via AppImage"
    local dest="${HOME}/.local/bin/nvim"
    local url="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.appimage"
    mkdir -p "${HOME}/.local/bin"
    info "Downloading Neovim AppImage..."
    curl -fsSL -o "${dest}" "${url}"
    chmod +x "${dest}"
    success "Neovim AppImage installed to ${dest}"
    warn "Ensure ~/.local/bin is in your PATH (add to ~/.bashrc or ~/.zshrc):"
    warn '  export PATH="$HOME/.local/bin:$PATH"'
}

install_nvim_debian() {
    if nvim_version_ok; then
        success "Neovim $(nvim --version | head -1) is already sufficient"
        return
    fi

    warn "System Neovim is missing or too old (need >= ${NVIM_MIN_MAJOR}.${NVIM_MIN_MINOR})"

    # Try Ubuntu/Debian PPA first (Ubuntu only)
    if grep -qi ubuntu /etc/os-release 2>/dev/null; then
        info "Trying neovim-ppa/unstable..."
        if elevate add-apt-repository -y ppa:neovim-ppa/unstable 2>/dev/null; then
            elevate apt-get update -q
            elevate apt-get install -y neovim
            if nvim_version_ok; then
                success "Neovim installed from PPA"
                return
            fi
        fi
    fi

    install_nvim_appimage
}

# ── Generic GitHub release binary installer ──────────────────────────────────
# Usage: install_github_binary <owner/repo> <bin-name> <asset-name> <exe-name-in-archive> [gz]
install_github_binary() {
    local repo="$1" bin_name="$2" asset="$3" exe="$4" fmt="${5:-zip}"
    local dest="${HOME}/.local/bin/${bin_name}"

    if command -v "${bin_name}" &>/dev/null; then
        success "${bin_name} already installed ($(command -v "${bin_name}"))"
        return
    fi

    info "Installing ${bin_name} from GitHub (${repo})..."
    local url
    url="https://github.com/${repo}/releases/latest/download/${asset}"
    local tmp
    tmp="$(mktemp -d)"
    mkdir -p "${HOME}/.local/bin"

    if [[ "${fmt}" == "gz" ]]; then
        curl -fsSL "${url}" | gunzip -c > "${tmp}/${exe}"
    else
        curl -fsSL -o "${tmp}/${asset}" "${url}"
        unzip -q "${tmp}/${asset}" -d "${tmp}"
    fi

    if [[ -f "${tmp}/${exe}" ]]; then
        install -m 0755 "${tmp}/${exe}" "${dest}"
        success "${bin_name} installed to ${dest}"
    else
        warn "Could not find ${exe} in the downloaded archive; install ${bin_name} manually"
    fi

    rm -rf "${tmp}"
}

# ── Lazygit installer ─────────────────────────────────────────────────────────
install_lazygit() {
    if command -v lazygit &>/dev/null; then
        success "lazygit already installed"
        return
    fi

    info "Installing lazygit from GitHub releases..."
    local tmp url tarball version
    tmp="$(mktemp -d)"
    # Get latest version tag
    version="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest \
        | grep '"tag_name"' | grep -oP 'v[\d.]+')"
    tarball="lazygit_${version#v}_Linux_x86_64.tar.gz"
    url="https://github.com/jesseduffield/lazygit/releases/latest/download/${tarball}"

    curl -fsSL -o "${tmp}/${tarball}" "${url}"
    tar -xzf "${tmp}/${tarball}" -C "${tmp}"
    mkdir -p "${HOME}/.local/bin"
    install -m 0755 "${tmp}/lazygit" "${HOME}/.local/bin/lazygit"
    rm -rf "${tmp}"
    success "lazygit installed to ~/.local/bin/lazygit"
}

# ── Rustup (for rustfmt + cargo-based tools) ──────────────────────────────────
install_rustup() {
    if command -v rustfmt &>/dev/null; then
        success "rustfmt already available"
        return
    fi

    if command -v rustup &>/dev/null; then
        info "rustup found; ensuring stable toolchain and rustfmt..."
        rustup component add rustfmt 2>/dev/null || true
        return
    fi

    info "Installing rustup (needed for rustfmt)..."
    curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path \
        --default-toolchain stable --component rustfmt
    # shellcheck source=/dev/null
    source "${HOME}/.cargo/env" 2>/dev/null || true
    success "rustup + rustfmt installed"
    warn "Add Cargo to your PATH if not already present:"
    warn '  source "$HOME/.cargo/env"   # or add to ~/.bashrc / ~/.zshrc'
}

# ── Config installation ───────────────────────────────────────────────────────
REPO_URL="https://github.com/winder/nvw.git"   # adjust if your remote differs
NVIM_CONFIG_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/nvim"

install_config() {
    header "Installing Neovim config"

    if [[ -d "${NVIM_CONFIG_DIR}" ]]; then
        local backup="${NVIM_CONFIG_DIR}.bak.$(date +%s)"
        warn "Existing config found at ${NVIM_CONFIG_DIR}"
        info  "Backing up to ${backup}..."
        mv "${NVIM_CONFIG_DIR}" "${backup}"
        success "Backup created: ${backup}"
    fi

    # If we're running from inside the cloned repo, symlink instead of cloning
    local script_dir
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    if [[ -f "${script_dir}/init.lua" ]]; then
        info "Detected run-from-repo; symlinking ${script_dir} -> ${NVIM_CONFIG_DIR}"
        ln -sf "${script_dir}" "${NVIM_CONFIG_DIR}"
        success "Symlinked repo to ${NVIM_CONFIG_DIR}"
    else
        info "Cloning config from ${REPO_URL}..."
        git clone --depth=1 "${REPO_URL}" "${NVIM_CONFIG_DIR}"
        success "Config cloned to ${NVIM_CONFIG_DIR}"
    fi
}

ensure_undodir() {
    local undodir="${HOME}/.cache/nvim/undodir"
    mkdir -p "${undodir}"
    success "Undo directory ensured: ${undodir}"
}

ensure_local_bin_in_path() {
    local local_bin="${HOME}/.local/bin"
    if [[ ":${PATH}:" != *":${local_bin}:"* ]]; then
        warn "~/.local/bin is not in your PATH."
        warn "Add the following to your ~/.bashrc or ~/.zshrc:"
        warn '  export PATH="$HOME/.local/bin:$PATH"'
    fi
}

# ── Main ──────────────────────────────────────────────────────────────────────
main() {
    printf "\n${BOLD}Neovim Config Installer${NC}\n"
    printf "Distro: %s | Family: %s\n\n" "${DISTRO}" "${FAMILY}"

    # 1. Install distro packages
    case "${FAMILY}" in
        arch)    install_arch    ;;
        debian)  install_debian  ;;
        fedora)  install_fedora  ;;
        opensuse) install_opensuse ;;
    esac

    # 2. Rustup / rustfmt (cross-distro; needed by conform rustfmt formatter)
    install_rustup

    # 3. Clone / link config
    install_config

    # 4. Undo directory
    ensure_undodir

    # 5. PATH reminder
    ensure_local_bin_in_path

    # ── Post-install notes ────────────────────────────────────────────────────
    header "Done"
    printf "\n"
    success "All done! Next steps:\n"
    cat <<'EOF'

  1. Launch Neovim:
       nvim

     On first launch lazy.nvim will auto-install all plugins.

  2. LSP servers are auto-installed by Mason on the first file open.
     Servers installed via Mason: lua_ls, basedpyright, rust-analyzer,
     ts_ls, bash-language-server, yaml-language-server, zls.

  3. Some LSP servers require system toolchains (not managed by Mason):
       gopls  -> install Go:   https://go.dev/doc/install
       nixd   -> install Nix:  https://nixos.org/download
       qmlls  -> install Qt SDK

  4. Authenticate GitHub Copilot inside Neovim:
       :Copilot auth

  5. If ~/.local/bin was added to PATH, restart your shell (or source your
     profile) before launching nvim so all tools are visible.

EOF
}

main "$@"
