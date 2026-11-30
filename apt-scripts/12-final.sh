#!/usr/bin/env bash

#### Advanced Hyprland Installation Script by ####
#### Shell Ninja ( https://github.com/shell-ninja ) ####

# color definition
red="\e[1;31m"
green="\e[1;32m"
yellow="\e[1;33m"
blue="\e[1;34m"
magenta="\e[1;1;35m"
cyan="\e[1;36m"
orange="\e[1;38;5;214m"
end="\e[1;0m"

###------ Startup ------###

# install script dir
dir="$(dirname "$(realpath "$0")")"
source "$dir/1-global_script.sh"

parent_dir="$(dirname "$dir")"
source "$parent_dir/interaction_fn.sh"

# log directory
log_dir="$parent_dir/Logs"
log="$log_dir/final_checkup-$(date +%d-%m-%y).log"

# skip installed cache
cache_dir="$parent_dir/.cache"
installed_cache="$cache_dir/installed_packages"

if [[ ! -f "$log" ]]; then
    mkdir -p "$log_dir"
    touch "$log"
fi

checkup=(
    quickshell
    hyprland
    hyprlock
    hypridle
    hyprland-guiutils
    hyprcursor-util
    hyprsunset
    pypr
    curl
    fastfetch
    ffmpeg
    ffmpegthumbnailer
    git
    grim
    imagemagick
    jq
    kitty
    qt5-style-kvantum
    libx11-dev
    libxext-dev
    make
    network-manager-gnome
    network-manager
    neovim
    nvtop
    pamixer
    playerctl
    pciutils
    pavucontrol
    pipewire-alsa
    pipewire-bin
    pipewire-pulse
    power-profiles-daemon
    pulseaudio-utils
    python3-requests
    python3-dev
    python3-gi
    python3-pip
    python3-pil
    python3-pyquery
    python3-dbus
    python3-psutil
    python3-numpy
    python3-opencv
    python3-onnxruntime
    qt5ct
    qt6ct
    libqt6svg6
    libqt6multimedia6
    qml6-module-qtquick
    qml6-module-qtquick-controls
    qml6-module-qtquick-layouts
    qml6-module-qt5compat
    qt6-declarative-dev
    qt6-shader-baker
    ripgrep
    satty
    slurp
    tar
    unzip
    wget
    wf-recorder
    wl-clipboard
    wtype
    xdg-utils
    yt-dlp
    btop
    cava
    cliphist
    gnome-disk-utility
    libnotify-bin
    parallel
    mpv
    mpv-mpris
    nwg-look
    crudini
    thunar
    thunar-archive-plugin
    file-roller
    fonts-font-awesome
    fonts-noto-cjk
    fonts-noto-color-emoji
    fonts-noto-core
    fonts-jetbrains-mono
    qml-module-qtgraphicaleffects
    qml-module-qtquick-controls2
    sddm
    xdg-desktop-portal-hyprland
)


# checking already installed packages 
for skipable in "${checkup[@]}"; do
    skip_installed "$skipable" &> /dev/null
done

to_install=($(printf "%s\n" "${checkup[@]}" | grep -vxFf "$installed_cache"))

printf "\n\n"

# Verifying and installing any remaining packages
for _pkgs in "${to_install[@]}"; do
    msg act "Resolving missing package: $_pkgs..."
    sudo apt-get install -y "$_pkgs"

    if dpkg -s "$_pkgs" &> /dev/null; then
        msg dn "Package $_pkgs installed successfully."
        echo "[ DONE ] - $_pkgs was installed successfully!" >> "$log"
    else
        msg err "Failed to install $_pkgs (see $log)"
        echo "[ ERROR ] - Failed to install $_pkgs" >> "$log"
    fi
done

# checking if swww is installed
if ! command -v swww &> /dev/null; then
    "$dir/3.1-swww.sh"
fi

sleep 1 && clear
