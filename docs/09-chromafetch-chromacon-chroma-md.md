# chromafetch, chromacon und chroma-md als Pakete

Bis M0 fehlten diese drei Programme im Livesystem. Ihre Module in
`chromalite-public` installieren sie naemlich nicht ueber `packages.arch`,
sondern ueber ein `script:`, das `cargo install --git ... --root ~/.local`
ausfuehrt. Dotman fuehrt solche Skripte beim Einrichten des Packs aus; der
ISO-Build kopiert aber nur die Stow-Pfade und startet die Skripte nie. Im
Live-System fehlten deshalb die Binaries, obwohl Konfiguration und Assets da
waren.

## Die Pakete

Alle drei liegen unter `packages/` und folgen dem Muster von
`packages/chromashell`: Ein PKGBUILD klont das GitLab-Repo, baut mit Cargo
und installiert das fertige Binary nach `/usr/bin`. Die Quellen sind per
Umgebungsvariable umlenkbar, damit man gegen einen lokalen Arbeitsstand bauen
kann (`CHROMAFETCH_SRC`, `CHROMAFETCH_REF`, entsprechend fuer `chromacon`
und `chroma-md`).

`chromafetch` installiert `/usr/bin/chromafetch`. Die Logo-Quellen unter
`~/.config/chromafetch/logo/` und die Farbdatei `colors.json` kommen weiter
aus den Dotfiles beziehungsweise den Matugen-Defaults; das Paket enthaelt nur
das Programm. Als Laufzeitabhaengigkeiten stehen `glibc`, `gcc-libs` und
`hwdata` im PKGBUILD.

`chromacon` installiert `/usr/bin/chromacon`. Das Programm liest das aktive
Papirus-Theme unter `/usr/share/icons` und schaltet nach dem Neufaerben das
Icon-Theme per `gsettings` um; deshalb haengt das Paket an `glib2` und
`papirus-icon-theme`.

`chroma-md` installiert `/usr/bin/chroma-md` und legt `/usr/bin/cat-md` als
Symlink darauf an, weil aeltere Aufrufer noch `cat-md` benutzen. Der
Markdown-Export nach PDF und PPTX braucht `pandoc-cli`, `typst`, `nodejs`,
`npm` und die Marp-CLI; diese Werkzeuge sind optionale Abhaengigkeiten und
noch nicht Teil der Live-ISO. Viewer und Editor laufen ohne sie.

Die Pakete stehen in `archiso/packages.base` unter dem Abschnitt fuer eigene
ChromaLite-Pakete. `tools/gen-packages.py` uebernimmt den Abschnitt in
`archiso/packages.x86_64`; der Build traegt sie wie `chromashell` in das
lokale Repo `[chromalite]` ein.

## Bauen und pruefen

Einzelne Pakete neu bauen und ins lokale Repo legen:

```sh
tools/build-local-repo.sh chromafetch chromacon chroma-md
```

Danach eine ISO mit den vorhandenen Paketen aus `repo/` bauen:

```sh
tools/build-iso.sh --no-repo
```

Im Gast pruefen, ob die Binaries da sind und ob die Wrapper aus den Dotfiles
sie finden:

```sh
tools/ssh-guest.sh 'command -v chromafetch chromacon chroma-md cat-md; chromafetch --selftest; chroma-md --version'
```

Fuer `chromacon` braucht der Test ein Papirus-Icon-Theme; ein Trockenlauf
zeigt, ob Palette und Theme erkannt werden:

```sh
tools/ssh-guest.sh 'chromacon --dry-run'
```

Die Wrapper `md-view`, `chroma-md-open` und `wiki-view` liegen weiter in
`~/.local/bin` aus dem Dotfiles-Skel und rufen `chroma-md` aus dem PATH auf.

## LTO bei chroma-md

CachyOS baut mit `lto` in den makepkg-Optionen und haengt damit `-flto=auto` an CFLAGS und LDFLAGS. `ring` 0.17.14, eine Abhaengigkeit ueber `ureq` und `rustls`, uebersetzt seine Assembly-Objekte ueber `cc` mit diesen CFLAGS; die LTO-Objekte kann `rustc` mit `ld.lld` am Ende nicht mehr aufloesen, der Link bricht mit `undefined symbol ring_core_0_17_14__*` ab. Das PKGBUILD enthaelt deshalb `options=('!lto')`, damit makepkg die LTO-Flags beim Bau dieses Pakets weglässt.
