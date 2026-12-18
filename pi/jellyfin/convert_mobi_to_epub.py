import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

LATER_VOLUME = re.compile(r"\.part0*([2-9]|\d{2,})\.rar$", re.IGNORECASE)


def find_ebook_convert() -> str:
    path = shutil.which("ebook-convert")
    if path:
        return path
    mac_app = Path("/Applications/calibre.app/Contents/MacOS/ebook-convert")
    if mac_app.exists():
        return str(mac_app)
    sys.exit("ebook-convert not found: install Calibre (brew install --cask calibre or apt install calibre)")


def find_rar_extractor():
    commands = {
        "unar": lambda archive, dest: ["unar", "-q", "-f", "-D", "-o", dest, archive],
        "unrar": lambda archive, dest: ["unrar", "x", "-o+", "-idq", archive, dest + "/"],
        "7zz": lambda archive, dest: ["7zz", "x", "-y", f"-o{dest}", archive],
        "7z": lambda archive, dest: ["7z", "x", "-y", f"-o{dest}", archive],
        "bsdtar": lambda archive, dest: ["bsdtar", "-xf", archive, "-C", dest],
        "tar": lambda archive, dest: ["tar", "-xf", archive, "-C", dest],
    }
    for name, build in commands.items():
        if name == "tar" and sys.platform != "darwin":
            continue
        if shutil.which(name):
            return name, build
    sys.exit("no RAR extractor found: install unar (brew install unar or apt install unar)")


def make_user_accessible(directory: Path) -> None:
    for path in [directory, *directory.rglob("*")]:
        if path.is_symlink():
            continue
        mode = path.stat().st_mode
        path.chmod(mode | (0o700 if path.is_dir() else 0o600))


def extract_rars(root: Path) -> tuple[int, int, int]:
    extractor = None
    extracted = skipped = failed = 0
    seen: set[Path] = set()

    while True:
        archives = [
            p for p in sorted(root.rglob("*"))
            if p.is_file() and p.suffix.lower() == ".rar" and not LATER_VOLUME.search(p.name) and p not in seen
        ]
        if not archives:
            break
        name, build = extractor = extractor or find_rar_extractor()

        for archive in archives:
            seen.add(archive)
            dest = archive.with_name(re.sub(r"\.part0*1$", "", archive.stem, flags=re.IGNORECASE))
            if dest.exists():
                print(f"skip   {archive}")
                skipped += 1
                continue

            partial = dest.with_name(dest.name + ".partial")
            shutil.rmtree(partial, ignore_errors=True)
            partial.mkdir()
            result = subprocess.run(build(str(archive), str(partial)), capture_output=True, text=True)
            if result.returncode == 0 and any(partial.iterdir()):
                make_user_accessible(partial)
                partial.rename(dest)
                print(f"extract {archive} -> {dest}")
                extracted += 1
            else:
                reason = (result.stderr or result.stdout).strip().splitlines()[-1:] or ["archive was empty"]
                print(f"FAILED {archive} ({name}): {reason[0]}", file=sys.stderr)
                shutil.rmtree(partial, ignore_errors=True)
                failed += 1

    return extracted, skipped, failed


def convert_mobi_to_epub(root: Path, overwrite: bool = False) -> tuple[int, int, int]:
    converter = find_ebook_convert()
    converted = skipped = failed = 0

    for mobi in sorted(root.rglob("*")):
        if not mobi.is_file() or mobi.suffix.lower() != ".mobi":
            continue
        epub = mobi.with_suffix(".epub")
        if epub.exists() and not overwrite:
            print(f"skip   {mobi}")
            skipped += 1
            continue

        result = subprocess.run([converter, str(mobi), str(epub)], capture_output=True, text=True)
        if result.returncode == 0 and epub.exists():
            print(f"ok     {epub}")
            converted += 1
        else:
            reason = (result.stderr or result.stdout).strip().splitlines()[-1:] or ["unknown error"]
            print(f"FAILED {mobi}: {reason[0]}", file=sys.stderr)
            epub.unlink(missing_ok=True)
            failed += 1

    return converted, skipped, failed


if __name__ == "__main__":
    sys.stdout.reconfigure(line_buffering=True)
    parser = argparse.ArgumentParser(
        description="Extract every .rar under a directory into a folder beside it, then convert every .mobi to .epub alongside it."
    )
    parser.add_argument("directory", type=Path)
    parser.add_argument("--overwrite", action="store_true", help="re-convert even if the .epub already exists")
    parser.add_argument("--no-rar", action="store_true", help="skip extracting .rar archives")
    args = parser.parse_args()

    if not args.directory.is_dir():
        sys.exit(f"not a directory: {args.directory}")

    rar_failed = 0
    if not args.no_rar:
        extracted, rar_skipped, rar_failed = extract_rars(args.directory)
        print(f"\narchives: {extracted} extracted, {rar_skipped} skipped, {rar_failed} failed\n")

    converted, skipped, failed = convert_mobi_to_epub(args.directory, args.overwrite)
    print(f"\nbooks: {converted} converted, {skipped} skipped, {failed} failed")
    sys.exit(1 if failed or rar_failed else 0)
