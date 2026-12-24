# Testplatte und Calamares-Theming

## Virtuelle Testplatte

`tools/test-iso.sh` legt beim ersten Start `out/test-disk.qcow2` (30 GiB, qcow2, sparse) an und haengt sie als virtio-scsi-Platte neben die ISO. Calamares sieht die Platte dann auf der Partition-Seite als Ziel. Die wichtigsten Aufrufe:

```
tools/test-iso.sh                 # neueste ISO + Testplatte (UEFI)
tools/test-iso.sh --bios          # BIOS/Syslinux-Variante
tools/test-iso.sh --no-disk       # nur Live-ISO ohne Platte
tools/test-iso.sh --disk-only     # installiertes System von der Testplatte booten
tools/test-iso.sh --reset-disk    # Testplatte neu anlegen (Installation verwerfen)
tools/test-iso.sh --disk PATH     # anderes Platten-Image
```

Da die ISO als CD eingehaengt ist, startet ein Reboot aus Calamares heraus wieder die ISO; zum Testen des installierten Systems die VM beenden und `tools/test-iso.sh --disk-only` nutzen. Die Testplatte ist gitignored (unter `out/`).

## Calamares an den Chromashell-Look annaehern

Calamares ist Qt6/QML und nicht amane; der Look kommt daher ueber zwei Mechanismen:

1. `branding/chromalite/stylesheet.qss`: globale Qt-Stylesheets fuer Widgets (Buttons, Eingabefelder, Checkboxen, Progressbars, Scrollbars, Tabellen, Tooltips). Die Farben sind die Matugen-Dark-Palette von `basic.png` (surface `#1f0f0d`, surfaceContainer `#2d1b19`, surfaceContainerHigh `#392523`, outlineVariant `#5d3f3b`, primary `#ffb4aa`, primaryContainer `#db1f1c`, onSurface `#fcdbd6`, onSurfaceVariant `#e7bdb7`, onPrimary `#690003`), also dieselben Rollen, die Chromashell in `src/theme.rs` liest. Eckenradien 8–10 px und Inter als Schrift entsprechen dem Chromashell-Styleguide (`src/style.rs`).
2. `branding/chromalite/calamares-sidebar.qml`: eigene linke Sidebar im Chromashell-Look mit Logo, Produktname, abgerundeten Schritt-Pillen und Primary-Hervorhebung des aktiven Schritts. `branding.desc` setzt `sidebar: qml,left`; die Style-Farben darin (`SidebarBackground`, `SidebarBackgroundCurrent`, `SidebarText`, `SidebarTextCurrent`) werden vom QML ueber `Branding.styleString` gelesen. Die Navigation unten bleibt Widget-basiert und wird ueber das QSS gestaltet.

Damit der Look dem jeweils aktiven Matugen-Palettenstand folgt (nicht nur dem Standard `basic.png`), koennte der Wrapper vor dem Start die vier Werte aus `~/.config/chromashell/Colors.js` lesen und eine `palette.qss` in ein temporaeres Branding-Verzeichnis schreiben oder die Farben in `branding.desc` ersetzen; bis dahin ist die Palette fest auf den basic.png-Dark-Stand gesetzt. Weitere Feinanpassungen sind ueber die Objektnamen in `about:debug`/Widget-Tree moeglich; die wichtigsten QSS-Selektoren stehen in `stylesheet.qss`.
