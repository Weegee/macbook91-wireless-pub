# Evidence: Bluetooth lock-out research (2026-12-15)

Raw reports of four claude-research runs (depth standard, German), behind [bluetooth-lockout.md](bluetooth-lockout.md). Each report lists its sources and its gaps. Kept unchanged.

---

## Run 1: BlueZ/Kernel-Workarounds gegen Disconnect 0x17 Repeated Attempts

Frage: BlueZ main.conf und Linux-Kernel-Optionen gegen den Controller-Zustand 'Repeated Attempts (0x17)' Disconnect nach Authentication Requested: ReconnectAttempts, ReconnectIntervals, JustWorksRepairing, FastConnectable, Event-Mask, Secure Connections; gibt es dokumentierte Linux-Workarounds oder Kernel-Quirks?
Stand: 2026-12-15 13:15, Tiefe standard, 0,59 USD API-Gegenwert, 3 min 17 s

### Kurzantwort

Keine der gefundenen Quellen nennt eine BlueZ-main.conf-Option, einen Kernel-Schalter, einen Modulparameter oder einen HCI-Quirk, die den Disconnect mit Reason 0x17 nach Authentication Requested bei Broadcom-Controllern verhindern [1][2][6][7][8][12][13]. ReconnectAttempts/-Intervals, JustWorksRepairing, FastConnectable und SecureConnections betreffen andere Abläufe wie Link-Loss-Reconnect, vom Peer gestartetes Repairing und Adapter-Modi [1][2]. Es fand sich auch kein Bugreport zu genau diesem Fehlerbild, daher bleibt HCI Reset die einzige bekannte Abhilfe (vorgegeben).

### Ergebnisse

### Ausgangslage
Es geht um einen BCM4350C0 per UART mit hci_uart_bcm, Linux 7.3 und bluez 5.88. Der Controller sendet nach Authentication Requested kein Link Key Request, sondern ein Vendor-Event und trennt mit 0x17. Nur ein HCI Reset hilft (vorgegeben).

### P1 – main.conf-Optionen (BlueZ)
| Option | Dokumentierte Wirkung | Bezug zu 0x17 |
|---|---|---|
| ReconnectAttempts (Beispielwert 7, 0 = aus) / ReconnectIntervals (1,2,4,8,16,32,64 s) | Wiederverbinden nach Link Loss [1] | keiner: policy.c reconnectet nur bei TIMEOUT oder LOCAL_HOST_SUSPEND [2] |
| JustWorksRepairing (never/confirm/always, Default never) | Policy für Just-Works-Repairing, das der Peer startet [1] | keiner: gilt nicht für ein vom Host gestartetes Authentication Requested mit gespeichertem Key (abgeleitet) |
| FastConnectable (Default false) | schnelleres Verbinden bei höherem Stromverbrauch [1] | nicht belegt |
| SecureConnections (off/on/only, Default on) | SC-Setting und CTKD [1] | nicht belegt |
| ReconnectUUIDs, ResumeDelay, AlwaysPairable, KeySize, EKSOpportunistic | weitere Policy- und Sicherheitsoptionen [1] | keine adressiert 0x17 [1] |

- In device.c gibt es keinen eigenen Handler für HCI 0x17. Auth-Fehler werden bis AUTH_FAILURES_THRESHOLD=3 gezählt, danach schaltet ein Retry-Callback Auto-Connect wieder ein. Solche Disconnects meldet BlueZ als org.bluez.Reason.Authentication [3].
- Seit BlueZ 5.83 trennt bluetoothd nach einem Authentifizierungsfehler selbst die Verbindung und meldet br-connection-key-missing (Commit 00969bd) [10][5].
- Issue #1545 nennt dafür als Workarounds einen Neustart des Dienstes, das Abschalten von KDE-Connect-BT und ein Downgrade auf 5.80. Von 0x17 ist dort nicht die Rede [11].
- In den bluez-Issues bringt eine Suche nach „Repeated Attempts“ nur #131, einen Vorschlag für einen D-Bus-Fehlerenum [4].
- Bewertung: Das Host-seitige Trennen ab 5.83 erklärt nicht, warum der Controller selbst Reason 0x17 meldet. Keine main.conf-Option greift in den Zustand des Controllers ein (abgeleitet).

### P2 – Kernel-Optionen
- hci_bcm.c hat nur den Modulparameter irq_polarity. Gesetzt wird dort nur HCI_QUIRK_USE_BDADDR_PROPERTY bzw. INVALID_BDADDR. Für Auth, Link Key, Event Mask oder Vendor-Events gibt es keine Logik [7][12].
- Die Quirk-Liste in hci.h enthält nichts für Secure Connections, SSP oder Event Mask. Am nächsten kommen RESET_ON_CLOSE, BROKEN_STORED_LINK_KEY, BROKEN_FILTER_CLEAR_ALL (betrifft den Event-Filter, nicht die Event Mask) und BROKEN_WRITE_AUTH_PAYLOAD_TIMEOUT (für Actions ATS2851) [8].
- hci_link_key_request_evt beantwortet ein Link Key Request mit Reply bzw. Negative Reply. Im gelesenen Abschnitt wird 0x17 nicht behandelt [15]. Weil der Controller das Event gar nicht sendet, liegt der Fehler vor diesem Host-Pfad [15] (abgeleitet).
- HCI_QUIRK_RESET_ON_CLOSE [8] würde den bekannten Reset bei jedem Schließen des Geräts automatisch auslösen. Als Mittel gegen 0x17 ist er aber nicht dokumentiert (abgeleitet).

### P3 – Workarounds, Bugreports, Quirks
- btbcm.c hat keine Modulparameter. Gesetzt werden nur INVALID_BDADDR, BROKEN_READ_TRANSMIT_POWER (bei Apple-DMI) und STRICT_DUPLICATE_FILTER [6][13].
- Ein verwandter Apple-Fall aus Asahi (BCM4378/4387) betraf BLE-Pairing und wurde mit dem Quirk BROKEN_LE_CODED gelöst. 0x17 kommt darin nicht vor [9].
- Launchpad 2000108 (AirPods Max, Ubuntu 22.10) nennt weder Broadcom noch 0x17 noch einen Workaround [14].
- Ein dokumentierter Workaround oder Quirk für dieses Fehlerbild wurde nicht gefunden [6][7][9][13][14].

### Abdeckung

