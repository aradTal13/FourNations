"""Scripted village ground: a seamless grass floor and a dirt-path dual-grid tileset.

Colours are taken from the SpriteCook village sheet
(art/tilesets/village/grass_dirt_32_raw.png), so it keeps that look, but every tile is
drawn here so the pieces line up and tile without seams.

Outputs (32 px tiles):
  art/tilesets/village/grass_floor_32.png  4 grass variants side by side (128x32), all seamless
  art/tilesets/village/path_32.png         4x4 SpriteCook 15-piece dual-grid atlas (128x128),
                                           dirt path with grass rim, transparent elsewhere.
                                           Draw it on top of the grass floor.
  art/_preview/village_path_preview.png    a test map, 2x

Run: python tools/art_village.py   (standard library only)
"""
import math
import os

from pixlib import Img, load_png, save_png, hash01, luma

T = 32
# SpriteCook dual-grid lookup: mask (TL=1, TR=2, BL=4, BR=8) -> atlas frame.
FRAME_BY_MASK = [-1, 15, 8, 9, 0, 11, 14, 7, 13, 4, 1, 10, 3, 2, 5, 6]
CORNER_R = 6.0     # rounding of path corners, px
WOBBLE = 1.6       # how far the path edge wanders, px

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "tilesets", "village", "grass_dirt_32_raw.png")
OUT_DIR = os.path.join(ROOT, "art", "tilesets", "village")
PREVIEW = os.path.join(ROOT, "art", "_preview", "village_path_preview.png")


# ---------------------------------------------------------------- palette from SpriteCook

