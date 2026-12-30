# Grafiktreiber und NVIDIA-Setup

Stand: 2026-12-30

## Problem: Steam zog den alten NVIDIA-390-Treiber

Auf dem Real-Laptop (RTX 2070, Turing) installierte ChromaLite nach der
Erstinstallation bzw. nach der Steam-Installation den uralten NVIDIA-Treiber
**390.157** (`nvidia-390xx-utils`, `lib32-nvidia-390xx-utils`). Der passt nicht
zur 2070 und blockierte nouveau; erst manuelles Entfernen, der CachyOS-Open-
Treiber und `nvidia_drm.modeset=1` brachten das System zum Laufen.

Ursache war nicht Steam selbst, sondern die 32-Bit-Multilib-Abhaengigkeiten:
`steam` verlangt `lib32-libgl`, `lib32-vulkan-driver` und
`lib32-vulkan-icd-loader`. In der ISO fehlten 32-Bit-Mesa/Vulkan-Pakete, also
war die virtuelle Abhaengigkeit `lib32-vulkan-driver` nicht erfuellt. `pacman`
waehlt bei mehreren Providern ohne Rueckfrage den ersten aus dem Sync-Repo -
auf CachyOS war das `lib32-nvidia-390xx-utils`, das wiederum
`nvidia-390xx-utils` (390er-Legacy-Zweig, nur Kepler) nachzog. Nachweis per
`pacman -S --print steam` gegen die ISO-Datenbank: der Plan enthielt
`nvidia-390xx-utils` und `lib32-nvidia-390xx-utils`.

## Fix 1: 32-Bit-Mesa und -Vulkan in die Basis

`archiso/packages.base` enthaelt jetzt zusaetzlich:

- `lib32-mesa` (liefert `lib32-opengl-driver`)
- `lib32-vulkan-radeon` und `lib32-vulkan-intel` (liefern
  `lib32-vulkan-driver`)

Damit sind die virtuellen Abhaengigkeiten auf AMD-/Intel- und NVIDIA-Systemen
bereits durch Mesa erfuellt; der 390xx-Provider wird nie ausgewaehlt. Auf
NVIDIA-Systemen installiert das GPU-Setup zusaetzlich explizit
`lib32-nvidia-utils` (Teil des chwd-NVIDIA-Profils).

Nach dem Fix zeigt die Simulation `pacman -S --print steam` keinen
NVIDIA-390-Treiber mehr.

## Fix 2: automatische NVIDIA-Treiber- und Kernel-Optionen

Normalerweise soll auf einer finalen ChromaLite-Installation niemand mehr
Treiber pakete oder Kernel-Parameter von Hand setzen muessen.

### Installer-Zeitpunkt

`shellprocess-post.conf` ruft im Ziel-Chroot vor dem finalen `grub-mkconfig`
auf:

```
chromalite-gpu configure --no-grub
```

`chromalite-gpu` (im Paket `chromalite-hwopt`) erkennt eine NVIDIA-GPU ueber
`/sys/bus/pci/devices` (Vendor `0x10de`, Klasse `0300`/`0302`/`0380`) und
setzt dann idempotent:

- `nvidia_drm.modeset=1` in `GRUB_CMDLINE_LINUX_DEFAULT` in
  `/etc/default/grub` (und in `/etc/kernel/cmdline`, falls vorhanden)
- `/etc/modprobe.d/chromalite-nvidia.conf` mit
  `options nvidia_drm modeset=1`

Der direkt folgende `grub-mkconfig`-Lauf nimmt die Option mit in
`/boot/grub/grub.cfg` auf. Auf AMD-/Intel-Systemen aendert der Aufruf nichts.

### Erster Start des installierten Systems

Die Treiberpakete passen zum aktuellen Kernel und werden nicht offline in die
ISO gepackt (sie waeren rund 1 GB und muessen bei Kernel-Updates neu
installiert werden). Deshalb installiert sie ein einmaliger First-Boot-Dienst
`chromalite-gpuopt.service` (im selben Paket, enabled ueber
`multi-user.target.wants`):

