extends SceneTree
const Layout = preload("res://scripts/touch_layout.gd")
const Hud = preload("res://scripts/hud.gd")
const AtlasHud = preload("res://scripts/atlas_screen.gd")

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	for view in [Vector2(1280,720),Vector2(1440,720),Vector2(1600,720),Vector2(1280,800)]:
		var classic = Hud.new()
		var atlas = AtlasHud.new()
		classic.size = view
		atlas.size = view
		classic.layout()
		for mirrored in [false,true]:
			atlas.right_wheel = mirrored
			atlas.layout()
			for regions in [classic.areas,atlas.buttons]:
				for key in ["gas","brake","wheel"]:
					var area: Rect2 = regions[key]
					if not Rect2(Vector2.ZERO,view).encloses(area):
						push_error("Driving control off screen")
						quit(1)
						return
					for other in regions:
						if other!=key and area.intersects(regions[other]):
							push_error("Control overlap: %s / %s at %s" % [key,other,view])
							quit(1)
							return
		classic.free()
		atlas.free()
	print("PASS: both touch layouts fit four landscape viewports with no driving control overlaps")
	quit()
