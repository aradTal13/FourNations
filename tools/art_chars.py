"""Character sheets built from SpriteCook still views (front, back, side) by scripted posing.

Sheet layout (mirrored in data/visuals.gd): 48x48 frames; one row per (animation, direction);
row = anim_index * 3 + dir_index, with directions in DIRS order. "side" faces right; the
game mirrors it for left. Feet sit on row FOOT_Y of each frame.
"""
import colorsys
import os

from pixlib import Img, load_png, save_png, downscale_sprite, place_in_frame
import palette as P

FRAME = 48
FOOT_Y = 46
MAX_H = 44
MAX_W = 46
DIRS = ["down", "up", "side"]

# (name, frame count). Order matters: it defines the rows. Keep in sync with data/visuals.gd.
PLAYER_ANIMS = [("idle", 4), ("walk", 4), ("attack", 4), ("cast", 4), ("guard", 2),
	("burst", 4), ("hurt", 2), ("death", 6)]
ENEMY_ANIMS = [("idle", 4), ("walk", 4), ("windup", 3), ("attack", 4), ("hurt", 2), ("death", 6)]

FORWARD = {"down": (0, 1), "up": (0, -1), "side": (1, 0)}


# ---------------------------------------------------------------- frame transforms

def shifted(img, dx, dy, y0=0, y1=None):
	"""Moves rows y0..y1 by (dx, dy); other rows stay. Moved pixels are drawn on top."""
	y1 = img.h if y1 is None else y1
	o = Img(img.w, img.h)
	for y in range(img.h):
		if not (y0 <= y < y1):
			for x in range(img.w):
				o.set(x, y, img.get(x, y))
	for y in range(y0, y1):
		for x in range(img.w):
			c = img.get(x, y)
			if c[3]:
				o.set(x + dx, y + dy, c)
	return o


def squashed(img, rows_out, at_frac=0.55):
	"""Removes `rows_out` rows around the waist; the top half drops down (crouch)."""
	top, bottom = _vbounds(img)
	cut = int(top + (bottom - top) * at_frac)
	o = Img(img.w, img.h)
	for y in range(img.h):
		src = y - rows_out if y < cut + rows_out else y
		if y >= cut + rows_out or y < cut:
			src = y if y >= cut + rows_out else y - rows_out
		for x in range(img.w):
			c = img.get(x, src)
			if c[3]:
				o.set(x, y, c)
	return o


def stretched(img, rows_in, at_frac=0.55):
	"""Duplicates `rows_in` rows at the waist; the top half rises (reach up)."""
	top, bottom = _vbounds(img)
	cut = int(top + (bottom - top) * at_frac)
	o = Img(img.w, img.h)
	for y in range(img.h):
		if y >= cut:
			src = y
		elif y >= cut - rows_in:
			src = cut
		else:
			src = y + rows_in
		for x in range(img.w):
			c = img.get(x, src)
			if c[3]:
				o.set(x, y, c)
	return o


def sheared(img, amount):
	"""Leans the body: the top row moves `amount` px sideways, the feet stay put."""
	top, bottom = _vbounds(img)
	o = Img(img.w, img.h)
	for y in range(img.h):
		k = (bottom - y) / max(bottom - top, 1)
		off = int(round(amount * k))
		for x in range(img.w):
			c = img.get(x, y)
			if c[3]:
				o.set(x + off, y, c)
	return o


def lying(img):
	"""Rotates the body 90 degrees to lie on the ground (exact pixel rotation)."""
	o = Img(img.w, img.h)
	x0, y0, x1, y1 = img.bbox()
	cx = (x0 + x1) // 2
	for y in range(y0, y1):
		for x in range(x0, x1):
			c = img.get(x, y)
			if c[3]:
				# Head ends up on the left, body along the ground near the feet line.
				nx = cx - (y1 - y) + (y1 - y0) // 2
				ny = FOOT_Y - 1 - (x - x0) * 2 // 3
				o.set(nx, ny, c)
	return o


def darkened(img, amount):
	o = Img(img.w, img.h)
	o.px = [(int(c[0] * (1 - amount)), int(c[1] * (1 - amount)), int(c[2] * (1 - amount)), c[3]) if c[3] else c for c in img.px]
	return o


def _vbounds(img):
	_, y0, _, y1 = img.bbox()
	return y0, y1


def legs_lifted(img, side_sign, direction):
	"""Walk cycle: lifts one leg (front/back views) or swings the legs (side view)."""
	top, bottom = _vbounds(img)
	knee = int(top + (bottom - top) * 0.72)
	x0, _, x1, _ = img.bbox()
	mid = (x0 + x1) // 2
	o = Img(img.w, img.h)
	for y in range(img.h):
		for x in range(img.w):
			c = img.get(x, y)
			if not c[3]:
				continue
			if y >= knee:
				if direction == "side":
					# Shear the legs: front foot forward, back foot back.
					t = (y - knee) / max(bottom - knee, 1)
					o.set(x + int(round(side_sign * t * 2)), y, c)
				elif (x < mid) == (side_sign > 0):
					o.set(x, y - 1, c)  # lifted foot
				else:
					o.set(x, y, c)
			else:
				o.set(x, y, c)
	return o


# ---------------------------------------------------------------- animation recipes

def _fwd(direction, n):
	fx, fy = FORWARD[direction]
	return fx * n, fy * n


