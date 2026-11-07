"""Regenerates every scripted art asset under art/. Standard library only.

Usage (from the project folder):
	python tools/make_art.py              build everything
	python tools/make_art.py fx status    build only some groups
Groups: fx, status, arena, chars, logo, preview, stylelock

Sheets are horizontal strips (one frame after another). Multi-row sheets have one
animation per row. Frame sizes, rows and pivots are listed in data/visuals.gd.
SpriteCook source images (art/**/*_src.png) are never written here, only read.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from pixlib import Img, load_png, save_png, downscale_sprite, place_in_frame, \
	fill_ellipse, hash01, sheet
import palette as P
import art_fx as FX
import art_status as ST
import art_arena as AR

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
CHAR_FRAME = 48
CHAR_HEIGHT = 44  # sprite height inside a 48x48 frame


def out(rel):
	path = os.path.join(ART, rel)
	os.makedirs(os.path.dirname(path), exist_ok=True)
	return path


def rows(*anims):
	"""Stacks animations (lists of equal-size frames) into one sheet, one per row."""
	fw, fh = anims[0][0].w, anims[0][0].h
	cols = max(len(a) for a in anims)
	s = Img(fw * cols, fh * len(anims))
	for r, frames in enumerate(anims):
		for c, f in enumerate(frames):
			s.paste(f, c * fw, r * fh)
	return s


def strip(name, frames):
	save_png(sheet(frames), out(name))


# ---------------------------------------------------------------- groups

def build_fx():
	strip("vfx/fire_jab.png", FX.fire_jab(False))
	strip("vfx/fire_jab_finisher.png", FX.fire_jab(True))
	strip("vfx/fireball.png", FX.fireball())
	strip("vfx/fireball_burst.png", FX.burst(P.FIRE[1:], 48, 5, 8, 1))
	strip("vfx/heat_barrier.png", FX.heat_barrier())
	strip("vfx/fire_ring.png", FX.fire_ring())

	strip("vfx/rock_punch.png", FX.rock_punch())
	save_png(rows(*FX.earth_spike()), out("vfx/earth_spike.png"))
	save_png(rows(*FX.stone_wall()), out("vfx/stone_wall.png"))
	strip("vfx/tremor_ring.png", FX.tremor_ring())

	strip("vfx/water_whip.png", FX.water_whip())
	strip("vfx/ice_shard.png", FX.ice_shard())
	strip("vfx/ice_shatter.png", FX.burst(P.ICE, 32, 4, 6, 2))
	strip("vfx/redirect.png", FX.redirect())
	strip("vfx/tidal_ring.png", FX.tidal_ring())

	strip("vfx/gust_strike.png", FX.gust_strike())
	strip("vfx/air_blade.png", FX.air_blade())
	strip("vfx/air_puff.png", FX.burst(P.AIR, 32, 4, 6, 3))
	save_png(rows(*FX.air_bubble()), out("vfx/air_bubble.png"))
	strip("vfx/cyclone.png", FX.cyclone())
	strip("vfx/cyclone_fling.png", FX.cyclone_fling())

	strip("vfx/sword_swing.png", FX.sword_swing())
	strip("vfx/arrow.png", FX.arrow())
	strip("vfx/arrow_break.png", FX.arrow_break())

	strip("vfx/hit_spark.png", FX.hit_spark())
	strip("vfx/heal_sparkle.png", FX.heal_sparkle())
	strip("vfx/spawn_marker.png", FX.spawn_marker())
	strip("vfx/shadow.png", FX.shadow())
	print("fx done")


def build_status():
	strip("status/burn.png", ST.burn())
	strip("status/stun.png", ST.stun())
	strip("status/slow.png", ST.slow())
	save_png(rows(*ST.freeze()), out("status/freeze.png"))
	# Training dummies: plain, shooter (blue sash), swinger (red sash).
	red = [P.hexc("5a0f12"), P.hexc("a3191f"), P.hexc("e63a2e")]
	save_png(rows(ST.training_dummy(None), ST.training_dummy(P.WATER), ST.training_dummy(red)),
		out("arena/training_dummy.png"))
	print("status done")


def build_arena():
	save_png(AR.wall_atlas(), out("arena/walls.png"))
	save_png(AR.floor_tiles(), out("arena/floor.png"))
	strip("arena/torch.png", AR.torch())
	save_png(AR.torch_glow(), out("arena/torch_glow.png"))
	strip("arena/rocks.png", [AR.rock(1), AR.rock(2), AR.rock(3)])
	save_png(AR.pillar(), out("arena/pillar.png"))
	print("arena done")


# ---------------------------------------------------------------- characters

def build_chars():
	import art_chars as CH
	CH.build_all(ART, out)
	print("chars done")


# ---------------------------------------------------------------- logo

def build_logo():
	import art_logo as LG
	images = LG.icon_images()
	save_png(images[256], out("logo/icon_256.png"))
	LG.save_ico(images, out("logo/icon.ico"))
	print("logo done")


# ---------------------------------------------------------------- previews

def stone_floor(w, h):
	img = Img(w, h)
	fl = AR.floor_tiles()
	for y in range(h):
		for x in range(w):
			v = int(hash01(x // 32, y // 32, 2) * 4)
			img.set(x, y, fl.get(v * 32 + x % 32, y % 32))
	return img


def build_preview():
	"""Contact sheet of every vfx/status sheet over the floor, for reviewing (not used in game)."""
	names = sorted(os.listdir(out("vfx/x")[:-1])) + ["../status/" + n for n in sorted(os.listdir(out("status/x")[:-1]))]
	tiles = []
	for n in names:
		img = load_png(os.path.join(ART, "vfx", n))
		k = 1 if img.w > 600 else 2
		if img.w > 1600:
			continue  # big rings: shown in their own preview
		tiles.append(img.scaled(k))
	W = 1400
	y = 0
	x = 0
	row_h = 0
	placed = []
	for t in tiles:
		if x + t.w > W:
			x = 0
			y += row_h + 8
			row_h = 0
		placed.append((t, x, y))
		x += t.w + 8
		row_h = max(row_h, t.h)
	canvas = stone_floor(W, y + row_h)
	for t, px, py in placed:
		canvas.paste(t, px, py, blend=True)
	save_png(canvas, out("_preview/vfx_contact.png"))
	# Rings: show 3 frames of each at 1x.
	big = []
	for n in ("fire_ring", "tremor_ring", "tidal_ring", "cyclone", "cyclone_fling"):
		img = load_png(os.path.join(ART, "vfx", n + ".png"))
		fh = img.h
		count = img.w // fh
		for i in (1, count // 2, count - 2):
			big.append(img.crop(i * fh, 0, (i + 1) * fh, fh))
	W2 = 344 * 5
	canvas = stone_floor(W2, 344 * 3)
	for i, f in enumerate(big):
		col, row = i // 3, i % 3
		canvas.paste(f, col * 344 + (344 - f.w) // 2, row * 344 + (344 - f.h) // 2, blend=True)
	save_png(canvas, out("_preview/rings_contact.png"))
	# Arena tiles.
	walls = AR.wall_atlas()
	save_png(walls.scaled(4), out("_preview/walls_x4.png"))
	print("previews written to art/_preview/")


def build_stylelock():
	src = load_png(os.path.join(ART, "characters/player/player_front_src.png"))
	player = place_in_frame(downscale_sprite(src, CHAR_HEIGHT, P.INK), CHAR_FRAME, CHAR_FRAME, CHAR_FRAME - 2)
	ring = FX.fire_ring()[3]
	scene = stone_floor(320, 320)
	scene.paste(ring, 12, 12, blend=True)
	scene.paste(player, 136, 136)
	save_png(scene.scaled(2), out("_preview/style_lock.png"))


GROUPS = {
	"fx": build_fx,
	"status": build_status,
	"arena": build_arena,
	"chars": build_chars,
	"logo": build_logo,
	"preview": build_preview,
	"stylelock": build_stylelock,
}

if __name__ == "__main__":
	wanted = sys.argv[1:] or ["fx", "status", "arena", "chars", "logo"]
	for g in wanted:
		GROUPS[g]()
