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

parent_dir="$(dirname "$dir")"
source "$parent_dir/interaction_fn.sh"

# log directory
log_dir="$parent_dir/Logs"
log="$log_dir/openbangla-$(date +%d-%m-%y).log"

# skip installed cache
cache_dir="$parent_dir/.cache"
installed_cache="$cache_dir/installed_packages"

mkdir -p "$log_dir" "$cache_dir"
touch "$log"

# Core Fcitx5 runtime packages
fcitx_pkgs=(
    fcitx5
    fcitx5-configtool
    fcitx5-qt5
    fcitx5-qt6
    fcitx5-gtk
)

msg act "Checking Fcitx5 packages..."
for pkg in "${fcitx_pkgs[@]}"; do
    skip_installed "$pkg"
done

to_install=($(printf "%s\n" "${fcitx_pkgs[@]}" | grep -vxFf "$installed_cache"))
if [[ ${#to_install[@]} -gt 0 ]]; then
    for pkg in "${to_install[@]}"; do
        install_package "$pkg" 2>&1 | tee -a "$log"
    done
fi

has_fcitx5_openbangla() {
    [[ -f /usr/lib64/fcitx5/openbangla.so || -f /usr/lib/fcitx5/openbangla.so || -f /usr/share/fcitx5/addon/openbangla.conf ]]
}

# Skip if Fcitx5 OpenBangla addon is already installed
if has_fcitx5_openbangla; then
    msg skp "OpenBangla Keyboard (Fcitx5) is already installed."
    echo "[ DONE ] - OpenBangla Keyboard already installed." >> "$log"
    sleep 1 && clear
    exit 0
fi

# Fast-path: attempt COPR fcitx5-openbangla if available
msg act "Checking OpenBangla Keyboard COPR availability..."
if sudo dnf copr enable -y badshah/openbangla-keyboard 2>&1 | tee -a "$log" >/dev/null; then
    sudo dnf install -y --setopt=retries=10 --setopt=timeout=20 fcitx5-openbangla 2>&1 | tee -a "$log" || true
fi

if has_fcitx5_openbangla; then
    msg dn "OpenBangla Keyboard and Fcitx5 installed via COPR!"
    echo "[ DONE ] - OpenBangla Keyboard and Fcitx5 installed successfully!" >> "$log"
    sleep 1 && clear
    exit 0
fi

# Fallback: Build from source cleanly on newer Fedora releases
openbangla_build_pkgs=(
    gcc
    gcc-c++
    make
    pkgconf-pkg-config
    rust
    cargo
    cmake
    qt5-qtbase-devel
    qt5-qtdeclarative-devel
    libzstd-devel
    fcitx5-devel
    git
)

msg act "Installing OpenBangla Keyboard build dependencies..."
for pkg in "${openbangla_build_pkgs[@]}"; do
    skip_installed "$pkg"
done

build_to_install=($(printf "%s\n" "${openbangla_build_pkgs[@]}" | grep -vxFf "$installed_cache"))
if [[ ${#build_to_install[@]} -gt 0 ]]; then
    for pkg in "${build_to_install[@]}"; do
        install_package "$pkg" 2>&1 | tee -a "$log"
    done
fi

msg act "Building OpenBangla Keyboard from source (develop branch)..."

build_dir="$cache_dir/openbangla-keyboard"
rm -rf "$build_dir"

export CARGO_NET_RETRY=5
export CARGO_HTTP_TIMEOUT=60

git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone --recursive https://github.com/OpenBangla/OpenBangla-Keyboard.git "$build_dir" 2>&1 | tee -a "$log" || {
    msg err "Could not clone OpenBangla Keyboard repository"
    echo "[ ERROR ] - Could not clone OpenBangla Keyboard repository" >> "$log"
    exit 1
}

cd "$build_dir" || {
    msg err "Unable to change directory to $build_dir"
    exit 1
}

git checkout develop 2>&1 | tee -a "$log" || {
    msg err "Unable to checkout develop branch"
    echo "[ ERROR ] - Unable to checkout develop branch" >> "$log"
    exit 1
}

git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 submodule update --init --recursive 2>&1 | tee -a "$log" || {
    msg err "Unable to update git submodules"
    echo "[ ERROR ] - Unable to update git submodules" >> "$log"
    exit 1
}

mkdir -p build && cd build || {
    msg err "Unable to create and change to build directory"
    exit 1
}

cmake_args=(
    -DCMAKE_EXPERIMENTAL_RUST=3cc9b32c-47d3-4056-8953-d74e69fc0d6c
    -DENABLE_IBUS=OFF
    -DENABLE_FCITX=ON
    -DCMAKE_INSTALL_PREFIX="/usr"
)
[[ -d /usr/lib64 ]] && cmake_args+=(-DCMAKE_LIBRARY_PATH="/usr/lib64")

cmake .. "${cmake_args[@]}" 2>&1 | tee -a "$log" || {
    msg err "CMake configuration failed for OpenBangla Keyboard"
    echo "[ ERROR ] - CMake configuration failed" >> "$log"
    exit 1
}

make -j"$(nproc 2>/dev/null || getconf _NPROCESSORS_CONF || echo 2)" 2>&1 | tee -a "$log" || {
    msg err "Build failed for OpenBangla Keyboard"
    echo "[ ERROR ] - Build failed" >> "$log"
    exit 1
}

sudo make install 2>&1 | tee -a "$log" || {
    msg err "Installation failed for OpenBangla Keyboard"
    echo "[ ERROR ] - Installation failed" >> "$log"
    exit 1
}

# Ensure Fedora lib64 fcitx5 plugin loader finds openbangla.so if installed into /usr/lib/fcitx5
if [[ -d /usr/lib64/fcitx5 && -f /usr/lib/fcitx5/openbangla.so && ! -f /usr/lib64/fcitx5/openbangla.so ]]; then
    sudo ln -sf /usr/lib/fcitx5/openbangla.so /usr/lib64/fcitx5/openbangla.so 2>/dev/null || true
fi

# Cleanup build directory
cd "$parent_dir" || cd ~
rm -rf "$build_dir"

if has_fcitx5_openbangla; then
    msg dn "OpenBangla Keyboard and Fcitx5 installed successfully!"
    echo "[ DONE ] - OpenBangla Keyboard and Fcitx5 installed successfully!" >> "$log"
else
    msg err "OpenBangla Keyboard build finished, but addon files were not found!"
    echo "[ ERROR ] - OpenBangla Fcitx5 addon missing after make install" >> "$log"
    exit 1
fi

sleep 1 && clear
