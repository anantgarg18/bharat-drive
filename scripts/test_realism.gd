extends SceneTree
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		push_error("Real NCR database unavailable")
		quit(1)
		return
	if game.world.rendered_buildings<1 or game.world.chunks.is_empty():
		push_error("Real footprint meshes were not generated")
		quit(1)
		return
	var hits: Array=game.atlas.search("New Colony Gurugram")
	if hits.is_empty():
		quit(1)
		return
	game.set_destination(hits[0])
	if game.route.is_empty():
		quit(1)
		return
	game.traffic.tick(0.6)
	if game.traffic.cars.size()!=24:
		quit(1)
		return
	for i in range(4):game.cycle_weather()
	for i in range(4):game.toggle_camera()
	game.toggle_photo()
	game.orbit_photo(0.3)
	game.toggle_photo()
	print("PASS: real footprint rendering and atlas scene, ",game.world.rendered_buildings," buildings in loaded chunks")
	print("ASSET CHECK: tree=",game.world.tree_parts.size()," lamp=",game.world.lamp_parts.size()," shop=",game.world.shop_parts.size()," cart=",game.world.cart_parts.size()," car=",ResourceLoader.exists("res://assets/realism/CarConcept.glb"))
	game.queue_free()
	await process_frame
	quit(0)
