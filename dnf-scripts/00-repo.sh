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
purple="\e[1;38;2;189;147;249m"  # Electric neon purple
end="\e[1;0m"

###------ Startup ------###

# install script dir
dir="$(dirname "$(realpath "$0")")"
source "$dir/1-global_script.sh"

# log directory
parent_dir="$(dirname "$dir")"
source "$parent_dir/interaction_fn.sh"

# log dir
log_dir="$parent_dir/Logs"
log="$log_dir/copr-$(date +%d-%m-%y).log"

# checking if the script already ran
if [[ -f "$log" ]]; then
    error=$(grep "ERROR" "$log")
    if [[ -z "$error" ]]; then
        msg skp "Skipping this script. No need to run it again..."
        sleep 0.5
        exit 0
    fi
else
    mkdir -p "$log_dir"
    touch "$log"
fi


# List of COPR repositories to be added and enabled
copr_repos=(
    sdegler/hyprland
    tofik/nwg-shell
    alternateved/eza
    alebastr/sway-extras
    scottames/awww
    atim/starship
    lihaohong/yazi
    errornointernet/quickshell
)

# Optimize DNF mirror speed & timeout resilience against slow/dead mirrors
if [[ -f /etc/dnf/dnf.conf ]]; then
    grep -q "^fastestmirror=" /etc/dnf/dnf.conf || echo "fastestmirror=True" | sudo tee -a /etc/dnf/dnf.conf >/dev/null
    grep -q "^max_parallel_downloads=" /etc/dnf/dnf.conf || echo "max_parallel_downloads=10" | sudo tee -a /etc/dnf/dnf.conf >/dev/null
    grep -q "^timeout=" /etc/dnf/dnf.conf || echo "timeout=20" | sudo tee -a /etc/dnf/dnf.conf >/dev/null
    grep -q "^retries=" /etc/dnf/dnf.conf || echo "retries=10" | sudo tee -a /etc/dnf/dnf.conf >/dev/null
fi

# enabling 3rd party repo (RPM Fusion Free & Nonfree)
fedora_ver=$(rpm -E %fedora)
install_package "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${fedora_ver}.noarch.rpm" 2>&1 | tee -a "$log"
install_package "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${fedora_ver}.noarch.rpm" 2>&1 | tee -a "$log"


# Enable COPR Repositories 
for repo in "${copr_repos[@]}";do 
  msg act "Enabling copr repo: '$repo'"
  sudo dnf copr enable -y "$repo" 2>&1 | tee -a "$log" &> /dev/null || true
done

# Run a full update
msg act "Running a full system update..."
sudo dnf clean all 2>&1 | tee -a "$log" &> /dev/null
sudo dnf update -y

sleep 1 && clear

