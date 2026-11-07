"""Scripted move effects and projectiles. Every function returns a list of frames (Img).

Conventions (mirrored in data/visuals.gd):
- Directional effects are drawn pointing +x (right). The game rotates them to the facing.
- Each effect's pivot (the point placed on the caster or projectile) is listed in visuals.gd.
- Ring effects are drawn at their real radius from data/moves.gd, so no scaling is needed.
"""
import math

from pixlib import Img, outline, ring, fill_circle, fill_ellipse, hash01, line, with_alpha
import palette as P

TAU = math.tau


def _shade(img, fn, ramp, x0=0, y0=0, x1=None, y1=None):
	"""Calls fn(x, y) -> value 0..1 or None for each pixel and paints the ramp step."""
	x1 = img.w if x1 is None else x1
	y1 = img.h if y1 is None else y1
	for y in range(y0, y1):
		for x in range(x0, x1):
			v = fn(x + 0.5, y + 0.5)
			if v is not None:
				img.set(x, y, P.ramp_at(ramp, v))


def _sector_frame(w, h, px, py, reach, arc_deg, fn, ramp, outline_col=None):
	"""Shades a sector around pivot (px, py), pointing +x. fn(r01, a01, dist, ang) -> value."""
	img = Img(w, h)
	half = math.radians(arc_deg) / 2.0

	def f(x, y):
		dx, dy = x - px, y - py
		d = math.hypot(dx, dy)
		if d > reach or d < 1:
			return None
		a = math.atan2(dy, dx)
		if abs(a) > half:
			return None
		return fn(d / reach, (a + half) / (2 * half), d, a)

	_shade(img, f, ramp)
	return outline(img, outline_col) if outline_col else img


# ============================================================ FIRE

def fire_jab(finisher=False):
	w, h = 64, (48 if finisher else 32)
	cy = h / 2.0
	width = 38 if finisher else 26
	frames = []
	# (tip x, half-width scale, heat) per frame: extend, full, thinning, wisps
	steps = [(34, 0.7, 1.0), (60, 1.0, 1.0), (60, 0.75, 0.7), (56, 0.45, 0.4)]
	for i, (tip, ws, heat) in enumerate(steps):
		img = Img(w, h)
		half = width / 2.0 * ws

		def f(x, y, tip=tip, half=half, heat=heat, i=i):
			if x < 7 or x > tip:
				return None
			u = (x - 7) / max(tip - 7, 1)          # 0 at hand, 1 at tip
			taper = math.sin(min(u * 1.15, 1.0) * math.pi) ** 0.6 if u > 0.15 else 0.55 + u * 2
			wob = 1.5 * math.sin(u * 9 + i * 2.1)
			hw = half * min(taper, 1.0)
			off = abs(y - cy - wob * u)
			if off > hw:
				return None
			core = 1.0 - off / max(hw, 0.5)
			light = 0.15 if y < cy else 0.0
			return (core * 0.75 + (1 - u) * 0.25 + light) * heat
		_shade(img, f, P.FIRE[1:])
		# Embers drift off the tip on the later frames.
		if i >= 2:
			for k in range(4):
				ex = int(tip - 10 + hash01(k, i, 5) * 14)
				ey = int(cy + (hash01(k, i, 9) - 0.5) * width)
				img.set(ex, ey, P.FIRE[3] if i == 2 else P.FIRE[2])
		frames.append(outline(img, P.INK))
	return frames


def fireball(phase_count=4):
	frames = []
	for i in range(phase_count):
		size = 32
		img = Img(size, size)
		hx, hy = size * 0.62, size / 2.0
		hr = 6.5
		phase = i / phase_count

		def f(x, y):
			dx, dy = x - hx, y - hy
			d = math.hypot(dx, dy) / hr
			if d <= 1.0:
				return 1.0 - d * 0.65 + (-dy / hr) * 0.15
			if dx < 0:
				along = -dx / 16.0
				if along <= 1.0:
					best = None
					for k, off in enumerate((-0.6, 0.0, 0.6)):
						c = off * hr * (1 - along) + math.sin(along * 7 + phase * TAU + k * 2) * 1.6
						half = hr * (1 - along) * (0.55 if k != 1 else 0.85)
						if abs(dy - c) < half:
							best = max(best or 0.0, 0.8 - along * 0.85)
					return best
			return None
		_shade(img, f, P.FIRE[1:])
		frames.append(outline(img, P.INK))
	return frames


