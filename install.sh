#!/usr/bin/env bash

#### Advanced Hyprland Installation Script by ####
#### Shell Ninja ( https://github.com/shell-ninja ) ####

# ----------------- Color definitions
red="\e[1;38;2;247;118;142m"
green="\e[1;38;2;166;227;161m"
yellow="\e[1;38;2;224;175;104m"
blue="\e[1;38;2;122;162;247m"
cyan="\e[1;38;2;125;207;255m"
purple="\e[1;38;2;189;147;249m"   # Electric neon purple
lavender="\e[1;38;2;203;166;247m" # Soft lavender
muted="\e[38;2;108;112;134m"
bold="\e[1m"
end="\e[0m"

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
log_dir="$dir/Logs"
mkdir -p "$log_dir"
log="$log_dir/install-$(date +%d-%m-%y).log"

clear
printf "\n"
printf "  ${purple}${bold}█░█ █▄█ █▀█ █▀█ █▀▀ █▀█ █▄░█ █▀▀${end}\n"
printf "  ${lavender}${bold}█▀█ ░█░ █▀▀ █▀▄ █▄▄ █▄█ █░▀█ █▀░${end}\n"
printf "          ${muted}hyprland rice installer (quickshell edition)${end}\n\n"

# ----------------- Fallback CLI & Helper Functions ----------------- #
if [[ -f "$dir/interaction_fn.sh" ]]; then
    source "$dir/interaction_fn.sh"
else
    printf "${red}Error:${end} interaction_fn.sh not found in %s\n" "$dir" >&2
    exit 1
fi

show_distro_message() {
    local id_lower="${ID,,}"
    local like_lower="${ID_LIKE,,}"
    local quip=""

    case "$id_lower" in
        arch|archarm)
            quip="Oh! so you use Arch BTW..."
            ;;
        cachyos)
            quip="CachyOS detected! Arch BTW, just compiled with extra espresso."
            ;;
        endeavouros)
            quip="EndeavourOS! Basically Arch BTW, except you survived the installer."
            ;;
        garuda)
            quip="Garuda Linux! Maximum neon — Arch BTW with extra RGB."
            ;;
        manjaro)
            quip="Manjaro! Holding back Arch packages for two weeks to build suspense..."
            ;;
        fedora)
            quip="Fedora! Living 6 months in the future while pretending it's totally stable."
            ;;
        nobara)
            quip="Nobara! Because regular Fedora wasn't spicy enough for gaming."
            ;;
        bazzite|ultramarine)
            quip="Fedora atomic vibes! Don't worry, we won't break your ostree (hopefully)."
            ;;
        opensuse-tumbleweed)
            quip="openSUSE Tumbleweed! Rolling hard with Btrfs snapshots because you have trust issues."
            ;;
        opensuse*)
            quip="openSUSE! Release the green chameleon — YaST is silently judging us."
            ;;
        ubuntu)
            quip="Ubuntu! Relax — we promise not to install any Snaps today."
            ;;
        debian)
            quip="Debian! Your packages were carved in stone tablets, let's modernize this desktop."
            ;;
        linuxmint)
            quip="Linux Mint! Leaving Cinnamon's cozy blanket for tiling Wayland chaos..."
            ;;
        pop)
            quip="Pop!_OS! Sneaking away from COSMIC for a little Hyprland field trip, huh?"
            ;;
        kali)
            quip="Kali Linux?! Wait... are you installing a rice or hacking your own WM?"
            ;;
        zorin)
            quip="Zorin OS! Bold move jumping from smooth newbie mode straight to Hyprland."
            ;;
        *)
            if [[ "$like_lower" == *"arch"* ]]; then
                quip="Oh! so you use Arch BTW... (close enough to flex anyway)."
            elif [[ "$like_lower" == *"fedora"* || "$like_lower" == *"rhel"* ]]; then
                quip="Red Hat family detected! Enterprise taste meets Wayland chaos."
            elif [[ "$like_lower" == *"suse"* ]]; then
                quip="Gecko power detected! Rolling cleanly into Hyprland..."
            elif [[ "$like_lower" == *"debian"* || "$like_lower" == *"ubuntu"* ]]; then
                quip="Debian/Ubuntu crew! Turning apt-get into pure Wayland eye-candy..."
            else
                quip="Exotic Linux distro detected! Respect — let's rice it anyway."
            fi
            ;;
    esac

    printf "  ${lavender}✦${end} ${yellow}${bold}%s${end}\n\n" "$quip"
}

if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    show_distro_message
    msg act "Preparing repositories for ${cyan}${NAME:-Linux}${end}..." && sleep 1
else
    msg act "Preparing repositories..." && sleep 1
fi

