extends SceneTree

const Game=preload("res://atlas.tscn")
const Parking=preload("res://scripts/parking_practice.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var game=await open_game()
	game.car.select_vehicle(4,0)
	var okay: bool=not game.start_parking()
	game.car.select_vehicle(1,0)
	game.car.teleport(Vector2(-2270.06,-813.73),0.0)
	okay=okay and game.start_parking() and game.route.size()>2
	var saved:=ConfigFile.new()
	okay=okay and saved.load(game.PROFILE)==OK
	var restored:=Parking.new()
	restored.restore_from(saved)
	okay=okay and restored.active and restored.completed==0
	game.end_parking()
	game.start_parking()
	game.car.teleport(Parking.APPROACH,Parking.YAW)
	game.world.update_around(game.car.position,true)
	await physics_frame
	var tile: Node=game.world.chunks.get("-7,-2")
	okay=okay and is_instance_valid(tile) and tile.has_meta("parking_practice")
	var shape: Vector3=game.car.collision_shape.size
	var bay:=Vector3(Parking.BAY.x,0.05,Parking.BAY.y)
	okay=okay and not restored.tick(bay+Vector3.UP*6,Parking.YAW,0,shape,1.1)
	okay=okay and not restored.tick(bay,Parking.YAW+PI*0.5,0,shape,1.1)
	okay=okay and not restored.tick(bay,Parking.YAW,1.2,shape,1.1)
	okay=okay and not restored.tick(bay+Vector3(1.6,0,0),Parking.YAW,0,shape,1.1)
	for step in range(500):
		var point:=Vector2(game.car.position.x,game.car.position.z)
		if point.distance_to(Parking.BAY)<0.50:break
		game.car.drive(1.0/60.0,game.car.speed<3.0,false,false,false)
	for step in range(16):
		game.car.drive(1.0/60.0,false,false,false,false,0.0,true)
	for step in range(110):
		game._physics_process(1.0/60.0)
		if game.parking.completed>0:break
	var final:=Vector2(game.car.position.x,game.car.position.z)
	okay=okay and game.car.collision_events==0 and game.parking.completed==1 and not game.parking.active
	print("PARKING final ",final," collisions ",game.car.collision_events," completed ",game.parking.completed)
	if not okay:
		push_error("Parking approach, pose discrimination or physical completion failed")
		await release_game(game)
		quit(1)
		return
	await release_game(game)
	var next=await open_game()
	okay=next.parking.completed==1 and not next.parking.active and next.jobs.completed==[0,0]
	await release_game(next)
	if not okay:push_error("Parking completion did not survive the normal NCR profile reload")
	else:print("PASS: routed Cyber City parking, actual steering alignment, hold, and profile persistence")
	quit(0 if okay else 1)

func open_game() -> Node:
	var game:=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await create_timer(0.18).timeout
	return game

func release_game(game: Node) -> void:
	game.car.stop_audio()
	await create_timer(0.42).timeout
	game.queue_free()
	await process_frame
