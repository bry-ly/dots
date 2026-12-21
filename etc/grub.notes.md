# GRUB & Kernel Cmdline Notes (Arch Linux + AMD Laptop)

This laptop uses the Catppuccin Mocha GRUB theme and AMD/low-latency kernel
parameters in `/etc/default/grub`.

## Theme

Upstream repo: [catppuccin/grub](https://github.com/catppuccin/grub)

```bash
git clone https://github.com/catppuccin/grub.git ~/Customization/grub
sudo cp -r ~/Customization/grub/src/catppuccin-mocha-grub-theme /usr/share/grub/themes/
```

In `/etc/default/grub`:

```ini
GRUB_THEME="/usr/share/grub/themes/catppuccin-mocha-grub-theme/theme.txt"
```

## Kernel Cmdline (`/etc/default/grub`)

```ini
GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet nowatchdog nmi_watchdog=0 transparent_hugepage=madvise amd_pstate=active"
```

After editing `/etc/default/grub`, regenerate the GRUB config:

```bash
sudo grub-mkconfig -o /boot/grub/grub.cfg
```
