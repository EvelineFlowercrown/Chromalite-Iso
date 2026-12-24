# Startmenü friert ein: Schalter-Abfragen und Timeouts

Beim ersten Öffnen des Startmenüs fror die ganze Shell ein. Die Ursache lag
nicht in der Darstellung, sondern in einer Zustandsabfrage auf dem
Hauptthread.

## Was beim Öffnen passiert

Die Startseite zeigt unten die Schnellzugriff-Schalter für WLAN, Bluetooth,
Sound, Mikrofon, DND und Flugmodus. Ihren Zustand holt `src/switches.rs` über
`amane::output`, das eine Shell-Zeile absetzt und auf deren Ausgabe wartet.
Die Zustände stecken in einem `Service`: beim ersten Lesen legt amane den
Dienst an und ruft dabei `SwitchState::new()` auf. Das passiert nicht im
Hintergrundthread, sondern in dem Moment, in dem die Ansicht zum ersten Mal
gezeichnet wird, also auf dem Hauptthread der Shell.

Die Bluetooth-Abfrage war als `bluetoothctl show` ohne Zeitlimit geschrieben.
Im Live-System läuft kein `bluetoothd`; `bluetoothctl` blockiert dann im
Versuch, mit BlueZ zu sprechen, und kehrt nie zurück. Der Hauptthread hing
fest, die Shell nahm keine Eingaben und keine IPC-Aufrufe mehr an, und der
Bildschirm wirkte eingefroren. Auf dem Host fiel das nicht auf, weil dort
`bluetooth.service` läuft und `bluetoothctl` sofort antwortet.

## Die Korrektur

Alle sechs Zustandsabfragen laufen jetzt unter `timeout 1`:

```sh
timeout 1 bluetoothctl show 2>/dev/null | grep -m1 'Powered:' | grep -q yes && echo on || echo off
```

Damit endet jede Abfrage spätestens nach einer Sekunde; ein ausgebliebenes
Ergebnis gilt als aus. Die übrigen Dienst- und Geräteabfragen von Chromashell
(`hyprctl`, `bluetoothctl`, `busctl` in den Panels) hatten schon vorher ein
Timeout, nur die sechs Schalter der Startseite nicht.

Zusätzlich ist `bluetooth.service` in der Live-ISO über
`multi-user.target.wants` direkt gestartet. Das ändert nichts am Timeout,
sondern sorgt dafür, dass Bluetooth im Live-System überhaupt einen Daemon hat,
auch wenn kein Bluetooth-Adapter vorhanden ist.

## Was man daraus allgemein mitnehmen kann

Ein Aufruf eines externen Programms auf dem Hauptthread einer grafischen
Oberfläche blockiert alles: Zeichnen, Tastatur, Maus und IPC. Deshalb gehören
Netzwerk-, D-Bus- und Kommandozeilenabfragen entweder in einen eigenen Thread
oder brauchen ein hartes Zeitlimit. Chromashells `Service`-Muster macht die
Abfragen zwar periodisch im eigenen Thread, aber die erste Anlage des Dienstes
läuft synchron beim ersten Lesen. Prüfen mit
`ps --ppid "$(pgrep -x amane-shell)"` zeigt im Fehlerfall ein hängendes
`bluetoothctl show` als Kind der Shell; der
Hauptthread wartet derweil in `poll` auf die Ausgabepipes.
