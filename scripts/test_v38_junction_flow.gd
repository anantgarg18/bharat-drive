extends SceneTree

const Atlas=preload("res://scripts/atlas_data.gd")
const Traffic=preload("res://scripts/atlas_traffic.gd")
const Signals=preload("res://scripts/atlas_signals.gd")
const STEP:=1.0/30.0
const FRAMES:=9000
# Stable projected coordinates of two existing NCR junctions and their approaches.
const SIGNAL: Array[Vector2]=[Vector2(8227.73,-5490.84),Vector2(8269.85,-5627.63),Vector2(8286.59,-5476.25),Vector2(8179.44,-5394.52)]
const MERGE: Array[Vector2]=[Vector2(-2830.76,-635.65),Vector2(-2883.32,-573.99),Vector2(-2870.78,-664.59),Vector2(-2767.54,-710.79)]
const SLOTS: Array[int]=[0,9,1,3]

class Player extends Node3D:
	var model:=1

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var atlas:=Atlas.new()
	if not atlas.load_map():
		push_error("The junction fixture requires the complete NCR atlas")
		quit(1)
		return
	var player:=Player.new()
	root.add_child(player)
	var traffic:=Traffic.new()
	traffic.atlas=atlas
	traffic.player=player
	root.add_child(traffic)
	traffic.set_density(10)
	traffic.detail_budget=0
	var signal_ok:=scenario(traffic,SIGNAL,true)
	var merge_ok:=scenario(traffic,MERGE,false)
	traffic.queue_free()
	player.queue_free()
	await process_frame
	quit(0 if signal_ok and merge_ok else 1)

func scenario(traffic: Node, layout: Array[Vector2], signalised: bool) -> bool:
	var label:="signal" if signalised else "merge"
	var atlas: Atlas=traffic.atlas
	var ids: Array[int]=[]
	for point in layout:
		var id:=atlas.nearest_level_node(point,0.0)
		if id<0 or atlas.graph.get_point_position(id).distance_squared_to(point)>0.03:
			push_error("Mapped %s fixture point missing at %v" % [label,point])
			return false
		ids.append(id)
	if not (atlas.signal_nodes.has(ids[0]) if signalised else atlas.merge_nodes.has(ids[0])):
		push_error("The map did not classify the requested %s fixture" % label)
		return false
	for arm in [ids[1],ids[2]]:
		if not atlas.graph.are_points_connected(arm,ids[0],false) or not atlas.graph.are_points_connected(ids[0],ids[3],false):
			push_error("The mapped %s fixture lost a directed connection" % label)
			return false
	traffic.reset_nearby()
	traffic.rng.seed=319342
	traffic.player.position=Vector3(layout[0].x+42.0,0.05,layout[0].y+39.0)
	traffic.refresh_lanes()
	traffic.signal_time=3.0
	var sent: Array[int]=[0,0]
	var cleared: Array[int]=[0,0]
	var full_stops: Array[int]=[0,0]
	var queue_releases: Array[int]=[0,0]
	var stopped: Array[bool]=[false,false,false,false]
	var dispatch: Array[int]=[0,6,175,192]
	var arrivals: Array[int]=[0,0,0,0]
	var started:=Time.get_ticks_usec()
	for frame in range(FRAMES):
		for index in range(SLOTS.size()):
			var slot:=SLOTS[index]
			var arm:=index%2
			if frame>=dispatch[index] and not traffic.cars[slot].visible:
				var source:=ids[arm+1]
				var r: Dictionary=traffic.records[slot]
				var approach:=layout[0]-layout[arm+1]
				var progress: float=approach.length()-31.0-traffic.rng.randf_range(0.0,4.0)
				var offset: float=traffic.lane_offset(layout[arm+1],layout[0])
				var source_pose: Vector2=layout[arm+1]+approach.normalized()*progress+Vector2(approach.y,-approach.x).normalized()*offset
				if not traffic.spawn_clear(slot,Vector3(source_pose.x,0.05,source_pose.y)):continue
				r["a"]=source
				r["b"]=ids[0]
				r["progress"]=progress
				r["speed"]=5.0
				r["target_speed"]=traffic.rng.randf_range(8.0,11.0)
				r["offset"]=offset
				r["plan_a"]=source
				r["plan_b"]=ids[0]
				r["next"]=ids[3]
				r["edge_length"]=approach.length()
				r["corner_speed"]=Traffic.turn_speed(approach,layout[3]-layout[0],r["size"].z)
				r["incarnation"]=int(r.get("incarnation",0))+1
				r["blocked_seconds"]=0.0
				traffic.cars[slot].visible=true
				traffic.cars[slot].collision_layer=4
				traffic.place(slot)
				arrivals[index]=frame
				stopped[index]=false
				sent[arm]+=1
		# Fixed arrivals make the five-minute replay independent of ambient spawns.
		traffic.respawn_timer=0.0
		traffic.tick(STEP)
		for index in range(SLOTS.size()):
			var slot:=SLOTS[index]
			if not traffic.cars[slot].visible:continue
			if traffic.overlaps_traffic(slot):
				push_error("%s fixture overlapped at %.2f seconds" % [label,frame*STEP])
				return false
			var r: Dictionary=traffic.records[slot]
			var arm:=index%2
			var approach:=layout[0]-layout[arm+1]
			if int(r["b"])==ids[0] and float(r["speed"])<0.1 and not stopped[index]:
				stopped[index]=true
				full_stops[arm]+=1
			var phase:=Signals.lamp(Signals.approach_axis(approach),traffic.signal_time)
			if signalised and phase==Signals.Lamp.RED and int(r["b"])==ids[0] and float(r["speed"])<0.1:
				if Signals.stop_remaining(approach.length(),r["progress"],r["size"].z)<-0.05:
					push_error("A waiting vehicle stopped inside the red junction")
					return false
			if int(r["a"])==ids[0] and Vector2(traffic.cars[slot].position.x,traffic.cars[slot].position.z).distance_to(layout[0])>=22.0:
				cleared[arm]+=1
				if stopped[index]:queue_releases[arm]+=1
				traffic.cars[slot].visible=false
				traffic.cars[slot].collision_layer=0
				r["a"]=-1
				dispatch[index]=frame+traffic.rng.randi_range(40,90)
			elif frame-arrivals[index]>1320:
				print("STARVATION phase ",traffic.signal_time," owners ",traffic.junction_owners," sent ",sent," cleared ",cleared)
				for j in SLOTS:
					var pose: Vector3=traffic.cars[j].position
					var rec: Dictionary=traffic.records[j]
					print("slot ",j," pos ",pose," edge ",rec["a"]," -> ",rec["b"]," p ",rec["progress"]," speed ",rec["speed"])
				push_error("%s fixture starved approach %d for 44 seconds" % [label,arm])
				return false
	var ms:=float(Time.get_ticks_usec()-started)/1000.0
	print("JUNCTION ",label," 300 s at 30 Hz | sent ",sent," | cleared ",cleared," | full yield stops ",full_stops," | queue releases ",queue_releases," | wall time %.1f ms" % ms)
	if queue_releases[0]+queue_releases[1]<20 or mini(queue_releases[0],queue_releases[1])<5:
		push_error("%s fixture did not release both queues often enough" % label)
		return false
	return true
