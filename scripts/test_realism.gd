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
	game.screen.wheel_opacity=2
	game.screen.accelerator_opacity=1
	game.screen.brake_opacity=0
	game.screen.save_controls()
	game.screen.wheel_opacity=0
	game.screen.accelerator_opacity=0
	game.screen.brake_opacity=2
	game.screen.load_controls()
	if [game.screen.wheel_opacity,game.screen.accelerator_opacity,game.screen.brake_opacity]!=[2,1,0]:
		push_error("Independent control opacity did not survive settings reload")
		quit(1)
		return
	game.screen.wheel_opacity=0
	game.screen.accelerator_opacity=0
	var spawn: Dictionary=game.atlas.road_spawn(Vector2(game.car.position.x,game.car.position.z),180.0)
	if float(spawn["width"])<3.6:
		push_error("Road spawn did not find a suitable segment")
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
	game.screen.close_panel()
	game.screen.use_wheel=true
	game.screen.right_wheel=false
	game.screen.steering_response=1
	game.screen.layout()
	var wheel: Rect2=game.screen.buttons["wheel"]
	var center:=wheel.get_center()
	game.screen.touch(7,center+Vector2(0,-80))
	game.screen.drag(7,center+Vector2(80,0))
	if absf(game.screen.analog_steer)<0.5:
		push_error("Wheel rotation input failed")
		quit(1)
		return
	var pedal: Rect2=game.screen.buttons["gas"]
	game.screen.touch(8,pedal.get_center())
	if not game.screen.held("gas"):
		push_error("Simultaneous accelerator input failed")
		quit(1)
		return
	game.screen.release(7)
	game.screen.release(8)
	if game.screen.analog_steer!=0.0 or game.screen.held("gas"):
		quit(1)
		return
	game.screen.right_wheel=true
	game.screen.layout()
	var mirrored: Rect2=game.screen.buttons["wheel"]
	if mirrored.position.x<=wheel.position.x:
		push_error("Mirrored steering failed")
		quit(1)
		return
	game.screen.right_wheel=false
	game.screen.layout()
	game.screen.open_pause()
	if not game.screen.panel_open:
		quit(1)
		return
	game.screen.open_settings()
	game.screen.open_garage()
	await process_frame
	game.screen.close_panel()
	print("PASS: game-style wheel, simultaneous pedal and garage UI")
	game.car.set_indicator(3)
	if game.car.indicator_mode!=3 or game.car.signal_lamps.size()!=4:
		quit(1)
		return
	game.car.update_lamps(0.1,true)
	if (game.car.stop_lamps[0].material_override as StandardMaterial3D).emission_energy_multiplier<1.0:
		quit(1)
		return
	game.car.parking_brake=true
	game.car.speed=0.0
	game.car.drive(0.1,true,false,false,false)
	if absf(game.car.speed)>0.01:
		push_error("Parking brake failed")
		quit(1)
		return
	game.car.parking_brake=false
	game.car.transmission.automatic=true
	game.car.transmission.reverse_selected=false
	game.car.transmission.explicit_direction=true
	if not game.car.transmission.select_direction(0.0):
		quit(1)
		return
	var reverse_speed: float=game.car.transmission.step(0.0,0.2,true,false)
	if reverse_speed>=0.0 or game.car.transmission.select_direction(4.0):
		quit(1)
		return
	game.car.transmission.select_direction(0.0)
	if game.car.transmission.step(0.0,0.2,false,true)!=0.0:
		quit(1)
		return
	game.car.transmission.explicit_direction=false
	game.engine_volume=1
	game.horn_volume=2
	game.apply_audio_settings()
	game.car.honk()
	if game.car.horn_audio.playing or not is_equal_approx(game.car.sound_gain,0.45):
		push_error("Independent NCR audio gain failed")
		quit(1)
		return
	game.save_profile()
	var audio_profile:=ConfigFile.new()
	if audio_profile.load(game.PROFILE)!=OK or audio_profile.get_value("drive","engine_volume")!=1 or audio_profile.get_value("drive","horn_volume")!=2:
		push_error("NCR audio choices did not persist")
		quit(1)
		return
	game.engine_volume=0
	game.horn_volume=0
	game.apply_audio_settings()
	if not FileAccess.file_exists(game.PROFILE):
		quit(1)
		return
	game.camera_mode=1
	game.update_camera(1.0)
	if not is_instance_valid(game.mirror_camera) or game.mirror.render_target_update_mode!=SubViewport.UPDATE_ALWAYS:
		quit(1)
		return
	game.camera_mode=0
	game.update_camera(1.0)
	if game.mirror.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
		quit(1)
		return
	print("PASS: signals, parking brake, cockpit mirror lifecycle")
	game.traffic.tick(0.6)
	if game.traffic.cars.size()!=24:
		quit(1)
		return
	for i in range(4):game.cycle_weather()
	for i in range(4):game.toggle_camera()
	game.toggle_photo()
	game.orbit_photo(0.3)
	game.toggle_photo()
	if game.world.facade_count<1 or game.world.road_join_count<1:
		push_error("Missing façade or junction geometry")
		quit(1)
		return
	if game.world.facade_shaders.size()!=7 or game.world.collision_face_count<1:
		push_error("Missing shader facade or footprint collision geometry")
		quit(1)
		return
	print("PASS: facade shaders and footprint collision ",game.world.collision_face_count," triangles; elevated rail segments ",game.atlas.data.get("stats",{}).get("elevated_rail_segments",0))
	print("PASS: edge-aligned facades and road joins ",game.world.facade_count," / ",game.world.road_join_count)
	print("PASS: real footprint rendering and atlas scene, ",game.world.rendered_buildings," buildings in loaded chunks")
	print("ASSET CHECK: tree=",game.world.tree_parts.size()," lamp=",game.world.lamp_parts.size()," shop=",game.world.shop_parts.size()," cart=",game.world.cart_parts.size()," car=",ResourceLoader.exists("res://assets/realism/CarConcept.glb"))
	var Art=preload("res://scripts/vehicle_art.gd")
	for model in [2,8,11]:
		var model_root:=Node3D.new()
		root.add_child(model_root)
		var wheels: Array[Node3D]=Art.fleet(model_root,model,Color("3e6278"),false)
		var exterior:=model_root.get_child(0) as MeshInstance3D
		var imported: Node3D=Art.CITY_SHELLS[model].instantiate()
		var part_count:=imported.get_child_count()
		imported.free()
		if part_count<2 or exterior==null or exterior.mesh.get_surface_count()!=6 or wheels.size()!=4:
			push_error("Original city vehicle import or batching failed for model "+str(model))
			quit(1)
			return
		var triangles:=0
		for surface in range(exterior.mesh.get_surface_count()):
			var index_count:int=exterior.mesh.surface_get_array_index_len(surface)
			var vertex_count:int=exterior.mesh.surface_get_array_len(surface)
			triangles+=floori((index_count if index_count>0 else vertex_count)/3.0)
		if triangles>1300 or triangles<350 or not wheels[0].has_meta("radius"):
			push_error("City model %d had %d exterior triangles and animated wheels=%s" % [model,triangles,wheels[0].has_meta("radius")])
			quit(1)
			return
		print("PASS: original city model ",model,", ",triangles," exterior triangles")
		model_root.queue_free()
	game.car.select_vehicle(2,0)
	game.car.speed=12.0
	game.car.set_smooth_exterior(true)
	if not game.car.shell.has_node("CompactFleetExterior") or game.car.speed!=12.0:
		push_error("Smooth sedan swap failed or interrupted the player vehicle")
		quit(1)
		return
	game.car.set_smooth_exterior(false)
	if not game.car.shell.has_node("ImportedDailyVehicle") or game.car.speed!=12.0:
		push_error("Restoring the detailed sedan interrupted the player vehicle")
		quit(1)
		return
	game.car.select_vehicle(0,0)
	for module in [game.world.delhi_entry_parts,game.world.gurugram_entry_parts]:
		if module.size()!=1:
			push_error("A district entrance was not imported as a single batchable mesh")
			quit(1)
			return
		var mesh: Mesh=module[0][0]
		if mesh.get_surface_count()!=2 or mesh.get_faces().size()>840:
			push_error("District entrance exceeded its geometry budget")
			quit(1)
			return
	print("PASS: original district entrances, one mesh and two materials each")
	var imported_count:=0
	for index in [0,15,21]:
		var path: String=preload("res://scripts/vehicle_art.gd").external_car_path(index)
		if not ResourceLoader.exists(path):
			push_error("Required new car missing: "+path)
			quit(1)
			return
		var model_root:=Node3D.new()
		root.add_child(model_root)
		var wheels: Array[Node3D]=preload("res://scripts/vehicle_art.gd").fleet(model_root,index,Color("3e6278"))
		if not model_root.has_node("ImportedCollectVehicle") or wheels.size()!=4:
			push_error("Imported vehicle fell back to old procedural asset")
			quit(1)
			return
		for rim_pivot in wheels:
			if rim_pivot.get_child_count()<2 or not rim_pivot.has_meta("radius"):
				push_error("Incomplete rim_pivot rig")
				quit(1)
				return
			var before:=rim_pivot.rotation.x
			preload("res://scripts/vehicle_art.gd").animate_wheel(rim_pivot,10.0,0.05,0.25)
			if is_equal_approx(before,rim_pivot.rotation.x):
				push_error("Wheel did not rotate")
				quit(1)
				return
			if bool(rim_pivot.get_meta("front")) and not is_equal_approx((rim_pivot.get_parent() as Node3D).rotation.y,0.25):
				push_error("Front rim_pivot steering did not respond")
				quit(1)
				return
		imported_count+=1
		model_root.queue_free()
	print("PASS: three imported Collect Cars ",imported_count)
	if not game.environment.sky.sky_material is ShaderMaterial or int(game.atlas.data.get("stats",{}).get("street_nodes",0))<1:
		push_error("Sky shader or mapped street data missing")
		quit(1)
		return
	if game.pedestrians.people.size()!=32:
		push_error("Pedestrian pool missing")
		quit(1)
		return
	for i in range(12):game.pedestrians.tick(0.6)
	if game.pedestrians.spawned<1:
		push_error("No valid simulated sidewalk paths")
		quit(1)
		return
	var wall:=StaticBody3D.new()
	wall.collision_layer=8
	var block:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(4,4,0.5)
	block.shape=box
	wall.add_child(block)
	root.add_child(wall)
	wall.position=Vector3(0,100,2)
	await physics_frame
	await physics_frame
	var clipped: Vector3=game.camera_clearance(Vector3(0,100,0),Vector3(0,100,5))
	if clipped.z>=2.0:
		push_error("Camera obstruction test failed")
		quit(1)
		return
	wall.queue_free()
	if not is_instance_valid(game.car.contact_shadow) or not game.world.ground.material_override is ShaderMaterial:
		push_error("Contact shadow or ground material missing")
		quit(1)
		return
	print("PASS: camera-only vegetation mask and surface materials")
	print("PASS: camera obstruction avoidance")
	# Isolated physical collision, without moving the saved player or world stream.
	var driver:=preload("res://scripts/driver.gd").new()
	root.add_child(driver)
	driver.position=Vector3(1200.0,0.05,1200.0)
	driver.world_limit=30000.0
	driver.rotation.y=0.0
	var collider_body:=StaticBody3D.new()
	collider_body.collision_layer=4
	var collision_node:=CollisionShape3D.new()
	var collision_box:=BoxShape3D.new()
	collision_box.size=Vector3(4,2,1)
	collision_node.shape=collision_box
	collider_body.add_child(collision_node)
	root.add_child(collider_body)
	collider_body.position=Vector3(1200.0,0.8,1196.0)
	driver.force_update_transform()
	collider_body.force_update_transform()
	await physics_frame
	await physics_frame
	driver.speed=15.0
	var before_events: int=driver.collision_events
	for i in range(30):
		await physics_frame
		driver.drive(1.0/60.0,true,false,false,false)
	print("COLLISION TEST final=",driver.position," hits=",driver.collision_events-before_events," speed=",driver.speed)
	if absf(driver.position.y-0.05)>0.001 or driver.collision_events<=before_events or driver.position.z<1196.6:
		push_error("Planar collision regression")
		quit(1)
		return
	collider_body.queue_free()
	await physics_frame
	await physics_frame
	driver.transmission.explicit_direction=true
	driver.transmission.reverse_selected=true
	var stopped_z:=driver.position.z
	for i in range(45):
		await physics_frame
		driver.drive(1.0/60.0,true,false,false,false)
	if driver.position.z<=stopped_z+0.4 or absf(driver.position.y-0.05)>0.001:
		push_error("Reverse recovery failed after impact")
		quit(1)
		return
	print("PASS: reverse recovery after collision")
	driver.queue_free()
	var nav:=preload("res://scripts/atlas_route_map.gd").new()
	nav.game=game
	root.add_child(nav)
	nav.size=Vector2(800,400)
	var old_yaw: float=game.car.rotation.y
	game.car.rotation.y=PI*0.5
	if nav.vehicle_heading().distance_to(Vector2(-1,0))>0.01:
		push_error("Map heading incorrect")
		quit(1)
		return
	game.car.rotation.y=old_yaw
	var initial_span: float=nav.span
	nav.zoom(0.5)
	if nav.span>=initial_span:
		quit(1)
		return
	nav.recenter()
	nav.pan(Vector2(20,0))
	if nav.follow:
		quit(1)
		return
	var crossing: PackedVector2Array=nav.clip_rect(Vector2(-900,0),Vector2(900,0),Vector2(400,200))
	if crossing.size()!=2 or crossing[0].distance_to(Vector2(-400,0))>0.01 or crossing[1].distance_to(Vector2(400,0))>0.01:
		push_error("Map crossing segment clipped incorrectly")
		quit(1)
		return
	if not nav.clip_rect(Vector2(-900,250),Vector2(900,250),Vector2(400,200)).is_empty():
		push_error("Offscreen road retained")
		quit(1)
		return
	print("PASS: map viewport segment clipping")
	for viewport in [Vector2(800,400),Vector2(400,800),Vector2(500,500)]:
		var extent:=Vector2(1600,2000)
		var fitting: float=nav.fit_span(extent,viewport)
		var scale_value: float=minf(viewport.x,viewport.y)*0.5/fitting
		if extent.x*scale_value>viewport.x or extent.y*scale_value>viewport.y:
			push_error("Route fit clips on narrow screen")
			quit(1)
			return
	var original_span: float=nav.span
	nav.zoom(NAN)
	nav.zoom(-1.0)
	if nav.span!=original_span:
		push_error("Invalid zoom accepted")
		quit(1)
		return
	print("PASS: route fit aspect ratios and invalid zoom guard")
	nav.queue_free()
	game.screen.large_controls=true
	game.screen.layout()
	var gas_rect: Rect2=game.screen.buttons["gas"]
	var brake_rect: Rect2=game.screen.buttons["brake"]
	if gas_rect.size.x<115.0 or gas_rect.intersects(brake_rect):
		push_error("Large pedal layout regression")
		quit(1)
		return
	if not game.traffic.rectangles_overlap(Vector3.ZERO,0.0,Vector3(2,1,4),Vector3(0,0,2),0.0,Vector3(2,1,4)):
		push_error("Traffic overlap regression")
		quit(1)
		return
	print("PASS: planar collisions, accurate heading, map zoom and large pedals")
	var daily_count:=0
	for index in [2,11,22,13,16,18]:
		var source: String=preload("res://scripts/vehicle_art.gd").daily_car_path(index)
		if not ResourceLoader.exists(source):
			print("DAILY MODEL NOT AVAILABLE ",index)
			continue
		var vehicle:=Node3D.new()
		root.add_child(vehicle)
		var wheel_nodes: Array[Node3D]=preload("res://scripts/vehicle_art.gd").fleet(vehicle,index,Color("5c7784"))
		if vehicle.has_node("ImportedDailyVehicle") and wheel_nodes.size()==4:
			for pivot in wheel_nodes:
				var before:=pivot.rotation.x
				preload("res://scripts/vehicle_art.gd").animate_wheel(pivot,12.0,0.05,0.22)
				if is_equal_approx(before,pivot.rotation.x):
					push_error("Daily wheel did not spin")
					quit(1)
					return
				if bool(pivot.get_meta("front",false)) and not is_equal_approx((pivot.get_parent() as Node3D).rotation.y,0.22):
					push_error("Daily front wheel did not steer")
					quit(1)
					return
			daily_count+=1
		else:print("DAILY MODEL RIG FALLBACK ",index)
		vehicle.queue_free()
	if daily_count!=6:
		push_error("Not all daily car imports passed")
		quit(1)
		return
	print("DAILY MODEL VALIDATION ",daily_count,"/6")
	game.traffic.reset_nearby()
	for i in range(3):game.traffic.tick(0.6)
	if game.traffic.populated<1 or game.traffic.detailed_count!=3:
		push_error("Street traffic population or detailed models missing")
		quit(1)
		return
	if game.traffic.proxy_count!=24 or game.traffic.visible_detail_count>game.traffic.detail_budget:
		push_error("Traffic detail budget regression")
		quit(1)
		return
	for record in game.traffic.records:
		if record["proxy"].mesh.get_surface_count()>6:
			push_error("Proxy exceeded six material surfaces")
			quit(1)
			return
	print("PASS: 24 traffic proxies and near-detail budget")
	game.traffic.max_step_metres=0.0
	for i in range(60):game.traffic.tick(1.0/60.0)
	if game.traffic.max_step_metres>0.30:
		push_error("Traffic movement exceeded physical step limit")
		quit(1)
		return
	print("PASS: bounded traffic travel ",game.traffic.max_step_metres," metres")
	if game.world.balcony_parts.is_empty() or game.world.cage_parts.is_empty() or game.world.service_parts.is_empty():
		push_error("Authored facade asset unavailable")
		quit(1)
		return
	print("PASS: authored facade assets ",game.world.module_count)
	if game.world.road_surface_class("concrete")!=1 or game.world.road_surface_class("gravel")!=2 or game.world.road_surface_class("asphalt")!=0:
		push_error("Road surface mapping failed")
		quit(1)
		return
	var summary: Dictionary=game.summarize_frames(PackedFloat32Array([16.0,16.0,16.0,64.0]))
	if int(summary["hitches"])!=1 or absf(float(summary["p95_ms"])-64.0)>0.01 or absf(float(summary["p99_ms"])-64.0)>0.01:
		push_error("Frame statistics regression")
		quit(1)
		return
	if game.world.stream_count<=0 or game.world.stream_peak_ms<0.0:
		push_error("Streaming statistics missing")
		quit(1)
		return
	var stream_lifetime: float=game.world.stream_peak_ms
	game.start_benchmark(1200.0)
	if game.world.sample_stream_peak_ms!=0.0 or game.world.stream_peak_ms!=stream_lifetime or not "1200" in game.screen.notice:
		push_error("Device benchmark mixed earlier streaming work into a new measurement")
		quit(1)
		return
	var position_before: Vector3=game.car.position
	game.car.position+=Vector3(0,1.0,500.0/216.0)
	game.car.speed=500.0/3.6
	game.car.streaming_limited=true
	game.measure_vehicle_step(position_before,1.0/60.0)
	game.car.position=position_before
	game.car.speed=0.0
	game.car.streaming_limited=false
	if absf(game.benchmark_peak_measured_kmh-500.0)>0.08 or absf(game.benchmark_peak_hud_kmh-500.0)>0.02 or game.benchmark_stream_limit_seconds<=0.0:
		push_error("Device report did not independently measure speed and streaming intervention")
		quit(1)
		return
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._process(1.0)
	if game.benchmark_last_usec!=0 or game.benchmark_elapsed!=0.0:
		push_error("Device benchmark counted an Android suspension as a slow frame")
		quit(1)
		return
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.benchmark_active=false
	print("PASS: 20-minute telemetry starts with fresh streaming stats and pauses clock on suspension")
	if not game.world.tree_low_parts.is_empty():
		if game.world.tree_lod_groups.is_empty():
			push_error("Tree LOD asset loaded but no spatial groups")
			quit(1)
			return
		for cell in game.world.tree_lod_groups:
			if not is_instance_valid(cell) or cell.is_queued_for_deletion():continue
			if cell.get_child(0).visible==cell.get_child(1).visible:
				push_error("Tree LOD renders both levels or neither")
				quit(1)
				return
	var rectangle:=PackedVector2Array([Vector2(0,0),Vector2(12,0),Vector2(12,6),Vector2(0,6)])
	var tagged: Array=[0,0,12,6,5,0,[], "house","",true,"","gabled"]
	if game.world.roof_style(tagged,rectangle)!=1:
		push_error("Tagged roof classification failed")
		quit(1)
		return
	var roof_surface:=SurfaceTool.new()
	roof_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	game.world.build_tagged_roof(roof_surface,rectangle,3.8,5.0,1)
	var roof_mesh:=roof_surface.commit()
	if roof_mesh==null or absf(roof_mesh.get_aabb().size.y-1.2)>0.02:
		push_error("Roof geometry regression")
		quit(1)
		return
	if game.world.land_batches>game.world.rendered_land:
		push_error("Land batch count exceeds source polygons")
		quit(1)
		return
	if game.world.shutter_mesh==null or game.world.shop_sign_mesh==null or game.world.entrance_step_mesh==null:
		push_error("Street frontage materials unavailable")
		quit(1)
		return
	if not game.world.shop_sign_mesh.material is ShaderMaterial:
		push_error("Shop boards lost their shared atlas material")
		quit(1)
		return
	if game.world.terrace_count<1:
		push_error("Setback building geometry missing from the streamed neighbourhood")
		quit(1)
		return
	print("PASS: streamed setback architecture; constructed ",game.world.terrace_count," terraces")
	print("PASS: bounded street frontage materials; generated ",game.world.frontage_count)
	print("PASS: batched terrain and tagged roof geometry ",game.world.land_batches," / ",game.world.rendered_land,"; pitched roofs ",game.world.pitched_roofs)
	print("PASS: vegetation LOD and stream statistics ",game.world.tree_low_parts.size()," parts; ",game.world.stream_count," chunks")
	print("PASS: source surface tags and frame statistics ",game.atlas.data["stats"].get("tagged_road_surfaces",0)," / ",game.world.source_surface_count)
	print("PASS: populated detailed traffic ",game.traffic.populated,"; roof props ",game.world.roof_detail_count,"; street furniture ",game.world.street_furniture_count)
	print("PASS: animated sidewalk pedestrians ",game.pedestrians.spawned," / greenery patches ",game.world.vegetation_count)
	print("PASS: mapped crossings and sky shader ",game.atlas.data["stats"]["street_nodes"]," mapped points; rendered ",game.world.street_detail_count)
	var saved_quality: int = game.quality
	game.quality = 0
	game.apply_quality()
	if game.light.shadow_enabled or game.traffic.detail_budget != 0 or game.traffic.active_budget > 6 or game.pedestrian_budget > 6 or game.live_scale > 0.58:
		push_error("Smooth preset exceeded lightweight budgets")
		quit(1)
		return
	if game.get_viewport().msaa_3d != Viewport.MSAA_DISABLED:
		push_error("Smooth preset enabled multisample anti-aliasing")
		quit(1)
		return
	game.quality = saved_quality
	game.apply_quality()
	print("PASS: Smooth disables shadows, MSAA and detailed traffic with bounded population")
	var saved_gear: int=game.car.transmission.gear
	game.car.transmission.gear=-1
	game.car.update_lamps(0.0,false)
	for lamp in game.car.reverse_lamps:
		if lamp.material_override.emission_energy_multiplier<1.0:
			push_error("Reverse gear did not light the reversing lamps")
			quit(1)
			return
	game.car.transmission.gear=1
	game.car.update_lamps(0.0,false)
	for lamp in game.car.reverse_lamps:
		if lamp.material_override.emission_energy_multiplier>0.0:
			push_error("Reverse lamps stayed on in forward gear")
			quit(1)
			return
	var route_map=preload("res://scripts/atlas_route_map.gd").new()
	route_map.game=game
	route_map.size=Vector2(840,480)
	route_map.follow=false
	route_map.world_center=Vector2(1200,1200)
	var pixel:=Vector2(500,180)
	var before: Vector2=route_map.center_point()+(pixel-route_map.size*0.5)/route_map.pixels_per_metre()
	route_map.zoom_at(0.6,pixel)
	var after: Vector2=route_map.center_point()+(pixel-route_map.size*0.5)/route_map.pixels_per_metre()
	route_map.free()
	if not before.is_equal_approx(after):
		push_error("Pinch zoom moved the road underneath the focal point")
		quit(1)
		return
	game.car.transmission.gear=saved_gear
	if not await verify_live_tunnel_portals(game):
		push_error("Live Sikandarpur ramp, cockpit or save/restore regression")
		quit(1)
		return
	if not verify_original_vehicle_meshes(game):
		push_error("Original vehicle mesh, cockpit instruments or wheel rig regression")
		quit(1)
		return
	game.car.stop_audio()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	quit(0)

