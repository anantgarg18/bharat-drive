extends SceneTree

const Featured=preload("res://scripts/featured_gurugram.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var ok: bool=game.loaded
	if ok:ok=await check_extension(game)
	if is_instance_valid(game.car):game.car.stop_audio()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	if not ok:push_error("Pataudi expansion routes, source length or Smooth residency failed")
	else:print("PASS: connected Pataudi Road West expansion, round-trip GPS and twelve-chunk Smooth limit")
	quit(0 if ok else 1)

func check_extension(game: Node) -> bool:
	var extension: Dictionary=game.atlas.data.get("expansion",{})
	var metres:=float(extension.get("connected_metres",0.0))
	var bounds: Array=extension.get("bounds",[])
	if metres<2000.0 or bounds.size()!=2:
		push_error("Less than two kilometres of connected new road inside the audited boundary")
		return false
	var target:=Vector2.INF
	var place: Array=[]
	for result in game.atlas.search("Pataudi Road West, Gurugram"):
		if result[0]=="Pataudi Road West, Gurugram":
			place=result
			target=Vector2(result[1],result[2])
	if not target.is_finite():
		push_error("The expansion road has no mapped destination")
		return false
	var low:=Vector2(bounds[0][0],bounds[0][1])
	var high:=Vector2(bounds[1][0],bounds[1][1])
	if target.x<low.x or target.x>high.x or target.y<low.y or target.y>high.y:
		push_error("The destination drifted outside the verified expansion bounds")
		return false
	var spawn: Dictionary=game.featured_spawn(Featured.PLACES[1])
	if spawn.is_empty():return false
	var origin: Vector2=spawn["position"]
	var outward: PackedVector2Array=game.atlas.route(origin,target)
	var inward: PackedVector2Array=game.atlas.route(target,origin)
	if outward.size()<8 or inward.size()<8 or outward[-1]!=target or inward[0]!=target:
		push_error("Both directed paths between Sector 4 and Pataudi Road West must be usable")
		return false
	game.quality=0
	game.apply_quality()
	var peak:=0
	# Exercise real chunk loading in route order, plus a high-speed preload
	# from the western destination back toward the existing city.
	for path in [outward,inward]:
		for i in range(0,path.size(),maxi(1,path.size()/10)):
			var point: Vector2=path[i]
			var next: Vector2=path[mini(path.size()-1,i+1)]
			var heading:=(next-point).normalized()
			var pose:=Vector3(point.x,0.05,point.y)
			game.world.update_around(pose,true)
			game.world.update_around(pose,false,Vector3(heading.x,0,heading.y)*(500.0/3.6))
			await process_frame
			peak=maxi(peak,game.world.chunks.size()+game.world.pending_chunks.size())
			var tile:="%d,%d"%[floori(point.x/400.0),floori(point.y/400.0)]
			if not game.world.chunks.has(tile) or peak>12:
				push_error("The expansion exceeded the Smooth streaming budget or entered an unloaded tile")
				return false
	game.traffic.set_density(0)
	game.traffic.reset_nearby()
	game.car.select_vehicle(4,0)
	var safe: Dictionary=game.featured_spawn(place)
	if safe.is_empty():return false
	game.spawn_place(place)
	await physics_frame
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=game.car.collision_shape
	query.transform=game.car.collision_node.global_transform
	query.collision_mask=1|4
	query.exclude=[game.car.get_rid()]
	if not game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
		push_error("The expansion departure is obstructed for a full-length bus")
		return false
	var start: Vector3=game.car.position
	for step in range(120):
		game.car.drive(1.0/60.0,true,false,false,false)
		await physics_frame
	if game.car.collision_events>0 or start.distance_to(game.car.position)<5.0 or absf(game.car.position.y-0.05)>0.02:
		push_error("A bus could not drive away from the real expansion spawn on its supported road")
		return false
	print("PATAUDI WEST | %.2f m connected source roads | %d out / %d return nodes | %d peak chunks plus pending"%[metres,outward.size(),inward.size(),peak])
	return true
