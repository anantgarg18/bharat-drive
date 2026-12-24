extends SceneTree

const Storage=preload("res://scripts/profile_storage.gd")
const Jobs=preload("res://scripts/ncr_jobs.gd")
const Game=preload("res://atlas.tscn")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var fresh:=new_game()
	await process_frame
	var earned_live: bool=fresh.progression.style_limits()==Vector2i(3,3)
	earned_live=complete_job(fresh,Jobs.Type.SHUTTLE) and earned_live
	earned_live=earned_live and fresh.progression.style_limits()==Vector2i(4,3)
	await retire(fresh)
	var legacy:=ConfigFile.new()
	legacy.set_value("drive","trip",12.5)
	legacy.set_value("drive","model",7)
	legacy.set_value("drive","paint",1)
	legacy.set_value("garage","styles",{7:Vector2i(2,2)})
	legacy.set_value("jobs","completed",[1,0])
	var ok:=Storage.replace_text("user://real_ncr_profile.cfg",legacy.encode_to_text())==OK and earned_live
	var game:=new_game()
	await process_frame
	ok=ok and is_equal_approx(game.trip_km,12.5) and game.car.model==7
	ok=ok and game.car.cosmetic_style==Vector2i(2,2)
	ok=ok and game.progression.style_limits()==Vector2i(4,3)
	game.choose_vehicle(7,1,Vector2i(3,3))
	ok=ok and game.car.cosmetic_style==Vector2i(3,0)
	ok=complete_job(game,Jobs.Type.CARGO) and ok
	ok=ok and game.progression.style_limits()==Vector2i(4,4)
	game.choose_vehicle(7,1,Vector2i(3,3))
	game.progression.record_step(Vector3.ZERO,Vector3(0,0,-2),1.0/30.0)
	game.save_profile()
	var pending: String=game.PROFILE+".pending"
	var interrupted:=FileAccess.open(pending,FileAccess.WRITE)
	if interrupted!=null:
		interrupted.store_string("[progression]\nrewards=")
		interrupted.close()
	else:ok=false
	await retire(game)
	var restored:=new_game()
	await process_frame
	ok=ok and restored.progression.style_limits()==Vector2i(4,4)
	ok=ok and restored.jobs.completed==[1,1] and restored.car.cosmetic_style==Vector2i(3,3)
	ok=ok and is_equal_approx(restored.progression.best_kmh,216.0)
	restored.save_profile()
	ok=ok and not FileAccess.file_exists(pending)
	restored.screen.open_progression()
	await process_frame
	await process_frame
	ok=ok and restored.screen.panel_open
	var visible_rewards:=0
	for label in restored.screen.body.find_children("*","Label",true,false):
		if label.text=="Unlocked":
			visible_rewards+=1
			ok=ok and label.size.x>=80.0 and restored.screen.get_global_rect().encloses(label.get_global_rect())
	ok=ok and visible_rewards==2
	await retire(restored)
	if ok:print("PASS: two offline rewards, legacy jobs and styles, interrupted-write recovery and usable restart")
	else:push_error("Progression migration, reward, profile recovery or restart failed")
	quit(0 if ok else 1)

func new_game() -> Node:
	var game:=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	return game

func complete_job(game: Node,index: int) -> bool:
	if not game.begin_job(index):return false
	game.car.teleport(game.jobs.pickup,0.0)
	game.update_job(0.9)
	if game.jobs.stage!=Jobs.Stage.IN_TRANSIT:return false
	game.car.teleport(game.jobs.dropoff,0.0)
	game.update_job(0.9)
	return game.jobs.stage==Jobs.Stage.COMPLETE

func retire(game: Node) -> void:
	game.car.stop_audio()
	await create_timer(0.18).timeout
	game.queue_free()
	await process_frame