# The physics-only grade fixture drives the entire routes. This integration
# check exercises the actual streamed scene, camera, active traffic and save.
func verify_live_tunnel_portals(game) -> bool:
	game.set_physics_process(false)
	var grades=game.atlas.grades
	var tested:=0
	for portal in grades.TUNNEL_PORTALS:
		var chain: Array=grades.corridors[grades.UNDERPASS+str(portal[0])]
		for uphill in [false,true]:
			var sample: Array=[]
			var best_length:=0.0
			for segment in chain:
				var change: float=segment[4]-segment[3]
				if absf(change)<1.0 or (change>0.0)!=uphill:continue
				var length: float=segment[0].distance_to(segment[1])
				if length>best_length:
					sample=segment
					best_length=length
			if sample.is_empty():return false
			var a: Vector2=sample[0]
			var b: Vector2=sample[1]
			var direction:=a.direction_to(b)
			var point:=a.lerp(b,0.25)
			var height:=lerpf(sample[3],sample[4],0.25)
			game.car.select_vehicle(5 if uphill else 4,2)
			game.car.teleport(point,atan2(-direction.x,-direction.y),height)
			game.car.set_headlights(true)
			game.camera_mode=1
			game.car.set_cockpit(true)
			game.world.update_around(game.car.position,true)
			game.traffic.reset_nearby()
			await physics_frame
			for tick in range(90):
				game.traffic.tick(1.0/30.0)
				if tick<20:
					game.car.drive(1.0/60.0,true,false,false,false)
					game.update_camera(1.0/60.0)
			var position: Vector3=game.car.position
			if not position.is_finite() or absf(position.y-height-0.05)>0.3:
				print("Ramp ",tested," lost support: ",position.y," expected near ",height+0.05)
				return false
			if not game.camera.global_position.is_finite() or not game.car.lights[0].is_visible_in_tree():
				print("Ramp ",tested," lost the cockpit camera or headlight")
				return false
			var populated:=0
			for index in range(game.traffic.cars.size()):
				if not game.traffic.cars[index].visible:continue
				populated+=1
				if game.traffic.overlaps_player(index) or game.traffic.overlaps_traffic(index):
					print("Ramp ",tested," detected a traffic overlap")
					return false
			if populated==0:
				print("Ramp ",tested," had no active traffic specimens")
				return false
			game.car.save_path="user://tunnel_portal_regression.json"
			game.car.save_progress()
			game.car.position=Vector3(10,0.05,10)
			game.car.restore()
			if game.car.position.distance_to(position)>0.015:
				print("Ramp ",tested," restore mismatch: ",position," to ",game.car.position)
				return false
			tested+=1
	print("PASS: ",tested," streamed Sikandarpur ramps with bus/truck cockpit lights, live AI and below-grade save/reload")
	return tested==4

