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

# skip installed cache
cache_dir="$parent_dir/.cache"
installed_cache="$cache_dir/installed_packages"

# log directory
log_dir="$parent_dir/Logs"
log="$log_dir/fonts-$(date +%d-%m-%y).log"

if [[ -f "$log" ]]; then
    errors=$(grep "ERROR" "$log")
    last_installed=$(grep "jetbrains-mono-fonts" "$log" | awk {'print $2'})
    if [[ -z "$errors" && "$last_installed" == "DONE" ]]; then
        msg skp "Skipping this script. No need to run it again..."
        sleep 1
        exit 0
    fi
else
    mkdir -p "$log_dir"
    touch "$log"
fi

# installable fonts will be here
fonts=(
    fontawesome-fonts-all
    google-noto-sans-cjk-fonts
    google-noto-color-emoji-fonts
    google-noto-emoji-fonts
    jetbrains-mono-fonts
)

# checking already installed packages 
for skipable in "${fonts[@]}"; do
    skip_installed "$skipable"
done

to_install=($(printf "%s\n" "${fonts[@]}" | grep -vxFf "$installed_cache"))

printf "\n\n"

for font in "${to_install[@]}"; do
  install_package "$font"

    if rpm -q "$font" &> /dev/null; then
        echo "[ DONE ] - $font was installed successfully" >> "$log"
    else
        echo "[ ERROR ] - Failed to install $font" >> "$log"
    fi
done

# installing JetBrainsMono Nerd Font
if [ ! -d ~/.local/share/fonts/JetBrainsMonoNerd ]; then
    DOWNLOAD_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz"
    jb_archive="$cache_dir/JetBrainsMono.tar.xz"
    mkdir -p "$cache_dir"
    MAX_ATTEMPTS=3
    for ((ATTEMPT = 1; ATTEMPT <= MAX_ATTEMPTS; ATTEMPT++)); do
        curl -fL --retry 3 --retry-delay 2 --connect-timeout 15 "$DOWNLOAD_URL" -o "$jb_archive" && break
        msg att "Download attempt $ATTEMPT failed. Retrying in 2 seconds..."
        sleep 2
    done
    if [[ -f "$jb_archive" && -s "$jb_archive" ]]; then
        mkdir -p ~/.local/share/fonts/JetBrainsMonoNerd
        tar -xJkf "$jb_archive" -C ~/.local/share/fonts/JetBrainsMonoNerd 2>/dev/null || true
    fi
else 
    msg skp "Skipping installing JetBrainsMonoNerd, font was already there..."
fi

# installing Cascadia Code Nerd Font
if [ ! -d ~/.local/share/fonts/CascadiaCode ]; then
    DOWNLOAD_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/CascadiaCode.tar.xz"
    cc_archive="$cache_dir/CascadiaCode.tar.xz"
    mkdir -p "$cache_dir"
    MAX_ATTEMPTS=3
    for ((ATTEMPT = 1; ATTEMPT <= MAX_ATTEMPTS; ATTEMPT++)); do
        curl -fL --retry 3 --retry-delay 2 --connect-timeout 15 "$DOWNLOAD_URL" -o "$cc_archive" && break
        msg att "Download attempt $ATTEMPT failed. Retrying in 2 seconds..."
        sleep 2
    done
    if [[ -f "$cc_archive" && -s "$cc_archive" ]]; then
        mkdir -p ~/.local/share/fonts/CascadiaCode
        tar -xJkf "$cc_archive" -C ~/.local/share/fonts/CascadiaCode 2>/dev/null || true
    fi
else 
    msg skp "Skipping installing Cascadia Code, font was already there..."
fi


# Update font cache and log the output
sudo fc-cache -fv &> /dev/null

# clean up 
rm -f "$cache_dir/JetBrainsMono.tar.xz" "$cache_dir/CascadiaCode.tar.xz" JetBrainsMono.tar.xz CascadiaCode.tar.xz 2>/dev/null || true

sleep 1 && clear
