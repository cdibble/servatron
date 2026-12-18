import argparse
import shutil
import subprocess
import sys
from pathlib import Path


def find_ebook_convert() -> str:
    path = shutil.which("ebook-convert")
    if path:
        return path
    mac_app = Path("/Applications/calibre.app/Contents/MacOS/ebook-convert")
    if mac_app.exists():
        return str(mac_app)
    sys.exit("ebook-convert not found: install Calibre (brew install --cask calibre or apt install calibre)")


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
    parser = argparse.ArgumentParser(description="Convert every .mobi under a directory to .epub, saved alongside it.")
    parser.add_argument("directory", type=Path)
    parser.add_argument("--overwrite", action="store_true", help="re-convert even if the .epub already exists")
    args = parser.parse_args()

    if not args.directory.is_dir():
        sys.exit(f"not a directory: {args.directory}")

    converted, skipped, failed = convert_mobi_to_epub(args.directory, args.overwrite)
    print(f"\n{converted} converted, {skipped} skipped, {failed} failed")
    sys.exit(1 if failed else 0)
