extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
const Driver = preload("res://scripts/driver.gd")
const Traffic = preload("res://scripts/atlas_traffic.gd")
const World = preload("res://scripts/atlas_world.gd")

func _initialize() -> void:
	call_deferred("run_test")

func require_case(condition: bool, message: String) -> bool:
	if condition:return true
	push_error(message)
	quit(1)
	return false

func run_test() -> void:
	if not require_case(check_negative_support(),"Unsupported below-grade poses snapped to the surface"):return
	var atlas = Atlas.new()
	if not require_case(atlas.load_map() and atlas.grades.segments.size()>10,"Pilot flyover must load its complete chain"):return
	var grades = atlas.grades
	var first: Array=grades.segments.front()
	var last: Array=grades.segments.back()
	var deck: Array=[]
	var ramp: Array=[]
	for segment in grades.segments:
		var span: float=segment[0].distance_to(segment[1])
		if not require_case(absf(segment[4]-segment[3])/span<0.10,"Ramp slope exceeds 10 percent"):return
		if segment[3]==6.0 and segment[4]==6.0:deck=segment
		if segment[3]>0.5 and segment[4]-segment[3]>0.5 and span>15.0:ramp=segment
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

	if not require_case(not ramp.is_empty(),"Missing collision test ramp"):return
	if not require_case(check_headlight_alignment(driver,ramp),"Headlight beam did not follow the road in cockpit view"):return
	if not await check_ramp_impacts(driver,grades,ramp):return
	if not check_underpass(atlas,driver):return
	if not await check_tunnel_geometry(atlas,driver):return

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
	var portal: Array=grades.TUNNEL_PORTALS[0]
	var tunnel_start:=atlas.nearest_level_node(portal[1],-6.0)
	var tunnel_links: PackedInt64Array=atlas.graph.get_point_connections(tunnel_start)
	if not require_case(not tunnel_links.is_empty(),"Tunnel traffic has no outgoing link"):return
	traffic.records[0]["a"]=tunnel_start
	traffic.records[0]["b"]=tunnel_links[0]
	traffic.records[0]["progress"]=3.0
	traffic.place(0)
	if not require_case(traffic.cars[0].position.y<-5.9,"Tunnel traffic stayed at surface level"):return
	traffic.cars[0].visible=true
	var below: Vector3=traffic.cars[0].position
	var above:=Vector3(below.x,0.05,below.z)
	if not require_case(traffic.spawn_clear(1,above) and not traffic.spawn_clear(1,below),
		"Spawn clearance confused surface and tunnel vehicles"):return
	if not require_case(not traffic.rectangles_overlap(Vector3(0,0,0),0.0,Vector3(2,2,4),Vector3(0,6,0),0.0,Vector3(2,2,4)),"Traffic overlap ignored height"):return
	driver.stop_audio()
	await create_timer(0.15).timeout
	traffic.queue_free()
	driver.queue_free()
	await process_frame
	print("PASS: three flyovers, two Sikandarpur carriageways, level-aware GPS, swept support and ramp impacts")
	quit()


func drive_corridor(driver, segments: Array, name: String) -> bool:
	var start: Vector2=segments.front()[0]
	var endpoint: Vector2=segments.back()[1]
	driver.position=Vector3(start.x,0.05,start.y)
	var peak:=0.0
	var trough:=0.0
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
			trough=minf(trough,driver.position.y)
		if not require_case(reached and absf(driver.position.y-0.05-segment[4])<0.10,"Ramp support lost: "+name):return false
	var reached_extreme:=trough<-5.9 if name.begins_with("Sikandarpur") else peak>6.0
	return require_case(reached_extreme and driver.position.distance_to(Vector3(endpoint.x,0.05,endpoint.y))<0.15,"Incomplete ground-to-ground traversal: "+name)

func check_ramp_impacts(driver, grades, ramp: Array) -> bool:
	var a: Vector2=ramp[0]
	var b: Vector2=ramp[1]
	var direction:=a.direction_to(b)
	var yaw:=atan2(-direction.x,-direction.y)
	var start:=a.lerp(b,0.2)
	var stop:=start+direction*7.5
	var stop_fraction:=a.distance_to(stop)/a.distance_to(b)
	var wall:=StaticBody3D.new()
	var collision:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(8.0,4.0,0.2)
	collision.shape=box
	wall.add_child(collision)
	root.add_child(wall)
	wall.position=Vector3(stop.x,lerpf(ramp[3],ramp[4],stop_fraction)+2.0,stop.y)
	wall.rotation.y=yaw
	for test in [[8.0,0.0],[28.0,0.15]]:
		driver.position=Vector3(start.x,lerpf(ramp[3],ramp[4],0.2)+0.05,start.y)
		driver.rotation.y=yaw+test[1]
		driver.speed=test[0]
		driver.collision_events=0
		await physics_frame
		for tick in range(120):
			driver.drive(1.0/60.0,false,false,false,false)
			var point:=Vector2(driver.position.x,driver.position.z)
			var expected: float=grades.sample(point,driver.position.y-0.05,0.35)
			if not require_case(is_finite(expected) and absf(expected+0.05-driver.position.y)<0.025,
				"Impact fixture lost ramp support"):return false
			if driver.collision_events>0:break
		var endpoint:=Vector2(driver.position.x,driver.position.z)
		if not require_case(driver.collision_events>0 and driver.speed==0.0 and (endpoint-stop).dot(direction)<0.0,
			"Ramp impact %s events %d speed %.2f remaining %.2f" % [test,driver.collision_events,driver.speed,(stop-endpoint).dot(direction)]):return false
	wall.queue_free()
	await physics_frame
	return true

