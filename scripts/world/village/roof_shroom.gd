class_name RoofShroom
extends SpringLeaf
## The big red bounce mushrooms from the plains, sprung up overnight in the
## old town's gutters, chimney pots and alleys. Exactly Level 1's mushroom
## (same cap, hitbox, launch and squash) on a short stalk that stops where
## it grows, instead of running down into a chasm.

var stalk := 10


func _init(w := 26, stalk_length := 10) -> void:
	super._init(w, "red")
	stalk = stalk_length


func _bake_mushroom() -> ImageTexture:
	var full := super._bake_mushroom().get_image()
	var keep := clampi(4 + stalk, 15, full.get_height())
	var img := full.get_region(Rect2i(0, 0, full.get_width(), keep))
	# A frilly little base where it pushes out of the thatch.
	var cx := img.get_width() / 2
	for x in range(cx - 5, cx + 6):
		Branch.put(img, x, keep - 1, Color("c2ad88") if (x + keep) % 2 == 0 else Color("efe2c4"))
	return ImageTexture.create_from_image(img)
