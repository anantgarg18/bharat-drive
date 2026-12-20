extends SceneTree
const Featured=preload("res://scripts/featured_gurugram.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	if not game.loaded:
		push_error("Featured locations require the offline atlas")
		quit(1)
		return
	var spawns: Array[Vector2]=[]
	game.car.select_vehicle(4,0)
	for i in range(Featured.PLACES.size()):
		var place: Array=Featured.PLACES[i]
		var spawn: Dictionary=game.featured_spawn(place)
		if spawn.is_empty() or float(spawn["width"])<5.5:
			push_error("No bus-safe surface spawn for "+str(place[0]))
			quit(1)
			return
		var point: Vector2=spawn["position"]
		var dir:=Vector2(-sin(float(spawn["yaw"])),-cos(float(spawn["yaw"])))
		if not game.atlas.featured_spawn_clear(point,dir,9.0) or Featured.area(point)!=i:
			push_error("Featured road spawn did not stay within its district or was obstructed")
			quit(1)
			return
		game.spawn_place(place)
		game.traffic.tick(0.6)
		if game.car.position.distance_to(Vector3(point.x,0.05,point.y))>0.01:
			push_error("Featured setup did not teleport to the validated surface pose")
			quit(1)
			return
		await physics_frame
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=game.car.collision_shape
		query.transform=game.car.collision_node.global_transform
		query.collision_mask=1|4
		query.exclude=[game.car.get_rid()]
		if not game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
			push_error("Bus spawn intersects a streamed collider at "+str(place[0]))
			quit(1)
			return
		game.set_destination(place)
		if game.route.is_empty() or Vector2(game.route_target).distance_to(point)>0.01:
			push_error("Feature GPS did not use the validated arrival road")
			quit(1)
			return
		game.screen.close_panel()
		spawns.append(point)
		var total:=0
		for chunk in game.world.chunks.values():
			total+=int(chunk.get_meta("district_entries",Vector2i.ZERO).y) if i==0 else int(chunk.get_meta("gurugram_fronts",Vector3i.ZERO)[i-1])
		if i==0:
			var station_count:=0
			for chunk in game.world.chunks.values():
				if not chunk.has_meta("cyber_station"):continue
				var origin: Vector3=chunk.get_meta("cyber_station")
				if origin.y<8.5 or origin.y>10.0 or Vector2(origin.x,origin.z).distance_to(Vector2(-2518.7,-898.39))>25.0:
					push_error("Cyber City canopy was not aligned to the mapped elevated station approach")
					quit(1)
					return
				station_count+=1
			if station_count!=1:
				push_error("Cyber City station canopy was absent or duplicated")
				quit(1)
				return
		if total<1:
			push_error("No characteristic architecture streamed around "+str(place[0]))
			quit(1)
			return
		print("FEATURED: ",place[0]," spawn ",point," heading ",dir," road ",spawn["road"]," frontage modules ",total)
	for i in range(spawns.size()):
		for j in range(spawns.size()):
			if i!=j and game.atlas.route(spawns[i],spawns[j]).size()<2:
				push_error("A featured destination lacks a directed route")
				quit(1)
				return
	print("PASS: all four bus-safe surface spawns with 12 directed routes")
	await game.close_game()