def player_anim(base, name, direction):
	f = lambda n: _fwd(direction, n)
	if name == "idle":
		top, bottom = _vbounds(base)
		chest = int(top + (bottom - top) * 0.6)
		return [base, base, shifted(base, 0, 1, 0, chest), shifted(base, 0, 1, 0, chest)]
	if name == "walk":
		return [legs_lifted(base, 1, direction), shifted(base, 0, -1),
			legs_lifted(base, -1, direction), shifted(base, 0, -1)]
	if name == "attack":   # Close: quick punch / lunge
		return [shifted(base, *f(-1)), shifted(base, *f(3)), shifted(base, *f(2)), shifted(base, *f(1))]
	if name == "cast":     # Ranged: lean back, then throw forward
		back = sheared(base, -2) if direction == "side" else shifted(base, *f(-2))
		fwd = sheared(base, 2) if direction == "side" else shifted(base, *f(2))
		return [back, back, shifted(fwd, *f(1)), fwd]
	if name == "guard":    # Defense: braced crouch
		g = squashed(base, 2)
		return [g, shifted(g, *f(-1))]
	if name == "burst":    # Crowd control: crouch, then spring up
		return [squashed(base, 3), stretched(base, 2), stretched(base, 1), base]
	if name == "hurt":
		h = sheared(shifted(base, *f(-2)), -2 if direction == "side" else 0)
		return [h, shifted(base, *f(-1))]
	if name == "death":
		lie = lying(base)
		return [sheared(base, -2), sheared(squashed(base, 3), -4), squashed(base, 8),
			lie, lie, darkened(lie, 0.25)]
	raise ValueError(name)


def enemy_anim(base, name, direction, kind):
	f = lambda n: _fwd(direction, n)
	if name in ("idle", "walk", "hurt", "death"):
		return player_anim(base, name, direction)
	if name == "windup":   # telegraph: pull back and hold
		pulled = shifted(base, *f(-2))
		if kind == "swordsman":
			pulled = stretched(pulled, 1)   # rises onto the toes, sword raised
		return [shifted(base, *f(-1)), pulled, pulled]
	if name == "attack":
		if kind == "swordsman":   # lunge into the swing
			return [shifted(base, *f(3)), shifted(base, *f(3)), shifted(base, *f(2)), shifted(base, *f(1))]
		# archer: release recoil
		return [shifted(base, *f(-1)), shifted(base, *f(-2)), shifted(base, *f(-1)), base]
	raise ValueError(name)


# ---------------------------------------------------------------- building

def load_view(path):
	src = load_png(path)
	x0, y0, x1, y1 = src.bbox()
	sw, sh = x1 - x0, y1 - y0
	target_h = MAX_H
	if sw * MAX_H / sh > MAX_W:
		target_h = int(MAX_W * sh / sw)
	spr = downscale_sprite(src, target_h, P.INK)
	return place_in_frame(spr, FRAME, FRAME, FOOT_Y)


def is_accent(c):
	"""The light grey sash and wrist wraps of the player (tinted per element)."""
	if not c[3]:
		return False
	h, l, s = colorsys.rgb_to_hls(c[0] / 255, c[1] / 255, c[2] / 255)
	return l > 0.5 and s < 0.14


HEAD_ROWS = 16  # frame rows above this are the head: never tinted (skin highlights)


def tinted(img, ramp):
	o = Img(img.w, img.h)
	for i, c in enumerate(img.px):
		if is_accent(c) and (i // img.w) % FRAME >= HEAD_ROWS:
			l = colorsys.rgb_to_hls(c[0] / 255, c[1] / 255, c[2] / 255)[1]
			o.px[i] = ramp[1] if l < 0.62 else (ramp[2] if l < 0.78 else ramp[3])
		else:
			o.px[i] = c
	return o


# Agni Kai rival: same body, robe dyed deep indigo so it never looks like the player.
RIVAL_HUE = 0.70
RIVAL_SAT = 0.38


def rival_dyed(img):
	"""Recolours the dark, dull robe pixels to indigo; skin, hair, trousers and outline stay."""
	o = Img(img.w, img.h)
	for i, c in enumerate(img.px):
		o.px[i] = c
		if not c[3] or is_accent(c):
			continue
		h, l, s = colorsys.rgb_to_hls(c[0] / 255, c[1] / 255, c[2] / 255)
		if 0.13 < l < 0.42 and s < 0.3:
			r, g, b = colorsys.hls_to_rgb(RIVAL_HUE, l * 0.95, RIVAL_SAT)
			o.px[i] = (int(r * 255), int(g * 255), int(b * 255), c[3])
	return o


def build_sheet(views, anims, recipe):
	cols = max(n for _, n in anims)
	sheet = Img(FRAME * cols, FRAME * len(anims) * len(DIRS))
	for ai, (name, count) in enumerate(anims):
		for di, d in enumerate(DIRS):
			frames = recipe(views[d], name, d)
			assert len(frames) == count, (name, len(frames), count)
			for fi, fr in enumerate(frames):
				sheet.paste(fr, fi * FRAME, (ai * len(DIRS) + di) * FRAME)
	return sheet


def build_all(art, out):
	pdir = os.path.join(art, "characters/player")
	views = {d: load_view(os.path.join(pdir, "player_%s_src.png" % v))
		for d, v in (("down", "front"), ("up", "back"), ("side", "side"))}
	base = build_sheet(views, PLAYER_ANIMS, player_anim)
	rival = rival_dyed(base)
	for element, ramp in P.ELEMENTS.items():
		save_png(tinted(base, ramp), out("characters/player/player_%s.png" % element))
		save_png(tinted(rival, ramp), out("characters/player/rival_%s.png" % element))
	sdir = os.path.join(art, "characters/soldier")
	for kind in ("swordsman", "archer"):
		v = {d: load_view(os.path.join(sdir, "%s_%s_src.png" % (kind, src)))
			for d, src in (("down", "front"), ("up", "back"), ("side", "side"))}
		sheet = build_sheet(v, ENEMY_ANIMS, lambda b, n, d, k=kind: enemy_anim(b, n, d, k))
		save_png(sheet, out("characters/soldier/%s.png" % kind))
