# Einen Modulparameter ändern

Das Paket installiert `/usr/lib/modprobe.d/macbook91-wireless.conf`, das
`feature_disable` setzt; die Kommentare darin beschreiben, wie du es
überschreibst. Die anderen Parameter behalten ihre Vorgaben:

| Parameter | Vorgabe | Bedeutung |
| --- | --- | --- |
| `brcmfmac pm_reset` | `1` | den Chip beim Systemschlaf zurücksetzen statt den D3-Weg der Firmware zu gehen; solange an, kein Wake-on-WLAN |
| `brcmfmac reset_rebind` | `1` | eine hängende Firmware durch Trennen, Bus-Reset und neues Erkennen wiederherstellen |
| `brcmfmac feature_disable` | `0x10` (modprobe.d) | `0x10` schaltet Wi-Fi P2P aus; `0` bringt es zurück |
| `hci_uart apple_patchram` | `0` | auch auf Macs nach einer Bluetooth-Patchdatei suchen |

Den Wert eines Parameters des geladenen Moduls lesen:

```fish
cat /sys/module/brcmfmac/parameters/pm_reset
```

Ausgabe auf dem Testrechner, 2026-11-09:

```text
Y
```

Setze einen Parameter mit einer Zeile `options` in einer Datei unter
`/etc/modprobe.d/` (`man modprobe.d`), dann lade die Module neu oder starte neu.
Nicht geprüft: dieser Schritt für `pm_reset` und `reset_rebind`.
