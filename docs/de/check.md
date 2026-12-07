# Den Zustand prüfen

Rufe das Prüfskript ohne Optionen auf. Es braucht kein root:

```fish
macbook91-wireless-verify
```

Ausgabe auf dem Testrechner mit deutscher Sprache (Kernel 7.3.7-2-cachyos,
Paket 20261124.01, 2026-12-07, Prüfskript aus dem Quellbaum; die deutsche
Ausgabe kommt erst mit dem nächsten Release ins Paket):

```text
INFO  Paket 20261124.01, laufender Kernel 7.3.7-2-cachyos
PASS  Kernel-Serie: Kernel 7.3.7-2-cachyos gehört zu Linux 7.3, einer unterstützten Serie (6.18 7.2 7.3)
PASS  dkms: für 7.3.7-2-cachyos gebaut und installiert
PASS  brcmfmac: gepatchtes Modul 20261124.01+12d3581c306b83b5 geladen
PASS  brcmfmac-wcc: gepatchtes Modul 20261124.01+12d3581c306b83b5 geladen
PASS  hci_uart: gepatchtes Modul 20261124.01+12d3581c306b83b5 geladen
PASS  brcmfmac: Chip-Reset beim Systemschlaf ist an
PASS  brcmfmac: Wiederherstellung nach Hängern durch Neubinden ist an
PASS  brcmfmac: Wi-Fi P2P aus (modprobe.d)
PASS  Firmware: brcm/brcmfmac4350c2-pcie.bin vorhanden
PASS  kein Schlaf-Hook entlädt brcmfmac oder hci_uart
PASS  WLAN: BCM4350 an brcmfmac gebunden, Schnittstelle vorhanden
INFO  Bluetooth: hci0 vorhanden, per rfkill gesperrt (deine Einstellung)
PASS  Journal: keine WLAN-/Bluetooth-Fehler seit 2026-12-06 22:23
PASS: 0 FAIL, 0 WARN
```

Jede Zeile beginnt mit `PASS`, `WARN`, `FAIL` oder `INFO`; die letzte Zeile
nennt die Summen. Diese Wörter und die letzte Zeile bleiben in jeder Sprache
gleich. Exit-Status 1 heißt, eine Prüfung ist fehlgeschlagen, 2 falscher Aufruf.
`INFO` ist ein Zustand, der weder gut noch schlecht ist, hier ein von dir
abgeschalteter Bluetooth-Adapter. Alle Optionen:
`macbook91-wireless-verify --help`.

Die Sprache kommt aus `LANGUAGE`, `LC_ALL`, `LC_MESSAGES` oder `LANG`; die
deutsche Fassung braucht das Paket `gettext`. Englisch erzwingen:

```fish
env LC_ALL=C macbook91-wireless-verify
```

## Meldungen, die kein Fehler sind

| Meldung | Ursache |
| --- | --- |
| `bluetoothd: Failed to set mode: Failed (0x03)`, zweimal je Boot | Bluetooth ist abgeschaltet (rfkill); bluetoothd versucht den Adapter einzuschalten und der Kernel lehnt ab |
| `wpa_supplicant: ... multicast RX registrations are not supported` | `brcmfmac` unterstützt diese Registrierungen nicht |
| `'atop' uses wireless extensions ...` | atop nutzt die alte Schnittstelle; der Treiber ist nicht betroffen |
| `set-wireless-regdom failed with exit code 1` | kein Land gesetzt, siehe [regdom.md](regdom.md) |
