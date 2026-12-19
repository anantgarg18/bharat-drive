extends SceneTree

const Jobs=preload("res://scripts/ncr_jobs.gd")
const Featured=preload("res://scripts/featured_gurugram.gd")
const SCENE=preload("res://atlas.tscn")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var game:=SCENE.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.spawn_place(Featured.PLACES[3])
	var success:=passenger_trip(game) and cargo_trip(game)
	await retire(game)
	var reopened:=SCENE.instantiate()
	root.add_child(reopened)
	reopened.set_physics_process(false)
	await process_frame
	if reopened.jobs.stage!=Jobs.Stage.COMPLETE or reopened.jobs.type!=Jobs.Type.CARGO or reopened.jobs.completed!=[1,1]:
		push_error("Completed job history did not survive loading the profile")
		success=false
	if not press_start(reopened,Jobs.Type.SHUTTLE):
		push_error("Cannot start another job after reloading")
		success=false
	else:
		stop_at(reopened,reopened.jobs.pickup)
		reopened.update_job(0.9)
		reopened.jobs.time_left=47.0
		reopened.save_profile()
	await retire(reopened)
	var resumed:=SCENE.instantiate()
	root.add_child(resumed)
	resumed.set_physics_process(false)
	await process_frame
	if resumed.jobs.stage!=Jobs.Stage.IN_TRANSIT or resumed.jobs.type!=Jobs.Type.SHUTTLE or not is_equal_approx(resumed.jobs.time_left,47.0) or resumed.route_target.distance_to(resumed.jobs.dropoff)>0.01:
		push_error("Ride reload mismatch: stage %d, type %d, timer %.3f, route target %v, drop-off %v"%[resumed.jobs.stage,resumed.jobs.type,resumed.jobs.time_left,resumed.route_target,resumed.jobs.dropoff])
		success=false
	await retire(resumed)
	if success:print("PASS: both NCR jobs start via UI, fail differently, restart, complete and reload while active or complete")
	quit(0 if success else 1)

func passenger_trip(game: Node) -> bool:
	if not press_start(game,Jobs.Type.SHUTTLE):
		push_error("Could not start the neighbourhood shuttle from its menu")
		return false
	stop_at(game,game.jobs.pickup)
	game.car.speed=8.0
	game.update_job(1.0)
	if game.jobs.stage!=Jobs.Stage.PICKUP:
		push_error("The passenger boarded a moving car")
		return false
	game.car.speed=0.0
	game.update_job(0.9)
	if game.jobs.stage!=Jobs.Stage.IN_TRANSIT or game.route_target!=game.jobs.dropoff:
		push_error("Picking up the passenger did not route to the destination")
		return false
	game.update_job(game.jobs.time_left+1.0)
	if game.jobs.stage!=Jobs.Stage.FAILED or game.jobs.completed[Jobs.Type.SHUTTLE]!=0:
		push_error("Missing the passenger ride deadline did not fail the job")
		return false
	if not press_start(game,Jobs.Type.SHUTTLE) or game.jobs.time_left<120.0:
		push_error("Restarting the shuttle did not reset its schedule")
		return false
	stop_at(game,game.jobs.pickup)
	game.update_job(0.9)
	stop_at(game,game.jobs.dropoff)
	game.update_job(0.9)
	if game.jobs.stage!=Jobs.Stage.COMPLETE or game.jobs.completed[Jobs.Type.SHUTTLE]!=1:
		push_error("The passenger was not dropped off once")
		return false
	print("SHUTTLE | moving pickup rejected | deadline failure | restart | passenger delivered")
	return true

func cargo_trip(game: Node) -> bool:
	if not press_start(game,Jobs.Type.CARGO):
		push_error("Could not start the market cargo job from its menu")
		return false
	stop_at(game,game.jobs.pickup,5.0)
	game.update_job(1.0)
	if game.jobs.stage!=Jobs.Stage.PICKUP:
		push_error("Cargo was picked up from a different road level")
		return false
	stop_at(game,game.jobs.pickup)
	game.update_job(0.9)
	game.car.last_impact=5.0
	game.update_job(1.0/60.0)
	if game.jobs.stage!=Jobs.Stage.IN_TRANSIT or game.jobs.integrity!=75.0:
		push_error("An impact did not reduce cargo integrity")
		return false
	game.car.last_impact=15.0
	game.update_job(1.0/60.0)
	if game.jobs.stage!=Jobs.Stage.FAILED or game.jobs.completed[Jobs.Type.CARGO]!=0:
		push_error("Destroyed cargo did not fail the job")
		return false
	game.car.last_impact=0.0
	if not press_start(game,Jobs.Type.CARGO) or game.jobs.integrity!=100.0:
		push_error("Restarting damaged cargo did not reset integrity")
		return false
	stop_at(game,game.jobs.pickup)
	game.update_job(0.9)
	stop_at(game,game.jobs.dropoff)
	game.update_job(0.9)
	game.update_job(0.9)
	if game.jobs.stage!=Jobs.Stage.COMPLETE or game.jobs.completed[Jobs.Type.CARGO]!=1:
		push_error("Cargo delivery could not be completed exactly once")
		return false
	print("CARGO | incorrect level rejected | damage failure | restart | cargo delivered")
	return true

func press_start(game: Node,index: int) -> bool:
	game.screen.open_jobs()
	var buttons: Array[Button]=[]
	for child in game.screen.body.get_children():
		if child is Button and (child.text.begins_with("START") or child.text.begins_with("RESTART")):buttons.append(child)
	if buttons.size()!=2:return false
	buttons[index].pressed.emit()
	return game.jobs.stage==Jobs.Stage.PICKUP and game.jobs.type==index and not game.screen.panel_open

func stop_at(game: Node,point: Vector2,height: float=0.0) -> void:
	game.car.teleport(point,0.0,height)

func retire(game: Node) -> void:
	game.car.stop_audio()
	await create_timer(0.16).timeout
	game.queue_free()
	await process_frame
