"""Builds the Mac download zip from Godot's macOS export. Standard library only.

Usage: python tools/pack_mac_zip.py <godot_export.zip> <out.zip> <README.txt> <AppName.app>

Why not PowerShell's zip tools: a Mac app inside a zip needs Unix file permissions (the
game binary must stay executable). Godot writes them; .NET's zip code on Windows rewrites
every entry as a DOS entry, which makes macOS drop the executable flag and refuse to open
the app. This script copies each entry with its Unix permissions intact, renames the .app
folder, and adds the README next to it.
"""
import sys
import zipfile

UNIX = 3  # "version made by" host system for Unix


def main() -> int:
	if len(sys.argv) != 5:
		print(__doc__)
		return 2
	src, dst, readme, app_name = sys.argv[1:]
	with zipfile.ZipFile(src) as zin, zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zout:
		for info in zin.infolist():
			top, _, rest = info.filename.partition("/")
			if not top.endswith(".app"):
				print("unexpected entry in Godot export: %s" % info.filename)
				return 1
			out = zipfile.ZipInfo("%s/%s" % (app_name, rest), date_time=info.date_time)
			out.create_system = UNIX
			out.external_attr = info.external_attr
			out.compress_type = zipfile.ZIP_DEFLATED
			zout.writestr(out, zin.read(info.filename))
		with open(readme, "rb") as f:
			text = f.read()
		note = zipfile.ZipInfo("README.txt")
		note.create_system = UNIX
		note.external_attr = 0o100644 << 16
		note.compress_type = zipfile.ZIP_DEFLATED
		zout.writestr(note, text)
	# Sanity check: the game binary must still be executable.
	with zipfile.ZipFile(dst) as z:
		bins = [i for i in z.infolist() if "/Contents/MacOS/" in i.filename]
		if not bins or not all((i.external_attr >> 16) & 0o111 for i in bins):
			print("Mac zip check failed: game binary is not executable")
			return 1
	return 0


if __name__ == "__main__":
	sys.exit(main())