func check_negative_support() -> bool:
	var fixture := preload("res://scripts/road_grades.gd").new()
	var footprint := Rect2(-5.0,-2.0,30.0,4.0)
	fixture.bounds=footprint
	fixture.corridor_bounds["test tunnel"]=footprint
	fixture.corridors["test tunnel"]=[[Vector2.ZERO,Vector2(20.0,0.0),1.5,-5.0,-5.0]]
	return (fixture.sample(Vector2(10.0,0.0),-5.0,0.3)==-5.0
		and fixture.sample(Vector2(10.0,0.0),0.0,0.3)==0.0
		and is_nan(fixture.sample(Vector2(10.0,3.0),-5.0,0.3)))


func check_underpass(atlas,driver) -> bool:
	var grades=atlas.grades
	if not require_case(grades.tunnel_segments.size()>48 and grades.portal_cuts.size()==12,"Both mapped tunnels and all four portal ramps must load"):return false
	for portal in grades.TUNNEL_PORTALS:
		var chain: Array=grades.corridors[grades.UNDERPASS+str(portal[0])]
		if not drive_corridor(driver,chain,grades.UNDERPASS):return false
		var segment: Array=chain[chain.size()/2]
		var below: Vector2=(segment[0]+segment[1])*0.5
		if not require_case(grades.sample(below,0.0,0.3)==0.0 and grades.sample(below,-6.0,0.3)==-6.0,
			"Surface and covered roadway must retain independent support"):return false
		var underground: Dictionary=atlas.road_spawn(below,130.0,false,-6.0)
		var surface: Dictionary=atlas.road_spawn(below,130.0,false,0.0)
		if not require_case(not underground.is_empty() and float(underground["height"])==-6.0
			and (surface.is_empty() or absf(float(surface["height"]))<1.75),
			"Road recovery moved the vehicle to a different level"):return false
		var route: PackedVector2Array=atlas.route(below,portal[3],-6.0,0.0)
		if not require_case(atlas.nearest_level_node(Vector2(8500,-4500),-6.0)==-1,
			"GPS substituted the surface for a nonexistent underground destination"):return false
		if not require_case(route.size()>4 and grades.heights.get(route[0],0.0)==-6.0,
			"GPS snapped off the tunnel"):return false
	return true


func check_tunnel_geometry(atlas,driver) -> bool:
	var world:=World.new()
	world.atlas=atlas
	root.add_child(world)
	var grades=atlas.grades
	var portal: Array=grades.TUNNEL_PORTALS[0]
	var chain: Array=grades.corridors[grades.UNDERPASS+str(portal[0])]
	var segment: Array=chain[chain.size()/2]
	var point: Vector2=(segment[0]+segment[1])*0.5
	var wall_normal: Vector2=(segment[1]-segment[0]).normalized().orthogonal()
	world.update_around(Vector3(point.x,-5.95,point.y),true)
	if not require_case(world.night_lights.size()==2 and world.night_lights[0].visible and not world.night_lights[0].shadow_enabled,
		"Balanced tunnel lighting exceeded its pool or stayed dark in daytime"):return false
	world.quality_level=0
	world.refresh_night_lights(Vector3(point.x,-5.95,point.y))
	if not require_case(not world.night_lights[0].visible and not world.night_lights[1].visible,
		"Smooth tunnel lighting spent dynamic-light budget"):return false
	await physics_frame
	var space:=world.get_world_3d().direct_space_state
	var center:=Vector3(point.x,-4.0,point.y)
	var ceiling:=space.intersect_ray(PhysicsRayQueryParameters3D.create(center,center+Vector3.UP*5.0,1))
	var wall:=space.intersect_ray(PhysicsRayQueryParameters3D.create(center,center+Vector3(wall_normal.x,0.0,wall_normal.y)*6.5,1))
	var ceiling_y: float=ceiling.get("position",Vector3.ZERO).y
	var geometry_ok:=ceiling_y>=-0.45 and ceiling_y<=-0.25 and not wall.is_empty()
	driver.position=Vector3(point.x,-5.95,point.y)
	driver.rotation.y=atan2(-wall_normal.x,-wall_normal.y)
	driver.speed=17.0
	driver.collision_events=0
	await physics_frame
	for tick in range(30):
		driver.drive(1.0/60.0,false,false,false,false)
		if driver.collision_events>0:break
	var impact_ok: bool=driver.collision_events>0 and absf(driver.position.y+5.95)<0.01 and driver.speed==0.0
	world.queue_free()
	await process_frame
	return require_case(geometry_ok and impact_ok,
		"Streamed tunnel clearance or collision containment failed")


func check_headlight_alignment(driver,ramp: Array) -> bool:
	var a: Vector2=ramp[0]
	var b: Vector2=ramp[1]
	var start:=a.lerp(b,0.2)
	var direction:=a.direction_to(b)
	driver.teleport(start,atan2(-direction.x,-direction.y),lerpf(ramp[3],ramp[4],0.2))
	driver.speed=12.0
	driver.set_headlights(true)
	driver.set_cockpit(true)
	for tick in range(12):
		driver.drive(1.0/60.0,false,false,false,false)
	var aligned: bool=driver.lights[0].is_visible_in_tree() and driver.headlight_mount.rotation.x>0.015
	driver.set_cockpit(false)
	driver.set_headlights(false)
	return aligned
