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

# log dir
log_dir="$parent_dir/Logs"
log="$log_dir/others-$(date +%d-%m-%y).log"

# log directory
if [[ -f "$log" ]]; then
    errors=$(grep "ERROR" "$log")
    last_installed=$(grep "yazi" "$log" | awk '{print $2}')
    if [[ -z "$errors" && "$last_installed" == "DONE" ]]; then
        msg skp "System utility packages already installed. Skipping..."
        sleep 1
        exit 0
    fi
else
    mkdir -p "$log_dir"
    touch "$log"
fi

main_packages=(
    quickshell
    curl
    fastfetch
    ffmpeg-free
    ffmpegthumbnailer
    ffmpegthumbs
    git
    grim
    ImageMagick
    jq
    kitty
    kvantum
    kvantum-qt5
    less
    libnotify
    libX11-devel
    libXext-devel
    make
    network-manager-applet
    NetworkManager-tui
    nodejs
    nodejs-npm
    neovim
    nvtop
    pamixer
    parallel
    pciutils
    pavucontrol
    pipewire-alsa
    pipewire-utils
    pipewire-pulseaudio
    playerctl
    power-profiles-daemon
    pulseaudio-utils
    python3-requests
    python3-devel
    python3-gobject
    python3-pip
    python3-pillow
    python3-pyquery
    python3-dbus
    python3-psutil
    python3-numpy
    python3-opencv
    python3-onnxruntime
    qt5ct
    qt6ct
    qt6-qtshadertools
    qt6-qtsvg
    qt6-qtdeclarative
    qt6-qtimageformats
    qt6-qtmultimedia
    qt6-qt5compat
    ripgrep
    scdoc
    slurp
    satty
    tar
    unzip
    vte291
    wget2
    wf-recorder
    wl-clipboard
    wtype
    xdg-utils
    yazi
    yt-dlp
)

# other necessary packages
other_packages=(
    btop
    cava
    cliphist
    kde-partitionmanager
    mpv
    mpv-mpris
    nwg-look
    awww
)

dolphin=(
    ark
    crudini
    dolphin
    gwenview
    okular
)

# url to install grimblast
grimblast_url=https://github.com/hyprwm/contrib.git

# checking already installed packages 
for skipable in "${main_packages[@]}" "${other_packages[@]}" "${dolphin[@]}"; do
    skip_installed "$skipable"
done

installble_main_pkg=($(printf "%s\n" "${main_packages[@]}" | grep -vxFf "$installed_cache"))
installble_other_pkg=($(printf "%s\n" "${other_packages[@]}" | grep -vxFf "$installed_cache"))
installble_dolphin_pkg=($(printf "%s\n" "${dolphin[@]}" | grep -vxFf "$installed_cache"))

printf "\n\n"

# installing necessary packages
for packages in "${installble_main_pkg[@]}" "${installble_other_pkg[@]}" "${installble_dolphin_pkg[@]}"; do
  install_package "$packages"
  if rpm -q "$packages" &> /dev/null || rpm -q --whatprovides "$packages" &> /dev/null || command -v "$packages" &> /dev/null; then
    echo "[ DONE ] - $packages was installed successfully!" 2>&1 | tee -a "$log" &> /dev/null
  else
    echo "[ ERROR ] - Failed to install '$packages'" >> "$log"
  fi
done

# Verify wallpaper daemon (awww / swww fallback)
if ! command -v awww &>/dev/null && ! command -v swww &>/dev/null; then
    msg act "Attempting swww fallback from Copr..."
    sudo dnf install -y swww 2>&1 | tee -a "$log" || true
    if command -v swww &>/dev/null; then
        sudo ln -sf "$(command -v swww)" /usr/local/bin/awww 2>/dev/null || true
        sudo ln -sf "$(command -v swww-daemon)" /usr/local/bin/awww-daemon 2>/dev/null || true
    fi
fi

if ! command -v awww &>/dev/null && ! command -v swww &>/dev/null; then
    msg act "Building awww from source via cargo..."
    sudo dnf install -y cargo rust liblz4-devel libdrm-devel mesa-libgbm-devel 2>&1 | tee -a "$log" || true
    awww_dir="$parent_dir/.cache/awww"
    rm -rf "$awww_dir"
    git clone --branch "v0.11.2" --depth=1 https://codeberg.org/LGFae/awww.git "$awww_dir" 2>&1 | tee -a "$log" || true
    if [[ -d "$awww_dir" ]]; then
        (
            cd "$awww_dir" || exit 1
            cargo build --release 2>&1 | tee -a "$log"
            sudo cp target/release/awww* /usr/local/bin/ 2>/dev/null || true
            sudo cp target/release/swww* /usr/local/bin/ 2>/dev/null || true
            if [[ -f /usr/local/bin/awww && ! -f /usr/local/bin/swww ]]; then
                sudo ln -sf /usr/local/bin/awww /usr/local/bin/swww
            fi
            if [[ -f /usr/local/bin/awww-daemon && ! -f /usr/local/bin/swww-daemon ]]; then
                sudo ln -sf /usr/local/bin/awww-daemon /usr/local/bin/swww-daemon
            fi
        )
        rm -rf "$awww_dir"
    fi
fi
if command -v awww &>/dev/null || command -v swww &>/dev/null; then
    echo "[ DONE ] - awww was installed successfully!" >> "$log"
fi

# installing grimblast
if [ -f '/usr/local/bin/grimblast' ]; then
  msg dn "Grimblast is already installed."
else
  msg act "Building and installing Grimblast..."
  git clone --depth=1 "$grimblast_url" "$parent_dir/.cache/grimblast/" 2>&1 | tee -a "$log" &> /dev/null
  cd "$parent_dir/.cache/grimblast/grimblast"
  make 2>&1 | tee -a "$log" &> /dev/null
  sudo make install 2>&1 | tee -a "$log" &> /dev/null

  sleep 1
  rm -rf "$parent_dir/.cache/grimblast" 2>&1 | tee -a "$log"
fi

if [ -f '/usr/local/bin/grimblast' ]; then
  msg dn "Grimblast installed successfully."
  echo "[ DONE ] - Grimblast was installed successfully." >> "$log"
fi

# installing mpvpaper (live wallpaper engine fallback)
if command -v mpvpaper &>/dev/null; then
  msg skp "mpvpaper is already installed."
else
  msg act "Installing mpvpaper for live video wallpapers..."
  sudo dnf install -y mpvpaper 2>&1 | tee -a "$log" >/dev/null || true
  if ! command -v mpvpaper &>/dev/null; then
    sudo dnf install -y meson ninja-build mpv-devel wayland-protocols-devel libxkbcommon-devel 2>&1 | tee -a "$log" >/dev/null || true
    mpv_dir="$parent_dir/.cache/mpvpaper"
    rm -rf "$mpv_dir"
    if git clone --depth=1 https://github.com/GhostNaN/mpvpaper.git "$mpv_dir" 2>&1 | tee -a "$log" >/dev/null; then
      (
        cd "$mpv_dir" || exit 1
        meson setup build --prefix=/usr/local 2>&1 | tee -a "$log" >/dev/null && \
        ninja -C build 2>&1 | tee -a "$log" >/dev/null && \
        sudo ninja -C build install 2>&1 | tee -a "$log" >/dev/null
      ) || true
      rm -rf "$mpv_dir"
    fi
  fi
  if command -v mpvpaper &>/dev/null; then
    msg dn "mpvpaper installed successfully."
    echo "[ DONE ] - mpvpaper was installed successfully." >> "$log"
  fi
fi

sleep 1 && clear
