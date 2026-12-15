# Clear the Bluetooth lock-out

A paired device (AirPods) refuses to connect and `bluetoothctl connect` fails,
although it worked before. The controller of the MacBook9,1 then turns the
device away itself (HCI reason `Repeated Attempts`, 0x17) until the adapter is
power-cycled. No setting in bluez or the kernel prevents this; the package
treats the symptom.

1. Check whether it is this fault. The verifier warns, or the journal shows
   `avdtp_connect_cb() ... Permission denied (13)`:

   ```fish
   macbook91-wireless-verify | grep lock-out
   ```

2. Clear it once. All Bluetooth devices disconnect for a few seconds; an
   adapter you switched off stays off:

   ```fish
   macbook91-wireless-bt-recover reset
   ```

3. Let the package do it whenever it happens, at most once per 10 minutes.
   The package installs the unit but does not enable it:

   ```fish
   sudo systemctl enable --now macbook91-wireless-bt-recover.service
   ```

   Switch it off again with `sudo systemctl disable --now
   macbook91-wireless-bt-recover.service`.

4. Make the first failure less likely. On every Apple device the AirPods are
   paired with, set "Connect to This ..." to "When Last Connected to This ...",
   so that none of them grabs the AirPods in range of the MacBook.

Options and exit status: `macbook91-wireless-bt-recover --help`.

Not checked: the unit and the reset on the machine (they need root and
disconnect devices); that step 4 prevents the lock-out; what causes the first
failure. The detection pattern comes from one incident on the test machine,
2026-12-15.
