"""Scripted status-effect animations (drawn over a 48x48 character, body ~30 px wide)."""
import math

from pixlib import Img, outline, fill_circle, fill_ellipse, hash01, with_alpha
import palette as P

TAU = math.tau


def _flame(img, cx, base_y, height, width, phase, ramp):
	for y in range(int(base_y - height), int(base_y) + 1):
		v = min((base_y - y) / max(height, 1), 1.0)
		sway = math.sin(v * 3 + phase) * v * 2
		half = width / 2.0 * (1 - v) ** 0.7
		for x in range(int(cx - half - 2), int(cx + half + 3)):
			dx = x + 0.5 - cx - sway
			if abs(dx) <= half:
				core = 1 - abs(dx) / max(half, 0.5)
				img.set(x, y, P.ramp_at(ramp, 0.3 + core * 0.5 + (1 - v) * 0.2))


def burn():
	"""Small flames licking up the body. 32x40, pivot (16, 36) = feet."""
	frames = []
	for i in range(6):
		img = Img(32, 40)
		ph = i / 6 * TAU
		for k, (x, base, h, w) in enumerate(((9, 33, 9, 6), (16, 28, 12, 7), (23, 32, 8, 6), (13, 20, 7, 5))):
			hh = h + 3 * math.sin(ph + k * 1.9)
			_flame(img, x, base, hh, w, ph + k, P.FIRE[1:])
		# Embers rising.
		for k in range(3):
			y = 18 - ((i * 4 + k * 7) % 18)
			img.set(int(8 + k * 8 + math.sin(ph + k) * 2), int(y), P.FIRE[3])
		frames.append(outline(img, P.INK))
	return frames


def stun():
	"""Three stars circling above the head. 40x16, pivot (20, 8)."""
	frames = []
	for i in range(8):
		img = Img(40, 16)
		for k in range(3):
			a = TAU * k / 3 + i / 8 * TAU
			x, y = 20 + math.cos(a) * 13, 8 + math.sin(a) * 4
			front = math.sin(a) > 0
			col = P.SPARK[3] if front else P.SPARK[1]
			img.set(int(x), int(y), P.SPARK[4] if front else P.SPARK[2])
			for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2)):
				img.set(int(x) + dx, int(y) + dy, col)
			for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
				img.set(int(x) + dx, int(y) + dy, P.SPARK[1])
		frames.append(outline(img, P.INK))
	return frames


def slow():
	"""Frost mist around the feet and drips. 40x48, pivot (20, 44)."""
	frames = []
	for i in range(6):
		img = Img(40, 48)
		ph = i / 6 * TAU
		# Mist band around the ankles (translucent).
		for y in range(36, 47):
			for x in range(2, 38):
				d = ((x - 20) / 18.0) ** 2 + ((y - 42) / 5.0) ** 2
				n = hash01((x + i * 2) // 3, y // 2, 4)
				if d < 1.0 and n > 0.35:
					img.set(x, y, with_alpha(P.ICE[3] if n > 0.75 else P.ICE[2], 150))
		# Frost crystals on the body sides.
		for k, (x, y) in enumerate(((8, 26), (31, 22), (10, 14), (30, 33))):
			if (i + k) % 3 != 0:
				img.set(x, y, P.ICE[4])
				img.set(x + 1, y, P.ICE[2])
				img.set(x, y + 1, P.ICE[2])
		# Drips falling.
		for k in range(3):
			yy = 18 + ((i * 4 + k * 9) % 22)
			xx = 11 + k * 9
			img.set(xx, yy, P.ICE[3])
			img.set(xx, yy + 1, P.ICE[1])
		frames.append(img)
	return frames


def _ice_block(img, height, crack):
	"""Ice block encasing the body, bottom at y=46, 34 px wide."""
	x0, x1 = 7, 33
	top = 46 - height
	for y in range(int(top), 46):
		for x in range(x0, x1):
			lx = (x - x0) / (x1 - x0)
			ly = (y - top) / max(height, 1)
			v = 0.45 + (0.3 if ly < 0.18 else 0) + (0.15 if lx < 0.2 else 0) - (0.15 if lx > 0.85 else 0)
			if (x + y) % 9 == 0 and ly > 0.2:
				v += 0.25  # diagonal glints
			img.set(x, y, with_alpha(P.ramp_at(P.ICE, v), 190))
	for k in range(crack):
		x, y = 12 + k * 7, top + 4 + k * 5
		for s in range(int(height * 0.6)):
			img.set(int(x), int(y), P.ICE[4])
			x += 1 if hash01(k, s, 5) < 0.5 else -1
			y += 1


def freeze():
	"""40x48, pivot (20, 44). Rows: form (4), hold (4, glint loop), crack (3), shatter (5)."""
	form, hold, crack, shatter = [], [], [], []
	for i, h in enumerate((8, 20, 32, 38)):
		img = Img(40, 48)
		_ice_block(img, h, 0)
		form.append(outline(img, P.ICE[0]))
	for i in range(4):
		img = Img(40, 48)
		_ice_block(img, 38, 0)
		gx = 10 + i * 6
		for k in range(4):
			img.set(gx + k, 12 + k * 2, with_alpha(P.ICE[4], 255))
		hold.append(outline(img, P.ICE[0]))
	for c in range(1, 4):
		img = Img(40, 48)
		_ice_block(img, 38, c)
		crack.append(outline(img, P.ICE[0]))
	for i in range(5):
		img = Img(40, 48)
		for k in range(14):
			a = TAU * hash01(k, 0, 31)
			d = 6 + i * 4 + hash01(k, 1, 31) * 4
			x, y = 20 + math.cos(a) * d, 28 + math.sin(a) * d * 0.7 + i * i * 0.5
			fill_circle(img, x, y, 2.0 - i * 0.3, P.ICE[3] if k % 2 else P.ICE[2])
		shatter.append(outline(img, P.ICE[0]) if i < 4 else img)
	return form, hold, crack, shatter


def training_dummy(band):
	"""Straw training dummy on a post, 32x48, pivot (16, 44). band = ramp for its sash
	(None = plain). Frames: idle, hit (leans back)."""
	frames = []
	for lean in (0, 2):
		img = Img(32, 48)
		# Post.
		for y in range(30, 46):
			for x in (15, 16):
				img.set(x, y, P.WOOD[2] if x == 15 else P.WOOD[1])
		# Straw body (sack), leaning back on a hit.
		for y in range(10, 32):
			for x in range(8, 24):
				dx = (x - 16 + (lean * (32 - y) / 22.0)) / 8.0
				dy = (y - 21) / 11.0
				if dx * dx + dy * dy <= 1.0:
					n = hash01(x, y, 17)
					v = 0.55 + (0.2 if dx < -0.2 else 0) - (0.2 if dx > 0.5 else 0) + (n - 0.5) * 0.25
					img.set(x, y, P.ramp_at([P.WOOD[1], P.WOOD[2], P.hexc("c4a05a"), P.hexc("e0c47a"), P.hexc("f4e2a2")], v))
		# Head.
		fill_circle(img, 16 - lean * 0.6, 7, 4.5, P.hexc("c4a05a"))
		img.set(int(15 - lean * 0.6), 5, P.hexc("f4e2a2"))
		# Crossbar arms.
		for x in range(4, 28):
			img.set(x - lean // 2, 16, P.WOOD[2])
			img.set(x - lean // 2, 17, P.WOOD[1])
		if band:
			for x in range(8, 24):
				for y in (24, 25):
					if img.get(x, y)[3]:
						img.set(x, y, band[2] if y == 24 else band[1])
		frames.append(outline(img, P.INK))
	return frames