1. `ConditionPathExists=!/run/archiso` (laeuft nicht im Livesystem) und
   `!/var/lib/chromalite/gpuopt.done`.
2. `After=chromalite-hwopt.service`; `chromalite-hwopt.service` ist dafuer auf
   `Type=oneshot` umgestellt, damit beide Dienste nicht gleichzeitig `pacman`
   starten.
3. Ohne NVIDIA-GPU: Marker `none` in `/var/lib/chromalite/gpuopt.done`, fertig.
4. Mit NVIDIA-GPU: wartet begrenzt auf Netz (wie `hwopt`), fuehrt
   `pacman -Syu --noconfirm` aus, sodass Kernel und Treibermodul-Version
   zusammenpassen, entfernt vorsorglich noch vorhandene
   `nvidia-390xx-utils`/`lib32-nvidia-390xx-utils` und ruft fuer jede
   erkannte NVIDIA-Display-Klasse `chwd --autoconfigure <0300|0302|0380>`
   auf. `chwd` waehlt das passende CachyOS-Profil (open, 580xx, 470xx oder
   nouveau, bei Laptops inkl. Prime/`nvidia-prime`), installiert die
   passenden `linux-cachyos*-nvidia-open`-Module und entfernt den `kms`-Hook.
   Danach setzt `chromalite-gpu configure` die Kernel-Optionen und baut
   `grub.cfg` neu. Erfolgsmarker: `/var/lib/chromalite/gpuopt.done`,
   Protokoll: `/var/log/chromalite-gpu.log`.
5. Ohne Netz beendet sich der Dienst ohne Marker; der naechste Boot versucht
   es erneut.

Die Treiber-Auswahl bleibt damit bei CachyOS' `chwd` (inkl. Device-ID-Listen
fuer Legacy-Branches) statt bei einer eigenen, veraltenden NVIDIA-Tabelle.

### Diagnose von Hand

```
chromalite-gpu status
systemctl status chromalite-hwopt chromalite-gpuopt
cat /var/log/chromalite-gpu.log
cat /proc/cmdline | tr ' ' '\n' | grep nvidia
lsmod | grep -E 'nvidia|nouveau'
```

Erneut erzwingen:

```
sudo rm -f /var/lib/chromalite/gpuopt.done
sudo systemctl start chromalite-gpuopt
```

## Teststand und Grenzen

- Der Entwicklungs-Laptop hat nur eine AMD-GPU; die NVIDIA-Pfade
  (`chwd --autoconfigure` und der echte NVIDIA-Boot) konnten hier nicht auf
  NVIDIA-Hardware getestet werden.
- Getestet: `bash -n`, Unit-Test von `chromalite-gpu configure` mit
  synthetischem sysfs (NVIDIA + AMD), Idempotenz (kein doppeltes
  `nvidia_drm.modeset=1`), keine Aenderung auf einem reinen AMD-System,
  Steam-Abhaengigkeitsaufloesung gegen die ISO-Datenbank mit 32-Bit-Mesa/
  Vulkan (kein 390xx mehr) sowie der Paketbau von `chromalite-hwopt-1-2`.
- Offen: ISO-Build und QEMU-Installation ohne NVIDIA (Dienst sollte den
  Marker `none` setzen) muessen noch mit sudo auf dem Buildhost laufen
  (`tools/build-iso.sh --no-repo`, danach `tools/test-iso.sh --reset-disk`).
- Auf einem echten NVIDIA-Laptop nach der Installation pruefen:
  `chromalite-gpu status`, `lsmod | grep nvidia`, `/proc/cmdline` und
  `nvidia-smi` (bzw. bei Hybrid-Laptops der Prime-Renderer).
- Die alte ISO hat den Fix noch nicht; dort muss man auf dem Zielsystem
  `chromalite-gpu` nachinstallieren oder die manuellen Schritte (390xx
  entfernen, `nvidia-open` installieren, `nvidia_drm.modeset=1` setzen)
  wiederholen.
