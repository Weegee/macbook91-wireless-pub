#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# promote-release.sh - copy a built package into release/<pkgver>/ (scheme of
# macbook91-cs4208). It does not commit, tag, push or publish anything.
#
# SHA256SUMS covers exactly the files the repository tracks; the checksum of
# the built package (gitignored, not one of the release files) is recorded in
# STATUS.txt.
#
# --seal <version>: regenerate an existing release directory's SHA256SUMS after
# STATUS.txt, which it covers, has been filled in.
#
# In the maintainer's repository (a top-level private directory with the export
# configuration exists) the private test suites run first and the export guard
# checks, at the end, what the working tree would publish. A clone without that
# directory runs neither.
#
# Text interface (house HIG text part, Bash patterns): what the script does is
# "promote-release.sh: text" lines on stderr, failures "promote-release.sh:
# error: text" with indented hints, exit status 0 / 1 / 2. It has no result on
# stdout; the output of the private test suites passes through. Usage and exit
# status: promote-release.sh --help. The helpers are in lib.sh.
#
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
PROG=promote-release.sh

usage() {
	tf 'Usage: %s [--seal VERSION]

Copy the built package into release/VERSION/ (scheme of macbook91-cs4208). It
does not commit, tag, push or publish anything. In the repository of the
maintainer the private tests run first and the export guard checks, at the
end, what the working tree would publish.

Examples:
  %s
  %s --seal 20261026.02

Options:
  --seal VERSION   regenerate SHA256SUMS of release/VERSION after STATUS.txt,
                   which it covers, has been filled in
  -h, --help       show this help and exit
  -V, --version    show the version and exit

Environment:
  TMPDIR   where the export for the guard is built (default /tmp)

Files:
  packaging/arch/   PKGBUILD, .SRCINFO and the install file it copies
  dist/             the built package and source tarball it takes
  release/VERSION/  the result; history, never overwritten (the 2 newest stay)

Exit status:
  0  done
  1  refused or failed: a check or a gate did not pass
  2  invalid usage

Docs and bug reports: %s
' "$PROG" "$PROG" "$PROG" "$HOMEPAGE"
}

. "$HERE/lib.sh"
help_or_version "$@"

# --seal <version>: regenerate an existing release directory's SHA256SUMS.
# Promotion writes a STATUS.txt template that has to be filled in by hand, and
# STATUS.txt is itself covered by SHA256SUMS - so the checksums must be redone
# afterwards, by this option rather than by hand.
SEALED=""
while [ $# -gt 0 ]; do
	case "$1" in
	--seal) need_value "$1" "$#"; SEALED=$2; shift 2 ;;
	--) shift; [ $# -eq 0 ] || usage_error "$(tf 'unexpected argument: %s' "$1")"; break ;;
	-*) usage_error "$(tf 'unknown option: %s' "$1")" ;;
	*) usage_error "$(tf 'unexpected argument: %s' "$1")" ;;
	esac
done
if [ -n "$SEALED" ] && [ ! -d "$ROOT/release/$SEALED" ]; then
	die "$(tf 'no such release: %s' "release/$SEALED")" "$(tf 'Releases there: %s' "$(cd "$ROOT/release" && printf '%s ' */ | sed 's|/||g; s/ $//')")"
fi

# What an interrupted or failed run leaves behind is removed: the scratch tree
# of the guard, and a release directory that this run began and did not finish.
GUARD_TMP=''
PROMOTING=''
cleanup() {
	[ -z "$GUARD_TMP" ] || rm -rf "$GUARD_TMP"
	[ -z "$PROMOTING" ] || rm -rf "$PROMOTING"
}
trap cleanup EXIT
trap_signals