def burst(ramp, size=48, n=5, debris=8, seed=1):
	"""Generic impact burst: a puff that swells and breaks into flecks."""
	frames = []
	c = size / 2.0
	for i in range(n):
		img = Img(size, size)
		t = i / (n - 1)
		r = 5 + t * size * 0.32
		hole = max(0.0, (t - 0.35) * 1.4) * r  # the centre burns out over time

		def f(x, y):
			dx, dy = x - c, y - c
			d = math.hypot(dx, dy)
			wob = 2.0 * math.sin(math.atan2(dy, dx) * 5 + i)
			if hole <= d <= r + wob:
				return (1 - t) * 0.8 + (1 - d / (r + 3)) * 0.4 + (-dy / size) * 0.4
			return None
		if t < 0.95:
			_shade(img, f, ramp)
		for k in range(debris):
			a = TAU * k / debris + hash01(k, seed, 3)
			dist = r + 2 + t * 6
			x, y = c + math.cos(a) * dist, c + math.sin(a) * dist
			if t > 0.2:
				img.set(int(x), int(y), ramp[-2] if t < 0.7 else ramp[1])
				if t < 0.6:
					img.set(int(x) + 1, int(y), ramp[-3])
		frames.append(outline(img, P.INK) if t < 0.75 else img)
	return frames


def heat_barrier(n=4):
	"""A standing sheet of fire 14 px thick, 72 px across, licking forward (+x)."""
	w, h = 28, 80
	frames = []
	for i in range(n):
		img = Img(w, h)

		def f(x, y):
			v = (y - 4) / 72.0
			if v < 0 or v > 1:
				return None
			# Thickness swells in the middle of the sheet; tongues reach forward.
			edge = 1.0 - abs(v - 0.5) * 2
			tongue = 0.5 + 0.5 * math.sin(v * 22 + i * TAU / n * 2) * math.sin(v * 7 - i * 1.3)
			back = 7 - edge * 2
			front = 14 + edge * 3 + tongue * 7 * edge
			if x < back or x > front:
				return None
			heat = 1 - (x - back) / max(front - back, 1)
			return heat * 0.7 + edge * 0.3 + (0.1 if v < 0.5 else 0.0)
		_shade(img, f, P.FIRE[1:])
		frames.append(outline(img, P.INK))
	return frames


def expanding_ring(r_start, r_end, n_expand, n_fade, band, ramp, style, size):
	"""Ring frames that grow from r_start to r_end, then fade. style(...) draws one frame."""
	frames = []
	for i in range(n_expand + n_fade):
		img = Img(size, size)
		if i < n_expand:
			t = i / max(n_expand - 1, 1)
			r = r_start + (r_end - r_start) * t
			fade = 0.0
		else:
			r = r_end
			fade = (i - n_expand + 1) / (n_fade + 1)
		style(img, size / 2.0, r, band, ramp, i, fade)
		frames.append(img)
	return frames


def _fire_ring_style(img, c, r, band, ramp, i, fade):
	def shade(t, ang):
		tongue = 0.55 + 0.45 * math.sin(ang * 11 + i * 1.7) * math.sin(ang * 5 - i * 0.9)
		if t > 0.3 + 0.7 * max(0.0, tongue) * (1 - fade * 0.6):
			return None
		if fade > 0 and hash01(int(c + math.cos(ang) * r), int(t * 8), i) < fade * 0.8:
			return None
		light = 0.5 - 0.5 * math.sin(ang)
		v = ((1 - t) * 0.65 + light * 0.35) * (1 - fade * 0.5)
		return P.ramp_at(ramp[1:], v)
	ring(img, c, c, r - band * 0.4, r + band, shade)
	o = outline(img, P.INK)
	img.px = o.px


def fire_ring():
	# Radius 20 -> 130 over the move's active_time (data/moves.gd), band ~12 px.
	return expanding_ring(20, 130, 6, 3, 12, P.FIRE, _fire_ring_style, 296)


# ============================================================ EARTH

