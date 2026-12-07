# Das Paket entfernen

1. Entferne das Paket. DKMS entfernt die Module mit; außerhalb der eigenen
   Dateien des Pakets ändert sich nichts:

   ```fish
   sudo pacman -R macbook91-wireless-dkms
   ```

2. Starte neu oder entlade und lade `brcmfmac` und `hci_uart`, damit die Treiber
   des Kernels zurückkommen.

3. Prüfe, dass das Modul nicht mehr von DKMS kommt:

   ```fish
   modinfo -F filename brcmfmac
   ```

   Der Pfad darf `updates/dkms` nicht enthalten. Mit installiertem Paket lautet
   er `/lib/modules/7.3.3-1-cachyos/updates/dkms/brcmfmac.ko.zst`.

Nicht geprüft: das Entfernen und die Prüfung danach (sie brauchen root).
