extends SceneTree

const Atlas=preload("res://scripts/atlas_data.gd")
const Traffic=preload("res://scripts/atlas_traffic.gd")
const Demand=preload("res://scripts/traffic_demand.gd")
const Featured=preload("res://scripts/featured_gurugram.gd")
const Storage=preload("res://scripts/profile_storage.gd")
const STEP:=0.1
const FRAMES:=12000
const EXPECTED: Array[int]=[Demand.Period.DAY,Demand.Period.RUSH,Demand.Period.DAY,Demand.Period.RUSH,Demand.Period.DAY,Demand.Period.NIGHT]

class Player extends Node3D:
	var model:=1

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var atlas:=Atlas.new()
	if not atlas.load_map():
		push_error("Scheduled traffic requires the offline NCR extract")
		quit(1)
		return
	var locations: Array[Vector2]=[]
	for place in Featured.PLACES:locations.append(Vector2(place[1],place[2]))
	locations.append(Vector2(8749.85,-4402.35))
	locations.append(Vector2(-3993.25,763.6))
	var first:=await replay(atlas,locations,6)
	var second:=await replay(atlas,locations,20)
	var repeated:=await replay(atlas,locations,6)
	var ok:=first!=0 and second!=0 and first==repeated and await load_legacy_profiles()
	if not ok:push_error("The 20-minute traffic replay, deterministic seed, or legacy-profile drive failed")
	else:print("PASS: three demand periods, all six clock transitions, two caps, repeatable traffic and legacy driving with the schedule off")
	quit(0 if ok else 1)

func replay(atlas: Atlas,locations: Array[Vector2],capacity: int) -> int:
	var player:=Player.new()
	root.add_child(player)
	var traffic:=Traffic.new()
	traffic.atlas=atlas
	traffic.player=player
	root.add_child(traffic)
	traffic.active_budget=capacity
	traffic.set_density(24)
	traffic.detail_budget=0
	var demand:=Demand.new()
	demand.enabled=true
	var prior:=Demand.Period.NIGHT
	var transitions: Array[int]=[]
	var roster:=PackedInt32Array()
	var peak:=0
	var protected_steps:=0
	var ok:=true
	for frame in range(FRAMES):
		if frame%2000==0:
			var location:=locations[frame/2000]
			var spawn:=atlas.road_spawn(location,400.0,false)
			if spawn.is_empty():
				ok=false
				break
			var point: Vector2=spawn["position"]
			player.position=Vector3(point.x,0.05,point.y)
			player.rotation.y=float(spawn["yaw"])
			traffic.reset_nearby()
		var previous:=traffic.demand_target
		traffic.demand_target=demand.advance(STEP,capacity)
		var period:=Demand.period_at(demand.minute)
		if prior!=period:
			transitions.append(period)
			prior=period
		if previous>=0 and absi(traffic.demand_target-previous)>1:
			ok=false
			break
		var protected: Array[int]=[]
		if previous>traffic.demand_target:
			for i in range(capacity):
				var r:=traffic.records[i]
				if not traffic.cars[i].visible or traffic.cars[i].position.distance_to(player.position)>130.0:continue
				var a:=atlas.graph.get_point_position(r["a"])
				var b:=atlas.graph.get_point_position(r["b"])
				if b.distance_to(a)-float(r["progress"])>3.0:protected.append(i)
		traffic.tick(STEP)
		for slot in protected:
			protected_steps+=1
			if not traffic.cars[slot].visible:ok=false
		var count:=0
		for i in range(traffic.cars.size()):
			if not traffic.cars[i].visible:continue
			count+=1
			if frame%10!=0:continue
			roster.append(traffic.records[i]["model"])
			if not traffic.cars[i].position.is_finite() or traffic.overlaps_player(i) or traffic.overlaps_traffic(i):ok=false
		peak=maxi(peak,count)
		if count>capacity or not ok:
			ok=false
			break
	var fingerprint:=hash(roster)
	ok=ok and transitions==EXPECTED and peak>0 and protected_steps>0
	print("SCHEDULE 1200 s | cap ",capacity," | peak ",peak," | transitions ",transitions," | retained nearby poses ",protected_steps," | roster hash ",fingerprint)
	traffic.queue_free()
	player.queue_free()
	await process_frame
	return fingerprint if ok else 0

func load_legacy_profiles() -> bool:
	var cfg:=ConfigFile.new()
	cfg.set_value("drive","trip",4.25)
	if Storage.replace_text("user://real_ncr_profile.cfg",cfg.encode_to_text())!=OK:return false
	var ncr=preload("res://atlas.tscn").instantiate()
	root.add_child(ncr)
	ncr.set_physics_process(false)
	ncr.update_traffic_schedule(1.0)
	var ok: bool=not ncr.traffic_schedule.enabled and ncr.traffic.demand_target==-1 and is_equal_approx(ncr.trip_km,4.25)
	ncr.toggle_traffic_schedule()
	ncr.traffic_schedule.minute=975.0
	ncr.save_profile()
	var persisted:=ConfigFile.new()
	var d:=Demand.new()
	ok=ok and persisted.load(ncr.PROFILE)==OK
	d.restore_from(persisted)
	ok=ok and d.enabled and d.minute==975.0
	ncr.toggle_traffic_schedule()
	await retire(ncr)

	if Storage.replace_text("user://career_v3.json",JSON.stringify({"cash":3100,"completed":[2,4],"vehicle":1,"odometer":8.0}))!=OK:return false
	var classic=preload("res://main.tscn").instantiate()
	root.add_child(classic)
	classic.set_physics_process(false)
	classic._resume()
	classic.car.speed=5.0
	classic._physics_process(1.0/60.0)
	ok=ok and classic.career.completed==[2,4] and classic.career.cash==3100 and classic.career.odometer>8.0
	await retire(classic)
	return ok

func retire(game: Node) -> void:
	game.car.stop_audio()
	await create_timer(0.18).timeout
	game.queue_free()
	await process_frame
