# Kernel-Serien und Firmware

DKMS baut die Module für jeden installierten Kernel einer unterstützten Serie
und braucht dessen Header. Die Liste ausgeben:

```fish
/usr/lib/macbook91-wireless/kernel-series --list
```

Ausgabe auf dem Testrechner, 2026-11-09:

```text
6.18 7.2 7.3
```

Der CachyOS-LTS-Kernel ist die Vorgabe (Paket `linux-cachyos-lts-headers`). Die
aktuelle CachyOS-Serie wird auch unterstützt; installiere dafür
`linux-cachyos-headers`, das clang, lld und llvm mitbringt, die ihr Kernel
braucht. Ein Kernel einer anderen Serie behält seine Originaltreiber: DKMS
überspringt ihn, ein pacman-Hook warnt nach jeder Kernelinstallation und
`macbook91-wireless-verify` meldet einen FAIL.

| Serie | Kernel (getestet) | Stand |
| --- | --- | --- |
| 7.3 | `7.3.0-4-cachyos` (clang) | alle fünf Module bauen; Prüfskript mit `7.3.3-1-cachyos` auf dem MacBook9,1, 2026-11-09: 0 FAIL, 0 WARN, WLAN läuft. Suspend/Resume, Bluetooth-Funktion und Wiederherstellung durch Neubinden NICHT GEPRÜFT |
| 7.2 | `7.2.11-1-cachyos` (clang) | auf dem MacBook9,1 bis Release 20261015.01 gelaufen; spätere Releases übernehmen das Ergebnis |
| 6.18 | `6.18.55-2-cachyos-lts` (gcc) | Release 20261020.02: Prüfskript 0 FAIL, 0 WARN, WLAN läuft. Suspend/Resume, Bluetooth-Funktion und Wiederherstellung durch Neubinden NICHT GEPRÜFT |

Jeder Testlauf steht in [test-status.json](../test-status.json).

## Firmware

Es gibt kein eigenes Firmware-Paket. Die WLAN-Firmware ist
`brcm/brcmfmac4350c2-pcie.bin` aus `linux-firmware-broadcom`, die einzige
FullMAC-Firmware für diesen Chip. Die Firmware von macOS und Boot Camp ist die
BMAC-Variante (SoftMAC), die `brcmfmac` nicht betreiben kann. Der
Bluetooth-Controller läuft aus seinem ROM. Einzelheiten (englisch):
[FINDINGS.md](../FINDINGS.md#firmware).
