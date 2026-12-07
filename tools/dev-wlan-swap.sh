#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Development helper, not packaged: replace the loaded brcmfmac (and
# brcmfmac-wcc) by the modules in DIR without the device probing in
# between, then bind the device and wait for NetworkManager.
#   tools/dev-wlan-swap.sh DIR      DIR holds brcmfmac.ko and wcc/brcmfmac-wcc.ko
#   tools/dev-wlan-swap.sh --intree back to what modprobe loads for the running
#                                    kernel: with macbook91-wireless-dkms
#                                    installed the package's modules, not stock
# BRCMFMAC_PARAMS="name=value ..." passes module parameters to brcmfmac.
# Needs root (rmmod, insmod, driver bind).
#
# Text interface (house HIG text part, Bash patterns): "WLAN connected after
# N s" is the result on stdout; steps and failures are "dev-wlan-swap.sh: text"
# lines on stderr. Everything that can be checked is checked before the first
# module is unloaded. Exit status 0 / 1 / 2: connected, failed, invalid usage.
# Usage: --help.
set -euo pipefail

PROG=dev-wlan-swap.sh
usage() {
	tf 'Usage: %s DIR | --intree

Replace the loaded brcmfmac (and brcmfmac-wcc) by the modules in DIR without
the device probing in between, then bind the device and wait up to 30 s for
NetworkManager. WLAN is down for the time of the swap. Development helper, not
packaged.

Examples:
  sudo tools/%s ./modules
  sudo tools/%s --intree

Arguments:
  DIR        holds brcmfmac.ko and wcc/brcmfmac-wcc.ko
  --intree   go back to what modprobe loads for the running kernel: with
             macbook91-wireless-dkms installed the modules of the package, not stock

Options:
  -h, --help      show this help and exit
  -V, --version   show the version and exit

Environment:
  BRCMFMAC_PARAMS   module parameters for brcmfmac, "name=value ..."

Exit status:
  0  WLAN connected (stdout: "WLAN connected after N s")
  1  a step failed, or WLAN not connected after 30 s
  2  invalid usage, or not run as root

Docs and bug reports: %s
' "$PROG" "$PROG" "$PROG" "$HOMEPAGE"
}

# shellcheck source=../packaging/lib.sh
. "$(dirname "$0")/../packaging/lib.sh"
help_or_version "$@"

DEV=0000:02:00.0
P=/sys/bus/pci/devices/$DEV
[ $# -le 1 ] || usage_error "$(tf 'too many arguments: %s' "$2")"
[ $# -eq 1 ] || usage_error "$(_ 'DIR or --intree is required')" "$(tf 'Example: %s' "sudo tools/$PROG --intree")"
case $1 in
-*) [ "$1" = --intree ] || usage_error "$(tf 'unknown option: %s' "$1")" ;;
esac
RESTORE=$(tf 'Restore the driver with: %s' "sudo tools/$PROG --intree")

# Check everything before the first module is unloaded (EIN-6).
if [ "$1" = --intree ]; then
	modprobe -n brcmfmac >/dev/null 2>&1 || die "$(tf 'modprobe cannot find brcmfmac for kernel %s' "$(uname -r)")"
else
	[ -f "$1/brcmfmac.ko" ] || die "$(tf '%s does not exist' "$1/brcmfmac.ko")" "$(_ 'DIR must hold brcmfmac.ko and wcc/brcmfmac-wcc.ko')"
	[ -f "$1/wcc/brcmfmac-wcc.ko" ] || die "$(tf '%s does not exist' "$1/wcc/brcmfmac-wcc.ko")" "$(_ 'DIR must hold brcmfmac.ko and wcc/brcmfmac-wcc.ko')"
fi
[ -d "$P" ] || die "$(tf 'the PCI device %s does not exist' "$DEV")" "$(_ 'This helper is for the MacBook9,1 WLAN chip only')"
[ "$(id -u)" -eq 0 ] || { err "$(_ 'unloading and binding drivers needs root')" "$(tf 'Run: %s' "sudo tools/$PROG $1")"; exit 2; }

# Cancelled between the first unload and the end: say how to get WLAN back.
SWAPPING=0
on_cancel() {
	trap - "$1"
	printf '\n%s: %s\n' "$PROG" "$(_ 'cancelled')" >&2
	[ "$SWAPPING" = 0 ] || printf '  %s %s\n' "$(_ 'The WLAN driver may be unloaded.')" "$RESTORE" >&2
	kill -s "$1" "$$"
}
trap 'on_cancel INT' INT
trap 'on_cancel TERM' TERM
swap_failed() { err "$1" "$(_ 'The WLAN driver may be unloaded.') $RESTORE"; exit 1; }

step "$(_ 'unloading brcmfmac; WLAN is down until the device is bound again')"
SWAPPING=1
ip link set wlan0 down 2>/dev/null || true
for m in brcmfmac_wcc brcmfmac_cyw brcmfmac_bca brcmfmac; do
	if grep "^$m " /proc/modules >/dev/null; then
		rmmod "$m" || swap_failed "$(tf 'cannot unload %s' "$m")"
		step "$(tf 'unloaded %s' "$m")"
	fi
done
echo macbook91-none > "$P/driver_override"
if [ "$1" = --intree ]; then
	# shellcheck disable=SC2086  # BRCMFMAC_PARAMS is a list of parameters
	{ modprobe brcmfmac ${BRCMFMAC_PARAMS:-} && modprobe brcmfmac-wcc; } || swap_failed "$(tf 'cannot load the modules of kernel %s' "$(uname -r)")"
	step "$(tf 'loaded the modules modprobe finds for kernel %s' "$(uname -r)")"
else
	# shellcheck disable=SC2086
	{ insmod "$1/brcmfmac.ko" ${BRCMFMAC_PARAMS:-} && insmod "$1/wcc/brcmfmac-wcc.ko"; } || swap_failed "$(tf 'cannot load the modules from %s' "$1")"
	step "$(tf 'loaded the modules from %s' "$1")"
fi
echo > "$P/driver_override"
echo "$DEV" > /sys/bus/pci/drivers/brcmfmac/bind || swap_failed "$(tf 'cannot bind %s to brcmfmac' "$DEV")"
step "$(tf 'bound %s; waiting up to 30 s for NetworkManager (Ctrl+C cancels)' "$DEV")"
SWAPPING=0
for i in $(seq 1 30); do
	nmcli -t -f TYPE,STATE dev | grep -x 'wifi:connected' >/dev/null && { printf '%s\n' "$(tf 'WLAN connected after %d s' "$i")"; exit 0; }
	[ $((i % 10)) -ne 0 ] || step "$(tf 'still waiting after %d of 30 s' "$i")"
	sleep 1
done
err "$(_ 'WLAN not connected after 30 s')" "$(tf 'Check: %s' 'nmcli dev status; journalctl -k -b -n 30')"
exit 1
