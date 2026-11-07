"""Game logo / exe icon: a round emblem split into four swirling quadrants, one per element
(colours from palette.ELEMENTS, which match data/moves.gd), each with a simple glyph.
Drawn directly at each icon size so small sizes stay readable."""
import math
import struct
import zlib

from pixlib import Img, outline, with_alpha
import palette as P

# Quadrant order going clockwise from the top-left: fire, air, water, earth.
QUADS = [("fire", P.FIRE), ("air", P.AIR), ("water", P.WATER), ("earth", P.EARTH)]
SWIRL = 0.9   # how far the quadrant borders curl (radians from centre to rim)


def _in_poly(x, y, pts):
	inside = False
	j = len(pts) - 1
	for i in range(len(pts)):
		xi, yi = pts[i]
		xj, yj = pts[j]
		if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi:
			inside = not inside
		j = i
	return inside


def _quad_of(dx, dy, r_frac):
	"""Which element quadrant a point is in; borders curl with distance from the centre."""
	a = math.atan2(dy, dx) + SWIRL * r_frac + math.pi * 0.75  # top-left quadrant starts at 0
	return int((a % math.tau) / (math.tau / 4)) % 4


def _glyph(kind, gx, gy, s):
	"""Glyph shape test for one element, centred at (gx, gy), size s. Returns fn(x, y) -> bool."""
	if kind == "fire":    # flame: teardrop with a flick
		def f(x, y):
			u, v = (x - gx) / s, (y - gy) / s
			body = u * u * 2.2 + (v - 0.25) ** 2 * 1.4 < 0.32
			tip = _in_poly(u, v, [(-0.3, 0.0), (0.05, -0.75), (0.32, 0.05)])
			return body or tip
		return f
	if kind == "air":     # gust: a spiral curl
		def f(x, y):
			u, v = (x - gx) / s, (y - gy) / s
			r = math.hypot(u, v)
			a = math.atan2(v, u)
			target = 0.12 + 0.11 * ((a + math.pi) / math.tau) * 4 % 0.44
			return 0.08 < r < 0.62 and abs(((r - 0.1) - (a + math.pi) / math.tau * 0.45) % 0.45 - 0.22) < 0.09
		return f
	if kind == "water":   # two rolling waves
		def f(x, y):
			u, v = (x - gx) / s, (y - gy) / s
			if abs(u) > 0.62:
				return False
			for row in (-0.22, 0.22):
				if abs(v - row - 0.13 * math.sin(u * 6.5 + 0.6)) < 0.1:
					return True
			return False
		return f
	def f(x, y):           # earth: two stacked peaks
		u, v = (x - gx) / s, (y - gy) / s
		return _in_poly(u, v, [(-0.6, 0.4), (-0.1, -0.45), (0.25, 0.1), (0.35, -0.15), (0.65, 0.4)])
	return f


def emblem(size):
	img = Img(size, size)
	c = size / 2.0
	R = size * 0.47
	ring = max(1.0, size / 22.0)
	glyph_r = R * 0.52
	glyph_s = R * 0.42
	glyphs = []
	for i, (kind, ramp) in enumerate(QUADS):
		ang = -math.pi * 0.75 + (i + 0.5) * math.tau / 4 - SWIRL * 0.52
		glyphs.append(_glyph(kind, c + math.cos(ang) * glyph_r, c + math.sin(ang) * glyph_r, glyph_s))
	for y in range(size):
		for x in range(size):
			dx, dy = x + 0.5 - c, y + 0.5 - c
			d = math.hypot(dx, dy)
			if d > R:
				continue
			if d > R - ring:                       # outer rim: dark, lit at the top
				img.set(x, y, P.ramp_at(P.STONE, 0.15 + max(0.0, -dy / R) * 0.5))
				continue
			q = _quad_of(dx, dy, d / R)
			kind, ramp = QUADS[q]
			light = 0.5 - 0.5 * (dy / R)            # soft top light
			shade = 0.3 + light * 0.45 - (d / R) * 0.2
			col = P.ramp_at(ramp[1:4], shade)
			if glyphs[q](x + 0.5, y + 0.5):
				col = P.ramp_at(ramp[3:], 0.3 + light * 0.7) if kind != "air" else P.AIR[4]
				if kind == "air":
					col = P.WATER[0] if size < 24 else P.ramp_at(P.STONE, 0.15)
			img.set(x, y, col)
	# Swirl seams between the quadrants (dark lines), and a bright centre point.
	for i in range(4):
		for s in range(int(R * 3)):
			r_frac = s / (R * 3)
			a = -math.pi * 0.75 + i * math.tau / 4 - SWIRL * r_frac
			x, y = c + math.cos(a) * r_frac * (R - ring), c + math.sin(a) * r_frac * (R - ring)
			if r_frac > 0.12:
				img.set(int(x), int(y), P.INK)
	# Centre: a small four-point spark where the elements meet.
	arm = max(1, int(size / 14))
	cx, cy = int(c), int(c)
	for k in range(-arm, arm + 1):
		img.set(cx + k, cy, P.SPARK[4])
		img.set(cx, cy + k, P.SPARK[4])
	if size >= 32:
		for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
			img.set(cx + dx, cy + dy, P.SPARK[3])
	return outline(img, P.INK)


def chunky(base, k):
	return base.scaled(k)


def icon_images():
	"""Icon PNGs by size. Large sizes are the 64 px emblem scaled up (keeps the pixel look)."""
	e64 = emblem(64)
	return {16: emblem(16), 32: emblem(32), 48: emblem(48), 64: e64,
		128: chunky(e64, 2), 256: chunky(e64, 4)}


def _png_bytes(img):
	raw = bytearray()
	for y in range(img.h):
		raw.append(0)
		for x in range(img.w):
			raw.extend(img.px[y * img.w + x])

	def chunk(tag, data):
		body = tag + data
		return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)
	return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", img.w, img.h, 8, 6, 0, 0, 0))
		+ chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def save_ico(images, path):
	"""Windows .ico with PNG-compressed entries (supported since Windows Vista)."""
	sizes = sorted(images)
	blobs = [_png_bytes(images[s]) for s in sizes]
	header = struct.pack("<HHH", 0, 1, len(sizes))
	offset = 6 + 16 * len(sizes)
	entries = b""
	for s, blob in zip(sizes, blobs):
		dim = 0 if s >= 256 else s
		entries += struct.pack("<BBBBHHII", dim, dim, 0, 0, 1, 32, len(blob), offset)
		offset += len(blob)
	with open(path, "wb") as f:
		f.write(header + entries + b"".join(blobs))
