"""Scripted arena art: a 15-piece dual-grid wall tileset (SpriteCook layout), floor tiles,
torches and props. A SpriteCook tileset in the same 4x4 layout can replace walls.png 1:1."""
import math

from pixlib import Img, outline, fill_circle, fill_ellipse, hash01, with_alpha
import palette as P

T = 32
# SpriteCook dual-grid lookup: mask (TL=1, TR=2, BL=4, BR=8) -> atlas frame.
FRAME_BY_MASK = [-1, 15, 8, 9, 0, 11, 14, 7, 13, 4, 1, 10, 3, 2, 5, 6]
FACE = 9  # px of cliff face drawn at the bottom of a wall region


def _wall_px(x, y):
	"""Rock-brick texture for the wall top, seamless at 32 px."""
	row = y // 8
	bx = (x + (8 if row % 2 else 0)) % 16
	by = y % 8
	if by == 0 or bx == 0:
		return P.STONE[0]
	n = hash01(((x + (8 if row % 2 else 0)) // 16), row, 5)
	v = 0.45 + n * 0.25 + (0.15 if by == 1 or bx == 1 else 0)
	return P.ramp_at(P.STONE, v)


def _face_px(x, depth):
	"""Cliff face below a wall edge: vertical stones, darker toward the floor."""
	if x % 8 == 0:
		return P.STONE[0]
	v = 0.35 - depth * 0.3 + hash01(x // 8, 0, 9) * 0.15
	return P.ramp_at(P.STONE, v)


def wall_tile(mask):
	"""One 32x32 dual-grid tile. Quadrant q is wall if its mask bit is set."""
	img = Img(T, T)
	bits = {(0, 0): mask & 1, (1, 0): mask & 2, (0, 1): mask & 4, (1, 1): mask & 8}

	def is_wall(x, y):
		if x < 0 or y < 0 or x >= T or y >= T:
			# Beyond the tile, continue the neighbouring quadrant (keeps edges seamless).
			x, y = min(max(x, 0), T - 1), min(max(y, 0), T - 1)
		# Wobble the boundary a little so edges look like rock, not a grid.
		jx = x + int((hash01(y // 2, 0, 3) - 0.5) * 2)
		jy = y + int((hash01(x // 2, 1, 3) - 0.5) * 2)
		qx, qy = (1 if jx >= 16 else 0), (1 if jy >= 16 else 0)
		return bool(bits[(qx, qy)])

	for y in range(T):
		for x in range(T):
			if is_wall(x, y):
				# Front face: the wall pixels just above floor.
				below = next((d for d in range(1, FACE + 1) if not is_wall(x, y + d) and y + d < T), None)
				if below is not None:
					img.set(x, y, _face_px(x, 1 - below / FACE))
				else:
					c = _wall_px(x, y)
					if not is_wall(x, y - 1) and y > 0:
						c = P.STONE[4]       # lit top rim
					elif not is_wall(x - 1, y) and x > 0 or not is_wall(x + 1, y) and x < T - 1:
						c = P.STONE[1]
					img.set(x, y, c)
	# Dark outline where wall meets floor, and a soft contact shadow on the floor below.
	o = Img(T, T)
	o.px = list(img.px)
	for y in range(T):
		for x in range(T):
			if img.get(x, y)[3] == 0:
				if any(img.get(x + dx, y + dy)[3] for dx, dy in ((1, 0), (-1, 0), (0, -1))):
					o.set(x, y, P.INK)
				elif img.get(x, y - 1)[3] or img.get(x, y - 2)[3]:
					o.set(x, y, P.SHADOW)
	return o


def wall_atlas():
	atlas = Img(T * 4, T * 4)
	for mask in range(1, 16):
		f = FRAME_BY_MASK[mask]
		atlas.paste(wall_tile(mask), (f % 4) * T, (f // 4) * T)
	return atlas


def floor_tiles(n=4):
	"""Sandstone flagstones, 4 variants side by side (128x32)."""
	img = Img(T * n, T)
	for v in range(n):
		for y in range(T):
			for x in range(T):
				# Two slabs per tile with offset seams for variety.
				split = 16 if v % 2 == 0 else 11 + v * 3
				slab = 0 if x < split else 1
				tone = 0.5 + (hash01(v, slab, 7) - 0.5) * 0.25
				c = P.ramp_at(P.SAND, tone)
				if hash01(x // 2 + v * 40, y // 2, 3) > 0.975:
					c = P.ramp_at(P.SAND, tone - 0.25)          # scuffs and pebbles
				if y == 0 or x == 0 or x == split:
					c = P.mix_step(P.SAND[1], P.SAND[2])        # soft seam
				elif (y == 1 or x == 1 or x == split + 1) and hash01(x, y, v) < 0.6:
					c = P.ramp_at(P.SAND, tone + 0.25)          # lit slab edge
				if v == 3 and (x, y) in ((20, 9), (21, 9), (21, 10), (22, 11), (9, 22), (10, 22)):
					c = P.SAND[0]                              # a small chip
				img.set(v * T + x, y, c)
	return img


def torch():
	"""Wall torch, 16x32, 4 frames. Pivot (8, 28) = bracket base."""
	frames = []
	for i in range(4):
		img = Img(16, 32)
		for y in range(18, 29):
			img.set(7, y, P.WOOD[2])
			img.set(8, y, P.WOOD[1])
		for x in range(5, 11):
			img.set(x, 18, P.STEEL[2])
			img.set(x, 19, P.STEEL[1])
		ph = i / 4 * math.tau
		for y in range(4, 18):
			v = (17 - y) / 13.0
			half = 3.4 * (1 - v) ** 0.6
			sway = math.sin(v * 3 + ph) * v * 1.5
			for x in range(2, 14):
				dx = x + 0.5 - 8 - sway
				if abs(dx) <= half:
					core = 1 - abs(dx) / max(half, 0.5)
					img.set(x, y, P.ramp_at(P.FIRE[1:], 0.25 + core * 0.55 + (1 - v) * 0.2))
		frames.append(outline(img, P.INK))
	return frames


def torch_glow():
	"""Soft warm light pool drawn under a torch, 64x40 (translucent)."""
	img = Img(64, 40)
	for y in range(40):
		for x in range(64):
			d = ((x - 32) / 30.0) ** 2 + ((y - 14) / 18.0) ** 2
			if d < 1.0:
				a = int(60 * (1 - d))
				if (x + y) % 2 == 0 or d < 0.5:  # dithered falloff keeps it pixel-art
					img.set(x, y, with_alpha(P.FIRE[3], a))
	return img


def rock(seed):
	img = Img(32, 24)
	for y in range(24):
		for x in range(32):
			dx, dy = (x - 16) / 13.0, (y - 14) / 9.0
			wob = (hash01(int(math.atan2(dy, dx) * 4 + 9), seed, 3) - 0.5) * 0.25
			if dx * dx + dy * dy <= 1 + wob:
				v = 0.5 - dy * 0.35 - dx * 0.1 + (hash01(x // 3, y // 3, seed) - 0.5) * 0.2
				img.set(x, y, P.ramp_at(P.STONE, v))
	return outline(img, P.INK)


def pillar():
	"""Broken stone pillar, 32x56, pivot (16, 50)."""
	img = Img(32, 56)
	fill_ellipse(img, 16, 50, 13, 5, P.STONE[1])
	for y in range(10, 50):
		for x in range(6, 26):
			lx = (x - 6) / 20.0
			v = 0.35 + (0.3 if lx < 0.3 else 0) - (0.2 if lx > 0.8 else 0)
			if (x - 6) % 5 == 0:
				v -= 0.15                                     # flutes
			img.set(x, y, P.ramp_at(P.STONE, v))
	for x in range(6, 26):  # jagged broken top
		top = 10 - int(hash01(x // 2, 0, 44) * 6)
		for y in range(top, 12):
			img.set(x, y, P.STONE[3] if y < 11 else P.STONE[2])
	return outline(img, P.INK)