1. Welche BlueZ-main.conf-Optionen (ReconnectAttempts, ReconnectIntervals, JustWorksRepairing, FastConnectable, SecureConnections, weitere) beeinflussen bei BlueZ…: teilweise belegt [1][2][3][4][5][10][11], es fehlt: device.c wurde nicht gelesen. Eine Quelle, die 0x17 mit einer main.conf-Option verknüpft, wurde nicht gefunden. Die Wirkung der Optionen stammt nur aus der main.conf-Beschreibung.
2. Welche Linux-Kernel-Optionen (z. B. HCI Event Mask, Secure Connections Only, btusb/hci_uart Modulparameter, mgmt/debugfs-Schalter) lassen sich unter Linux 7.x…: teilweise belegt [8][12][15], es fehlt: mgmt.c, debugfs-Schalter (sc_only, force_bredr_smp), Event Mask und btusb-Parameter wurden nicht gelesen. hci_event.c wurde nur bis Offset 200000 gelesen. Belege für Schalter gegen 0x17 fehlen.
3. Gibt es dokumentierte Linux-Workarounds, Bugreports oder Kernel-Quirks (z. B. HCI_QUIRK_* in hci_bcm/btbcm) für Broadcom-Controller, die Authentication Request…: teilweise belegt [6][7][9][12][13][14], es fehlt: Kein Bugreport, Patch oder Quirk zu Broadcom mit 0x17 und fehlendem Link Key Request gefunden. Die Bugzilla-Seite 220061 lieferte zuvor 403 und beschreibt ohnehin ein anderes Problem. t2linux und Patch-RAM für BCM4350C0 wurden nicht geprüft.

### Lücken und nicht Geprüftes

- P1: Die Wirkung der Optionen stammt nur aus der main.conf-Beschreibung und aus policy.c in der HEAD-Version, nicht aus Version 5.88 [1][2].
- P1: device.c wurde nur zur Hälfte gelesen [3].
- P1: Keine gefundene Quelle verknüpft 0x17 mit einer main.conf-Option.
- P2: mgmt.c, die debugfs-Schalter (sc_only, force_bredr_smp), die Event-Mask-Behandlung und die btusb-Parameter wurden nicht gelesen.
- P2: hci_event.c wurde nur bis Offset 200000 gelesen, daher fehlen Belege für Schalter gegen 0x17.
- P3: Es wurde kein Bugreport, Patch oder Quirk zu Broadcom mit 0x17 und fehlendem Link Key Request gefunden. Bugzilla antwortete mit 403 (Bug 220061 betrifft ohnehin ein anderes Problem), und die lore-Suche brachte nichts Passendes.
- P3: t2linux und Firmware-Patch-RAM für den BCM4350C0 als möglicher Workaround wurden nicht geprüft.

### Quellen

1. bluez src/main.conf: https://raw.githubusercontent.com/bluez/bluez/HEAD/src/main.conf (ohne Datum; abgerufen 2026-12-15)
2. bluez plugins/policy.c: https://raw.githubusercontent.com/bluez/bluez/HEAD/plugins/policy.c (ohne Datum; abgerufen 2026-12-15)
3. bluez src/device.c: https://raw.githubusercontent.com/bluez/bluez/HEAD/src/device.c (ohne Datum; abgerufen 2026-12-15)
4. GitHub issue search: https://api.github.com/search/issues?q=repo:bluez/bluez+%22Repeated+Attempts%22 (ohne Datum; abgerufen 2026-12-15)
5. KDE Bug 506319: https://bugs.kde.org/show_bug.cgi?id=506319 (ohne Datum; abgerufen 2026-12-15)
6. drivers/bluetooth/btbcm.c: https://raw.githubusercontent.com/torvalds/linux/HEAD/drivers/bluetooth/btbcm.c (ohne Datum; abgerufen 2026-12-15)
7. drivers/bluetooth/hci_bcm.c: https://raw.githubusercontent.com/torvalds/linux/HEAD/drivers/bluetooth/hci_bcm.c (ohne Datum; abgerufen 2026-12-15)
8. include/net/bluetooth/hci.h: https://raw.githubusercontent.com/torvalds/linux/HEAD/include/net/bluetooth/hci.h (ohne Datum; abgerufen 2026-12-15)
9. AsahiLinux/linux issue 177: https://github.com/AsahiLinux/linux/issues/177 (ohne Datum; abgerufen 2026-12-15)
10. device: Reply br-connection-key-missing on connection bonding error: https://github.com/bluez/bluez/commit/00969bdb17ea01af8722d5bdcf8b2c19e06e9456 (ohne Datum; abgerufen 2026-12-15)
11. bluez issue 1545: https://github.com/bluez/bluez/issues/1545 (Stand 2025-12-02; abgerufen 2026-12-15)
12. drivers/bluetooth/hci_bcm.c: https://raw.githubusercontent.com/torvalds/linux/master/drivers/bluetooth/hci_bcm.c (ohne Datum; abgerufen 2026-12-15)
13. drivers/bluetooth/btbcm.c: https://raw.githubusercontent.com/torvalds/linux/master/drivers/bluetooth/btbcm.c (ohne Datum; abgerufen 2026-12-15)
14. Launchpad Bug 2000108: https://bugs.launchpad.net/bugs/2000108 (Stand 2022-12; abgerufen 2026-12-15)
15. Linux net/bluetooth/hci_event.c: https://raw.githubusercontent.com/torvalds/linux/master/net/bluetooth/hci_event.c (ohne Datum; abgerufen 2026-12-15)

### Methode

- Plan opus/low, 0,05 USD; Tiefe standard vorgegeben
- Recherche: 4 Rechercheure sonnet/medium, 5 Suchen, 34 Runden, 0,41 USD
- Runden: 3, davon Nachrecherche 2 (2 Rechercheure); gelesene Seiten: 15
- Vorgaben: Faktendatei
- Bericht opus/medium, 0,14 USD
- Befunde: 24, davon 23 geprüft, 1 abgeleitet, 0 nicht geprüft; Quellen: 15
- Rohdaten: ~/.cache/claude-research/20261215-131547-bluez-main-conf-und-linux-kernel-optione

---

## Run 2: BCM4350C0 Bluetooth: Fehler 0x17 Repeated Attempts, Patch-RAM, Vendor-

Frage: Broadcom BCM4350 / BCM4350C0 Firmware: bekannte Fehler 'Repeated Attempts' (HCI error 0x17) Zähler/Sperre für Pairing- oder Authentifizierungsversuche; Patch-RAM-Stände (BCM4350C0 hcd) aus Boot Camp, macOS, linux-firmware, Raspberry Pi/Infineon; herstellerspezifische HCI-Befehle (OGF 0x3F) zum Zurücksetzen oder Abschalten; reverse-engineerte Analysen (InternalBlue, Firmware-Analysen)
Stand: 2026-12-15 13:15, Tiefe standard, 0,64 USD API-Gegenwert, 2 min 47 s

### Kurzantwort