def _ramp(pixels, n):
	"""n shades from dark to light: the median colour of each luma band."""
	pixels = sorted(pixels, key=luma)
	out = []
	for i in range(n):
		band = pixels[len(pixels) * i // n: len(pixels) * (i + 1) // n]
		band.sort(key=lambda c: c[0] + c[1] + c[2])
		c = band[len(band) // 2]
		out.append((c[0], c[1], c[2], 255))
	return out


def load_palette():
	src = load_png(SRC)
	grass, dirt = [], []
	for c in src.px:
		r, g, b, a = c
		if a == 0 or (r > 240 and g > 240 and b > 240):
			continue
		if g > r + 12 and g > b + 12:
			grass.append(c)
		elif r > g and g > b and r - b > 30:
			dirt.append(c)
	return _ramp(grass, 5), _ramp(dirt, 5)


# ---------------------------------------------------------------- seamless noise

def vnoise(x, y, cell, seed):
	"""Smooth value noise that repeats every 32 px, so tiles join without seams."""
	period = T // cell
	gx, gy = x / cell, y / cell
	x0, y0 = math.floor(gx), math.floor(gy)
	fx, fy = gx - x0, gy - y0
	fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)

	def h(i, j):
		return hash01(i % period, j % period, seed)

	top = h(x0, y0) + (h(x0 + 1, y0) - h(x0, y0)) * fx
	bot = h(x0, y0 + 1) + (h(x0 + 1, y0 + 1) - h(x0, y0 + 1)) * fx
	return top + (bot - top) * fy


def pick(ramp, v):
	v = max(0.0, min(0.999, v))
	return ramp[int(v * len(ramp))]


# ---------------------------------------------------------------- grass floor

def grass_px(G, x, y):
	v = 0.25 + vnoise(x, y, 16, 1) * 0.35 + vnoise(x, y, 4, 2) * 0.25
	v += (hash01(x % T, y % T, 3) - 0.5) * 0.18
	return pick(G[:4], v)


def grass_tile(G, variant):
	img = Img(T, T)
	for y in range(T):
		for x in range(T):
			img.set(x, y, grass_px(G, x, y))
	# Interior decoration only (kept 3 px from the edges), so variants stay seamless.
	for i in range(3 + variant):
		bx = 4 + int(hash01(variant, i, 11) * (T - 9))
		by = 5 + int(hash01(variant, i, 12) * (T - 10))
		# grass tuft: dark base, light blade tips
		for dx, h in ((0, 2), (1, 3), (2, 2)):
			img.set(bx + dx, by, G[0])
			for k in range(1, h):
				img.set(bx + dx, by - k, G[3] if k == h - 1 else G[2])
	if variant >= 2:
		fx = 6 + int(hash01(variant, 7, 13) * (T - 12))
		fy = 6 + int(hash01(variant, 8, 13) * (T - 12))
		petal = (236, 214, 120, 255) if variant == 2 else (226, 168, 196, 255)
		for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
			img.set(fx + dx, fy + dy, petal)
		img.set(fx, fy, (250, 244, 214, 255))
	return img


# ---------------------------------------------------------------- dirt path atlas

def _quadrant_dirt(mask, x, y):
	"""Whether point (x, y) in tile space (may lie a little outside the tile) is path.

	The tile's 4 quadrants are the 4 logical cells around its centre. The split lines
	wobble with noise that depends only on the position along the line and repeats every
	32 px, so a line continues seamlessly into the next tile."""
	sx = 16 + (vnoise(16, y, 8, 21) - 0.5) * 2 * WOBBLE
	sy = 16 + (vnoise(x, 16, 8, 22) - 0.5) * 2 * WOBBLE
	right = x >= sx
	down = y >= sy
	bit = (1, 2, 4, 8)[(2 if down else 0) + (1 if right else 0)]
	return bool(mask & bit)


_DISK = [(dx, dy) for dy in range(-6, 7) for dx in range(-6, 7) if dx * dx + dy * dy <= CORNER_R * CORNER_R]


def path_field(mask):
	"""Path / not-path for each pixel, with rounded corners: a pixel is path if most of
	the disk around it is. Straight edges stay put; corners get rounded."""
	field = {}
	for y in range(-3, T + 3):
		for x in range(-3, T + 3):
			n = sum(1 for dx, dy in _DISK if _quadrant_dirt(mask, x + dx + 0.5, y + dy + 0.5))
			field[(x, y)] = n * 2 > len(_DISK)
	return field


def dirt_px(D, x, y):
	v = 0.35 + vnoise(x, y, 16, 31) * 0.3 + vnoise(x, y, 4, 32) * 0.2
	v += (hash01(x % T, y % T, 33) - 0.5) * 0.15
	c = pick(D[1:5], v)
	x, y = x % T, y % T
	# scattered pebbles: light top, dark underside; never on the tile's last row/column
	for px, py in ((x, y), (x - 1, y), (x, y - 1), (x - 1, y - 1)):
		if 0 <= px < T - 2 and 0 <= py < T - 2 and hash01(px, py, 34) < 0.012:
			return D[4] if y == py else D[0]
	# fine grain
	g = hash01(x, y, 37)
	if g < 0.05:
		return D[1]
	if g > 0.97:
		return D[3]
	return c


def path_tile(G, D, mask):
	field = path_field(mask)
	img = Img(T, T)

	def is_path(x, y):
		return field.get((x, y), False)

	for y in range(T):
		for x in range(T):
			if is_path(x, y):
				c = dirt_px(D, x, y)
				# shadow under the grass rim: grass above casts onto the path (top light)
				if not is_path(x, y - 1) or not is_path(x, y - 2):
					c = D[0] if not is_path(x, y - 1) else D[1]
				elif not (is_path(x - 1, y) and is_path(x + 1, y) and is_path(x, y + 1)):
					c = D[1]
				# grass blades hanging over the edge
				if not is_path(x, y - 1) and hash01(x % T, y % T, 41) < 0.35:
					c = G[1]
				img.set(x, y, c)
			else:
				near = any(is_path(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
				if near:
					# grass rim: dark edge with a light tip just above the path
					below = is_path(x, y + 1)
					img.set(x, y, G[3] if below and hash01(x % T, y % T, 42) < 0.5 else G[0])
	return img


def path_atlas(G, D):
	atlas = Img(T * 4, T * 4)
	for mask in range(1, 16):
		f = FRAME_BY_MASK[mask]
		atlas.paste(path_tile(G, D, mask), (f % 4) * T, (f // 4) * T)
	return atlas


# ---------------------------------------------------------------- preview

def preview(floor, atlas, scale=2):
	W, H = 18, 11
	cells = [[False] * W for _ in range(H)]
	for x in range(0, 12):
		cells[5][x] = True                      # 1-wide path
	for y in range(0, H):
		cells[y][11] = cells[y][12] = True      # 2-wide path
	for y in range(6, 10):
		for x in range(14, 18):
			cells[y][x] = True                  # open square
	cells[8][15] = False                        # a hole in the square

	def filled(x, y):
		return 0 <= x < W and 0 <= y < H and cells[y][x]

	img = Img((W + 1) * T, (H + 1) * T)
	for ty in range(H + 1):
		for tx in range(W + 1):
			v = int(hash01(tx, ty, 50) * 4)
			img.paste(floor.crop(v * T, 0, v * T + T, T), tx * T, ty * T)
	for ty in range(H + 1):
		for tx in range(W + 1):
			m = (1 if filled(tx - 1, ty - 1) else 0) | (2 if filled(tx, ty - 1) else 0) \
				| (4 if filled(tx - 1, ty) else 0) | (8 if filled(tx, ty) else 0)
			f = FRAME_BY_MASK[m]
			if f < 0:
				continue
			fx, fy = (f % 4) * T, (f // 4) * T
			img.paste(atlas.crop(fx, fy, fx + T, fy + T), tx * T, ty * T)
	player = os.path.join(ROOT, "art", "characters", "player", "player_front_48.png")
	if os.path.exists(player):
		img.paste(load_png(player), 6 * T, 4 * T + 8)
	return img.scaled(scale)


def main():
	G, D = load_palette()
	floor = Img(T * 4, T)
	for v in range(4):
		floor.paste(grass_tile(G, v), v * T, 0)
	atlas = path_atlas(G, D)
	os.makedirs(OUT_DIR, exist_ok=True)
	save_png(floor, os.path.join(OUT_DIR, "grass_floor_32.png"))
	save_png(atlas, os.path.join(OUT_DIR, "path_32.png"))
	os.makedirs(os.path.dirname(PREVIEW), exist_ok=True)
	save_png(preview(floor, atlas), PREVIEW)
	print("wrote grass_floor_32.png, path_32.png and", os.path.relpath(PREVIEW, ROOT))


if __name__ == "__main__":
	main()
