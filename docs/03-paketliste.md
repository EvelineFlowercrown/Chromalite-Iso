# Wie die Paketliste entsteht

`archiso/packages.x86_64` wird nicht von Hand gepflegt, sondern von
`tools/gen-packages.py` geschrieben. Zwei Quellen fließen zusammen:

- `archiso/packages.base` enthält alles, was nur das Live-System braucht:
  Kernel, Firmware, Netzwerk, Werkzeuge für Rettung und Installation.
- `packages.arch` aus jeder `module.yaml` in chromalite-public. Das ist
  dieselbe Liste, die dotman auf dem Zielsystem per paru installiert.

Doppelte Namen fallen weg, die Ausgabe ist sortiert.

## Was nicht übernommen wird

`BLOCKLIST` im Skript filtert Pakete, die im Live-System nichts zu suchen
haben:

- Build-Werkzeuge von dotman: `paru`, `base-devel`, `rust`, `pkgconf`, `make`.
- Dokument-Export von chroma-md: `nodejs`, `npm`, `pandoc-cli`, `typst`.
- AUR-Pakete, die in den CachyOS-Repos fehlen: `oh-my-zsh-git`,
  `awesome-terminal-fonts`, `pinta`, `firefoxpwa`, `python-pywalfox`.
- `nvim`, weil das Modul einen AUR-Wrapper meint; das echte Paket heißt
  `neovim` und steht in `packages.base`.
- `sddm`, weil die Live-ISO keinen Display-Manager startet.

Diese Pakete muss später ein eigenes Repo `[chromalite]` liefern, sonst
fehlen dem installierten System Teile der Dotfiles-Ausstattung.

## Warum x86_64_v3

Die `pacman.conf` nutzt die v3-Repos von CachyOS. Das sind für die
Mikroarchitektur x86-64-v3 neu gebaute Pakete; die Stufe setzt AVX2 voraus
und läuft auf Hardware ab etwa 2015. Der Vorteil ist nicht nur Tempo: Die
generische CachyOS-Repo `[cachyos]` enthält nur rund 1750 Pakete, Dinge wie
`librewolf`, `awww` oder `firefoxpwa` liegen nur in den v3/v4-Repos.

`core` und `extra` kommen weiter aus dem normalen Arch-Mirror; die
CachyOS-Varianten dieser Repos stehen davor und gewinnen bei gleichem
Paketnamen.

Ein ISO für ältere CPUs bräuchte eine zweite Variante ohne v3. Das ist
möglich, aber ein eigener Meilenstein.

## Pakete prüfen

Namen prüfen, bevor ein Build eine Stunde in einen Tippfehler läuft:

```sh
for p in $(grep -v '^#' archiso/packages.x86_64); do
	pacman -Si "$p" >/dev/null || echo "fehlt: $p"
done
```

Der Befehl fragt die lokal konfigurierten Repos; auf dem Build-Host sind das
die znver4-Repos. Ein dort vorhandenes Paket kann in v3 fehlen, umgekehrt
fast nie.

## Eigene Pakete (ab M1)

`chromashell`, `chromashell-hyprbars`, `chromafetch`, `chromacon`,
`chroma-md`, `chromaupdater-git`, `chromalite-settings`, `python-pywalfox` und `chromalite-librewolf-policies` stehen in
`archiso/packages.base`, kommen aber nicht aus den CachyOS-Repos. Sie werden
von `tools/build-local-repo.sh` aus `packages/` gebaut und liegen im lokalen
Repo `repo/` unter dem Namen `[chromalite]`. Details stehen in
`docs/05-chromashell-als-paket.md`,
`docs/09-chromafetch-chromacon-chroma-md.md`,
`docs/11-gsettings-und-cursor.md`, `docs/12-chromaupdater.md` und
`docs/13-aur-und-schwer-paketierbares.md` und `docs/15-librewolf-addons.md`.

`chromalite-settings` zieht `bibata-cursor-theme` als Abhängigkeit aus dem
CachyOS-Repo; das Paket ist deshalb nicht in `packages.base` eingetragen.
