#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the package's source tarball, byte-reproducibly.

Output: dist/NAME-VERSION.tar and .sha256 (or --out DIR). The tarball is what
packaging/arch/PKGBUILD pins, so it has to be the same bytes every time it is
built from the same inputs.

Contents, under NAME-VERSION/, laid out as in the repository so the root
Makefile's `install` target works in both places:

  src/macbook91-wireless/   every tracked file, plus, for every series listed
                            in its KERNEL-SERIES, exactly the files listed in
                            series/<S>/UPSTREAM.sha256 (written by
                            packaging/fetch-upstream.sh after checking them
                            against packaging/upstream.lock) and that manifest
                            with its companions
  tools/macbook91-wireless-verify, tools/kernel-series and the pacman hook
  next to it, Makefile, VERSION, LICENSE, the license
  texts in LICENSES/, README.md

Anything else in the module tree that git does not track and that is not a
build artifact is refused, so an unknown file never reaches /usr/src unseen.
So is a tree that is not assembled, and - unless --allow-dirty - a tracked
file with uncommitted changes.

Entries are sorted, owned by 0:0, mode 0755 for executables and 0644
otherwise, all with mtime 0, and the tar is not compressed (compressor output
differs between implementations). Same scheme as macbook91-cs4208.

Text interface (house HIG text part, Python patterns): the result "SHA256  path" is
the only line on stdout; messages go to stderr as "mkdist.py: error: text"
with indented hints. Exit status 0 / 1 / 2 (written, refused or failed,
invalid usage), 130 and 143 when cancelled. Usage: mkdist.py --help.
"""

from __future__ import annotations

import argparse
import fnmatch
import gettext
import hashlib
import io
import os
import signal
import subprocess
import sys
import tarfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROG = "mkdist.py"
# Messages are translatable (catalog po/mkdist/de.po, `make locale` compiles it
# into locale/). Without a catalog the English source text stays.
_LOCALEDIR = os.path.join(ROOT, "locale")
_T = gettext.translation("macbook91-mkdist", _LOCALEDIR if os.path.isdir(_LOCALEDIR) else None,
                         fallback=True)
_, ngettext = _T.gettext, _T.ngettext
HOMEPAGE = "https://github.com/Weegee/macbook91-wireless-pub"
NAME = "macbook91-wireless-dkms"
MODULE = "src/macbook91-wireless"
# Module-root companions of the series trees under series/<S>/ (whose own
# companions are listed in the series' UPSTREAM.sha256 and in SERIES_COMPANIONS).
COMPANIONS = ("UPSTREAM.lock", "KERNEL-SERIES")
SERIES_COMPANIONS = ("UPSTREAM.sha256", "KERNEL-SERIES", "KERNEL-TAG")
ARTIFACTS = ("*.o", "*.ko", "*.mod", "*.mod.c", "*.symvers", "*.order", ".*.cmd", "*.a", ".tmp_versions/*")
EXTRA = (
    "tools/macbook91-wireless-verify", "tools/kernel-series",
    "tools/macbook91-wireless-bt-recover", "tools/macbook91-wireless-bt-recover.service",
    "tools/macbook91-wireless-series.hook", "Makefile", "VERSION", "LICENSE",
    "LICENSES/GPL-2.0-only.txt", "LICENSES/GPL-2.0-or-later.txt", "LICENSES/ISC",
    "LICENSES/MIT", "README.md", "README.de.md", "po/de.po",
    "packaging/make-text.sh", "packaging/lib.sh",  # the texts of the Makefile
)


def git(*args: str) -> str:
    return subprocess.run(["git", "-C", ROOT, *args], check=True, capture_output=True, text=True).stdout


def help_text() -> str:
    return _("""\
Usage: {prog} [OPTIONS]

Build the source tarball of {name}
byte-reproducibly. It is the file packaging/arch/PKGBUILD pins by its sha256.

Examples:
  python3 packaging/mkdist.py
  python3 packaging/mkdist.py --allow-dirty --out /tmp/dist

