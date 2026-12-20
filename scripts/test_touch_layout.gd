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
			atlas.use_wheel=true
			atlas.layout()
			if atlas.buttons["signalleft"].position.x>=atlas.buttons["signalright"].position.x:
				push_error("Indicator controls draw in the wrong order")
				quit(1)
				return
			atlas.use_wheel=false
			atlas.layout()
			if atlas.buttons["left"].position.x>=atlas.buttons["right"].position.x:
				push_error("Digital steering controls draw in the wrong order")
				quit(1)
				return
			atlas.use_wheel=true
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
		atlas.control_sizes=Vector3i.ZERO
		atlas.layout()
		var original: Rect2=atlas.buttons["gas"]
		var brake: Rect2=atlas.buttons["brake"]
		atlas.control_sizes=Vector3i(0,2,0)
		atlas.layout()
		var reduced: Rect2=atlas.buttons["gas"]
		if not original.encloses(reduced) or reduced.size.x>=original.size.x or atlas.buttons["brake"]!=brake:
			push_error("Independent pedal sizing changed another hit region")
			quit(1)
			return
		classic.free()
		atlas.free()
	print("PASS: both touch layouts fit four landscape viewports with no driving control overlaps")
	quit()
