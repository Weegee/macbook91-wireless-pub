# Änderungsprotokoll

Versionen haben die Form JJJJMMTT.NN (Release-Datum, NN zählt die Releases
dieses Tages); der Tag heißt v<Version>. Releases vor 20261021.01 sind nicht
Teil dieses Repositorys. Testbelege je Version stehen in
[test-status.json](../test-status.json). Englisches Original:
[CHANGELOG.md](../CHANGELOG.md).

## 20261216.01 (2026-12-16)

Keine Treiberänderung. Ein neuer Befehl hebt die Bluetooth-Sperre des
Controllers auf.

- `macbook91-wireless-bt-recover reset` schaltet den Adapter aus und ein, wenn
  der Controller ein gekoppeltes Gerät abweist (HCI-Grund 0x17); `watch` tut es
  selbst, sobald bluetoothd die Ablehnung loggt, höchstens einmal in 10 Minuten.
- `macbook91-wireless-bt-recover.service` führt `watch` aus. Das Paket
  installiert sie, schaltet sie aber nicht ein: siehe
  [bluetooth-lockout.md](bluetooth-lockout.md).
- `macbook91-wireless-verify` warnt vor abgelehnten Verbindungen seit dem Start
  und zeigt, ob die Unit läuft.
- Der Inhalt des Pakets unterscheidet sich von 20261208.01 im Makefile, im
  README, in `po/` und in `tools/macbook91-wireless-verify` und enthält zusätzlich
  den Befehl und die Unit; Patches, `series/` und `dkms.conf` sind identisch.
  Tests: `make test` 70 ok, 0 failed, mit einem falschen `bluetoothctl`. Nicht
  auf der Hardware gelaufen.

## 20261208.01 (2026-12-08)

Keine Treiberänderung. Die Meldungen des Pakets sind übersetzbar; Deutsch liegt
bei.

- `macbook91-wireless-verify`, `kernel-series` und der Installationshinweis
  sprechen Deutsch, wenn `LANGUAGE`, `LC_ALL`, `LC_MESSAGES` oder `LANG` es
  verlangen (braucht die optionale Abhängigkeit `gettext`). Befehle, Optionen,
  `PASS`, `WARN`, `FAIL`, `INFO` und die letzte Zeile des Berichts sind in jeder
  Sprache gleich; `LC_ALL=C` liefert die englischen Texte. Die Beschreibung des
  pacman-Hooks und die Kernelmeldungen bleiben englisch.
- Deutsche Doku: `README.de.md` (auch mit dem Paket installiert) und `docs/de/`.
- Der Paketinhalt unterscheidet sich von 20261124.01 im Makefile, README, `po/`, `tools/kernel-series`
  und `tools/macbook91-wireless-verify`; Patches, `series/` und `dkms.conf` sind gleich.
  Tests: `make test` 68 ok, 0 failed. Nicht auf der Hardware gelaufen.

## 20261124.01 (2026-11-24)

Keine Treiberänderung. Der Bericht von `macbook91-wireless-verify` ist im
Terminal farbig.

- Im Terminal zeigt jede Zeile ein Symbol und das Urteil in der Farbe seiner
  Rolle (grün PASS, gelb WARN, rot FAIL, cyan INFO), den Prüfnamen fett und die
  Einzelheit gedimmt; die letzte Zeile trägt Urteil und Summen. `NO_COLOR`
  schaltet die Farbe ab. In einer Pipe oder Datei bleibt der Bericht reiner Text
  wie bisher, mit der letzten Zeile `PASS: 0 FAIL, 0 WARN`.
- Das Quellarchiv unterscheidet sich von 20261119.01 nur in
  `tools/macbook91-wireless-verify` und `VERSION`; die Modulkennungen sind
  unverändert.
- Tests: `make test` 64 ok, 0 fehlgeschlagen. Die Module wurden für diese Version
  nicht gebaut; nicht auf der Hardware gelaufen.

## 20261119.01 (2026-11-19)

Keine Treiberänderung. Die Doku ist für vier Leser neu geordnet; das Paket
liefert die kürzere README.

