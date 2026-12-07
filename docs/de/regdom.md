# Das Funkland setzen (optional)

Solange in `/etc/conf.d/wireless-regdom` kein Land gesetzt ist, protokolliert
udev einmal je Boot
`cfg80211: Process '/usr/bin/set-wireless-regdom' failed with exit code 1`. Das
Paket kann es nicht setzen: Die Datei gehört zu `wireless-regdb`. Unter CachyOS
setzt `cachyos-iw-set-regdomain.service` das Funkland schon aus der Zeitzone;
dieser Schritt beseitigt die Meldung und wendet das Land von Anfang an an.

1. Das Land einschalten. Das Beispiel gilt für Deutschland; für ein anderes Land
   ersetze `DE` an beiden Stellen durch dessen zweistelligen Code:

   ```fish
   sudo sed -i 's/^#WIRELESS_REGDOM="DE"/WIRELESS_REGDOM="DE"/' /etc/conf.d/wireless-regdom
   ```

2. Die Datei prüfen:

   ```fish
   grep '^WIRELESS_REGDOM' /etc/conf.d/wireless-regdom
   ```

   Erwartete Ausgabe:

   ```text
   WIRELESS_REGDOM="DE"
   ```

Zurück geht es, indem du die Zeile wieder auskommentierst:

```fish
sudo sed -i 's/^WIRELESS_REGDOM="DE"/#WIRELESS_REGDOM="DE"/' /etc/conf.d/wireless-regdom
```

`brcmfmac` gibt das Land auf x86 nicht an die BCM4350-Firmware weiter; cfg80211
begrenzt stattdessen die Kanäle (englisch:
[FINDINGS.md](../FINDINGS.md#regulatory-domain)). Geprüft am 2026-11-09: Das
`sed`-Muster trifft eine Zeile der Datei (die Datei wurde nicht geschrieben).
Nicht geprüft: beide Befehle mit `sed -i`.
