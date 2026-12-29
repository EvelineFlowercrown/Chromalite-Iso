#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="chromalite"
# Joliet erlaubt nur 16 Zeichen; laengere Labels werden abgeschnitten und
# xorriso warnt. Deshalb zweistelliges Jahr.
iso_label="CHROMALITE_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%y%m)"
iso_publisher="ChromaLite <https://chromalite.local>"
iso_application="ChromaLite Live"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
bootmodes=('bios.syslinux' 'uefi.grub')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
# zstd statt xz: der Dev-Build ist damit rund dreimal so schnell, die ISO
# wird etwa 20 % groesser. Fuer Releases auf xz umstellen (siehe docs/04).
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/etc/polkit-1/rules.d"]="0:0:750"
  ["/etc/sudoers.d"]="0:0:750"
  ["/etc/sudoers.d/g_wheel"]="0:0:440"
  # mkarchiso kopiert airootfs mit --no-preserve=mode; alle ausfuehrbaren
  # Skripte im skel brauchen ihre Rechte ueber file_permissions zurueck.
  ["/etc/skel/.config/chromalite/scripts/"]="0:0:755"
  ["/etc/skel/.config/chromashell/"]="0:0:755"
  ["/etc/skel/.config/matugen/scripts/"]="0:0:755"
  ["/etc/skel/.config/rofi/scripts/"]="0:0:755"
  ["/etc/skel/.local/bin/"]="0:0:755"
  ["/etc/skel/.local/share/nemo/actions/"]="0:0:755"
  ["/etc/skel/Desktop/chromalite-installer.desktop"]="0:0:755"
  ["/usr/bin/chromalite-installer"]="0:0:755"
  ["/usr/bin/chromalite-package-installer"]="0:0:755"
  ["/usr/share/chromalite/pi/"]="0:0:755"
  ["/usr/bin/chromalite-wallpaper"]="0:0:755"
)
