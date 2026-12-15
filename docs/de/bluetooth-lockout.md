# Die Bluetooth-Sperre aufheben

Ein gekoppeltes Gerät (AirPods) verbindet sich nicht mehr und
`bluetoothctl connect` scheitert, obwohl es vorher ging. Der Controller des
MacBook9,1 weist das Gerät dann selbst ab (HCI-Grund `Repeated Attempts`,
0x17), bis der Adapter aus- und wieder eingeschaltet wird. Keine Einstellung in
bluez oder im Kernel verhindert das; das Paket behandelt das Symptom.

1. Prüfe, ob es dieser Fehler ist. Das Prüfskript warnt, oder das Journal zeigt
   `avdtp_connect_cb() ... Permission denied (13)`:

   ```fish
   macbook91-wireless-verify | grep -i -e lock-out -e Sperre
   ```

2. Hebe die Sperre einmal auf. Alle Bluetooth-Geräte trennen sich für einige
   Sekunden; ein Adapter, den du abgeschaltet hast, bleibt aus:

   ```fish
   macbook91-wireless-bt-recover reset
   ```

3. Lass das Paket es jedes Mal tun, höchstens einmal in 10 Minuten. Das Paket
   installiert die Unit, schaltet sie aber nicht ein:

   ```fish
   sudo systemctl enable --now macbook91-wireless-bt-recover.service
   ```

   Ausschalten kannst du sie mit `sudo systemctl disable --now
   macbook91-wireless-bt-recover.service`.

4. Mach den ersten Fehlschlag unwahrscheinlicher. Stelle auf jedem Apple-Gerät,
   mit dem die AirPods gekoppelt sind, "Mit diesem ... verbinden" auf "Wenn
   zuletzt mit diesem ... verbunden", damit keines die AirPods in Reichweite
   des MacBooks an sich zieht.

Optionen und Exit-Status: `macbook91-wireless-bt-recover --help`.

Nicht geprüft: die Unit und das Zurücksetzen am Rechner (sie brauchen root und
trennen Geräte); dass Schritt 4 die Sperre verhindert; was den ersten
Fehlschlag auslöst. Das Erkennungsmuster stammt aus einem Vorfall auf dem
Testrechner am 2026-12-15.
