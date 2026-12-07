# Das Paket installieren

Installiere aus den Dateien eines Release. Es gibt kein Paketrepository und die
Pakete sind nicht signiert. DKMS übersetzt Kernelmodule, die in deinem Kernel
laufen, also lies den Code vor dem Bauen. Bauen aus einem Checkout (englisch):
[bauen.md](../entwicklung/bauen.md).

Du brauchst ein MacBook9,1 mit CachyOS oder einem anderen Arch-basierten System,
`base-devel` (für `makepkg`) und die Header jedes Kernels, für den du die Module
willst (siehe [kernels.md](kernels.md)). `makepkg -s` installiert `dkms`,
`linux-firmware-broadcom` und `linux-cachyos-lts-headers`.

1. Alle Dateien des neuesten
   [Release](https://github.com/Weegee/macbook91-wireless-pub/releases/latest)
   in einen leeren Ordner laden. `makepkg` braucht `PKGBUILD`,
   `macbook91-wireless.install` und `macbook91-wireless-dkms-VERSION.tar`;
   `SHA256SUMS` listet die zu prüfenden Dateien.

   > **Warnung:** `--ignore-missing` überspringt jede Zeile von `SHA256SUMS`,
   > deren Datei fehlt. Schritt 2 kann also gelingen, obwohl die Installdatei
   > oder das Archiv fehlt. GitHub liefert `.SRCINFO` als `default.SRCINFO`,
   > diese Zeile wird deshalb immer übersprungen. Führe Schritt 3 nur aus, wenn
   > `PKGBUILD`, `macbook91-wireless.install` und das Archiv alle `OK` zeigen.

2. In diesem Ordner die Dateien prüfen:

   ```fish
   sha256sum -c --ignore-missing SHA256SUMS
   ```

   Ausgabe für Release 20261102.01 bei englischer Sprache (die Zeile
   `.SRCINFO` wird übersprungen):

   ```text
   PKGBUILD: OK
   macbook91-wireless.install: OK
   upstream.lock: OK
   STATUS.txt: OK
   macbook91-wireless-dkms-20261102.01.tar: OK
   ```

   Eine Zeile mit `FAILED` (deutsch `FEHLSCHLAG`) heißt: nicht bauen.

3. Das Paket bauen und installieren. Das PKGBUILD nennt fest die SHA-256 des
   Archivs. DKMS baut die Module für jeden installierten Kernel einer
   unterstützten Serie:

   ```fish
   makepkg -si
   ```

4. Die Module laden. WLAN und Bluetooth fallen kurz aus; ein Neustart tut
   dasselbe:

   ```fish
   sudo macbook91-wireless-verify --reload
   ```

5. Das Ergebnis prüfen. Die letzte Zeile muss `PASS: 0 FAIL, 0 WARN` lauten
   ([check.md](check.md)):

   ```fish
   macbook91-wireless-verify
   ```

Zurück geht es mit [remove.md](remove.md).

Geprüft am 2026-11-09: Schritt 2 mit den Dateien von Release 20261102.01. Für
diese Version nicht geprüft: Schritte 3 und 4 (sie brauchen root).