Die Recherche hat keinen bekannten Fehlerbericht zu BCM4350/BCM4350C0 mit HCI-Fehler 0x17 gefunden und auch keine Beschreibung des internen Zählers. Belegt ist nur die allgemeine Bedeutung von 0x17: eine Zeitsperre nach fehlgeschlagenen Versuchen [9]. Eine BCM4350C0-.hcd ist nur als Cypress-Datei cyw_bt/CYW4350C0.1BB.hcd von 2018 belegt [11]. Aus Boot Camp, macOS, linux-firmware und Raspberry Pi ist keine solche Datei belegt; dort gibt es nur BCM4350C5-Dateien aus Dell-Treibern [4][10] oder gar keine [5]. Ein Vendor-Befehl (OGF 0x3F), der die Sperre zurücksetzt, und eine Reverse-Engineering-Analyse der Repeated-Attempts-Logik wurden nicht gefunden [6][7][8][12][13].

### Ergebnisse

### P1: Fehlerberichte zu 0x17 und Zählermechanismus
- Ein Bericht, der speziell BCM4350/BCM4350C0 mit 0x17 beim Pairing oder bei der Authentifizierung beschreibt, wurde nicht gefunden.
- Belegt ist nur die allgemeine Definition, und zwar aus einer Sekundärquelle: Mit 0x17 „Repeated Attempts“ lehnt der Controller eine Authentifizierung oder ein Pairing ab, weil seit dem letzten fehlgeschlagenen Versuch zu wenig Zeit vergangen ist [9]. Das ist nicht Broadcom-spezifisch [9].
- Wie Zähler und Sperre in der Firmware funktionieren (Schwelle, Backoff-Dauer, Rücksetzen), ist in keiner gelesenen Quelle beschrieben.
- Zum Fehlerbild: Laut Definition müsste ein fehlgeschlagener Versuch vorausgegangen sein [9]. Dass nur ein HCI Reset hilft (vorgegeben), passt dazu, dass der Zustand bis zum Reset im Controller bleibt (abgeleitet).

### P2: BCM4350(C0)-Patch-RAM-Dateien

| Quelle | Datei | Version/Build | Chip |
|---|---|---|---|
| Cypress/Murata-Patch-Set (2018) | cyw_bt/CYW4350C0.1BB.hcd, 78697 Bytes | nur Kennung „1BB“ | 4350C0 [11] |
| Dell-Windows-Treiber 12.0.1.720 | BCM4350C5_003.006.007.0095.1703.hex, mit hex2hcd umgewandelt zu brcm/BCM-0a5c-6412.hcd | 003.006.007.0095.1703 | 4350C5, USB [4] |
| winterheart/broadcom-bt-firmware | BCM4350C5-0a5c-6412/6413/6414.hcd | – | 4350C5, USB [10] |
| RPi-Distro/bluez-firmware | keine 4350-Datei, nur BCM43430A1, 43430B0, 4343A2, 4345C0, 4345C5 | – | – [5] |
| Boot Camp, macOS, linux-firmware | nicht gefunden | – | – |

- Die Dell-Datei steht unter einer Lizenz, die die Weitergabe verbietet [4].
- In der Subversionstabelle von btbcm steht nur BCM4350C5 (USB, 0x6607, 003.006.007); einen BCM4350C0-Eintrag gab es im ausgewerteten Auszug nicht [1].
- So lädt Linux die Datei: Bei UART-Geräten sucht btbcm u. a. nach brcm/<hw_name>.hcd und brcm/BCM.hcd [1]. hci_bcm erkennt Intel-Macs gesondert (ACPI BTLP/BTPU/BTPD), die Firmware-Suche selbst liegt aber in btbcm [2].
- Auf MacBooks ist die Meldung, dass brcm/BCM.hcd fehlt, laut Maintainer normal, weil der Controller schon Apples eigene Firmware enthält [3].
- Ob eine fremde .hcd (etwa CYW4350C0.1BB) auf dem MacBook9,1 läuft, ist unbelegt. Der Controller hat ROM-Build 1532 (vorgegeben). Die Cypress-Datei hat nur die Kennung „1BB“ [11], deshalb lässt sich nicht prüfen, ob sie zu diesem ROM passt (abgeleitet).

### P3: Vendor-HCI-Befehle (OGF 0x3F)
- Ein OGF-0x3F-Befehl, der den Repeated-Attempts-Zähler zurücksetzt oder abschaltet, ist nicht dokumentiert.
- InternalBlue kennt diese Vendor-Befehle: Write_RAM 0xFC4C, Read_RAM 0xFC4D, Launch_RAM 0xFC4E, InstallPatches 0xFC4F und Invalidate_Flash_and_Reboot 0xFC17, dazu Peek/Poke [6]. Einen Reset für einen Pairing-Zähler gibt es darunter nicht [6].
- Linux btbcm nutzt Vendor-Opcodes nur für BD-Adresse, PCM, Minidriver-Download und Info-Reads: 0xfc01, 0xfc1c, 0xfc1d, 0xfc2e, 0xfc5a, 0xfc6e, 0xfc79 [7]. Keiner davon betrifft den Pairing-Zähler [7].
- Theoretisch könnte man den Zustand per Read_RAM/Write_RAM direkt im Speicher ändern [6][12]. Die Speicheradresse ist aber unbekannt, und auf manchen Plattformen sind Write/Read RAM nach der Treiberinitialisierung gesperrt (Spectra) [8] (abgeleitet).

### P4: Erkenntnisse aus Reverse-Engineering
- Das InternalBlue-Paper beschreibt Write_RAM, Read_RAM und Launch_RAM als sicherheitskritisch, weil installierte Patches nicht geprüft werden [12]. Zu BCM4350, zum Link Key Request oder zu Repeated Attempts sagt es nichts [12].
- Die InternalBlue-Projektseite nennt KNOB- und BIAS-Prototypen über LMP-Nachrichten. Zu Repeated Attempts, Vendor-Events oder zur Link-Key-Request-Behandlung steht dort nichts [8].
- Frankenstein ist auf CYW20735/CYW20819 ausgerichtet und sagt nichts zu BCM4350, Link-Keys oder Authentifizierung [13].
- Warum der Controller statt eines Link Key Request ein Vendor-Event mit Disconnect 0x17 sendet (vorgegeben), erklärt keine der gelesenen Quellen.

### Abdeckung

