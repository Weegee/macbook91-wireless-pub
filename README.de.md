# macbook91-wireless

WLAN (Broadcom BCM4350, PCIe) und Bluetooth (BCM4350C0, UART) für das
**MacBook9,1 (A1534)**, die den Suspend überstehen, sich nach Firmware-Hängern
ohne Neustart erholen und das Journal frei von bedeutungslosen Fehlern halten.
Ein DKMS-Paket mit gepatchten Kernel-Treibern (`brcmfmac`, `hci_uart`) für
Arch-artige Distributionen. Auf anderen Rechnern verhalten sich die Module wie
die Originaltreiber, abgesehen von der Stufe einiger Logmeldungen.

In English: [README.md](README.md)

## Benutzen

Nach der Installation den Zustand prüfen (ohne root):

```fish
macbook91-wireless-verify
```

```text
PASS  brcmfmac: gepatchtes Modul 20261124.01+12d3581c306b83b5 geladen
PASS  brcmfmac: Chip-Reset beim Systemschlaf ist an
PASS  WLAN: BCM4350 an brcmfmac gebunden, Schnittstelle vorhanden
PASS: 0 FAIL, 0 WARN
```

Die letzte Zeile muss `PASS: 0 FAIL, 0 WARN` lauten
([ganze Ausgabe](docs/de/check.md)).

## Installieren

Du brauchst ein MacBook9,1 mit CachyOS oder einem anderen Arch-basierten System
und die Header deines Kernels. Es gibt kein Paketrepository und die Pakete sind
nicht signiert; lies den Code vor dem Bauen, denn DKMS-Module laufen in deinem
Kernel.

1. Die Dateien des neuesten
   [Release](https://github.com/Weegee/macbook91-wireless-pub/releases/latest)
   in einen leeren Ordner laden.
2. Prüfen und bauen: `sha256sum -c --ignore-missing SHA256SUMS`, dann
   `makepkg -si`. Die Prüfungen und eine Warnung zu `--ignore-missing` stehen in
   [docs/de/install.md](docs/de/install.md).
3. Module laden (WLAN und Bluetooth fallen kurz aus):

   ```fish
   sudo macbook91-wireless-verify --reload
   ```

## Was das Paket behebt

| Problem mit dem Originalkernel | Was das Paket tut |
| --- | --- |
| Nach manchem Suspend hängt die WLAN-Firmware; WLAN fehlt bis zum Neustart | der Chip wird beim Systemschlaf zurückgesetzt (`pm_reset`) |
| Eine hängende Firmware wird nur gemeldet, nie wiederhergestellt | trennen, über die PCIe-Brücke zurücksetzen, neu erkennen (`reset_rebind`, höchstens dreimal in zehn Minuten) |
| Hunderte Fehlerzeilen, während der Treiber ein totes Gerät abbaut | stumm, solange der Abbau beabsichtigt ist |
| Meldungen zu CLM, txcap und Flowring als Fehler | auf Debug-Stufe |
| Das Bluetooth-Setup sucht eine nicht vorhandene Patchdatei und meldet Fehler | die ROM-Firmware wird wie unter macOS benutzt |
| LE-Scans verwerfen die meisten Advertisements ("unknown advertising packet type") | reservierte Bits der Ereignistypen werden gelöscht |
| `p2p-dev-wlan0`-Fehler bei jeder Verbindung und jedem Aufwachen | Wi-Fi P2P ist in modprobe.d abgeschaltet |

Patches: `patches/`. Messungen (englisch): [docs/FINDINGS.md](docs/FINDINGS.md).

## Weiterlesen

| Aufgabe | Seite |
| --- | --- |
| Vollständig installieren | [docs/de/install.md](docs/de/install.md) |
| Zustand prüfen, harmlose Meldungen | [docs/de/check.md](docs/de/check.md) |
| Ein gekoppeltes Bluetooth-Gerät wird abgelehnt | [docs/de/bluetooth-lockout.md](docs/de/bluetooth-lockout.md) |
| Funkland (Regulatory Domain) setzen | [docs/de/regdom.md](docs/de/regdom.md) |
| Modulparameter ändern | [docs/de/configuration.md](docs/de/configuration.md) |
| Kernel-Serien und Firmware | [docs/de/kernels.md](docs/de/kernels.md) |
| Paket entfernen | [docs/de/remove.md](docs/de/remove.md) |
| Änderungen je Version, Testergebnisse | [docs/de/CHANGELOG.md](docs/de/CHANGELOG.md), [docs/test-status.json](docs/test-status.json) |
| Aus einem Checkout bauen (englisch) | [docs/entwicklung/bauen.md](docs/entwicklung/bauen.md) |
| Lizenzen je Pfad (englisch) | [docs/entwicklung/lizenzen.md](docs/entwicklung/lizenzen.md) |

## Fehler melden

Nutze den [Issue-Tracker](https://github.com/Weegee/macbook91-wireless-pub/issues).
Nenne den Kernel (`uname -r`), die Paketversion und die Ausgabe von
`macbook91-wireless-verify`.

## KI-Unterstützung

Claude (ein KI-Modell von Anthropic) hat Code, Tests und Doku des Projekts
geschrieben; die Richtung und die Entscheidungen kamen vom Maintainer.
Hardwareprüfungen liefen auf einem MacBook9,1 unter dessen Leitung und zählen
nur so weit, wie `docs/test-status.json` sie als gelaufen führt. Commits, an
denen Claude mitwirkte, tragen eine Co-Authored-By-Zeile; die Patchdateien in
`patches/` nicht. Lies den Code, bevor du ein Kernelmodul lädst oder ein Skript
als root ausführst.

## Lizenz

GPL-3.0-or-later ([LICENSE](LICENSE)) für die eigenen Dateien des Projekts; die
Dateien, die die Module bauen, stehen unter GPL-2.0-or-later, Kerneldateien
behalten ihre Lizenzen. Je Pfad:
[docs/entwicklung/lizenzen.md](docs/entwicklung/lizenzen.md).
