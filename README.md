# dots — Arch Linux + Hyprland + Atoll Rice

Personal, allowlist-curated dotfiles for **Arch Linux** running **Hyprland (Lua API)**, **Atoll / Ukishima (Quickshell)**, **Matugen** dynamic theming, **Ghostty**, **Fish**, and **mpv**.

> Everything in this repo is pulled via an explicit allowlist in `sync.sh` (with a built-in secret scanner). App caches, runtime state, auto-generated palettes, compiled binaries, wallpapers, and credentials are never tracked.

## Layout

```text
~/dots
├── sync.sh                    Allowlist-only sync from ~ (with secret pre-flight scan)
├── install.sh                 Modular installer with automatic backups
├── config/                    Curated ~/.config/* (Hyprland Lua, Quickshell applets,
│                              Matugen templates, Ghostty, Foot, Fuzzel, Fish, mpv,
│                              Fastfetch, btop, cava, GTK/Qt, systemd, portals,
│                              Neovim/Zed/VSCodium overlays, ii-sddm-theme)
├── home/                      ~/.gtkrc-2.0, ~/.face, ~/.gitconfig.example,
│                              and 13 custom ~/.local/bin/ rice scripts
├── hardware/acer-amd/         Opt-in Acer Aspire A315-44P / AMD Lucienne fixes
│                              (PipeWire DMIC DC filter, WirePlumber no-pop, RADV env)
├── etc/                       SDDM, sysctl 99-gaming.conf, and GRUB/cmdline notes
└── packages/                  pacman-native.txt, aur.txt, flatpak.txt
```

## Fresh Machine Quickstart

```bash
git clone https://github.com/bry-ly/dots.git ~/dots
cd ~/dots

# 1. Packages (Arch official + AUR + Flatpak)
./install.sh --packages

# 2. Core rice configs + custom ~/.local/bin scripts
./install.sh --all

# 3. Main Atoll/Ukishima Quickshell fork (kept in its own repo)
./install.sh --ukishima

# 4. Optional: laptop-specific AMD/Acer audio & GPU env tweaks
./install.sh --hardware acer-amd

# 5. Optional: SDDM & sysctl /etc configs (uses sudo)
./install.sh --etc
```

### Post-Install Steps

1. **Generate Matugen palettes & Papirus folder icons** (after selecting a wallpaper):
   ```bash
   matugen-refresh.sh
   matugen-folder-refresh
   ```
2. **Local Fish secrets:** Place private API keys (`EXPLABS_API_KEY`, etc.) in `~/.config/fish/conf.d/local-secrets.fish` (`chmod 600`). It is never synced or committed.
3. **Git identity:** Copy `home/.gitconfig.example` to `~/.gitconfig` and fill in your name/email.
4. **GRUB & optional kernel audio hardening:** See `etc/grub.notes.md` and `hardware/acer-amd/etc/modprobe.d/audio-nopop.conf.example`.

## External Repositories (Not Vendored)

| Component | Repository | Local Path |
|---|---|---|
| Atoll / Ukishima shell | [bry-ly/Ukishima](https://github.com/bry-ly/Ukishima) (`dev`) | `~/.local/share/quickshell/atoll` |
| Neovim base | [LazyVim/starter](https://github.com/LazyVim/starter) (`main`) | `~/.config/nvim` (overlay in `config/nvim/`) |
| GRUB theme | [catppuccin/grub](https://github.com/catppuccin/grub) | `~/Customization/grub` |

## Updating This Repo

After editing configs on the live machine:

```bash
cd ~/dots
./sync.sh
git status
git diff
git add -A && git commit -m "chore: sync updated configs" && git push
```