- README: 99 Zeilen, Installation und Prüfung oben. Einzelheiten nach `docs/`:
  `install.md`, `check.md`, `configuration.md`, `kernels.md`, `regdom.md`,
  `remove.md`. Die README im Paket (`/usr/share/doc/macbook91-wireless-dkms/`)
  verlinkt `docs/` nur auf der Repository-Seite.
- Für Entwickler: `docs/entwicklung/bauen.md` (Bauen aus einem Checkout, der
  Fetcher) und `docs/entwicklung/lizenzen.md`.
- `packaging/fetch-upstream.sh`: kürzerer `--help`-Text; Optionen und Verhalten
  sind unverändert.
- `make test`: die Lizenzprüfung überspringt die gerenderten Ansichten in
  `docs/entwicklung/ansichten`. Ergebnis: 63 ok, 0 fehlgeschlagen, 0
  übersprungen. `namcap`: keine Befunde zum PKGBUILD, das Paket hat die fünf
  bekannten Warnungen (`docs/NAMCAP.md`).
- `diff -r` der entpackten Archive von 20261115.01 und 20261119.01 (je 356
  Dateien) zeigt nur `README.md` und `VERSION`; die Modulkennungen sind
  unverändert. Die Module wurden für diese Version nicht gebaut; nicht auf der
  Hardware gelaufen.

## 20261115.01 (2026-11-15)

Keine Treiberänderung. Der Build holt die Kerneldateien vom GitHub-Spiegel
gregkh/linux, wenn git.kernel.org nicht antwortet (Runner von GitHub Actions
erreichten es nicht).

- `packaging/fetch-upstream.sh`: neue Option `--source auto|kernel.org|github`
  (Vorgabe `auto`). Jede Datei wird weiterhin gegen `packaging/upstream.lock`
  geprüft, egal welche Quelle sie lieferte.
- Die Module wurden für diese Version nicht gebaut; nicht auf der Hardware
  gelaufen.

## 20261109.01 (2026-11-09)

Keine Treiberänderung. Doku neu geschrieben: nummerierte Schritte, echte
Befehlsausgaben, je Schritt eine Prüfung und ein Weg zurück.

- Korrigiert: `sha256sum -c --ignore-missing SHA256SUMS` überspringt bei einem
  GitHub-Release nur die Zeile `.SRCINFO`; die README hatte drei Zeilen genannt.
- Nicht gebaut, nicht auf der Hardware gelaufen.

## 20261102.01 (2026-11-02)

Keine Treiberänderung. Texte der Werkzeuge überarbeitet.

- `macbook91-wireless-verify` gibt seine letzte Zeile (`FAIL: 1 FAIL, 0 WARN`)
  auch aus, wenn das Paket nicht installiert ist; die Hinweise nennen einen
  Befehl zum Kopieren.
- `tools/dev-wlan-swap.sh` meldet `WLAN connected after N s`.

## 20261026.02 (2026-10-26)

Keine Treiberänderung. Ausgabe und Hilfe aller Werkzeuge folgen einer Form.

**Inkompatibel:**

- Die Warnung des pacman-Hooks bei einem nicht unterstützten Kernel ist eine
  Zeile
  `macbook91-wireless: warning: kernel X (Linux Y) is not a kernel series macbook91-wireless supports`
  auf stderr mit eingerückter Erklärung (war ein Block `==> WARNING` auf
  stdout). Suche in pacman.log nach `macbook91-wireless: warning:`.
- `make` ohne Ziel listet Ziele und Variablen (installierte früher).
  `make install` ist unverändert.

Weitere Änderungen:

- Jedes Werkzeug kennt `--help` und `--version`. Fehler lauten
  `prog: error: text` auf stderr; falscher Aufruf endet mit 2, Fehlschlag mit 1.
- Nicht auf der Hardware gelaufen.

## 20261026.01 (2026-10-26)

Kernel-Serie 7.3, der LTS-Kernel als Vorgabe, ein Patchsatz. Die zwölf Patches
sind unverändert.

**Inkompatibel:** `macbook91-wireless-verify` meldet einen laufenden Kernel einer
nicht unterstützten Serie als FAIL (vorher WARN) und endet mit 1;
`patches/6.18/` und `patches/7.2/` sind durch ein `patches/` ersetzt.