1. Welche bekannten Fehler oder Berichte gibt es zu Broadcom BCM4350/BCM4350C0 Bluetooth-Firmware, bei denen der Controller Authentifizierung/Pairing mit HCI-Fehl…: teilweise belegt [9], es fehlt: Keine Quelle zu bekannten BCM4350-Fehlern mit 0x17 oder zum Zählermechanismus (Schwelle, Backoff, Rücksetzen) gefunden. Bugzilla und lore gaben 403.
2. Welche Patch-RAM-Dateien (BCM4350C0 .hcd) existieren aus Boot Camp-Treibern, macOS, linux-firmware und Raspberry Pi/Infineon (cypress), mit Versionen/Build-Num…: teilweise belegt [1][2][3][4][5][10][11], es fehlt: Keine BCM4350C0-.hcd mit Build-Nummer aus Boot Camp, macOS oder linux-firmware gefunden. Ob sich eine Datei auf dem MacBook9,1 laden lässt, ist unbelegt. Die winterheart-Liste habe ich nur zum Teil gelesen, der Rest ist nicht geprüft.
3. Welche herstellerspezifischen Broadcom-HCI-Befehle (OGF 0x3F) sind bekannt, um den Repeated-Attempts-Zähler oder die Sperre zurückzusetzen oder abzuschalten, o…: teilweise belegt [6][7], es fehlt: Kein OGF-0x3F-Befehl zum Zurücksetzen des Zählers gefunden. Die Suche nach InternalBlue ergab nichts Brauchbares. Android libbt-vendor wurde nicht geprüft.
4. Was zeigen reverse-engineerte Analysen (InternalBlue, Firmware-Analysen von Broadcom/Cypress-Bluetooth-Chips) über die Repeated-Attempts-Logik, Vendor-Events u…: teilweise belegt [8][12][13], es fehlt: Keine Quelle zur Repeated-Attempts-Logik, zu Vendor-Events bei Authentifizierungsfehlern und zur Link-Key-Request-Behandlung in Broadcom-Firmware. Versucht: InternalBlue-README geladen und eine Suche. Nicht geladen wurden Frankenstein, btbcm.c, libbt-vendor/brcm, InternalBlue-docs (keychange.md) und das BIAS-Paper.

### Lücken und nicht Geprüftes

- P1: Es wurde kein Fehlerbericht zu BCM4350/BCM4350C0 mit 0x17 gefunden. Kernel-Bugzilla (110901) und lore antworteten mit HTTP 403, die bluez-Issues wurden nicht durchsucht.
- P1: Wie Zähler und Sperre in der Firmware arbeiten (Schwelle, Backoff-Dauer, Rücksetzen), ist nicht belegt.
- P1: Die Definition von 0x17 stammt aus einer Sekundärquelle und wurde nicht mit der Bluetooth Core Specification abgeglichen.
- P2: Eine BCM4350C0-.hcd mit Build-Nummer aus Boot Camp, macOS oder linux-firmware wurde nicht gefunden. Das linux-firmware-Log tauchte nur als Suchtreffer auf und wurde nicht gelesen, der Abruf der Mailingliste scheiterte mit 403.
- P2: Die winterheart-Liste wurde nur teilweise gelesen, die Datenbank-Suche dort scheiterte mit 401.
- P2: Ob sich eine externe .hcd (z. B. CYW4350C0.1BB.hcd) auf dem MacBook9,1 mit ROM-Build 1532 laden lässt und funktioniert, ist unbelegt.
- P3: Es wurde kein OGF-0x3F-Befehl zum Zurücksetzen oder Abschalten des Repeated-Attempts-Zählers gefunden. Android libbt-vendor/brcm wurde aus Budgetgründen nicht geprüft.
- P4: Es wurde keine Analyse zur Repeated-Attempts-Logik, zu Vendor-Events bei Authentifizierungsfehlern oder zur Link-Key-Request-Behandlung gefunden. InternalBlue-docs (keychange.md), das BIAS-Paper und libbt-vendor wurden nicht geladen.

### Quellen

1. drivers/bluetooth/btbcm.c: https://raw.githubusercontent.com/torvalds/linux/HEAD/drivers/bluetooth/btbcm.c (ohne Datum; abgerufen 2026-12-15)
2. drivers/bluetooth/hci_bcm.c: https://raw.githubusercontent.com/torvalds/linux/HEAD/drivers/bluetooth/hci_bcm.c (ohne Datum; abgerufen 2026-12-15)
3. macbook12-bluetooth-driver issue 10: https://github.com/leifliddy/macbook12-bluetooth-driver/issues/10 (Stand 2021-01-23; abgerufen 2026-12-15)
4. Missing bluetooth firmware for Broadcom BCM4350 (Dell XPS 2016 13/15): https://bugs.launchpad.net/bugs/1599154 (ohne Datum; abgerufen 2026-12-15)
5. RPi-Distro/bluez-firmware contents: https://api.github.com/repos/RPi-Distro/bluez-firmware/contents/debian/firmware/broadcom (ohne Datum; abgerufen 2026-12-15)
6. internalblue/hci.py: https://raw.githubusercontent.com/seemoo-lab/internalblue/master/internalblue/hci.py (ohne Datum; abgerufen 2026-12-15)
7. drivers/bluetooth/btbcm.c: https://raw.githubusercontent.com/torvalds/linux/master/drivers/bluetooth/btbcm.c (ohne Datum; abgerufen 2026-12-15)
8. seemoo-lab/internalblue: https://github.com/seemoo-lab/internalblue (ohne Datum; abgerufen 2026-12-15)
9. Bluetooth Error Codes: Meanings, Causes & Fixes: https://www.rfwireless-world.com/terminology/bluetooth-error-codes-and-fixes-guide (ohne Datum; abgerufen 2026-12-15)
10. winterheart/broadcom-bt-firmware brcm contents: https://api.github.com/repos/winterheart/broadcom-bt-firmware/contents/brcm (ohne Datum; abgerufen 2026-12-15)
11. brcm, cyw_bt: Add latest Cypress/Murata firmware: https://lists.infradead.org/pipermail/linux-arm-kernel/2018-April/572794.html (Stand 2018-04-20; abgerufen 2026-12-15)
12. InternalBlue paper: https://ar5iv.arxiv.org/html/1905.00631 (ohne Datum; abgerufen 2026-12-15)
13. seemoo-lab/frankenstein: https://github.com/seemoo-lab/frankenstein (ohne Datum; abgerufen 2026-12-15)

### Methode

- Plan opus/low, 0,05 USD; Tiefe standard vorgegeben
- Recherche: 6 Rechercheure sonnet/medium, 8 Suchen, 43 Runden, 0,45 USD
- Runden: 3, davon Nachrecherche 2 (4 Rechercheure); gelesene Seiten: 14
- Vorgaben: Faktendatei
- Bericht opus/medium, 0,15 USD
- Befunde: 17, davon 17 geprüft, 0 abgeleitet, 0 nicht geprüft; Quellen: 13
- Rohdaten: ~/.cache/claude-research/20261215-131547-broadcom-bcm4350-bcm4350c0-firmware-beka

---

## Run 3: MacBook-Broadcom-Bluetooth: NVRAM, ACPI, Link Keys und AirPods unter L

