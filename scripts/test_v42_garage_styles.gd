extends SceneTree

const SCENE=preload("res://atlas.tscn")
const Catalog=preload("res://scripts/catalog.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var game:=SCENE.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var ok:=true
	game.choose_vehicle(2,3)
	game.screen.open_garage()
	ok=press(game.screen.body,"Finish") and press(game.screen.body,"Plate") and ok
	var preview: Node=game.screen.body.find_child("CustomPlates",true,false)
	ok=ok and is_instance_valid(preview) and preview.get_child_count()==2
	ok=ok and has_paint_finish(game.screen.body,0.76) and game.car.cosmetic_style==Vector2i.ZERO
	ok=press(game.screen.body,"DRIVE") and ok
	ok=ok and game.car.cosmetic_style==Vector2i(1,1) and has_paint_finish(game.car.shell,0.76)
	ok=ok and game.car.shell.has_node("CustomPlates") and game.car.wheels.size()==4 and game.car.collision_shape.size==Catalog.SIZES[2]
	game.choose_vehicle(7,1,Vector2i(2,2))
	ok=ok and has_paint_finish(game.car.shell,0.17) and game.styles.for_vehicle(2)==Vector2i(1,1)
	await retire(game)

	var reopened:=SCENE.instantiate()
	root.add_child(reopened)
	reopened.set_physics_process(false)
	await process_frame
	ok=ok and reopened.car.model==7 and reopened.car.cosmetic_style==Vector2i(2,2)
	ok=ok and has_paint_finish(reopened.car.shell,0.17) and reopened.car.shell.has_node("CustomPlates")
	reopened.choose_vehicle(2,3)
	ok=ok and reopened.car.cosmetic_style==Vector2i(1,1)
	reopened.screen.open_garage()
	ok=press(reopened.screen.body,"Finish") and press(reopened.screen.body,"Finish") and press(reopened.screen.body,"DRIVE") and ok
	ok=ok and reopened.car.cosmetic_style==Vector2i(0,1) and not has_paint_finish(reopened.car.shell,0.76)
	reopened.screen.open_garage()
	ok=press(reopened.screen.body,"Plate") and press(reopened.screen.body,"Plate") and press(reopened.screen.body,"DRIVE") and ok
	ok=ok and reopened.car.cosmetic_style==Vector2i.ZERO and not reopened.car.shell.has_node("CustomPlates")
	ok=ok and reopened.styles.for_vehicle(7)==Vector2i(2,2)
	await retire(reopened)

	var checked:=SCENE.instantiate()
	root.add_child(checked)
	checked.set_physics_process(false)
	await process_frame
	ok=ok and checked.car.model==2 and checked.car.cosmetic_style==Vector2i.ZERO
	ok=ok and checked.styles.for_vehicle(7)==Vector2i(2,2)
	await retire(checked)
	if not ok:push_error("Garage previews, apply/revert or per-vehicle persistence failed")
	else:print("PASS: individual garage finish and plate previews, independent revert, two vehicle profiles and offline reload")
	quit(0 if ok else 1)

func press(body: Control,label: String) -> bool:
	for child in body.find_children("*","Button",true,false):
		if child.text.begins_with(label):
			child.pressed.emit()
			return true
	return false

func has_paint_finish(node: Node,roughness: float) -> bool:
	if node is MeshInstance3D and node.mesh!=null:
		for i in range(node.mesh.get_surface_count()):
			var paint:=node.get_active_material(i) as StandardMaterial3D
			if paint!=null and paint.has_meta("garage_paint") and is_equal_approx(paint.roughness,roughness):return true
	for child in node.get_children():
		if has_paint_finish(child,roughness):return true
	return false

func retire(game: Node) -> void:
	game.car.stop_audio()
	await create_timer(0.16).timeout
	game.queue_free()
	await process_frame