run_script() {
    local script="$1"
    if [[ ! -f "$script" ]]; then
        msg err "Script not found: $script"
        echo "[ ERROR ] Script not found: $script" >> "$log"
        return 1
    fi

    [[ ! -x "$script" ]] && chmod +x "$script"
    "$script" 2>&1 | tee -a >(sed -r 's/\x1B\[[0-9;?]*[a-zA-Z]//g' >> "$log")
    local exit_code="${PIPESTATUS[0]}"
    return "$exit_code"
}

check_pkgman() {
    if command -v pacman &> /dev/null; then
        pkgman="pacman"
    elif command -v dnf &> /dev/null; then
        pkgman="dnf"
    elif command -v zypper &> /dev/null; then
        pkgman="zypper"
    elif command -v apt-get &> /dev/null; then
        pkgman="apt"
    else
        fn_exit "Unsupported package manager. Hyprconf installer supports pacman, dnf, zypper, and apt."
    fi

    scripts_dir="$dir/${pkgman}-scripts"
}

check_pkgman

printf "  ${cyan}✦${end} ${bold}Initializing prerequisites...${end}\n\n"

# Only keep lightweight tools required before the TUI / package installers run
# (git, unzip, wget, base-devel, etc. are installed later in the pipeline if needed)
if [[ "$pkgman" == "apt" ]]; then
    packages=(curl python3)
else
    packages=(curl gum python3)
fi

has_pkg() {
    local pkg="$1"
    case "$pkgman" in
        pacman) pacman -Q "$pkg" &> /dev/null ;;
        zypper) command -v "$pkg" &> /dev/null || rpm -q "$pkg" &> /dev/null ;;
        dnf)    command -v "$pkg" &> /dev/null || rpm -q "$pkg" &> /dev/null ;;
        apt)    command -v "$pkg" &> /dev/null || dpkg -s "$pkg" &> /dev/null ;;
    esac
}

apt_updated=false
for pkg in "${packages[@]}"; do
    if has_pkg "$pkg"; then
        printf "  ${muted}· [SKIP] %s is already installed${end}\n" "$pkg"
    else
        printf "  ${purple}→${end} Installing %s...\n" "$pkg"
        case "$pkgman" in
            pacman)
                sudo pacman -S --needed --noconfirm "$pkg" &> /dev/null
                ;;
            zypper)
                sudo zypper in -y "$pkg" &> /dev/null
                ;;
            dnf)
                sudo dnf install -y "$pkg" &> /dev/null
                ;;
            apt)
                if [[ "$apt_updated" != "true" ]]; then
                    sudo apt-get update -y &> /dev/null || true
                    apt_updated=true
                fi
                sudo apt-get install -y "$pkg" &> /dev/null
                ;;
        esac
        if has_pkg "$pkg"; then
            printf "  ${green}✓${end} Successfully installed ${green}%s${end}\n" "$pkg"
        fi
    fi
done

sleep 1

# ----------------- Execute 00-repo.sh before TUI ----------------- #

if [[ "$pkgman" == "pacman" ]]; then
    aur=$(command -v yay 2>/dev/null || command -v paru 2>/dev/null)
    if [[ -n "$aur" ]]; then
        msg dn "AUR helper '$(basename "$aur")' located."
        echo "$(basename "$aur")" > "$aur_cache"
        sleep 0.5
    else
        msg ask "Which AUR helper would you like to install?"
        if command -v gum &> /dev/null; then
            choice=$(gum choose \
                --cursor.foreground "#bd93f9" \
                --item.foreground "#c0caf5" \
                --selected.foreground "#a6e3a1" \
                "yay-git" "yay" "paru-git" "paru" "Skip"
            )
        else
            printf "    1) yay-git\n    2) yay\n    3) paru-git\n    4) paru\n    5) Skip\n"
            read -r -p "  Enter choice [1-5]: " aur_idx
            case "$aur_idx" in
                2) choice="yay" ;;
                3) choice="paru-git" ;;
                4) choice="paru" ;;
                5) choice="Skip" ;;
                *) choice="yay-git" ;;
            esac
        fi
        echo "${choice:-yay-git}" > "$aur_cache"
        sleep 0.5
        if ! run_script "$scripts_dir/00-repo.sh"; then
            msg err "Failed to install AUR helper."
            fn_exit "Prerequisite installation failed"
        fi
    fi
else
    if ! run_script "$scripts_dir/00-repo.sh"; then
        msg err "Failed to configure package repositories."
        fn_exit "Repository update failed"
    fi
fi


tui_script="$dir/tui_installer.py"

chmod +x "$dir"/*-scripts/*.sh "$dir"/common/*.sh "$tui_script" 2>/dev/null || true

if [[ -f "$tui_script" ]]; then
    exec python3 "$tui_script" "$@"
else
    printf "  ${red}✗ [ERROR]${end} TUI installer not found: %s\n" "$tui_script" >&2
    exit 1
fi