Frage: MacBook Bluetooth (BCM4350/BCM4364 etc.) Apple-Firmware: NVRAM-Variablen bluetoothActiveControllerInfo / bluetoothInternalControllerInfo, ACPI-Methoden BCM2E7C, von EFI geschriebene Stored Link Keys, Verhalten des Controllers nach Linux-Betrieb; Berichte zu AirPods-Verbindungsproblemen unter Linux 'Permission denied' avdtp 'Repeated Attempts'
Stand: 2026-12-15 13:15, Tiefe standard, 0,77 USD API-Gegenwert, 3 min 42 s

### Kurzantwort

Belegt ist nur P2. hci_bcm.c bindet BCM2E7C über ACPI ein und steuert auf Intel-Macs Wake und Power über die Apple-Methoden BTLP, BTPU und BTPD statt über GPIOs [1]. Die NVRAM-Variablen sind nur als Binärdaten ohne dokumentierten Inhalt belegt [2][8]. Dass EFI Link Keys in den Controller schreibt, ist ebenso wenig belegt wie das Vendor-Event-/0x17-Verhalten und passende AirPods-Berichte mit Workarounds wie HCI Reset oder Delete Stored Link Key.

### Ergebnisse

### Ausgangslage
Eingesetzt sind ein BCM4350C0 im MacBook9,1 (UART, ROM-Build 1532, ohne Patch-RAM-Datei), Linux 7.3 mit hci_uart_bcm und bluez 5.88 (vorgegeben). Beim Fehler schickt der Host Authentication Requested an die gekoppelten AirPods Pro (Link-Key Typ 4). Der Controller fragt dann nicht per Link Key Request beim Host nach. Stattdessen sendet er ein Vendor-Event und trennt mit Reason 0x17. Nur ein HCI Reset hilft (vorgegeben).

### P1: NVRAM-Variablen bluetoothActiveControllerInfo / bluetoothInternalControllerInfo
- Beide stehen als macOS-NVRAM-Variablen in einer Liste, nur mit Kurzbeschreibung („Bluetooth active/internal controller information“) und ohne Format oder Beispielwerte [2].
- Die Asahi-NVRAM-Doku ordnet beide unter „Hardware“ ein, mit dem Typ „binary“ (URL-kodierte Binärdaten). Zum Inhalt sagt sie nichts [8].
- In einem Hackintosh-Forum erscheint bluetoothInternalControllerInfo als DATA mit lauter Nullen. Die Deutung dort stützt sich auf eine zitierte KI-Antwort [6].
- Ein OpenCore-Issue setzt die Variable in config.plist auf Nullbytes, um Bluetooth unter macOS Sonoma zu stabilisieren [7]. Daraus folgt nur, dass sie Bluetooth unter macOS beeinflusst. Über den Inhalt sagt das nichts (abgeleitet).
- Auf Apple-Silicon-Macs liest asahi-btsync binäre Bluetooth-Geräteinformationen und Pairing-Keys aus dem NVRAM und überträgt sie in die bluez-Konfiguration [3]. Welche Variablen das sind, nennt die Manpage nicht [3].
- Dass hci_bcm.c oder btbcm.c diese Variablen lesen, ist nicht belegt. In den gelesenen Abschnitten von hci_bcm.c kommen sie nicht vor (abgeleitet aus [1]).

### P2: ACPI-Gerät BCM2E7C und hci_uart_bcm
- hci_bcm.c führt BCM2E7C in der ACPI-Match-Tabelle, ohne Driver-Data [1].
- Auf Intel-Macs (x86_apple_machine) ruft der Treiber bcm_apple_get_resources() auf. Diese Funktion holt den Handle der Methode BTLP und liest einen Init-Speed-Wert aus einem ACPI-Buffer. Außerdem setzt sie set_device_wakeup und set_shutdown auf Apple-eigene Funktionen [1].

| ACPI-Methode | Wirkung laut Treiber |
|---|---|
| BTLP | schaltet den BT_WAKE-Pin („Bluetooth Low Power“), Aufruf mit `!awake` [1] |
| BTPU | setzt BT_REG_ON auf high („Bluetooth Power Up“) [1] |
| BTPD | setzt BT_REG_ON auf low („Power Down“) [1] |

- Auf Nicht-Apple-Geräten nutzt der Treiber stattdessen die GPIOs device-wakeup (BT_WAKE), shutdown (BT_REG_ON) und den IRQ host-wakeup [1].
- Ein Power-Zyklus über BTPD/BTPU schaltet BT_REG_ON und damit die Versorgung des Chips (abgeleitet aus [1]). Ob dabei ein Controllerzustand wie ein Link-Key-Speicher verloren geht, ist nicht belegt.

### P3: Von EFI/macOS geschriebene Stored Link Keys und Controllerverhalten
- Belegt ist nur, dass macOS auf Apple-Silicon-Macs Pairing-Keys im NVRAM ablegt und asahi-btsync sie für bluez ausliest [3]. Diese Keys liegen im NVRAM, nicht im Controller (abgeleitet aus [3]).
- Für BCM4350/BCM4364 belegt keine Quelle, dass EFI oder macOS Keys per Write Stored Link Key in den Controller schreibt. Ebenso wenig belegt ist, dass der Controller dann mit einem Vendor-Event antwortet statt mit einem Link Key Request.

### P4: AirPods-/Broadcom-Fehlerberichte und Workarounds
| Quelle | Hardware | Fehlerbild | Workaround |
|---|---|---|---|
| [4] | AirPods 4 (Firmware) | L2CAP-Antwort auf AVDTP: erst „refused – no resources“, dann Pending/Success; A2DP fällt aus; mit AirPods-2-Firmware nicht | keiner genannt [4] |
| [5] | AirPods Pro, Intel AC 9462 | org.bluez.Error.Failed, „Connection reset by peer (104)“ | Löschen und neu koppeln half nur kurz; Vanilla-Kernel 5.9-rc1 [5] |
| [9] | Broadcom BCM2070, HP EliteBook, Marshall-Headset | avdtp „Discover: Connection timed out (110)“ | Link Key von Android übernehmen oder USB-Adapter [9] |

- In keinem dieser Berichte tauchen „Permission denied“ oder Disconnect 0x17 auf, und keiner betrifft ein MacBook [4][5][9].
- [9] zeigt, dass ein abweichender Link Key auf einem Broadcom-Controller zu avdtp-Fehlern passen kann (abgeleitet). Für das MacBook ist das nicht geprüft.
- HCI Reset als Workaround ist nur vorgegeben und nicht durch Quellen belegt (vorgegeben). Delete Stored Link Key als Workaround ist nicht belegt.

### Abdeckung

