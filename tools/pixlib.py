"""Tiny pixel-art toolkit: PNG read/write and drawing helpers. Standard library only.

Images are `Img` objects: width, height and a flat list of (r, g, b, a) tuples, 0-255.
"""
import math
import struct
import zlib

CLEAR = (0, 0, 0, 0)


class Img:
	def __init__(self, w, h, fill=CLEAR):
		self.w = w
		self.h = h
		self.px = [fill] * (w * h)

	def get(self, x, y):
		if 0 <= x < self.w and 0 <= y < self.h:
			return self.px[y * self.w + x]
		return CLEAR

	def set(self, x, y, c):
		if 0 <= x < self.w and 0 <= y < self.h:
			self.px[y * self.w + x] = c

	def blend(self, x, y, c):
		"""Alpha-over one pixel (used only for previews, never for game sprites)."""
		if not (0 <= x < self.w and 0 <= y < self.h) or c[3] == 0:
			return
		d = self.px[y * self.w + x]
		a = c[3] / 255.0
		da = d[3] / 255.0
		oa = a + da * (1 - a)
		if oa <= 0:
			return
		r = (c[0] * a + d[0] * da * (1 - a)) / oa
		g = (c[1] * a + d[1] * da * (1 - a)) / oa
		b = (c[2] * a + d[2] * da * (1 - a)) / oa
		self.px[y * self.w + x] = (int(r), int(g), int(b), int(oa * 255))

	def copy(self):
		o = Img(self.w, self.h)
		o.px = list(self.px)
		return o

	def paste(self, src, ox, oy, blend=False):
		for y in range(src.h):
			for x in range(src.w):
				c = src.px[y * src.w + x]
				if c[3] == 0:
					continue
				if blend:
					self.blend(ox + x, oy + y, c)
				else:
					self.set(ox + x, oy + y, c)

	def flipped_h(self):
		o = Img(self.w, self.h)
		for y in range(self.h):
			for x in range(self.w):
				o.px[y * self.w + x] = self.px[y * self.w + (self.w - 1 - x)]
		return o

	def scaled(self, k):
		"""Nearest-neighbour integer upscale (for previews)."""
		o = Img(self.w * k, self.h * k)
		for y in range(o.h):
			for x in range(o.w):
				o.px[y * o.w + x] = self.px[(y // k) * self.w + (x // k)]
		return o

	def bbox(self):
		xs = [i % self.w for i, c in enumerate(self.px) if c[3] > 0]
		ys = [i // self.w for i, c in enumerate(self.px) if c[3] > 0]
		if not xs:
			return (0, 0, 0, 0)
		return (min(xs), min(ys), max(xs) + 1, max(ys) + 1)

	def crop(self, x0, y0, x1, y1):
		o = Img(x1 - x0, y1 - y0)
		for y in range(o.h):
			for x in range(o.w):
				o.px[y * o.w + x] = self.get(x0 + x, y0 + y)
		return o


# ---------------------------------------------------------------- PNG io

def _chunk(tag, data):
	body = tag + data
	return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)


def save_png(img, path):
	raw = bytearray()
	for y in range(img.h):
		raw.append(0)
		for x in range(img.w):
			raw.extend(img.px[y * img.w + x])
	data = b"\x89PNG\r\n\x1a\n"
	data += _chunk(b"IHDR", struct.pack(">IIBBBBB", img.w, img.h, 8, 6, 0, 0, 0))
	data += _chunk(b"IDAT", zlib.compress(bytes(raw), 9))
	data += _chunk(b"IEND", b"")
	with open(path, "wb") as f:
		f.write(data)


def _paeth(a, b, c):
	p = a + b - c
	pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
	if pa <= pb and pa <= pc:
		return a
	return b if pb <= pc else c


def load_png(path):
	"""Loads 8-bit RGB/RGBA/palette PNGs (non-interlaced), which is what SpriteCook returns."""
	with open(path, "rb") as f:
		data = f.read()
	assert data[:8] == b"\x89PNG\r\n\x1a\n", path
	pos = 8
	idat = bytearray()
	plte = None
	trns = None
	w = h = depth = ctype = 0
	while pos < len(data):
		n = struct.unpack(">I", data[pos:pos + 4])[0]
		tag = data[pos + 4:pos + 8]
		body = data[pos + 8:pos + 8 + n]
		pos += 12 + n
		if tag == b"IHDR":
			w, h, depth, ctype, _, _, interlace = struct.unpack(">IIBBBBB", body)
			assert depth == 8 and interlace == 0, "only 8-bit non-interlaced PNGs"
		elif tag == b"PLTE":
			plte = [tuple(body[i:i + 3]) for i in range(0, len(body), 3)]
		elif tag == b"tRNS":
			trns = body
		elif tag == b"IDAT":
			idat.extend(body)
	bpp = {6: 4, 2: 3, 3: 1, 4: 2, 0: 1}[ctype]
	raw = zlib.decompress(bytes(idat))
	stride = w * bpp
	prev = bytearray(stride)
	img = Img(w, h)
	p = 0
	for y in range(h):
		ft = raw[p]
		line = bytearray(raw[p + 1:p + 1 + stride])
		p += 1 + stride
		for i in range(stride):
			a = line[i - bpp] if i >= bpp else 0
			b = prev[i]
			c = prev[i - bpp] if i >= bpp else 0
			if ft == 1:
				line[i] = (line[i] + a) & 255
			elif ft == 2:
				line[i] = (line[i] + b) & 255
			elif ft == 3:
				line[i] = (line[i] + ((a + b) >> 1)) & 255
			elif ft == 4:
				line[i] = (line[i] + _paeth(a, b, c)) & 255
		for x in range(w):
			q = x * bpp
			if ctype == 6:
				col = tuple(line[q:q + 4])
			elif ctype == 2:
				col = tuple(line[q:q + 3]) + (255,)
			elif ctype == 3:
				idx = line[q]
				al = trns[idx] if trns and idx < len(trns) else 255
				col = plte[idx] + (al,)
			elif ctype == 4:
				col = (line[q], line[q], line[q], line[q + 1])
			else:
				col = (line[q], line[q], line[q], 255)
			img.px[y * w + x] = col
		prev = line
	return img


# ---------------------------------------------------------------- colour

def hexc(s, a=255):
	s = s.lstrip("#")
	return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def mix(c1, c2, t):
	return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(4))


def with_alpha(c, a):
	return (c[0], c[1], c[2], a)


def luma(c):
	return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255.0


# ---------------------------------------------------------------- shapes

def fill_circle(img, cx, cy, r, c):
	for y in range(int(cy - r - 1), int(cy + r + 2)):
		for x in range(int(cx - r - 1), int(cx + r + 2)):
			if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
				img.set(x, y, c)


def fill_ellipse(img, cx, cy, rx, ry, c):
	for y in range(int(cy - ry - 1), int(cy + ry + 2)):
		for x in range(int(cx - rx - 1), int(cx + rx + 2)):
			if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
				img.set(x, y, c)


def ring(img, cx, cy, r0, r1, shade):
	"""Fills an annulus; `shade(t, ang)` returns the colour, t = 0 inner .. 1 outer, or None."""
	for y in range(int(cy - r1 - 1), int(cy + r1 + 2)):
		for x in range(int(cx - r1 - 1), int(cx + r1 + 2)):
			dx, dy = x + 0.5 - cx, y + 0.5 - cy
			d = math.hypot(dx, dy)
			if r0 <= d <= r1:
				c = shade((d - r0) / max(r1 - r0, 0.001), math.atan2(dy, dx))
				if c:
					img.set(x, y, c)


def line(img, x0, y0, x1, y1, c):
	n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
	for i in range(n + 1):
		t = i / max(n, 1)
		img.set(int(round(x0 + (x1 - x0) * t)), int(round(y0 + (y1 - y0) * t)), c)


def outline(img, c):
	"""Adds a 1 px outline (4-neighbour) around every opaque shape."""
	o = img.copy()
	for y in range(img.h):
		for x in range(img.w):
			if img.get(x, y)[3] != 0:
				continue
			if any(img.get(x + dx, y + dy)[3] > 0 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
				o.set(x, y, c)
	return o


def hash01(x, y, seed=0):
	"""Deterministic per-pixel noise in [0, 1)."""
	n = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0xFFFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
	return ((n ^ (n >> 16)) & 0xFFFF) / 65536.0


# ---------------------------------------------------------------- sprite tools

def downscale_sprite(src, target_h, outline_col):
	"""Shrinks a SpriteCook sprite to `target_h` pixels tall without blur.

	Picks the most common colour in each source block (keeps flat pixel-art shading), drops
	blocks that are mostly transparent, then redraws a crisp 1 px dark outline.
	"""
	x0, y0, x1, y1 = src.bbox()
	sw, sh = x1 - x0, y1 - y0
	k = sh / float(target_h)
	tw = max(1, int(round(sw / k)))
	o = Img(tw, target_h)
	for ty in range(target_h):
		for tx in range(tw):
			bx0, bx1 = x0 + int(tx * k), x0 + max(int((tx + 1) * k), int(tx * k) + 1)
			by0, by1 = y0 + int(ty * k), y0 + max(int((ty + 1) * k), int(ty * k) + 1)
			counts = {}
			total = 0
			for yy in range(by0, by1):
				for xx in range(bx0, bx1):
					total += 1
					c = src.get(xx, yy)
					if c[3] < 128:
						continue
					# Outline pixels are re-drawn later; skip them so interiors keep their colour.
					if luma(c) < 0.12:
						continue
					key = (c[0] >> 3, c[1] >> 3, c[2] >> 3)
					counts.setdefault(key, [0, c])
					counts[key][0] += 1
			opaque = sum(v[0] for v in counts.values())
			dark = sum(1 for yy in range(by0, by1) for xx in range(bx0, bx1)
				if src.get(xx, yy)[3] >= 128 and luma(src.get(xx, yy)) < 0.12)
			if opaque + dark < total * 0.45:
				continue
			if not counts:
				o.set(tx, ty, outline_col)
				continue
			best = max(counts.values(), key=lambda v: v[0])[1]
			o.set(tx, ty, (best[0], best[1], best[2], 255))
	# Re-crisp: the outermost opaque ring becomes the outline colour.
	edged = o.copy()
	for y in range(o.h):
		for x in range(o.w):
			if o.get(x, y)[3] == 0:
				continue
			if any(o.get(x + dx, y + dy)[3] == 0 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
				edged.set(x, y, outline_col)
	return edged


def place_in_frame(sprite, fw, fh, foot_y):
	"""Centres a sprite horizontally in an fw x fh frame with its feet on row `foot_y`."""
	f = Img(fw, fh)
	f.paste(sprite, (fw - sprite.w) // 2, foot_y - sprite.h)
	return f


def sheet(frames, cols=None):
	cols = cols or len(frames)
	fw, fh = frames[0].w, frames[0].h
	rows = (len(frames) + cols - 1) // cols
	s = Img(fw * cols, fh * rows)
	for i, f in enumerate(frames):
		s.paste(f, (i % cols) * fw, (i // cols) * fh)
	return s
