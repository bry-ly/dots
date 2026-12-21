#!/usr/bin/env bash
# install.sh — modular installer for this Arch Linux + Hyprland + Atoll rice.
#
# Backs up any overwritten user file to ~/.dotfiles-backup-<timestamp>/ first.

set -euo pipefail

DOTDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
BACKUP_USED=0

DO_CONFIGS=0
DO_SCRIPTS=0
DO_ETC=0
DO_PACKAGES=0
DO_UKISHIMA=0
FORCE_STATE=0
HW_PROFILE=""

log()  { printf '\033[1;34m::\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --configs             Deploy config/ and home/ (.gtkrc-2.0, .face) + enable user systemd units
  --scripts             Deploy custom rice scripts into ~/.local/bin/
  --hardware <profile>  Deploy opt-in hardware overrides (available: acer-amd)
  --etc                 Deploy /etc/sddm.conf, /etc/sddm.conf.d/, /etc/sysctl.d/ (uses sudo)
  --packages            Install pacman-native.txt, aur.txt, and flatpak.txt
  --ukishima            Clone bry-ly/Ukishima (dev branch) to ~/.local/share/quickshell/atoll
  --all                 Run --configs and --scripts (safe defaults without sudo or hardware overrides)
  --force               Also overwrite existing ~/.local/state/atoll/*.json defaults
  -h, --help            Show this help

Examples:
  ./install.sh --all
  ./install.sh --configs --scripts --hardware acer-amd --ukishima
  ./install.sh --packages && ./install.sh --etc
EOF
}

backup_path() {
  local target="$1"
  if [ -e "$target" ] || [ -L "$target" ]; then
    local rel="${target#"$HOME/"}"
    local bdst="$BACKUP_DIR/$rel"
    mkdir -p "$(dirname "$bdst")"
    cp -a "$target" "$bdst"
    BACKUP_USED=1
  fi
}

deploy_file() {
  local src="$1" dst="$2"
  [ -f "$src" ] || return 0
  if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
    return 0
  fi
  backup_path "$dst"
  mkdir -p "$(dirname "$dst")"
  cp -f "$src" "$dst"
}

deploy_dir() {
  local src="$1" dst="$2"
  [ -d "$src" ] || return 0
  mkdir -p "$dst"
  while IFS= read -r -d '' f; do
    local rel="${f#"$src/"}"
    deploy_file "$f" "$dst/$rel"
  done < <(find "$src" -type f -print0)
}

install_configs() {
  log "Deploying ~/.config rice files ..."
  for entry in "$DOTDIR/config"/*; do
    [ -e "$entry" ] || continue
    local name
    name="$(basename "$entry")"
    case "$name" in
      atoll)
        deploy_file "$entry/shot.json" "$HOME/.config/atoll/shot.json"
        mkdir -p "$HOME/.local/state/atoll"
        for sf in flags.json dock-pins.json sound.json; do
          local ssrc="$entry/state-defaults/$sf"
          local sdst="$HOME/.local/state/atoll/$sf"
          if [ -f "$ssrc" ] && { [ "$FORCE_STATE" -eq 1 ] || [ ! -f "$sdst" ]; }; then
            deploy_file "$ssrc" "$sdst"
          fi
        done
        ;;
      nvim)
        if [ ! -d "$HOME/.config/nvim/.git" ]; then
          warn "~/.config/nvim is not a LazyVim checkout yet; cloning LazyVim/starter first ..."
          git clone https://github.com/LazyVim/starter "$HOME/.config/nvim" || warn "LazyVim clone failed; deploying overlay anyway"
        fi
        deploy_dir "$entry" "$HOME/.config/nvim"
        ;;
      *)
        if [ -d "$entry" ]; then
          deploy_dir "$entry" "$HOME/.config/$name"
        else
          deploy_file "$entry" "$HOME/.config/$name"
        fi
        ;;
    esac
  done

  log "Deploying home dotfiles (.gtkrc-2.0, .face) ..."
  deploy_file "$DOTDIR/home/.gtkrc-2.0" "$HOME/.gtkrc-2.0"
  deploy_file "$DOTDIR/home/.face"      "$HOME/.face"

  if [ ! -f "$HOME/.config/fish/conf.d/local-secrets.fish" ]; then
    mkdir -p "$HOME/.config/fish/conf.d"
    cat > "$HOME/.config/fish/conf.d/local-secrets.fish" <<'EOF'
# Local-only API keys & secrets — NOT tracked in dotfiles.
# Add your private `set -gx ...` exports here.
EOF
    chmod 600 "$HOME/.config/fish/conf.d/local-secrets.fish"
    log "Created empty ~/.config/fish/conf.d/local-secrets.fish (chmod 600)"
  fi

  if command -v systemctl >/dev/null && systemctl --user status >/dev/null 2>&1; then
    log "Configuring user systemd units ..."
    systemctl --user daemon-reload
    # Quickshell provides the built-in polkit dialog; mask hyprpolkitagent so they don't collide.
    systemctl --user mask hyprpolkitagent.service >/dev/null 2>&1 || true
    systemctl --user enable --now matugen-refresh.path >/dev/null 2>&1 || true
    systemctl --user enable --now appimage-dedupe.timer >/dev/null 2>&1 || true
  else
    warn "systemd --user not active; enable matugen-refresh.path, appimage-dedupe.timer and mask hyprpolkitagent.service after login."
  fi
}

install_scripts() {
  log "Deploying custom scripts to ~/.local/bin ..."
  mkdir -p "$HOME/.local/bin"
  for src in "$DOTDIR/home/.local/bin"/*; do
    [ -f "$src" ] || continue
    local name
    name="$(basename "$src")"
    deploy_file "$src" "$HOME/.local/bin/$name"
    chmod +x "$HOME/.local/bin/$name"
  done
}

install_hardware() {
  local profile="$1"
  local hdir="$DOTDIR/hardware/$profile"
  [ -d "$hdir" ] || die "Unknown hardware profile: $profile"

  log "Deploying hardware profile: $profile ..."
  if [ -d "$hdir/config" ]; then
    deploy_dir "$hdir/config" "$HOME/.config"
  fi

  if command -v systemctl >/dev/null && systemctl --user status >/dev/null 2>&1; then
    log "Restarting PipeWire & WirePlumber ..."
    systemctl --user restart pipewire pipewire-pulse wireplumber || true
  fi

  if [ -f "$hdir/etc/modprobe.d/audio-nopop.conf.example" ]; then
    log "Optional kernel audio hardening available at: hardware/$profile/etc/modprobe.d/audio-nopop.conf.example"
  fi
}

install_etc() {
  log "Deploying /etc configs (requires sudo) ..."
  sudo install -Dm644 "$DOTDIR/etc/sddm.conf"                     /etc/sddm.conf
  sudo install -Dm644 "$DOTDIR/etc/sddm.conf.d/ii-sddm-theme.conf" /etc/sddm.conf.d/ii-sddm-theme.conf
  sudo install -Dm644 "$DOTDIR/etc/sysctl.d/99-gaming.conf"       /etc/sysctl.d/99-gaming.conf
  sudo sysctl --system >/dev/null
  log "See etc/grub.notes.md for GRUB theme & AMD kernel cmdline setup."
}

install_packages() {
  log "Installing native Arch packages ..."
  if [ -s "$DOTDIR/packages/pacman-native.txt" ]; then
    sudo pacman -S --needed - < "$DOTDIR/packages/pacman-native.txt"
  fi

  if [ -s "$DOTDIR/packages/aur.txt" ]; then
    local helper=""
    if command -v paru >/dev/null; then
      helper="paru"
    elif command -v yay >/dev/null; then
      helper="yay"
    fi
    if [ -n "$helper" ]; then
      log "Installing AUR packages via $helper ..."
      "$helper" -S --needed - < "$DOTDIR/packages/aur.txt"
    else
      warn "Neither paru nor yay found; install one first, then install packages/aur.txt."
    fi
  fi

  if [ -s "$DOTDIR/packages/flatpak.txt" ] && command -v flatpak >/dev/null; then
    log "Installing Flatpak apps ..."
    xargs -r -a "$DOTDIR/packages/flatpak.txt" flatpak install -y flathub
  fi
}

install_ukishima() {
  local target="$HOME/.local/share/quickshell/atoll"
  if [ -d "$target/.git" ]; then
    log "Ukishima already cloned at $target (skipping)"
    return 0
  fi
  log "Cloning bry-ly/Ukishima (dev branch) into $target ..."
  mkdir -p "$(dirname "$target")"
  git clone -b dev https://github.com/bry-ly/Ukishima.git "$target"
}

if [ $# -eq 0 ]; then
  usage
  exit 0
fi

while [ $# -gt 0 ]; do
  case "$1" in
    --configs)  DO_CONFIGS=1 ;;
    --scripts)  DO_SCRIPTS=1 ;;
    --hardware)
      shift
      [ $# -gt 0 ] || die "--hardware requires a profile name (e.g. acer-amd)"
      HW_PROFILE="$1"
      ;;
    --etc)      DO_ETC=1 ;;
    --packages) DO_PACKAGES=1 ;;
    --ukishima) DO_UKISHIMA=1 ;;
    --all)
      DO_CONFIGS=1
      DO_SCRIPTS=1
      ;;
    --force)    FORCE_STATE=1 ;;
    -h|--help)  usage; exit 0 ;;
    *)          die "Unknown option: $1 (try --help)" ;;
  esac
  shift
done

[ "$DO_PACKAGES" -eq 1 ] && install_packages
[ "$DO_SCRIPTS"  -eq 1 ] && install_scripts
[ "$DO_CONFIGS"  -eq 1 ] && install_configs
[ -n "$HW_PROFILE" ]     && install_hardware "$HW_PROFILE"
[ "$DO_ETC"      -eq 1 ] && install_etc
[ "$DO_UKISHIMA" -eq 1 ] && install_ukishima

if [ "$BACKUP_USED" -eq 1 ]; then
  log "Backed up previous files to: $BACKUP_DIR"
fi

if [ "$DO_CONFIGS" -eq 1 ] && [ "$DO_SCRIPTS" -eq 1 ] && [ -z "$HW_PROFILE" ]; then
  log "Next optional steps:"
  echo "  ./install.sh --hardware acer-amd   # Acer/AMD audio DC filter, no-pop & RADV env"
  echo "  ./install.sh --ukishima            # Clone Atoll/Ukishima shell (bry-ly/Ukishima)"
  echo "  ./install.sh --etc                 # Deploy SDDM & sysctl configs (sudo)"
  echo "  matugen-refresh.sh                 # Regenerate GTK/terminal/fuzzel colors from wallpaper"
fi