def rock_punch():
	"""Dust crescent at the edge of the 100 degree, 70 px arc, with rock chips flying out."""
	w, h, px, py = 80, 112, 0, 56
	frames = []
	for i in range(4):
		t = i / 3.0
		inner = 28 + t * 30
		outer = 46 + t * 24

		def fn(r01, a01, d, a, inner=inner, outer=outer, t=t):
			if d < inner or d > outer:
				return None
			edge = 1 - abs(a01 - 0.5) * 2
			band = 1 - abs((d - inner) / (outer - inner) - 0.5) * 2
			if hash01(int(d), int(a * 40), i) < t * 0.6 * (1 - band):
				return None
			return band * 0.6 + edge * 0.3 + (0.2 if a < 0 else 0.0) - t * 0.3
		img = _sector_frame(w, h, px, py, 70, 104, fn, P.EARTH)
		for k in range(6):
			a = math.radians(-45 + 90 * hash01(k, 1, 7))
			dist = 40 + t * 34 + hash01(k, 2, 7) * 6
			x, y = px + math.cos(a) * dist, py + math.sin(a) * dist
			if t > 0:
				fill_circle(img, x, y, 2.2 - t * 0.8, P.STONE[3])
				img.set(int(x), int(y) - 1, P.STONE[4])
		frames.append(outline(img, P.INK))
	return frames


def _spike(img, cx, base_y, height, width, crack=0.0):
	"""One upright rock spike (seen from the top-down 3/4 view), base at base_y."""
	for y in range(int(base_y - height), int(base_y) + 1):
		v = (base_y - y) / max(height, 1)          # 0 base, 1 tip
		half = width / 2.0 * (1 - v) ** 0.9
		for x in range(int(cx - half - 1), int(cx + half + 2)):
			dx = x + 0.5 - cx
			if abs(dx) > half:
				continue
			if crack > 0 and hash01(x, y, 11) < crack:
				continue
			lit = 0.25 if dx < 0 else -0.1          # light from the upper left
			img.set(x, y, P.ramp_at(P.EARTH, 0.35 + v * 0.45 + lit))
	# Dirt mound at the base.
	fill_ellipse(img, cx, base_y, width * 0.65, 2.5, P.EARTH[1])


def earth_spike():
	"""Single spike, 24x32, pivot at its base (12, 28). Rows: erupt (5), crumble (4)."""
	erupt, crumble = [], []
	for i, hgt in enumerate((4, 12, 24, 21, 22)):
		img = Img(24, 32)
		_spike(img, 12, 28, hgt, 14)
		if i == 1:
			for k in range(5):
				img.set(int(4 + hash01(k, 1, 3) * 16), int(18 + hash01(k, 2, 3) * 8), P.EARTH[3])
		erupt.append(outline(img, P.INK))
	for i in range(4):
		img = Img(24, 32)
		_spike(img, 12, 28, 22 - i * 5, 14 - i, crack=0.15 + i * 0.22)
		crumble.append(outline(img, P.INK) if i < 3 else img)
	return erupt, crumble