# The private gates (maintainer's repository only; absent in a public clone).
PRIV="$ROOT/private"
private_tests() {
	local t
	[ -d "$PRIV/tests" ] || return 0
	for t in "$PRIV"/tests/run-*.sh; do
		[ -e "$t" ] || continue
		step "$(tf 'running private tests: %s' "$t")"
		bash "$t" || { err "$(tf 'private tests failed: %s' "$t")" "$(tf 'Fix them, then run %s again' "$PROG")"; return 1; }
	done
}
# Exports a commit built from the working tree (tracked and new files that are not
# ignored; nothing is staged, no ref moves, the index stays as it is) and runs the
# guard over the exported tree. Group P is reported but not counted, as in the exporter.
guard_gate() {
	local tree commit rc=0
	[ -d "$PRIV/export" ] || return 0
	[ -f "$PRIV/export/guard.sh" ] && [ -f "$PRIV/export/export-tree.sh" ] ||
		{ err "$(tf '%s lacks guard.sh or export-tree.sh' "$PRIV/export")"; return 1; }
	step "$(_ 'running the export guard over the working tree')"
	GUARD_TMP=$(mktemp -d "${TMPDIR:-/tmp}/promote-guard.XXXXXX")
	GIT_INDEX_FILE="$GUARD_TMP/index" git -C "$ROOT" read-tree HEAD &&
		GIT_INDEX_FILE="$GUARD_TMP/index" git -C "$ROOT" add -A -- . &&
		tree=$(GIT_INDEX_FILE="$GUARD_TMP/index" git -C "$ROOT" write-tree) &&
		commit=$(git -C "$ROOT" commit-tree -p HEAD -m "promote gate: working tree" "$tree") ||
		{ err "$(_ 'cannot build the commit for the guard')"; return 1; }
	if ! bash "$PRIV/export/export-tree.sh" --conf "$PRIV/export" "$ROOT" "$GUARD_TMP/out" "$commit" >"$GUARD_TMP/export.log" 2>&1; then
		err "$(_ 'the export for the guard failed, last lines of its log:')"
		tail -n 5 "$GUARD_TMP/export.log" | sed 's/^/  /' >&2
		return 1
	fi
	bash "$PRIV/export/guard.sh" --conf "$PRIV/export" --warn P tree "$GUARD_TMP/out" >"$GUARD_TMP/hits.tsv" 2>"$GUARD_TMP/guard.err" || rc=$?
	if [ "$rc" != 0 ]; then
		err "$(_ 'the guard found hits in what would be published')" \
			"$(_ 'MAC, UUID, IP, SSID, e-mail and serial values are masked, other text such as a host name is shown:')"
		head -n 40 "$GUARD_TMP/hits.tsv" | sed 's/^/  /' >&2
		tail -n 1 "$GUARD_TMP/guard.err" | sed 's/^/  /' >&2
		printf '  %s\n' "$(tf 'Fix them before committing; %s runs the guard again' "$PROG --seal VERSION")" >&2
		return 1
	fi
	step "export $(tail -n 1 "$GUARD_TMP/guard.err")"  # the guard's own line
}
private_tests

