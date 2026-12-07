#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# The texts of the root Makefile (make help and its errors), translatable like
# those of the other scripts. Only make calls it:
#   make-text.sh help NAME VERSION | not-assembled DIR | pin-mismatch WANT HAVE
set -euo pipefail

# shellcheck disable=SC2034  # read by lib.sh
PROG=make-text.sh
. "$(dirname "$0")/lib.sh"

fail_line() { printf '%s: %s %s\n' "$1" "$(_ 'error:')" "$2" >&2; }

case ${1-} in
help)
	tf 'Usage: make TARGET [VARIABLE=VALUE ...]

Targets:
  dist           assemble the kernel sources of every series, write dist/%s-%s.tar
  install        install the package files into DESTDIR and PREFIX (what the PKGBUILD runs)
  srcinfo        regenerate packaging/arch/.SRCINFO
  arch-pkg       release build: the tarball must be the one the PKGBUILD pins
  arch-pkg-dev   build of an unreleased tree, the pin replaced in the build copy only
  test           run tests/run-tests.sh (no hardware, no root)
  pot            refresh the message templates and catalogs in po/
  locale         compile the catalogs into locale/ (a checkout)

Variables:
  PREFIX=/usr   DESTDIR=   FETCH_ARGS=   MAKEPKG_FLAGS=

Docs and bug reports: %s
' "$2" "$3" "$HOMEPAGE" ;;
not-assembled)
	fail_line 'make install' "$(tf '%s is not assembled' "$2")"
	printf '  %s\n' "$(tf 'Assemble it with: %s' 'make dist')" >&2 ;;
pin-mismatch)
	fail_line 'make arch-pkg' "$(_ 'the tarball is not the one the PKGBUILD pins')"
	printf '  %s\n' "$(tf 'PKGBUILD sha256sums: %s' "$2")" "$(tf 'tarball: %s' "$3")" \
		"$(tf 'Pin the tarball: set sha256sums in packaging/arch/PKGBUILD to %s, run make srcinfo, commit (--amend), then run make arch-pkg again' "$3")" >&2 ;;
*) usage_error "$(tf 'unknown option: %s' "${1-}")" ;;
esac
