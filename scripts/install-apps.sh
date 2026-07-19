#!/usr/bin/env bash
#
# install-apps.sh - Bulk app installer for Linux
# Auto-detects the distro's package manager (apt / dnf / pacman / zypper)
# and falls back to flatpak for the apps listed under FLATPAK_APPS.
#
# HOW TO USE
#   1. Edit the two lists below.
#   2. chmod +x install-apps.sh
#   3. ./install-apps.sh
#
# Package names differ between distros. NATIVE_APPS uses the most common names;
# adjust if your distro calls a package something else (e.g. search with:
#   apt-cache search NAME   /   dnf search NAME   /   pacman -Ss NAME )

set -u

# ============================================================
#  EDIT THESE LISTS
# ============================================================
# Installed via the system package manager:
NATIVE_APPS=(
    git
    curl
    wget
    vlc
    firefox
    gimp
    htop
    build-essential   # on dnf/pacman this line is auto-skipped if unavailable
)

# Installed via Flatpak (from Flathub) - use the full app ID:
FLATPAK_APPS=(
    com.google.Chrome
    com.visualstudio.code
    com.spotify.Client
)
# ============================================================

GREEN='\033[0;32m'; RED='\033[0;31m'; CYAN='\033[0;36m'; GRAY='\033[0;90m'; NC='\033[0m'

echo -e "\n${CYAN}=== Bulk App Installer (Linux) ===${NC}\n"

# --- Detect package manager ---
if   command -v apt-get  >/dev/null 2>&1; then PM=apt
elif command -v dnf      >/dev/null 2>&1; then PM=dnf
elif command -v pacman   >/dev/null 2>&1; then PM=pacman
elif command -v zypper   >/dev/null 2>&1; then PM=zypper
else
    echo -e "${RED}No supported package manager found (apt/dnf/pacman/zypper).${NC}"
    exit 1
fi
echo -e "Detected package manager: ${GREEN}${PM}${NC}\n"

# --- Need sudo for system installs ---
SUDO=""
if [ "$(id -u)" -ne 0 ]; then SUDO="sudo"; fi

install_native() {
    local pkg="$1"
    case "$PM" in
        apt)    $SUDO apt-get install -y "$pkg" ;;
        dnf)    $SUDO dnf install -y "$pkg" ;;
        pacman) $SUDO pacman -S --noconfirm --needed "$pkg" ;;
        zypper) $SUDO zypper install -y "$pkg" ;;
    esac
}

# --- Refresh package lists ---
echo -e "${CYAN}Updating package lists...${NC}"
case "$PM" in
    apt)    $SUDO apt-get update ;;
    dnf)    $SUDO dnf check-update || true ;;
    pacman) $SUDO pacman -Sy ;;
    zypper) $SUDO zypper refresh ;;
esac
echo

succeeded=(); failed=()

# --- Native apps ---
for app in "${NATIVE_APPS[@]}"; do
    echo -e "${NC}Installing (native): $app ..."
    if install_native "$app"; then
        echo -e "   ${GREEN}OK${NC}\n"; succeeded+=("$app")
    else
        echo -e "   ${RED}FAILED / not available${NC}\n"; failed+=("$app")
    fi
done

# --- Flatpak apps ---
if [ "${#FLATPAK_APPS[@]}" -gt 0 ]; then
    if ! command -v flatpak >/dev/null 2>&1; then
        echo -e "${CYAN}Installing flatpak...${NC}"
        install_native flatpak
    fi
    if command -v flatpak >/dev/null 2>&1; then
        flatpak remote-add --if-not-exists flathub \
            https://flathub.org/repo/flathub.flatpakrepo 2>/dev/null || true
        for app in "${FLATPAK_APPS[@]}"; do
            echo -e "${NC}Installing (flatpak): $app ..."
            if $SUDO flatpak install -y flathub "$app"; then
                echo -e "   ${GREEN}OK${NC}\n"; succeeded+=("$app")
            else
                echo -e "   ${RED}FAILED${NC}\n"; failed+=("$app")
            fi
        done
    else
        echo -e "${RED}Could not install flatpak; skipping flatpak apps.${NC}\n"
        for app in "${FLATPAK_APPS[@]}"; do failed+=("$app"); done
    fi
fi

# --- Summary ---
echo -e "${CYAN}=== Done ===${NC}"
echo -e "${GREEN}Installed/OK : ${#succeeded[@]}${NC}"
if [ "${#failed[@]}" -gt 0 ]; then
    echo -e "${RED}Failed       : ${#failed[@]}${NC}"
    for a in "${failed[@]}"; do echo -e "${RED}   - $a${NC}"; done
fi