1. Was enthalten die Apple-NVRAM-Variablen bluetoothActiveControllerInfo und bluetoothInternalControllerInfo auf MacBooks (z. B. MacBook9,1 mit BCM4350), und beei…: teilweise belegt [2][3][6][7][8], es fehlt: Binärformat und Inhalt von bluetoothActiveControllerInfo und bluetoothInternalControllerInfo sind nicht belegt. Ebenso fehlt ein Beleg, dass hci_bcm.c oder btbcm.c die Variablen liest. Die MacRumors-Seiten lieferten 403, krypted.com und die Asahi-Seite nannten nur „binary“.
2. Was machen die ACPI-Methoden bzw. das Gerät BCM2E7C auf Apple-MacBooks (Power, Reset, Wake-GPIOs) und wie nutzt der Linux-Treiber hci_uart_bcm sie: belegt [1]
3. Schreibt Apple-EFI/macOS gespeicherte Link Keys (Stored Link Keys) in den Broadcom-Controller (BCM4350/BCM4364), und wie verhält sich der Controller danach unt…: teilweise belegt [3], es fehlt: Kein Beleg, dass EFI oder macOS Stored Link Keys in den BCM4350 oder BCM4364 schreibt. Auch das Controller-Verhalten unter Linux (Vendor-Event statt Link Key Request, Disconnect 0x17) ist nicht belegt. Der lore-Thread lieferte 403. Bluez-Issues und bugzilla.kernel.org habe ich nicht geprüft.
4. Welche Berichte gibt es zu AirPods-Verbindungsproblemen unter Linux mit 'Permission denied', avdtp-Fehlern oder Disconnect Reason 0x17 'Repeated Attempts' auf…: teilweise belegt [4][5][9], es fehlt: Keine Berichte zu AirPods mit „Permission denied“, avdtp-Fehlern oder Disconnect 0x17 auf MacBook oder Broadcom gefunden. Die Workarounds HCI Reset und Delete Stored Link Key sind nicht belegt. Der Patchwork-Patch war durch Anubis gesperrt. Zwei Suchen und mehrere Abrufe brachten nur Berichte zu anderer Hardware.

### Lücken und nicht Geprüftes

- P1: Binärformat und Inhalt von bluetoothActiveControllerInfo und bluetoothInternalControllerInfo sind nicht belegt, etwa ob sie Link Keys oder die Controller-Adresse enthalten. Die MacRumors-Seiten lieferten 403, krypted.com und die Asahi-Seite nannten nur „binary“.
- P1: Kein Beleg, dass hci_bcm.c oder btbcm.c die Variablen lesen oder dass sie unter Linux auf den BCM4350 wirken. btbcm.c soll laut Suchtreffer eine Broadcom-UEFI-Variable nur für die bdaddr nutzen; das wurde nicht geprüft.
- P1: Für bluetoothInternalControllerInfo gibt es nur Forenquellen, und deren Deutung stützt sich auf eine KI-Antwort. bluetoothActiveControllerInfo erscheint auf keiner abgerufenen Seite mit Werten.
- P2: Die Umsetzung von BTLP, BTPU und BTPD in der DSDT (GPIO-Zuordnung, _CRS, Init-Speed) ist nur indirekt aus dem Treiber belegt. Ein DSDT-Dump und lore-Patches wurden nicht gelesen.
- P3: Kein Beleg, dass EFI oder macOS Stored Link Keys in den BCM4350 oder BCM4364 schreibt, und keiner für das Verhalten unter Linux (Vendor-Event statt Link Key Request, Disconnect 0x17). Der lore-Thread lieferte 403, bluez-Issues und bugzilla.kernel.org wurden nicht geprüft.
- P4: Keine Berichte zu AirPods mit „Permission denied“, avdtp-Fehlern oder Disconnect 0x17 auf MacBooks oder Broadcom-Controllern. Die Workarounds HCI Reset und Delete Stored Link Key sind nicht belegt. Patchwork und das Arch-Wiki waren durch Anubis gesperrt, und die Suchen brachten nur Berichte zu anderer Hardware.

### Quellen

1. drivers/bluetooth/hci_bcm.c: https://raw.githubusercontent.com/torvalds/linux/HEAD/drivers/bluetooth/hci_bcm.c (ohne Datum; abgerufen 2026-12-15)
2. What's stored in NVRAM?: https://eclecticlight.co/2018/08/24/whats-stored-in-nvram/ (Stand 2018-08-24; abgerufen 2026-12-15)
3. asahi-btsync(1): https://manpages.debian.org/trixie/asahi-btsync/asahi-btsync.1.en.html (ohne Datum; abgerufen 2026-12-15)
4. AirPods 4 Bluetooth Firmware Bug in L2CAP: https://developer.apple.com/forums/thread/816622 (Stand 2026-02; abgerufen 2026-12-15)
5. FS#67652 - Can not connect to airpod pros via bluetooth: https://bugs.archlinux.org/task/67652 (Stand 2020-08-21; abgerufen 2026-12-15)
6. Ghost Apple Bluetooth UART device in Hackintosh System Information: https://www.insanelymac.com/forum/topic/362471-ghost-apple-bluetooth-uart-device-in-hackintosh-system-information/ (ohne Datum; abgerufen 2026-12-15)
7. valnoxy/t480-oc issue 136: https://www.github.com/valnoxy/t480-oc/issues/136 (Stand 2023-12-20; abgerufen 2026-12-15)
8. Asahi Linux NVRAM docs: https://asahilinux.org/docs/fw/nvram/ (ohne Datum; abgerufen 2026-12-15)
9. Arch Linux Forum Bluetooth thread: https://bbs.archlinux.org/viewtopic.php?pid=2301134 (ohne Datum; abgerufen 2026-12-15)

### Methode

- Plan opus/low, 0,04 USD; Tiefe standard vorgegeben
- Recherche: 5 Rechercheure sonnet/medium, 13 Suchen, 52 Runden, 0,58 USD
- Runden: 3, davon Nachrecherche 2 (3 Rechercheure); gelesene Seiten: 16
- Vorgaben: Faktendatei
- Bericht opus/medium, 0,14 USD
- Befunde: 16, davon 15 geprüft, 0 abgeleitet, 1 nicht geprüft; Quellen: 9
- Rohdaten: ~/.cache/claude-research/20261215-131547-macbook-bluetooth-bcm4350-bcm4364-etc-ap

---

## Run 4: AirPods Pro unter BlueZ: Disconnect 0x17 nach Gerätewechsel vermeiden