# The files a clone has, and therefore the ones SHA256SUMS may name. The
# lockfile says which kernel bytes the release was assembled from.
TRACKED_FILES='PKGBUILD .SRCINFO macbook91-wireless.install upstream.lock STATUS.txt'
seal() { # seal DIR
	local src="" f
	for f in "$1"/*.tar; do
		[ -e "$f" ] && { src=$(basename "$f"); break; }
	done
	[ -n "$src" ] || { err "$(tf 'no source tarball in %s' "$1")" "$(tf 'Promote a built package first: %s' "$PROG")"; return 1; }
	(cd "$1" && sha256sum -- $TRACKED_FILES "$src" > SHA256SUMS)
	step "$(tf 'sealed %s over: %s' "$1/SHA256SUMS" "$TRACKED_FILES $src")"
}

if [ -n "$SEALED" ]; then
	DIR="$ROOT/release/$SEALED"
	seal "$DIR"
	guard_gate
	exit 0
fi

ARCH="$HERE/arch"
PKGVER=$(sed -n 's/^pkgver=//p' "$ARCH/PKGBUILD" | head -1)
PKGREL=$(sed -n 's/^pkgrel=//p' "$ARCH/PKGBUILD" | head -1)
PKGNAME=$(sed -n 's/^pkgname=//p' "$ARCH/PKGBUILD" | head -1)

DEST="$ROOT/release/$PKGVER"
PKGFILE="$ROOT/dist/${PKGNAME}-${PKGVER}-${PKGREL}-x86_64.pkg.tar.zst"
SRCTAR="$ROOT/dist/${PKGNAME}-${PKGVER}.tar"

# 1. release/<ver>/ is promoted, immutable history - never overwritten.
if [ -e "$DEST" ]; then
	die "$(tf '%s already exists' "release/$PKGVER")" \
		"$(_ 'Release history is not overwritten. Raise pkgver in packaging/arch/PKGBUILD for a new release,')" \
		"$(tf 'or regenerate its checksums: %s' "$PROG --seal $PKGVER")"
fi

# 2. .SRCINFO must actually match the PKGBUILD being promoted.
GENERATED_SRCINFO="$(cd "$ARCH" && makepkg --printsrcinfo)"
if ! diff -q <(printf '%s\n' "$GENERATED_SRCINFO") "$ARCH/.SRCINFO" >/dev/null 2>&1; then
	die "$(tf 'makepkg --printsrcinfo differs from %s' "$ARCH/.SRCINFO")" "$(tf 'Run: %s' 'make srcinfo')"
fi

# 3. the built package for this exact version must already exist.
if [ ! -e "$PKGFILE" ]; then
	die "$(tf '%s does not exist' "$PKGFILE")" "$(tf 'Build it first: %s' 'make arch-pkg')"
fi

# 3b. ...from the tarball the PKGBUILD pins, not from some other build.
PINNED=$(sed -n "s/^sha256sums=('\([0-9a-f]*\)').*/\1/p" "$ARCH/PKGBUILD")
if [ ! -e "$SRCTAR" ] || [ "$(sha256sum "$SRCTAR" | cut -d' ' -f1)" != "$PINNED" ]; then
	die "$(tf '%s is missing or does not match the sha256sums of the PKGBUILD' "$SRCTAR")" "$(tf 'Run: %s' 'make arch-pkg')"
fi

install -dm755 "$DEST"
PROMOTING="$DEST"
cp "$ARCH/PKGBUILD" "$DEST/PKGBUILD"
cp "$ARCH/.SRCINFO" "$DEST/.SRCINFO"
cp "$ARCH/macbook91-wireless.install" "$DEST/macbook91-wireless.install"
cp "$SRCTAR" "$DEST/$(basename "$SRCTAR")"
cp "$HERE/upstream.lock" "$DEST/upstream.lock"
cp "$PKGFILE" "$DEST/$(basename "$PKGFILE")"

PKGSUM=$(sha256sum "$PKGFILE" | cut -d' ' -f1)

cat > "$DEST/STATUS.txt" <<EOF
$PKGNAME $PKGVER-$PKGREL - TODO: WITHDRAWN / CANDIDATE / etc.

TODO: fill in before this release is considered documented. See prior
release/*/STATUS.txt for the level of detail expected: what changed, why,
what was measured, what is not yet verified, and the test suite counts.

Built package (not tracked and not one of the release files; makepkg output differs per machine):
$PKGSUM  $(basename "$PKGFILE")
EOF

seal "$DEST"
PROMOTING=''

# 4. retention (STRUCTURE.md, release/): only the two newest release
# directories are kept. Older ones are removed only after the new one is fully
# written and sealed, and every removal is named. A removed directory is no
# longer part of this repository.
prune_old_releases() {
	local keep=2 n=0 v
	local vers=()
	for v in "$ROOT"/release/*/; do
		[ -d "$v" ] || continue
		vers+=("$(basename "$v")")
	done
	[ "${#vers[@]}" -gt 0 ] || return 0
	while read -r v; do
		[ -n "$v" ] || continue
		n=$((n + 1))
		if [ "$n" -le "$keep" ]; then
			continue
		fi
		rm -rf "${ROOT:?}/release/$v"
		step "$(tf 'pruned %s (kept the %d newest)' "release/$v" "$keep")"
	done < <(printf '%s\n' "${vers[@]}" | sort -V -r)
}
prune_old_releases

guard_gate || { note "$(tf '%s stays in place for inspection' "release/$PKGVER")"; exit 1; }
step "$(tf 'promoted %s to %s' "$PKGNAME $PKGVER-$PKGREL" "release/$PKGVER")"
note "$(tf 'fill in %s, then re-seal the checksums it is part of:' "release/$PKGVER/STATUS.txt")" \
	"$HERE/promote-release.sh --seal $PKGVER"
