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
installed_cache="$parent_dir/.cache/installed_packages"

if [[ ! -f "$log" ]]; then
    mkdir -p "$log_dir"
    touch "$log"
fi

aur_helper=$(command -v yay || command -v paru) # find the aur helper

checkup=(
    quickshell
    awww
    btop
    cava
    cliphist
    curl
    fastfetch
    ffmpeg
    ffmpegthumbnailer
    ffmpegthumbs
    mpvpaper
    grimblast-git
    partitionmanager
    hyprland
    hyprlock
    hypridle
    hyprcursor
    hyprsunset
    imagemagick
    jq
    kitty
    kvantum
    kvantum-qt5
    libnotify
    network-manager-applet
    networkmanager
    nodejs
    npm
    ntfs-3g
    nwg-look
    nvtop
    os-prober
    pacman-contrib
    pamixer
    pavucontrol
    parallel
    pciutils
    playerctl
    power-profiles-daemon
    python-pillow
    python-requests
    python-gobject
    python-dbus
    python-psutil
    python-numpy
    python-opencv
    python-onnxruntime
    pyprland
    qt5ct
    qt5-svg
    qt6ct-kde
    qt6-svg
    qt6-5compat
    qt6-declarative
    qt6-imageformats
    qt6-multimedia
    qt6-shadertools
    qt5-graphicaleffects
    qt5-quickcontrols2
    ripgrep
    satty
    sddm
    ark
    crudini
    dolphin
    gwenview
    okular
    unzip
    wget
    wf-recorder
    wl-clipboard
    wtype
    xorg-xrandr
    yazi
    yt-dlp
    zip
)


# checking already installed packages 
for skipable in "${checkup[@]}"; do
    skip_installed "$skipable" &> /dev/null
done

to_install=($(printf "%s\n" "${checkup[@]}" | grep -vxFf "$installed_cache"))

printf "\n\n"

# Verifying and installing any remaining packages
for final_check in "${to_install[@]}"; do
    msg act "Resolving missing package: $final_check..."
    "$aur_helper" -S --needed --noconfirm "$final_check" &> /dev/null

    if sudo pacman -Q "$final_check" &> /dev/null; then
        msg dn "Package $final_check installed successfully."
        echo "[ DONE ] - $final_check installed successfully." >> "$log"
    else
        msg err "Failed to install $final_check (see $log)"
        echo "[ ERROR ] - Failed to install $final_check" >> "$log"
    fi
done

sleep 1 && clear
