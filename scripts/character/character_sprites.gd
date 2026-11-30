extends RefCounted
## Character sprites with the player's two colour choices applied.
##
## Each sprite has a mask (assets/sprites/masks/<id>.png): red marks colour region
## A (clothes, etc.) and green marks region B (hair, skin, etc.). The two
## sliders are hue shifts from 0 to 1 applied to those pixels. A shift of 0 leaves
## the original colours untouched.

const SPRITE_DIR := "res://assets/sprites/"
const MASK_DIR := "res://assets/sprites/masks/"

static var _cache: Dictionary = {}


## The sprite texture for a character, recoloured. Cached, since the same
## sprite is asked for many times (menus, the game, previews).
static func texture(sprite_id: String, hue_a: float, hue_b: float) -> Texture2D:
	var base_path := SPRITE_DIR + sprite_id + ".png"
	if not ResourceLoader.exists(base_path):
		base_path = SPRITE_DIR + "adventurer.png"
	var base: Texture2D = load(base_path)
	if absf(hue_a) < 0.001 and absf(hue_b) < 0.001:
		return base
	var key := "%s|%.3f|%.3f" % [sprite_id, hue_a, hue_b]
	if _cache.has(key):
		return _cache[key]
	var mask_path := MASK_DIR + sprite_id + ".png"
	if not ResourceLoader.exists(mask_path):
		return base
	var image: Image = base.get_image()
	var mask: Image = (load(mask_path) as Texture2D).get_image()
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a < 0.5:
				continue
			var mask_color := mask.get_pixel(x, y)
			var shift := 0.0
			if mask_color.g > 0.5:
				shift = hue_b
			elif mask_color.r > 0.5:
				shift = hue_a
			if absf(shift) < 0.001:
				continue
			# Greys (steel, white beards) have no hue to shift, so give them a tint.
			var saturation := color.s if color.s >= 0.25 else 0.4
			image.set_pixel(x, y, Color.from_hsv(fposmod(color.h + shift, 1.0), saturation, color.v, color.a))
	var result := ImageTexture.create_from_image(image)
	_cache[key] = result
	return result


## Convenience: the texture for a saved character dictionary.
static func for_character(character: Dictionary) -> Texture2D:
	var colors: Dictionary = character.get("colors", {})
	return texture(str(character.get("sprite_id", "adventurer")), float(colors.get("a", 0.0)), float(colors.get("b", 0.0)))
