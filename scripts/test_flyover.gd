extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
const Driver = preload("res://scripts/driver.gd")
const Traffic = preload("res://scripts/atlas_traffic.gd")

func _initialize() -> void:
	call_deferred("run_test")

func require_case(condition: bool, message: String) -> bool:
	if condition:return true
	push_error(message)
	quit(1)
	return false

func run_test() -> void:
	var atlas = Atlas.new()
	if not require_case(atlas.load_map() and atlas.grades.segments.size()>10,"Pilot flyover must load its complete chain"):return
	var grades = atlas.grades
	var first: Array=grades.segments.front()
	var last: Array=grades.segments.back()
	var deck: Array=[]
	for segment in grades.segments:
		var span: float=segment[0].distance_to(segment[1])
		if not require_case(absf(segment[4]-segment[3])/span<0.10,"Ramp slope exceeds 10 percent"):return
		if segment[3]==6.0 and segment[4]==6.0:deck=segment
	if not require_case(first[3]==0.0 and last[4]==0.0 and not deck.is_empty(),"Both approaches must meet ground and reach the deck"):return
	var deck_center: Vector2=(deck[0]+deck[1])*0.5
	if not require_case(grades.sample(deck_center,0.0,0.3)==0.0 and grades.sample(deck_center,6.0,0.3)==6.0,"Crossing traffic snapped to the wrong level"):return
	var from: Vector2=first[0]
	var to: Vector2=last[1]
	var route: PackedVector2Array=atlas.route(from,to)
	if not require_case(route.size()>6,"The directed flyover is disconnected from navigation"):return
	var driver=Driver.new()
	root.add_child(driver)
	driver.road_support=grades.sample
	driver.world_limit=20000.0
	await create_timer(0.1).timeout
	for name in grades.CORRIDORS:
		if not require_case(grades.corridors.has(name),"Missing authorised flyover: "+name):return
		if not drive_corridor(driver,grades.corridors[name],name):return

	driver.position=Vector3(deck_center.x,6.05,deck_center.y)
	var across: Vector2=(deck[1]-deck[0]).orthogonal().normalized()
	driver.rotation.y=atan2(-across.x,-across.y)
	for i in range(100):
		driver.speed=16.0
		driver.drive(1.0/60.0,true,false,false,false)
	if not require_case(is_equal_approx(driver.position.y,6.05) and driver.speed==0.0,"Support edge did not stop a vehicle leaving the deck"):return
	var traffic=Traffic.new()
	traffic.atlas=atlas
	traffic.player=driver
	root.add_child(traffic)
	var start_id:=atlas.nearest_level_node(deck[0],6.0)
	var links: PackedInt64Array=atlas.graph.get_point_connections(start_id)
	if not require_case(not links.is_empty(),"Deck traffic has no outgoing link"):return
	traffic.records[0]["a"]=start_id
	traffic.records[0]["b"]=links[0]
	traffic.records[0]["progress"]=0.0
	traffic.place(0)
	if not require_case(traffic.cars[0].position.y>5.0,"Traffic spawned underneath the deck"):return
	if not require_case(not traffic.rectangles_overlap(Vector3(0,0,0),0.0,Vector3(2,2,4),Vector3(0,6,0),0.0,Vector3(2,2,4)),"Traffic overlap ignored height"):return
	driver.stop_audio()
	await create_timer(0.15).timeout
	traffic.queue_free()
	driver.queue_free()
	await process_frame
	print("PASS: three NCR flyovers, level-aware routing, swept support and elevated traffic")
	quit()


func drive_corridor(driver, segments: Array, name: String) -> bool:
	var start: Vector2=segments.front()[0]
	var endpoint: Vector2=segments.back()[1]
	driver.position=Vector3(start.x,0.05,start.y)
	var peak:=0.0
	for segment in segments:
		var destination: Vector2=segment[1]
		var span: float=segment[0].distance_to(destination)
		if not require_case(absf(segment[4]-segment[3])/span<0.10,"Unsafe grade: "+name):return false
		var reached := false
		for i in range(500):
			var offset:=destination-Vector2(driver.position.x,driver.position.z)
			if offset.length()<0.06:
				reached=true
				break
			driver.rotation.y=atan2(-offset.x,-offset.y)
			driver.speed=minf(10.0,offset.length()*60.0)
			driver.drive(1.0/60.0,false,false,false,false)
			peak=maxf(peak,driver.position.y)
		if not require_case(reached and absf(driver.position.y-0.05-segment[4])<0.10,"Ramp support lost: "+name):return false
	return require_case(peak>6.0 and driver.position.distance_to(Vector3(endpoint.x,0.05,endpoint.y))<0.15,"Incomplete ground-to-ground traversal: "+name)