def _wall_slab(img, ox, oy, w, h, rise, cracks, seed=4):
	"""A rocky slab seen from above: lit top face plus a darker front lip at the bottom."""
	top_h = int(h * rise)
	y0 = oy + h - top_h
	for y in range(y0, oy + h):
		for x in range(ox, ox + w):
			lx, ly = x - ox, y - y0
			# Irregular stacked stones: 8-14 px blocks with dark seams.
			band = (y - oy) // 11
			bx = (lx + band * 5) % 8
			by = (y - oy) % 11
			n = hash01((lx + band * 5) // 8, band, seed)
			v = 0.45 + (n - 0.5) * 0.35
			if by == 0 or (bx == 0 and lx > 1):
				v = 0.05                        # seam
			elif by == 1 or bx == 1:
				v += 0.2                        # lit stone edge
			if lx <= 1 or ly <= 1:
				v = max(v, 0.8)                 # lit top-left rim
			if lx >= w - 2:
				v -= 0.25
			img.set(x, y, P.ramp_at(P.EARTH, v))
	# Cracks: jagged lines across the slab.
	for k in range(cracks):
		yy = y0 + int(top_h * (k + 0.6) / (cracks + 0.4))
		x, y = ox + 1, yy
		while x < ox + w - 1:
			img.set(x, y, P.EARTH[0])
			x += 1
			y += 1 if hash01(x, k, 2) < 0.35 else (-1 if hash01(x, k, 3) < 0.35 else 0)


def stone_wall():
	"""28x104 frames, pivot centre; the slab is 16 x 90 like data/moves.gd.
	Rows: rise (4), stand by damage 0..3 (4), crumble (4)."""
	W, H = 28, 104
	sx, sy, sw, sh = 6, 7, 16, 90
	rise, stand, crumble = [], [], []
	for i, r in enumerate((0.15, 0.45, 0.8, 1.0)):
		img = Img(W, H)
		_wall_slab(img, sx, sy, sw, sh, r, 0)
		for k in range(6):  # dust kicked up at the base while rising
			if i < 3:
				img.set(int(sx - 3 + hash01(k, i, 1) * (sw + 6)), int(sy + sh - 2 - hash01(k, i, 2) * 10), P.EARTH[3])
		rise.append(outline(img, P.INK))
	for cracks in range(4):
		img = Img(W, H)
		_wall_slab(img, sx, sy, sw, sh, 1.0, cracks)
		stand.append(outline(img, P.INK))
	for i in range(4):
		img = Img(W, H)
		_wall_slab(img, sx, sy, sw, sh, 1.0 - i * 0.22, 3)
		# Knock chunks out of it.
		for y in range(H):
			for x in range(W):
				if img.get(x, y)[3] and hash01(x // 2, y // 2, 40 + i) < 0.2 + i * 0.22:
					img.set(x, y, (0, 0, 0, 0))
		for k in range(8):
			fill_circle(img, sx - 4 + hash01(k, i, 8) * (sw + 8), sy + sh - hash01(k, i, 9) * 20 * (i + 1) / 4, 1.6, P.STONE[2])
		crumble.append(outline(img, P.INK))
	return rise, stand, crumble


def _tremor_style(img, c, r, band, ramp, i, fade):
	# Dust ring at the front of the tremor, cracks radiating behind it.
	def shade(t, ang):
		if fade > 0 and hash01(int(ang * 30), int(t * 6), i) < fade:
			return None
		v = (1 - abs(t - 0.5) * 2) * 0.6 + (0.5 - 0.5 * math.sin(ang)) * 0.3
		if hash01(int(ang * 60), int(t * 4), 3) < 0.25:
			return None
		return P.ramp_at(ramp, 0.25 + v * 0.6)
	ring(img, c, c, max(0, r - band), r, shade)
	o = outline(img, P.INK)
	img.px = o.px
	for k in range(10):
		a = TAU * k / 10 + 0.3 * (k % 2)
		length = r * (0.85 if i < 5 else 0.85 - fade * 0.4)
		x0, y0 = c + math.cos(a) * 18, c + math.sin(a) * 18
		x, y = x0, y0
		steps = int(length - 18)
		for s in range(steps):
			jit = (hash01(k, s // 6, 21) - 0.5) * 1.2
			x += math.cos(a + jit * 0.5)
			y += math.sin(a + jit * 0.5)
			img.set(int(x), int(y), P.EARTH[0])
			if s % 9 == 0:
				img.set(int(x) + 1, int(y), P.EARTH[0])


def tremor_ring():
	return expanding_ring(20, 140, 5, 4, 14, P.EARTH, _tremor_style, 312)


# ============================================================ WATER

def water_whip():
	"""Crescent lash across a 140 degree arc at 90 px reach. Pivot (0, 88)."""
	w, h, px, py = 96, 176, 0, 88
	frames = []
	for i in range(4):
		# The lash sweeps from one side of the arc to the other.
		head = [0.35, 0.7, 1.0, 1.0][i]
		tail = [0.0, 0.05, 0.3, 0.75][i]

		def fn(r01, a01, d, a, head=head, tail=tail):
			if a01 > head or a01 < tail:
				return None
			thick = 0.18 + 0.12 * math.sin((a01 - tail) / max(head - tail, 0.01) * math.pi)
			if r01 < 1 - thick * 1.6 or r01 > 1:
				return None
			band = 1 - abs((r01 - (1 - thick * 0.8)) / (thick * 0.8))
			lit = 0.25 if a < 0 else 0.0
			return band * 0.7 + lit + (a01 - tail) / max(head - tail, 0.01) * 0.2
		img = _sector_frame(w, h, px, py, 90, 140, fn, P.WATER)
		if i >= 2:
			for k in range(7):
				a = math.radians(-70 + 140 * hash01(k, i, 4))
				d = 70 + hash01(k, i, 6) * 22
				x, y = px + math.cos(a) * d, py + math.sin(a) * d
				img.set(int(x), int(y), P.WATER[3])
				img.set(int(x), int(y) + 1, P.WATER[2])
		frames.append(outline(img, P.INK))
	return frames


def ice_shard():
	frames = []
	for i in range(2):
		img = Img(24, 16)

		def f(x, y):
			dx, dy = x - 12, y - 8
			# Long diamond pointing +x.
			if abs(dx) / 11.0 + abs(dy) / 4.0 > 1.0:
				return None
			v = 0.45 + (0.35 if dy < 0 else 0.0) + dx / 40.0
			return v
		_shade(img, f, P.ICE)
		if i == 1:
			img.set(15, 6, P.ICE[4])
			img.set(16, 6, P.ICE[4])
		frames.append(outline(img, P.INK))
	return frames


def redirect():
	"""Curved sheet of water, 20 px thick, 72 px across, bowed toward the attacker."""
	w, h = 28, 80
	frames = []
	for i in range(4):
		img = Img(w, h)

		def f(x, y):
			v = (y - 4) / 72.0
			if v < 0 or v > 1:
				return None
			bow = math.sin(v * math.pi) * 6
			centre = 10 + bow
			thick = 4 + math.sin(v * math.pi) * 5
			if abs(x - centre) > thick:
				return None
			flow = 0.5 + 0.5 * math.sin(v * 20 - i * TAU / 4)
			return 0.35 + flow * 0.35 + (0.2 if x > centre else 0.0)
		_shade(img, f, P.WATER)
		frames.append(outline(img, P.WATER[0]))
	# Slight translucency so the player stays readable behind it.
	for img in frames:
		img.px = [with_alpha(c, 220) if c[3] else c for c in img.px]
	return frames


def _tidal_style(img, c, r, band, ramp, i, fade):
	def shade(t, ang):
		crest = 0.6 + 0.4 * math.sin(ang * 14 + i * 2)
		if t > crest:
			return None
		if fade > 0 and hash01(int(ang * 40), int(t * 5), i) < fade:
			return None
		light = 0.5 - 0.5 * math.sin(ang)
		v = t * 0.7 + light * 0.3      # foam (light) at the leading edge
		return P.ramp_at(ramp, 0.2 + v * 0.8)
	ring(img, c, c, max(0, r - band), r + 4, shade)
	o = outline(img, P.WATER[0])
	img.px = o.px


def tidal_ring():
	return expanding_ring(20, 150, 5, 3, 16, P.WATER, _tidal_style, 336)


# ============================================================ AIR

def _streak(img, x0, y0, x1, y1, ramp, lit):
	n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
	for s in range(n + 1):
		t = s / max(n, 1)
		x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
		img.set(int(round(x)), int(round(y)), P.ramp_at(ramp, 0.4 + t * 0.6 * lit))


def gust_strike():
	"""Wind streaks filling the 60 degree, 80 px cone. Pivot (0, 48)."""
	w, h, px, py = 88, 96, 0, 48
	frames = []
	for i in range(4):
		img = Img(w, h)
		t = i / 3.0
		for k in range(7):
			a = math.radians(-24 + 48 * k / 6.0)
			start = 16 + t * 34 + hash01(k, 0, 2) * 8
			length = (30 + hash01(k, 1, 2) * 18) * (1 - t * 0.55)
			end = min(start + length, 80)
			curve = (k - 3) * 0.02
			x0, y0 = px + math.cos(a) * start, py + math.sin(a) * start
			x1, y1 = px + math.cos(a + curve) * end, py + math.sin(a + curve) * end
			_streak(img, x0, y0, x1, y1, P.AIR, 1.0 - t * 0.4)
			if k % 2 == 0:
				_streak(img, x0, y0 + 1, x1, y1 + 1, P.AIR[:3], 0.5)
		frames.append(outline(img, P.AIR[0]))
	return frames


def air_blade():
	frames = []
	for i in range(4):
		img = Img(32, 16)

		def f(x, y):
			# Thin crescent, convex side forward (+x).
			dx, dy = x - 10, y - 8
			d = math.hypot(dx, dy)
			if not (8 <= d <= 12) or dx < 0:
				return None
			return 0.6 + (dx / 12) * 0.4
		_shade(img, f, P.AIR)
		# Speed lines trailing behind, shifting each frame.
		for k in range(3):
			yy = 5 + k * 3
			x0 = 1 + ((i + k) % 3) * 2
			for x in range(x0, x0 + 6):
				img.set(x, yy, P.AIR[1] if x < x0 + 3 else P.AIR[2])
		frames.append(outline(img, P.AIR[0]))
	return frames


def air_bubble():
	"""Loop (4) and pop (4), 104x104, pivot centre. Bubble radius 46 like data/moves.gd."""
	size, c, r = 104, 52, 46
	loop, pop = [], []
	for i in range(4):
		img = Img(size, size)
		wob = i * TAU / 4

		def shade(t, ang):
			light = 0.5 - 0.5 * math.sin(ang + 0.6)
			if t > 0.94:
				return with_alpha(P.AIR[0], 220)              # thin dark rim
			if t > 0.7:
				return with_alpha(P.ramp_at(P.AIR, 0.4 + light * 0.6), 210)
			return with_alpha(P.AIR[3], 45)                   # faint tint inside
		ring(img, c, c, 0, r + math.sin(wob) * 1.2, shade)
		# Window highlight in the upper left.
		for k in range(6):
			img.set(int(c - 26 + k), int(c - 30 + k // 2), with_alpha(P.AIR[4], 230))
		loop.append(img)
	for i in range(4):
		img = Img(size, size)
		rr = r + 4 + i * 4
		for k in range(16):
			a = TAU * k / 16 + i * 0.1
			for s in range(3 - min(i, 2)):
				x, y = c + math.cos(a) * (rr + s), c + math.sin(a) * (rr + s)
				img.set(int(x), int(y), with_alpha(P.AIR[3], 220 - i * 50))
		pop.append(img)
	return loop, pop


def cyclone():
	"""Swirl that tightens from radius 160 to 60 over the pull (8 frames), 344x344."""
	size = 344
	c = size / 2.0
	frames = []
	for i in range(8):
		img = Img(size, size)
		t = i / 7.0
		r = 160 + (60 - 160) * t
		spin = i * 0.55
		for arm in range(6):
			base = TAU * arm / 6 + spin
			# Each arm spirals inward: angle grows as radius shrinks.
			steps = int(r * 1.2)
			for s in range(steps):
				u = s / steps
				rad = r * (1 - u * 0.75)
				ang = base + u * 2.4
				x, y = c + math.cos(ang) * rad, c + math.sin(ang) * rad * 0.92
				v = 0.4 + (1 - u) * 0.5
				img.set(int(x), int(y), P.ramp_at(P.AIR, v))
				img.set(int(x) + 1, int(y), P.ramp_at(P.AIR, v))
				if u < 0.6:
					img.set(int(x), int(y) + 1, P.ramp_at(P.AIR, v - 0.3))
					img.set(int(x) + 1, int(y) + 1, P.ramp_at(P.AIR, v - 0.3))
		# Dust motes caught in the wind.
		for k in range(24):
			a = TAU * hash01(k, 0, 6) + spin * 1.5
			rad = r * (0.4 + hash01(k, 1, 6) * 0.6)
			img.set(int(c + math.cos(a) * rad), int(c + math.sin(a) * rad), P.EARTH[3])
		frames.append(outline(img, with_alpha(P.AIR[0], 200)))
	return frames


def cyclone_fling():
	def style(img, c, r, band, ramp, i, fade):
		def shade(t, ang):
			if hash01(int(ang * 24), int(t * 3), i) < 0.35 + fade * 0.5:
				return None
			return P.ramp_at(ramp, 0.5 + t * 0.5 - fade * 0.3)
		ring(img, c, c, max(0, r - band), r, shade)
		for k in range(12):
			a = TAU * k / 12 + 0.2
			_streak(img, c + math.cos(a) * (r - 24), c + math.sin(a) * (r - 24),
				c + math.cos(a) * (r + 6), c + math.sin(a) * (r + 6), P.AIR, 1.0 - fade)
		o = outline(img, P.AIR[0])
		img.px = o.px
	return expanding_ring(40, 110, 3, 2, 8, P.AIR, style, 252)


# ============================================================ ENEMY

def sword_swing():
	"""Steel trail across the 90 degree, 56 px arc. Pivot (0, 48)."""
	w, h, px, py = 64, 96, 0, 48
	frames = []
	for i in range(4):
		head = [0.4, 0.8, 1.0, 1.0][i]
		tail = [0.0, 0.1, 0.45, 0.85][i]

		def fn(r01, a01, d, a, head=head, tail=tail):
			if a01 > head or a01 < tail or r01 < 0.55:
				return None
			band = (r01 - 0.55) / 0.45
			return band * 0.8 + (a01 - tail) / max(head - tail, 0.01) * 0.3
		img = _sector_frame(w, h, px, py, 56, 90, fn, P.STEEL)
		frames.append(outline(img, P.INK))
	return frames


def arrow():
	img = Img(24, 8)
	for x in range(3, 19):
		img.set(x, 4, P.WOOD[3])
		img.set(x, 3, P.WOOD[2]) if x < 6 else None
	for x, y in ((19, 4), (20, 4), (21, 4), (19, 3), (19, 5), (20, 3), (20, 5)):
		img.set(x, y, P.STEEL[3] if y != 5 else P.STEEL[1])
	img.set(22, 4, P.STEEL[4])
	for x in (2, 3, 4):  # fletching
		img.set(x, 2, P.AIR[3])
		img.set(x, 6, P.AIR[1])
	return [outline(img, P.INK)]


def arrow_break():
	frames = []
	for i in range(3):
		img = Img(24, 24)
		for k in range(4):
			a = TAU * k / 4 + 0.4 + i * 0.3
			d = 3 + i * 4
			x, y = 12 + math.cos(a) * d, 12 + math.sin(a) * d
			line(img, x - 2, y, x + 2, y + (1 if k % 2 else -1), P.WOOD[3] if i < 2 else P.WOOD[1])
		frames.append(outline(img, P.INK) if i < 2 else img)
	return frames


# ============================================================ GENERIC

def hit_spark():
	frames = []
	for i in range(4):
		img = Img(32, 32)
		r = [4, 9, 12, 13][i]
		for k in range(8):
			a = TAU * k / 8 + (0.39 if k % 2 else 0)
			long = r if k % 2 == 0 else r * 0.6
			x0, y0 = 16 + math.cos(a) * (r * 0.35 if i > 1 else 0), 16 + math.sin(a) * (r * 0.35 if i > 1 else 0)
			_streak(img, x0, y0, 16 + math.cos(a) * long, 16 + math.sin(a) * long, P.SPARK, 1.0 - i * 0.25)
		if i < 2:
			fill_circle(img, 16, 16, 3 - i, P.SPARK[4])
		frames.append(outline(img, P.INK) if i < 3 else img)
	return frames


def heal_sparkle():
	frames = []
	for i in range(6):
		img = Img(32, 48)
		for k in range(5):
			x = 6 + hash01(k, 0, 12) * 20
			y = 42 - ((i * 6 + hash01(k, 1, 12) * 30) % 38)
			size = 1 if (i + k) % 3 else 2
			img.set(int(x), int(y), P.HEAL[3])
			for d in range(1, size + 1):
				for dx, dy in ((d, 0), (-d, 0), (0, d), (0, -d)):
					img.set(int(x) + dx, int(y) + dy, P.HEAL[2] if d == size else P.HEAL[3])
		frames.append(outline(img, P.HEAL[0]))
	return frames


def spawn_marker():
	"""Red warning sigil on the ground, pulsing, 48x48, loops."""
	red = [P.hexc("5a0f12"), P.hexc("a3191f"), P.hexc("e63a2e"), P.hexc("ff7a5c"), P.hexc("ffc2a8")]
	frames = []
	for i in range(8):
		img = Img(48, 48)
		pulse = 0.5 + 0.5 * math.sin(i / 8 * TAU)
		ring(img, 24, 24, 15, 18, lambda t, a: P.ramp_at(red, 0.3 + pulse * 0.6))
		ring(img, 24, 24, 7, 8.5, lambda t, a: red[2] if math.sin(a * 3 + i * 0.8) > 0 else None)
		for k in range(4):
			a = TAU * k / 4 + i * 0.2
			line(img, 24 + math.cos(a) * 10, 24 + math.sin(a) * 10, 24 + math.cos(a) * 14, 24 + math.sin(a) * 14, red[3])
		frames.append(outline(img, P.INK))
	return frames


def shadow():
	img = Img(32, 12)
	fill_ellipse(img, 16, 6, 13, 4.5, P.SHADOW)
	return [img]
