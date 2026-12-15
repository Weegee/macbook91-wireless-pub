#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Refresh the message templates in po/ and merge them into the catalogs, after
# a text change (make pot). Run from the repository root.
set -eu

name=macbook91-wireless

# template TARGET WHAT [xgettext options and sources]
template() {
	target=$1 what=$2
	shift 2
	xgettext --from-code=UTF-8 --no-location --package-name="$name" \
		--msgid-bugs-address=https://github.com/Weegee/macbook91-wireless-pub \
		-o "$target" "$@"
	# The header carries the SPDX line the tests ask for.
	sed -i -e "1s|.*|# Message template of $what.|" \
		-e '2s|.*|# SPDX-License-Identifier: GPL-3.0-or-later|' \
		-e '/^#, fuzzy$/d' \
		-e 's/^"Language-Team: .*/"Language-Team: LANGUAGE\\n"/' \
		-e 's/charset=CHARSET/charset=UTF-8/' "$target"
	for po in "$(dirname "$target")"/*.po; do
		[ -e "$po" ] || continue
		msgmerge -q --no-fuzzy-matching --backup=none --update "$po" "$target"
	done
}

template "po/$name.pot" "the $name tools" -L Shell --keyword= -k_ -ktf:1 -ktn:2,3 \
	tools/macbook91-wireless-verify tools/macbook91-wireless-bt-recover tools/kernel-series \
	"packaging/arch/$name.install"
template po/mkdist/macbook91-mkdist.pot packaging/mkdist.py -L Python -k_ -kngettext:1,2 \
	packaging/mkdist.py
template po/dev/macbook91-wireless-dev.pot "the development and packaging scripts" \
	-L Shell --keyword= -k_ -ktf:1 -ktn:2,3 \
	packaging/lib.sh packaging/fetch-upstream.sh packaging/promote-release.sh \
	packaging/make-package.sh packaging/make-text.sh \
	tools/dev-suspend-cycle.sh tools/dev-wlan-swap.sh
