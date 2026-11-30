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

dir="$(dirname "$(realpath "$0")")"
parent_dir="$(dirname "$dir")"
cache_dir="$parent_dir/.cache"
installed_cache="$cache_dir/installed_packages"
source "$parent_dir/interaction_fn.sh"


###------ Startup ------###


# skip already insalled packages
_rpm_qa_names=""
skip_installed() {

    [[ ! -f "$installed_cache" ]] && touch "$installed_cache"
    if [[ -z "$_rpm_qa_names" ]]; then
        _rpm_qa_names="$(rpm -qa --queryformat '%{NAME}\n' 2>/dev/null || true)"
    fi

    if grep -Fxq "$1" <<< "$_rpm_qa_names" || rpm -q --whatprovides "$1" &> /dev/null || command -v "$1" &> /dev/null; then
        msg skp "$1 is already installed. Skipping..."
        if ! grep -qx "$1" "$installed_cache"; then
            echo "$1" >> "$installed_cache"
        fi
    fi
}

# package installation function..
install_package() {

    msg act "Installing $1..."
    sudo dnf install -y --setopt=retries=10 --setopt=timeout=20 "$1"
    
    if rpm -q "$1" &> /dev/null || rpm -q --whatprovides "$1" &> /dev/null || command -v "$1" &> /dev/null; then
        msg dn "$1 was installed successfully!"
    else
        msg err "$1 failed to install. Maybe there was an issue..."
    fi
}
