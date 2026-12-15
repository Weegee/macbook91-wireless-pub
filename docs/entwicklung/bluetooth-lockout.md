# Bluetooth lock-out (HCI Repeated Attempts 0x17): report and recommendation

Result: no clean configuration, kernel or firmware fix exists. Recommended: a small
watcher service that power-cycles the adapter once when the failure shows (way A).
Built on 2026-12-16 after the owner chose A+F (claude-post question v7a26a); user page:
[../bluetooth-lockout.md](../bluetooth-lockout.md). Research of 2026-12-15, evidence in
[bluetooth-lockout-evidence.md](bluetooth-lockout-evidence.md).

## The problem

BCM4350C0 (ROM build 1532, no patch-RAM file), Linux 7.3, bluez 5.88. For a paired
device (AirPods Pro, link key type 4) the controller answers `Authentication Requested`
with a vendor event and `Disconnect` reason `Repeated Attempts (0x17)`, without a
`Link Key Request` to the host. Only `bluetoothctl power off` and `power on` (HCI Reset
plus Delete Stored Link Key) clears it.

- **REPORTED** (earlier session, btmon, 4 captures): the state also survives a fresh
  pairing attempt and 19 minutes without any attempt. Not re-checked here; no hardware
  was touched in this run.
- **UNVERIFIED**: what triggers the first failure.

## Ways, with evidence

| Way | What | Status | Cost |
| --- | --- | --- | --- |
| A | Watcher: journal of bluetoothd shows the failure, adapter power off/on once, at most once per 10 min; manual command; verifier check | works by the reported reset (**REPORTED**); detection strings **ASSUMED** from one incident | small, local, reversible |
| B | bluez `main.conf` (ReconnectAttempts, ReconnectIntervals, JustWorksRepairing, FastConnectable, SecureConnections) | **VERIFIED** (main.conf, policy.c, device.c): none touches this state; they govern link-loss reconnect and peer-started re-pairing | none |
| C | Kernel and driver: quirks, module parameters, event mask | **VERIFIED** (hci_bcm.c, btbcm.c, hci.h): no parameter or quirk for it; `HCI_QUIRK_RESET_ON_CLOSE` would only reset on every close, **ASSUMED** not a cure and not documented for 0x17 | patch to maintain |
| D | Firmware: other patch RAM, vendor commands (OGF 0x3F) | **VERIFIED** no source found: no 0x17 counter description, no reset command (InternalBlue, btbcm); only a Cypress `CYW4350C0.1BB.hcd` (2018) exists, fit to build 1532 **UNVERIFIED**; writing RAM by guess is risky | high, unsafe |
| E | Apple side: NVRAM `bluetooth*ControllerInfo`, ACPI | NVRAM content undocumented (binary); ACPI `BTPU`/`BTPD` only power the chip, which HCI Reset already covers; stored keys written by EFI **UNVERIFIED** | none gained |
| F | AirPods side: turn off automatic switching ("When Last Connected to This Mac"), reset AirPods, fewer paired hosts | settings exist (**VERIFIED**, Apple support pages); effect on 0x17 **UNVERIFIED** | owner's action, no code |

No source describes 0x17 for this chip beyond the generic definition (controller
refuses authentication because too little time passed since a failed attempt).
Gaps: Bugzilla and lore answered 403, Android libbt-vendor and InternalBlue docs were
not read, mgmt.c and debugfs switches were not read.

## Recommendation

1. **A**, built small: a systemd unit that follows the bluetoothd journal, power-cycles
   the adapter on the failure pattern, at most once per 10 minutes, with a manual
   command and a `macbook91-wireless-verify` check. It treats the symptom, which is all
   the evidence supports.
2. **F** in addition, by the owner and without code, to reduce the chance of the first
   failure.
3. Not B, C, D, E: no evidence they help; D carries risk.

First step after the choice: a hermetic test of the pattern matcher and the rate limit
(no hardware), then the unit, then the FINDINGS entry. Enabling the unit is a system
change and needs the owner's yes.

## Open

- Detection strings come from one incident; the next occurrence should be logged with
  btmon to confirm them and, with luck, to find the trigger.
- Whether a preventive reset after resume is worth it is unmeasured.