Options:
  --allow-dirty   accept tracked files with uncommitted changes (development
                  builds; a release is built from a committed tree)
  --out DIR       write the tarball into DIR (default dist/)
  -h, --help      show this help and exit
  -V, --version   show the version and exit

Files:
  dist/{name}-VERSION.tar          the tarball
  dist/{name}-VERSION.tar.sha256   its checksum

Exit status:
  0  written; stdout has "SHA256  path"
  1  refused or failed: uncommitted changes, module tree not assembled,
     unexpected files
  2  invalid usage

Docs and bug reports: {url}
""").format(prog=PROG, name=NAME, url=HOMEPAGE)


def err(msg: str, *hints: str) -> None:
    """A failure and what helps, hints indented (FEH-1, FEH-2)."""
    print(f"{PROG}: {_('error:')} {msg}", file=sys.stderr)
    for hint in hints:
        print(f"  {hint}", file=sys.stderr)


def fail(msg: str, *hints: str) -> int:
    err(msg, *hints)
    return 1


def some(names: list[str], limit: int = 5) -> str:
    """The first names of a list, with the number of the rest (TXT-10)."""
    shown = ", ".join(names[:limit])
    return shown if len(names) <= limit else _("{names} and {count} more").format(names=shown, count=len(names) - limit)


class Parser(argparse.ArgumentParser):
    """Usage errors as "prog: error: text", exit status 2 (KAN-3, HIL-3)."""

    def error(self, message: str):  # type: ignore[override]
        err(message)
        print(_("Run '{prog} --help' for usage").format(prog=PROG), file=sys.stderr)
        raise SystemExit(2)


def parse(argv: list[str]) -> argparse.Namespace:
    # -h, --help and -V, --version win over everything else on the line (HIL-1).
    for arg in argv:
        if arg == "--":
            break
        if arg in ("-h", "--help"):
            print(help_text(), end="")
            raise SystemExit(0)
        if arg in ("-V", "--version"):
            with open(os.path.join(ROOT, "VERSION"), encoding="ascii") as fh:
                print(f"{PROG} ({NAME}) {fh.read().strip()}")
                print(_("License: {license}").format(license="GPL-3.0-or-later"))
            raise SystemExit(0)
    parser = Parser(prog=PROG, add_help=False, allow_abbrev=False)
    parser.add_argument("--allow-dirty", action="store_true")
    parser.add_argument("--out", metavar="DIR")
    return parser.parse_args(argv)


def generated() -> list[str] | None:
    """Generated files of the module tree, relative to it: the series list and
    lock lines, and for each series its manifest, companions and listed files."""
    base = os.path.join(ROOT, MODULE)
    if not all(os.path.isfile(os.path.join(base, c)) for c in COMPANIONS):
        return None
    with open(os.path.join(base, "KERNEL-SERIES"), encoding="utf-8") as fh:
        series = [line.strip() for line in fh if line.strip()]
    if not series:
        return None
    out = set(COMPANIONS)
    for s in series:
        manifest = os.path.join(base, "series", s, "UPSTREAM.sha256")
        if not os.path.isfile(manifest):
            return None
        with open(manifest, encoding="utf-8") as fh:
            listed = [line.split("  ", 1)[1].rstrip("\n") for line in fh if line.strip()]
        out |= {f"series/{s}/{f}" for f in listed}
        out |= {f"series/{s}/{c}" for c in SERIES_COMPANIONS}
    return sorted(out)


def main(argv: list[str]) -> int:
    args = parse(argv)
    allow_dirty = args.allow_dirty
    out_dir = os.path.abspath(args.out) if args.out else os.path.join(ROOT, "dist")
    with open(os.path.join(ROOT, "VERSION"), encoding="ascii") as fh:
        version = fh.read().strip()

    if not allow_dirty and git("status", "--porcelain", "--untracked-files=no").strip():
        return fail(_("the working tree has uncommitted changes"),
                    _("Commit them, or build a development tarball with --allow-dirty"))

    gen = generated()
    if gen is None:
        return fail(_("the module tree is not assembled"),
                    _("Assemble it with: {command}").format(command="packaging/fetch-upstream.sh"))
    missing = [g for g in gen if not os.path.isfile(os.path.join(ROOT, MODULE, g))]
    if missing:
        return fail(ngettext("{count} file listed in UPSTREAM.sha256 missing: {names}",
                             "{count} files listed in UPSTREAM.sha256 missing: {names}",
                             len(missing)).format(count=len(missing), names=some(missing)),
                    _("Assemble the tree again with: {command}").format(command="packaging/fetch-upstream.sh"))

    tracked = [f for f in git("ls-files", "-z", "--", MODULE, *EXTRA).split("\0") if f]
    gen_set = set(gen)
    unknown = []
    for f in (o for o in git("ls-files", "-z", "--others", "--", MODULE).split("\0") if o):
        rel = f[len(MODULE) + 1 :]
        if rel in gen_set or any(fnmatch.fnmatch(os.path.basename(rel), p) or fnmatch.fnmatch(rel, p) for p in ARTIFACTS):
            continue
        unknown.append(f)
    if unknown:
        return fail(_("unexpected files in the module tree: {names}").format(names=some(sorted(unknown), 10)),
                    _("Remove them, or track them with git add if they belong to the package"))

    files = sorted(set(tracked) | {f"{MODULE}/{g}" for g in gen})
    for f in EXTRA:
        if f not in files:
            return fail(_("{name} is not tracked").format(name=f),
                        _("Track it with: {command}").format(command=f"git add {f}"))

    prefix = f"{NAME}-{version}"
    raw = io.BytesIO()
    with tarfile.open(fileobj=raw, mode="w", format=tarfile.PAX_FORMAT) as tar:
        parents = {os.path.dirname(f) for f in files} - {""}
        all_dirs = sorted({"/".join(d.split("/")[: i + 1]) for d in parents for i in range(d.count("/") + 1)})
        for d in ["", *all_dirs]:
            info = tarfile.TarInfo(f"{prefix}/{d}".rstrip("/"))
            info.type = tarfile.DIRTYPE
            info.mode = 0o755
            info.mtime = 0
            tar.addfile(info)
        for f in files:
            path = os.path.join(ROOT, f)
            with open(path, "rb") as fh:
                data = fh.read()
            info = tarfile.TarInfo(f"{prefix}/{f}")
            info.size = len(data)
            info.mode = 0o755 if os.stat(path).st_mode & 0o111 else 0o644
            info.mtime = 0
            tar.addfile(info, io.BytesIO(data))
    os.makedirs(out_dir, exist_ok=True)
    target = os.path.join(out_dir, f"{prefix}.tar")
    with open(target, "wb") as fh:
        fh.write(raw.getvalue())
    digest = hashlib.sha256(raw.getvalue()).hexdigest()
    with open(target + ".sha256", "w", encoding="ascii") as fh:
        fh.write(f"{digest}  {prefix}.tar\n")
    wrote = ngettext("wrote {target} ({count} file) and {checksum}", "wrote {target} ({count} files) and {checksum}",
                     len(files)).format(target=target, count=len(files), checksum=f"{os.path.basename(target)}.sha256")
    print(f"{PROG}: {wrote}", file=sys.stderr)
    print(f"{digest}  {target}")
    return 0


def cancelled(signum: int, frame: object) -> None:
    """Report the cancel once and end by the signal's status: 130, 143 (SIG-1)."""
    print(f"\n{PROG}: {_('cancelled')}", file=sys.stderr)
    raise SystemExit(128 + signum)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, cancelled)
    signal.signal(signal.SIGINT, cancelled)
    try:
        sys.exit(main(sys.argv[1:]))
    except subprocess.CalledProcessError as exc:
        sys.exit(fail(_("git failed: {command}").format(command=" ".join(exc.cmd[3:])),
                      (exc.stderr or "").strip() or _("Run it from the repository")))
    except OSError as exc:
        sys.exit(fail(f"{exc.strerror}: {exc.filename}" if exc.filename else str(exc)))
