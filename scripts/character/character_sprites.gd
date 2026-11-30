extends RefCounted
## Character sprites with the player's two colour choices applied.
##
## Each sprite has a mask (assets/sprites/masks/<id>.png): red marks colour region
## A (clothes, etc.) and green marks region B (hair, skin, etc.). A colour choice
## for a region is one of:
##   - a hex string such as "#c04040" (a swatch): the region is repainted in that
##     colour, keeping the sprite's own light and shadow, so even near-black
##     clothing can become any colour;
##   - a number (older saves): a hue shift from 0 to 1;
##   - "" or null: the original colours.

const SPRITE_DIR := "res://assets/sprites/"
const MASK_DIR := "res://assets/sprites/masks/"

static var _cache: Dictionary = {}


static func _is_original(choice: Variant) -> bool:
	if choice == null:
		return true
	if choice is String:
		return choice == ""
	return absf(float(choice)) < 0.001


## The sprite texture for a character, recoloured. Cached, since the same
## sprite is asked for many times (menus, the game, previews).
static func texture(sprite_id: String, choice_a: Variant, choice_b: Variant) -> Texture2D:
	var base_path := SPRITE_DIR + sprite_id + ".png"
	if not ResourceLoader.exists(base_path):
		base_path = SPRITE_DIR + "adventurer.png"
	var base: Texture2D = load(base_path)
	if _is_original(choice_a) and _is_original(choice_b):
		return base
	var key := "%s|%s|%s" % [sprite_id, str(choice_a), str(choice_b)]
	if _cache.has(key):
		return _cache[key]
	var mask_path := MASK_DIR + sprite_id + ".png"
	if not ResourceLoader.exists(mask_path):
		return base
	var image: Image = base.get_image()
	var mask: Image = (load(mask_path) as Texture2D).get_image()

	# The average brightness of each region, so shading can be kept when repainting.
	var sum_a := 0.0
	var count_a := 0
	var sum_b := 0.0
	var count_b := 0
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.5:
				continue
			var mask_pixel := mask.get_pixel(x, y)
			if mask_pixel.g > 0.5:
				sum_b += pixel.v
				count_b += 1
			elif mask_pixel.r > 0.5:
				sum_a += pixel.v
				count_a += 1
	var mean_a := maxf(sum_a / maxf(count_a, 1.0), 0.05)
	var mean_b := maxf(sum_b / maxf(count_b, 1.0), 0.05)

	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a < 0.5:
				continue
			var mask_color := mask.get_pixel(x, y)
			var choice: Variant = null
			var mean := 1.0
			if mask_color.g > 0.5:
				choice = choice_b
				mean = mean_b
			elif mask_color.r > 0.5:
				choice = choice_a
				mean = mean_a
			if _is_original(choice):
				continue
			if choice is String:
				var target := Color(choice as String)
				# Keep this pixel's light or shadow relative to the region's average.
				var ratio := clampf(color.v / mean, 0.45, 1.6)
				var value := clampf(target.v * ratio, 0.0, 1.0)
				image.set_pixel(x, y, Color.from_hsv(target.h, target.s, value, color.a))
			else:
				var shift := float(choice)
				# Greys (steel, white beards) have no hue to shift, so give them a tint.
				var saturation := color.s if color.s >= 0.25 else 0.4
				image.set_pixel(x, y, Color.from_hsv(fposmod(color.h + shift, 1.0), saturation, color.v, color.a))
	var result := ImageTexture.create_from_image(image)
	_cache[key] = result
	return result


## Convenience: the texture for a saved character dictionary.
static func for_character(character: Dictionary) -> Texture2D:
	var colors: Dictionary = character.get("colors", {})
	return texture(str(character.get("sprite_id", "adventurer")), colors.get("a", null), colors.get("b", null))