Frage: AirPods Pro unter Linux BlueZ: Verbindung scheitert nach Wechsel zwischen Geräten, Disconnect 0x17 Repeated Attempts, Link Key verloren; AirPods-Firmware, automatisches Umschalten (Automatic Device Switching), Anzahl gespeicherter Geräte, Zurücksetzen der Koppelung; wie lässt sich der erste Fehlschlag vermeiden?
Stand: 2026-12-15 13:15, Tiefe standard, 0,70 USD API-Gegenwert, 3 min 9 s

### Kurzantwort

Disconnect 0x17 (Repeated Attempts) bedeutet, dass der Controller eine Authentifizierung oder Kopplung ablehnt, weil seit dem letzten fehlgeschlagenen Versuch zu wenig Zeit vergangen ist [1]. Warum das nach einem Gerätewechsel der AirPods mit dem BCM4350C0 passiert und welche Rolle der Link Key spielt, belegt keine gefundene Quelle. Belegt sind: Das automatische Umschalten lässt sich auf Apple-Geräten abschalten [4][9], die AirPods Pro lassen sich über die Setup-Taste zurücksetzen [5], und die betreffenden main.conf-Optionen sind dokumentiert [2][10]. Einen nachgewiesenen BlueZ-Workaround gegen den ersten Fehlschlag ohne HCI-Reset gibt es nicht.

### Ergebnisse

### Ausgangslage (vorgegeben)
Der Controller ist ein BCM4350C0 (UART, ROM-Build 1532, ohne Patch-RAM) unter Linux 7.3 mit hci_uart_bcm und BlueZ 5.88. Auf Authentication Requested an die gekoppelten AirPods Pro (Link-Key Typ 4) schickt der Controller kein Link Key Request an den Host. Stattdessen sendet er ein Vendor-Event und trennt mit 0x17. Nur ein HCI-Reset hilft (vorgegeben).

### P1 – Ursache von 0x17
- Mit 0x17 „Repeated Attempts“ verweigert der Controller eine Authentifizierung oder Kopplung, weil seit dem letzten fehlgeschlagenen Versuch zu wenig Zeit verstrichen ist. Das ist eine Drosselung (Throttling) [1].
- Der Controller hält also offenbar intern einen vorherigen Versuch für fehlgeschlagen. Dieser Zustand scheint erst mit dem HCI-Reset zu verschwinden, und der Host bekommt davon nichts mit, weil kein Link Key Request kommt (abgeleitet).
- Ein Arch-Bugreport zu AirPods Pro beschreibt Verbindungsprobleme, die erst nach Löschen und Neu-Koppeln verschwinden, und das „nur beim ersten Mal“. Eine Ursache wird dort nicht geklärt, 0x17 kommt nicht vor [3].
- bluez #686 ist ein anderes Fehlerbild: Das Laden der Link Keys scheiterte mit 0x0d in Version 5.71 wegen eines falschen Adresstyps. Das wurde im Dezember 2023 behoben [6].
- Ein Fedora-44-Bug zu fehlendem Reconnect nach einem Power-Cycle erwähnt weder 0x17 noch einen Link-Key-Verlust. Er wurde als Duplikat eines A2DP/KDE-Bugs geschlossen [11].

### P2 – Firmware und automatisches Umschalten
- Das automatische Umschalten lässt sich pro Apple-Gerät abschalten:
  - iPhone/iPad: „Mit diesem Gerät verbinden“ auf „Bei letzter Verbindung mit diesem Gerät“ stellen [4][9].
  - Mac: „Connect to This Mac“ → „When Last Connected to This Mac“ [4][9].
  - Apple TV: „Suggest Nearby AirPods“ ausschalten [9].
  - Vision Pro: „Automatic Ear Detection“ ausschalten [9].
- Diese Einstellung greift nur auf Apple-Geräten mit derselben Apple-ID und aktuellem Betriebssystem. Eine bestimmte AirPods-Firmwareversion nennt Apple nicht [9].
- Wenn man das Umschalten auf allen Apple-Geräten abschaltet, sollten die AirPods seltener unbemerkt vom Linux-Host weggezogen werden. Ob das den 0x17-Fehler verhindert, ist nicht belegt (abgeleitet).

### P3 – Gerätespeicher und Zurücksetzen
- Laut einem Apple-Engineer gibt es kein dokumentiertes Limit für aktive Kopplungen. Unbegrenzt sind sie aber nicht, und oberhalb der Gerätekapazität kann es Probleme geben [7].
- Reset der AirPods Pro 1/2 nach Apple [5]:
  1. AirPods ins Case legen, Deckel schließen, 30 s warten.
  2. Auf dem iPhone „Dieses Gerät ignorieren“ wählen.
  3. Deckel öffnen und die Setup-Taste an der Rückseite etwa 15 s halten, bis die LED gelb und dann weiß blinkt.
- AirPods Pro 3 werden per Doppeltipp-Sequenz auf das Case zurückgesetzt [5].
- Danach müssen die AirPods auch unter Linux neu gekoppelt werden, weil der alte Link Key nicht mehr passt. Die genaue bluetoothctl-Abfolge ist nicht aus einer Quelle belegt (abgeleitet).
- Bei Dual-Boot rät ein Guide davon ab, das Gerät zu vergessen und neu zu koppeln. Stattdessen trägt man den Key in `/var/lib/bluetooth/<Adapter>/<Gerät>/info` unter `[LinkKey]` ein und startet bluetooth neu [8].
- Dasselbe Verfahren dürfte auch zwischen Linux und anderen Hosts derselben Hardware einen Link-Key-Konflikt vermeiden (abgeleitet).

### P4 – BlueZ-Einstellungen und Workarounds

| Option (main.conf) | Standard | Wirkung |
|---|---|---|
| ReconnectAttempts | 7 (auskommentiert), 0 = aus | nur Wiederverbinden nach Link-Verlust [2][10] |
| JustWorksRepairing | never | Richtlinie, wenn die Gegenstelle ein Just-Works-Repairing anstößt (never/confirm/always) [2][10] |
| Privacy | off | [2][10] |

- Keine dieser Optionen ist als Lösung gegen den ersten Fehlschlag belegt [2][10].
- Mit `JustWorksRepairing = always` oder `confirm` würde BlueZ ein vom Peer angestoßenes Re-Pairing zulassen. Das 0x17-Throttling sitzt aber im Controller, bevor der Host beteiligt ist. Ein Effekt ist daher fraglich (abgeleitet).
- Ein niedrigerer ReconnectAttempts-Wert könnte weitere Versuche innerhalb der Sperrzeit verringern. Das ist nicht geprüft (abgeleitet).
- Als funktionierende Notlösungen nennen die Berichte nur Entfernen und Neu-Koppeln oder einen Neustart [3][11]. Bei dir hilft bisher nur der HCI-Reset per power off/on (vorgegeben).

### Abdeckung

