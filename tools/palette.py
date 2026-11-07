"""Shared palette for all scripted art. Element base colours match data/moves.gd."""
from pixlib import hexc

INK = hexc("1a1424")        # dark outline used on every sprite
SHADOW = hexc("1a1424", 90)  # soft ground shadow

# 5-step ramps: deep shadow, shadow, base, light (top-lit side), highlight.
# The base step of each ramp is the element colour from data/moves.gd.
FIRE = [hexc("7a1f12"), hexc("c23a14"), hexc("f26626"), hexc("ffa043"), hexc("ffe28a")]
EARTH = [hexc("3d2a1c"), hexc("6b4f33"), hexc("99734a"), hexc("c49a68"), hexc("e6c99a")]
WATER = [hexc("143a7a"), hexc("2462c4"), hexc("408cf2"), hexc("7cc0ff"), hexc("d4f1ff")]
AIR = [hexc("6e7468"), hexc("a8ab96"), hexc("d9d9b8"), hexc("f0f0dc"), hexc("ffffff")]
ICE = [hexc("2a5a8a"), hexc("5aa0d0"), hexc("9fd8f2"), hexc("d4f1ff"), hexc("ffffff")]
STONE = [hexc("2b2730"), hexc("45404a"), hexc("635c66"), hexc("857c85"), hexc("aaa0a6")]
SPARK = [hexc("8a5a12"), hexc("d99a1e"), hexc("ffd23f"), hexc("fff3a8"), hexc("ffffff")]
HEAL = [hexc("1d6b3a"), hexc("2fa05a"), hexc("5ed67e"), hexc("a8f0b4"), hexc("ffffff")]
STEEL = [hexc("3a3f4a"), hexc("5f6673"), hexc("8a93a1"), hexc("bcc4cf"), hexc("eef2f6")]
SAND = [hexc("5c4a36"), hexc("8a7357"), hexc("b09a78"), hexc("c9b591"), hexc("e0d2b0")]
WOOD = [hexc("3d2414"), hexc("5e3a20"), hexc("85552e"), hexc("a8743f"), hexc("cf9c5e")]

ELEMENTS = {"fire": FIRE, "earth": EARTH, "water": WATER, "air": AIR}


def mix_step(a, b):
	"""Halfway colour between two ramp steps (for a second flat tone)."""
	return tuple((a[i] + b[i]) // 2 for i in range(4))


def ramp_at(ramp, t):
	"""t in 0..1 -> nearest ramp step (no blending, keeps pixel-art flat shading)."""
	i = int(round(max(0.0, min(1.0, t)) * (len(ramp) - 1)))
	return ramp[i]
