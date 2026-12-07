# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
#
# Text helpers shared by the development and packaging scripts
# (packaging/*.sh, tools/dev-*.sh). Sourced, never run. House HIG, text part: results
# go to stdout, messages to stderr as "prog: error: text", hints indented,
# exit status 0 / 1 / 2 (done, failed, invalid usage).
#
# The script sets PROG (its fixed name, as in the examples of its help) and a
# function usage that prints the help, then sources this file:
#
#   PROG=fetch-upstream.sh
#   usage() { cat <<USAGE ... USAGE; }
#   . "$(dirname "$0")/lib.sh"
#   help_or_version "$@"
#
# The packaged tools (tools/macbook91-wireless-verify, tools/kernel-series)
# carry the same few functions inline: they are installed on their own and must
# not depend on a file of the repository.

: "${PROG:?lib.sh: the script must set PROG before sourcing it}"
LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$LIB_DIR")"
# shellcheck disable=SC2034  # read by the help text of the sourcing script
HOMEPAGE=https://github.com/Weegee/macbook91-wireless-pub

# Messages are translatable (catalog po/dev/de.po, `make pot` after a text
# change, `make locale` compiles it into locale/): _ is a plain text, tf a
# printf format, tn N SINGULAR PLURAL ARGS a plural. Without gettext or a
# catalog the English source text stays. DEV_LOCALEDIR is for the tests; it is
# not exported, so the tools these scripts run keep their own catalogs.
: "${DEV_LOCALEDIR:=$REPO_ROOT/locale}"
_() { TEXTDOMAINDIR=$DEV_LOCALEDIR gettext -d macbook91-wireless-dev -- "$1" 2>/dev/null || printf '%s' "$1"; }
tf() { local f; f=$(_ "$1" && printf x); f=${f%x}; shift; printf -- "$f" "$@"; }
tn() {
	local n=$1 f
	f=$(TEXTDOMAINDIR=$DEV_LOCALEDIR ngettext -d macbook91-wireless-dev -- "$2" "$3" "$1" 2>/dev/null) ||
		{ [ "$n" = 1 ] && f=$2 || f=$3; }
	shift 3
	printf -- "$f" "$@"
}

# err MESSAGE [HINT...]: a failure and what helps, hints indented (FEH-1, FEH-2).
err() { printf '%s: %s %s\n' "$PROG" "$(_ 'error:')" "$1" >&2; shift; [ $# -eq 0 ] || printf '  %s\n' "$@" >&2; }
warn() { printf '%s: %s %s\n' "$PROG" "$(_ 'warning:')" "$1" >&2; shift; [ $# -eq 0 ] || printf '  %s\n' "$@" >&2; }
note() { printf '%s: %s %s\n' "$PROG" "$(_ 'note:')" "$1" >&2; shift; [ $# -eq 0 ] || printf '  %s\n' "$@" >&2; }
# step MESSAGE: a finished or running step, one line (ERF-2, FOR-4).
step() { printf '%s: %s\n' "$PROG" "$*" >&2; }
die() { err "$@"; exit 1; }
# usage_error MESSAGE [HINT...]: invalid usage, exit 2 (KAN-3, HIL-3).
usage_error() {
	err "$@"
	printf '%s\n' "$(tf "Run '%s --help' for usage" "$PROG")" >&2
	exit 2
}
# need_value OPTION ARGC: usage error unless the option has a value; call as
# need_value "$1" "$#" before reading "$2".
need_value() { [ "$2" -ge 2 ] || usage_error "$(tf '%s needs a value' "$1")"; }
# need_number NAME VALUE: usage error unless VALUE is a non-negative integer.
need_number() { [[ $2 =~ ^[0-9]+$ ]] || usage_error "$(tf "%s must be a whole number, not '%s'" "$1" "$2")"; }

print_version() {
	local v
	v=$(cat "$REPO_ROOT/VERSION" 2>/dev/null) || v=unknown
	printf '%s (macbook91-wireless-dkms) %s\n%s\n' "$PROG" "$v" "$(tf 'License: %s' GPL-3.0-or-later)"
}

# help_or_version "$@": -h, --help and -V, --version win over everything else
# on the line, so they fit any call (HIL-1, HIL-2). The script's usage prints
# the help.
help_or_version() {
	local a
	for a in "$@"; do
		case $a in
		--) return 0 ;;
		-h|--help) usage; exit 0 ;;
		-V|--version) print_version; exit 0 ;;
		esac
	done
}

# on_signal INT|TERM: report the cancel once, run the EXIT trap of the script
# (it removes scratch files) and end by the signal, so the caller sees 130 or
# 143 (SIG-1, SIG-4).
on_signal() {
	trap - "$1"
	printf '\n%s: %s\n' "$PROG" "$(_ 'cancelled')" >&2
	kill -s "$1" "$$"
}
trap_signals() { trap 'on_signal INT' INT; trap 'on_signal TERM' TERM; }
