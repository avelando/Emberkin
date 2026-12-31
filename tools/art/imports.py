from svg import ASSETS

MIPMAPPED = ("buildings", "world")
OFF = "mipmaps/generate=false"
ON = "mipmaps/generate=true"


def enable_mipmaps():
	for folder in MIPMAPPED:
		for settings in sorted((ASSETS / folder).rglob("*.svg.import")):
			text = settings.read_bytes()
			if OFF.encode() in text:
				settings.write_bytes(text.replace(OFF.encode(), ON.encode()))