1. Warum trennt ein Bluetooth-Controller (z. B. Broadcom BCM4350C0) unter Linux BlueZ 5.88 die Verbindung zu AirPods Pro mit Disconnect Reason 0x17 (Repeated Atte…: teilweise belegt [1][3][6][11], es fehlt: Keine Quelle zur Ursache von Disconnect 0x17 nach dem Gerätewechsel, zu Link-Key-Verlust oder Pairing-Throttling. Die Bugzilla-Seite 220061 lieferte 403, und der Redhat-Bug erwähnt 0x17 nicht.
2. Welchen Einfluss haben AirPods-Pro-Firmware-Versionen und das automatische Umschalten (Automatic Device Switching) im Apple-Ökosystem auf Verbindungen mit Linu…: teilweise belegt [4][9], es fehlt: Keine Quelle zum Einfluss von AirPods-Firmwareversionen auf Linux-Hosts. Die Apple-Seite nennt keine Firmwareversion. Die Deaktivierung gilt nur für Apple-Geräte.
3. Wie viele gekoppelte Geräte speichern AirPods Pro, und wie setzt man die Kopplung zurück (AirPods-Reset, bluetoothctl remove/pair) ohne erneuten Link-Key-Verlu…: teilweise belegt [5][7][8][12], es fehlt: Anzahl der von AirPods Pro gespeicherten gekoppelten Geräte: nicht belegt; die Apple-Suche lieferte keine Zahl, der Forum-Thread war nicht abrufbar.; bluetoothctl remove/pair/trust/connect-Ablauf: keine gelesene Quelle; der Arch-Forum-Thread enthält ihn nicht.; Not checked: ob Remove/Pair nach AirPods-Reset den 0x17-Fehler vermeidet; Apple sagt nicht ausdrücklich, dass der Reset neue Keys erzeugt.
4. Welche BlueZ-Einstellungen (main.conf, z. B. ReconnectAttempts, JustWorksRepairing, Privacy) oder Workarounds vermeiden den ersten fehlgeschlagenen Verbindungs…: teilweise belegt [2][10], es fehlt: Kein belegter Workaround gegen den ersten Fehlschlag ohne HCI-Reset. Kernel-Quirks zu hci_bcm/btbcm habe ich nicht geprüft.

### Widersprüche

- Der Dual-Boot-Guide [8] rät davon ab, das Gerät zu vergessen und neu zu koppeln. Die Bugreports [3][11] nennen genau das als einzigen verlässlichen Workaround. Die Kontexte unterscheiden sich: geteilte Keys zwischen zwei Betriebssystemen gegenüber einem einzelnen Linux-Host.

### Lücken und nicht Geprüftes

- P1: Für Disconnect 0x17 nach einem AirPods-Gerätewechsel mit BCM4350C0 fand sich weder eine Quelle zur Ursache noch zur Rolle von Link-Key-Verlust und Throttling. Bugzilla 220061 lieferte 403, die übrigen Bugreports erwähnen 0x17 nicht.
- P1: Die Bedeutung von 0x17 stammt nur aus einer Sekundärseite [1], nicht aus der Bluetooth Core Specification selbst.
- P2: Keine Quelle beschreibt den Einfluss bestimmter AirPods-Firmwareversionen auf Linux-Hosts. Apple nennt keine Firmwareversion.
- P3: Eine konkrete Zahl der Geräte, die AirPods Pro speichern, ist nicht belegt. Apple nennt nur 'kein dokumentiertes Limit', ein Forenthread war nicht abrufbar.
- P3: Der Ablauf bluetoothctl remove/pair/trust/connect ist aus keiner gelesenen Quelle belegt, weil die Arch-Wiki-Seiten durch Anubis blockiert waren.
- P3: Nicht geprüft wurde, ob Entfernen und Neu-Koppeln nach einem AirPods-Reset den 0x17-Fehler dauerhaft vermeidet und ob der Reset neue Keys erzeugt.
- P4: Es gibt keinen belegten Workaround gegen den ersten Fehlschlag ohne HCI-Reset. Kernel-Quirks in hci_bcm/btbcm wurden nicht geprüft.

### Quellen

1. Bluetooth Error Codes: Meanings, Causes & Fixes: https://www.rfwireless-world.com/terminology/bluetooth-error-codes-and-fixes-guide (ohne Datum; abgerufen 2026-12-15)
2. bluez main.conf: https://raw.githubusercontent.com/bluez/bluez/HEAD/src/main.conf (ohne Datum; abgerufen 2026-12-15)
3. FS#67652 - Can not connect to airpod pros via bluetooth: https://bugs.archlinux.org/task/67652 (ohne Datum; abgerufen 2026-12-15)
4. Switch your AirPods to another device - Apple Support: https://support.apple.com/en-us/104988 (Stand 2026-10-07; abgerufen 2026-12-15)
5. Apple Support: AirPods zurücksetzen: https://support.apple.com/en-us/118531 (Stand 2026-10-13; abgerufen 2026-12-15)
6. bluez issue 686: https://github.com/bluez/bluez/issues/686 (Stand 2023-12-20; abgerufen 2026-12-15)
7. Apple Developer Forums: maximale Anzahl Bluetooth-Kopplungen: https://developer.apple.com/forums/thread/758064 (ohne Datum; abgerufen 2026-12-15)
8. Gist: Bluetooth-Pairing-Keys Dual Boot: https://gist.github.com/sugat009/7a9788350d3738e58bb51a2094af1bb1 (ohne Datum; abgerufen 2026-12-15)
9. Switch your AirPods to another device: https://support.apple.com/104988 (Stand 2026-10-07; abgerufen 2026-12-15)
10. bluez src/main.conf: https://kernel.googlesource.com/pub/scm/bluetooth/bluez/+/master/src/main.conf (ohne Datum; abgerufen 2026-12-15)
11. Bluetooth devices fail to reconnect after power cycle on Fedora 44: https://bugzilla.redhat.com/show_bug.cgi?id=2467973 (Stand 2026-05-08; abgerufen 2026-12-15)
12. Arch Linux Forum thread 305253: https://bbs.archlinux.org/viewtopic.php?id=305253 (Stand 2025-04-29; abgerufen 2026-12-15)

### Methode

- Plan opus/low, 0,04 USD; Tiefe standard vorgegeben
- Recherche: 6 Rechercheure sonnet/medium, 10 Suchen, 48 Runden, 0,51 USD
- Runden: 3, davon Nachrecherche 2 (4 Rechercheure); gelesene Seiten: 18
- Vorgaben: Faktendatei
- Bericht opus/medium, 0,15 USD
- Befunde: 17, davon 17 geprüft, 0 abgeleitet, 0 nicht geprüft; Quellen: 12
- Rohdaten: ~/.cache/claude-research/20261215-131547-airpods-pro-unter-linux-bluez-verbindung