- Linux 7.3 wird neben 6.18 (LTS) und 7.2 unterstützt. Mit 7.4 entfällt 7.2.
- Eine Liste der unterstützten Serien
  (`/usr/lib/macbook91-wireless/kernel-series`) speist DKMS,
  Installationshinweis, Prüfskript und einen neuen pacman-Hook, der nach einer
  Kernelinstallation vor einer nicht unterstützten Serie warnt.
- Das Paket hängt von `linux-cachyos-lts-headers` ab; `linux-cachyos-headers`
  ist der eine optionale Kernel.
- Nicht auf der Hardware gelaufen.

## 20261021.01 (2026-10-21)

Erstes Release im öffentlichen Repository. Keine Treiberänderung.

- README: Installation aus den Release-Dateien mit Prüfsummenkontrolle, Hinweis
  zur KI-Unterstützung, Lizenzübersicht.
- `LICENSES/GPL-3.0-or-later.txt` ergänzt; Rechnernamen in `diag/` durch
  `testhost` ersetzt; der Auszug aus Apples DSDT entfernt; Entwicklungshelfer in
  `tools/dev-*.sh` umbenannt. Nicht auf der Hardware gelaufen.

## 20261020.02 (2026-10-20)

Kernel 6.18 (CachyOS LTS) neben 7.2 unterstützt; die 7.2-Module sind
unverändert.

- Neue Patchreihe `patches/6.18/`: die zwölf Patches nur mit Zeilenversatz
  übertragen. Das Paket bringt je Serie einen Quellbaum mit.
- Unter `6.18.55-2-cachyos-lts` meldet das Prüfskript 0 FAIL, 0 WARN bei
  laufendem WLAN. Suspend/Resume, Bluetooth-Funktion und die Wiederherstellung
  durch Neubinden sind unter 6.18 nicht geprüft.

## 20261020.01 (2026-10-20)

- `macbook91-wireless-verify`: die P2P-Prüfung liest den letzten Wert
  `feature_disable`, den modprobe.d setzt, und testet Bit 0x10 (`0x30` und
  spätere Überschreibungen wurden falsch beurteilt).
- Eigene Dateien stehen unter GPL-3.0-or-later und nennen ihre Lizenz in einer
  SPDX-Zeile; die Dateien, die die Module bauen, bleiben GPL-2.0-or-later.

## 20261015.01 (2026-10-15)

- Bluetooth: die Korrektur der LE-Advertisements nimmt ihr Kennzeichen aus
  `bcm_data`; der Wechsel auf die bereits geltende Geschwindigkeit entfällt nur
  auf Macs. Setup ohne Warnungen, LE-Scan ohne
  "unknown advertising packet type".
- `macbook91-wireless-verify` liest das Journal ab dem Laden der Module.

## 20261014.01 (2026-10-14)

- WLAN: der Reset beim Aufwachen sperrt den Konfigurationsraum der übergeordneten
  Brücke, sodass der PCI-Kern nicht mehr `unlocked secondary bus reset` warnt;
  nach Beginn des Modulendes wird keine Wiederherstellung mehr eingereiht.
- `macbook91-wireless-verify` prüft `brcm/brcmfmac4350c2-pcie.bin`.
- Doku: Schritt zum Funkland, harmlose Meldungen.

## 20261013.01 (2026-10-13)

Erstes Release. Paket `macbook91-wireless-dkms` für Linux 7.2 aus den Quellen
v7.2.9 von kernel.org und zehn Patches:

- WLAN: Reset beim Systemschlaf (`pm_reset`), Wiederherstellung einer hängenden
  Firmware durch Trennen, Bus-Reset und neues Erkennen (`reset_rebind`), stiller
  Abbau, normale Zustände dieser Firmware auf Debug-Stufe.
- Bluetooth: ROM-Firmware ohne Patchsuche eingerichtet; reservierte Bits der
  LE-Advertisement-Ereignistypen gelöscht.
- Wi-Fi P2P über modprobe.d aus; `macbook91-wireless-verify` mit `--reload`.
- Nicht getestet: die lange gemischte Suspend-Serie, Bluetooth-Audio und
  Eingabegeräte über den Suspend.