func verify_original_vehicle_meshes(game) -> bool:
	var art=preload("res://scripts/vehicle_art.gd")
	for model in [1,3,10]:
		var source: Node3D=art.CITY_SHELLS[model].instantiate()
		var imported_parts:=source.get_child_count()
		source.free()
		game.car.select_vehicle(model,0)
		var exterior:=game.car.shell.get_node_or_null("CompactFleetExterior") as MeshInstance3D
		if imported_parts!=3 or exterior==null or exterior.mesh.get_surface_count()>6:return false
		if exterior.mesh.get_faces().size()/3>2800 or game.car.wheels.size()!=4:return false
		game.car.teleport(Vector2(1200,1200),0.0)
		game.camera_mode=1
		game.car.set_cockpit(true)
		game.car.cabin.update_instruments(10.0,0.4)
		game.update_camera(1.0)
		if game.car.cabin.speed_readout.text!="36 km/h" or game.car.cabin.steering.rotation.z<0.6:return false
		var front: Node3D=game.car.wheels[0]
		art.animate_wheel(front,8.0,0.1,0.25)
		if absf(front.rotation.x)<0.1 or absf(front.get_parent().rotation.y-0.25)>0.001:return false
		game.car.set_cockpit(true,false)
		if game.car.cabin.visible:return false
		game.car.set_cockpit(false)
	for model in [2,11,22]:
		game.car.select_vehicle(model,0)
		if is_instance_valid(game.car.cabin):return false
		game.camera_mode=1
		game.car.set_cockpit(true)
		if not is_instance_valid(game.car.cabin) or not game.car.cabin.visible:return false
		game.car.cabin.rotation.x=0.08
		game.update_camera(1.0)
		if game.camera.global_position.distance_to(game.car.cabin.to_global(game.car.cabin.eye))>0.001:return false
		game.car.set_cockpit(false)
	for model in [0,1,2,3,8,10,11,22]:
		game.car.select_vehicle(model,0)
		game.car.set_cockpit(true)
		var cabin: Node3D=game.car.cabin
		var wheel: TorusMesh=cabin.steering.get_child(0).mesh
		for readout in [cabin.speed_readout,cabin.engine_readout]:
			var eye: Vector3=cabin.eye
			var ratio: float=(cabin.steering.position.z-eye.z)/(readout.position.z-eye.z)
			var clearance: float=lerpf(eye.y,readout.position.y,ratio)-cabin.steering.position.y-wheel.outer_radius
			if clearance<0.003:
				push_error("Steering wheel obscures the cockpit instruments for "+str(model))
				return false
		game.car.set_cockpit(false)
	print("PASS: 3 original Blender exteriors and 6 lazy right-hand cockpits with grade-aligned cameras")
	return true
