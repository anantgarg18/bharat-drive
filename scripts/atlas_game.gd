extends Node3D
const ProfileStorage = preload("res://scripts/profile_storage.gd")
const Jobs=preload("res://scripts/ncr_jobs.gd")
const Parking=preload("res://scripts/parking_practice.gd")
const Featured=preload("res://scripts/featured_gurugram.gd")
var jobs:=Jobs.new()
var parking:=Parking.new()
var progression:=preload("res://scripts/drive_progress.gd").new()
var styles:=preload("res://scripts/vehicle_style.gd").new()
const Atlas = preload("res://scripts/atlas_data.gd")
const World = preload("res://scripts/atlas_world.gd")
const Driver = preload("res://scripts/driver.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Screen = preload("res://scripts/atlas_screen.gd")
const LocalTraffic=preload("res://scripts/atlas_traffic.gd")
var traffic: LocalTraffic
var traffic_schedule:=preload("res://scripts/traffic_demand.gd").new()
const StreetPeople=preload("res://scripts/atlas_people.gd")
var pedestrians: StreetPeople
var environment: Environment
var weather:=0
var monsoon:=preload("res://scripts/monsoon.gd").new()
var base_fog_density:=0.00052
var base_sun_energy:=1.05
var base_ambient_energy:=0.41
var monsoon_clouds:=false
var traffic_level:=1
var route_target:=Vector2.ZERO
var route_target_height:=0.0
const AUDIO_LEVELS: Array[float] = [1.0,0.45,0.0]
var engine_volume:=0
var horn_volume:=0

var reroute_elapsed:=0.0
var cockpit_visible:=false
var photo_mode:=false
var photo_angle:=0.0
var atlas := Atlas.new()
var car: Driver
var world: World
var screen: Screen
var camera: Camera3D
var route := PackedVector2Array()
var route_revision:=0
var cursor := 0
var dest_name := ""
var camera_mode := 0
var loaded := false
var quality := 1
var target_fps:=30
var unlimited_drive:=false
var unlimited_preset:=3
var high_speed_assist:=true
var adaptive_graphics:=true
var performance_elapsed:=0.0
var low_fps_samples:=0
var high_fps_samples:=0
var live_scale:=0.72
var hud_elapsed:=0.0
var cached_remaining:=0.0
var route_suffix:=PackedFloat32Array()
var maneuver_text:=""
var maneuver_distance:=10000.0
var nav_elapsed:=0.0
var frame_stats_elapsed:=0.0
var last_draw_calls:=0
var last_triangles:=0
var benchmark_active:=false
var benchmark_duration:=15.0
var benchmark_peak_memory:=0
var benchmark_peak_traffic:=0
var benchmark_peak_chunks:=0
var benchmark_last_usec:=0
var benchmark_app_paused:=false
var benchmark_initial_quality:=1
var benchmark_initial_target_fps:=30
var benchmark_initial_scale:=0.72
var benchmark_peak_hud_kmh:=0.0
var benchmark_peak_measured_kmh:=0.0
var benchmark_stream_limit_seconds:=0.0
var pedestrian_budget:=12
var mirror_elapsed:=0.0
var benchmark_elapsed:=0.0
var benchmark_frames:=PackedFloat32Array()
var benchmark_result: Dictionary={}
var benchmark_peak_draws:=0
var benchmark_start_chunks:=0
var benchmark_start_total_ms:=0.0
var benchmark_start_prefetch:=0
var benchmark_peak_primitives:=0
var light: DirectionalLight3D
var mirror: SubViewport
var mirror_camera: Camera3D
var mirror_enabled:=true
var save_elapsed:=0.0
var trip_km:=0.0
const PROFILE:="user://real_ncr_profile.cfg"
var profile_ready:=false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Engine.max_fps = target_fps
	loaded = atlas.load_map()
	var layer := CanvasLayer.new()
	add_child(layer)
	if loaded:
		var env := WorldEnvironment.new()
		var e := Environment.new()
		environment=e
		e.background_mode = Environment.BG_SKY
		var sky := Sky.new()
		var material:=ShaderMaterial.new()
		material.shader=preload("res://scripts/ncr_sky.gdshader")
		sky.sky_material=material
		e.sky = sky
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_energy = 0.41
		e.ambient_light_color = Color("dde0db")
		e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		e.adjustment_enabled=true
		e.adjustment_saturation=0.96
		e.adjustment_contrast=1.06
		e.fog_enabled = true
		e.fog_light_color = Color("c4ced3")
		e.fog_density = 0.00052
		env.environment = e
		add_child(env)
		light = DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-32,-55,0)
		light.light_color=Color("fff2dc")
		light.light_energy = 1.05
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 115.0
		light.shadow_bias=0.035
		light.shadow_normal_bias=0.45
		add_child(light)
		world = World.new()
		world.atlas = atlas
		add_child(world)
		var cfg:=ConfigFile.new()
		var saved:=cfg.load(PROFILE)==OK and not "--atlas-preview" in OS.get_cmdline_user_args() and not "--graphics-preview" in OS.get_cmdline_user_args()
		if saved:
			quality=posmod(int(cfg.get_value("drive","quality",1)),3)
			styles.restore_from(cfg)
			jobs.restore_from(cfg)
			parking.restore_from(cfg)
			progression.restore_from(cfg,jobs.completed)
		car = Driver.new()
		car.smooth_exterior=quality==0
		car.model=int(cfg.get_value("drive","model",19)) if saved else 2
		car.paint_index=int(cfg.get_value("drive","paint",2)) if saved else 0
		car.cosmetic_style=garage_style(car.model)
		car.world_limit = 20000.0
		car.road_support = atlas.grades.sample
		car.stream_speed_limit=world.resident_speed_limit
		car.save_path = "user://atlas_drive_v5.json"
		add_child(car)
		var hits := atlas.search("Malviya Nagar Metro Station")
		var start := Vector2(8600,-4200)
		if not hits.is_empty():start = Vector2(float(hits[0][1]),float(hits[0][2]))
		var spawn:=atlas.road_spawn(start,650.0,true)
		var near: Vector2=spawn.get("position",start)
		car.rotation.y=float(spawn.get("yaw",0.0))
		car.position=Vector3(near.x,0.05+float(spawn.get("height",0.0)),near.y)
		if saved:
			car.restore()
			var restored:=Vector2(car.position.x,car.position.z)
			if atlas.nearest(restored).distance_to(restored)>120.0:
				car.position=Vector3(near.x,0.05+float(spawn.get("height",0.0)),near.y)
			trip_km=maxf(0.0,float(cfg.get_value("drive","trip",0.0)))
		traffic=LocalTraffic.new()
		traffic.atlas=atlas
		traffic.player=car
		add_child(traffic)
		traffic.reset_nearby()
		pedestrians=StreetPeople.new()
		pedestrians.atlas=atlas
		pedestrians.player=car
		add_child(pedestrians)
		pedestrians.reset_nearby()
		camera = Camera3D.new()
		camera.current = true
		camera.far = 900.0
		camera.fov = 62.0
		get_viewport().scaling_3d_scale=0.72
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
		add_child(camera)
		setup_mirror()
		world.update_around(car.position,true)
		if saved:
			target_fps=60 if int(cfg.get_value("drive","fps",30))==60 else 30
			Engine.max_fps=target_fps
			adaptive_graphics=bool(cfg.get_value("drive","adaptive",true))
			unlimited_drive=bool(cfg.get_value("drive","unlimited_drive",false))
			unlimited_preset=clampi(int(cfg.get_value("drive","unlimited_preset",3)),0,Driver.Gearbox.FREE_LIMITS.size()-1)
			high_speed_assist=bool(cfg.get_value("drive","high_speed_assist",true))
			apply_driving_experience()
			engine_volume=clampi(int(cfg.get_value("drive","engine_volume",0)),0,AUDIO_LEVELS.size()-1)
			horn_volume=clampi(int(cfg.get_value("drive","horn_volume",0)),0,AUDIO_LEVELS.size()-1)
			apply_audio_settings()

			weather=posmod(int(cfg.get_value("drive","weather",0))-1,4)
			cycle_weather()
			traffic_level=clampi(int(cfg.get_value("drive","traffic",1)),0,3)
			traffic.set_density([0,16,24,8][traffic_level])
			traffic_schedule.restore_from(cfg)
			camera_mode=clampi(int(cfg.get_value("drive","camera",0)),0,3)
			car.set_cockpit(camera_mode in [1,2],camera_mode==1)
			var saved_dest: Variant=cfg.get_value("drive","destination",Vector2.ZERO)
			if saved_dest is Vector2 and saved_dest.is_finite() and bool(cfg.get_value("drive","has_route",false)):
				route_target=saved_dest
				route_target_height=clampf(float(cfg.get_value("drive","destination_height",0.0)),-6.0,6.0)
				route=atlas.route(Vector2(car.position.x,car.position.z),route_target,car.position.y-0.05,route_target_height)
				if not route.is_empty():
						dest_name=str(cfg.get_value("drive","name","Saved destination"))
						prepare_route()
		update_camera(1.0)
	screen = Screen.new()
	screen.game = self
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	profile_ready=loaded
	if loaded:
		apply_quality()
		if get_tree().has_meta("ncr_start_panel"):
			var panel: String=get_tree().get_meta("ncr_start_panel")
			get_tree().remove_meta("ncr_start_panel")
			if panel=="jobs":screen.open_jobs()
			else:screen.open_search()
		if get_tree().has_meta("open_featured_gurugram"):
			get_tree().remove_meta("open_featured_gurugram")
			screen.open_search()
	if "--atlas-preview" in OS.get_cmdline_user_args():
		call_deferred("capture")
	elif "--graphics-preview" in OS.get_cmdline_user_args():
		call_deferred("capture_graphics")

func start_benchmark(duration: float=15.0) -> void:
	benchmark_active=true
	benchmark_duration=clampf(duration,15.0,1200.0)
	benchmark_peak_memory=0
	benchmark_peak_traffic=0
	benchmark_peak_chunks=0
	benchmark_elapsed=0.0
	benchmark_last_usec=0
	benchmark_frames.clear()
	benchmark_peak_draws=0
	benchmark_peak_primitives=0
	benchmark_start_chunks=world.stream_count
	benchmark_start_total_ms=world.stream_total_ms
	benchmark_start_prefetch=world.prefetch_count
	world.sample_stream_peak_ms=0.0
	benchmark_peak_hud_kmh=0.0
	benchmark_peak_measured_kmh=0.0
	benchmark_stream_limit_seconds=0.0
	benchmark_initial_quality=quality
	benchmark_initial_target_fps=target_fps
	benchmark_initial_scale=live_scale
	screen.notice="Performance recording: drive normally for %d seconds"%int(benchmark_duration)

func _process(_delta: float) -> void:
	if not benchmark_active or benchmark_app_paused or not loaded or not is_instance_valid(screen) or screen.panel_open:
		benchmark_last_usec=0
		return
	var now:=Time.get_ticks_usec()
	if benchmark_last_usec==0:
		benchmark_last_usec=now
		return
	# Wall-clock intervals include stalls which a capped engine delta can hide.
	var seconds:=float(now-benchmark_last_usec)/1000000.0
	benchmark_last_usec=now
	var old_second:=int(benchmark_elapsed)
	benchmark_elapsed+=seconds
	if int(benchmark_elapsed)!=old_second:
		benchmark_peak_memory=maxi(benchmark_peak_memory,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		benchmark_peak_chunks=maxi(benchmark_peak_chunks,world.chunks.size())
		var visible_traffic:=0
		for npc in traffic.cars:
			if npc.visible:visible_traffic+=1
		benchmark_peak_traffic=maxi(benchmark_peak_traffic,visible_traffic)
	benchmark_frames.append(seconds*1000.0)
	benchmark_peak_draws=maxi(benchmark_peak_draws,last_draw_calls)
	benchmark_peak_primitives=maxi(benchmark_peak_primitives,last_triangles)
	if benchmark_elapsed>=benchmark_duration:
		benchmark_active=false
		benchmark_result=summarize_frames(benchmark_frames)
		benchmark_result["profile"]=["Smooth","Balanced","High"][quality]
		benchmark_result["initial_profile"]=["Smooth","Balanced","High"][benchmark_initial_quality]
		benchmark_result["initial_target_fps"]=benchmark_initial_target_fps
		benchmark_result["initial_scale"]=benchmark_initial_scale
		benchmark_result["experience"]="Unlimited Free Drive" if unlimited_drive else "Realistic"
		benchmark_result["speed_limit_kmh"]=car.effective_speed_cap()
		benchmark_result["peak_hud_kmh"]=benchmark_peak_hud_kmh
		benchmark_result["peak_measured_kmh"]=benchmark_peak_measured_kmh
		benchmark_result["stream_limit_seconds"]=benchmark_stream_limit_seconds
		benchmark_result["renderer"]=RenderingServer.get_current_rendering_method()
		benchmark_result["os"]=OS.get_name()
		benchmark_result["os_version"]=OS.get_version()
		benchmark_result["device_model"]=OS.get_model_name()
		benchmark_result["target_fps"]=target_fps
		benchmark_result["peak_draw_calls"]=benchmark_peak_draws
		benchmark_result["peak_primitives"]=benchmark_peak_primitives
		benchmark_result["final_scale"]=live_scale
		benchmark_result["duration_seconds"]=benchmark_elapsed
		benchmark_result["peak_godot_static_bytes"]=benchmark_peak_memory
		benchmark_result["peak_active_traffic"]=benchmark_peak_traffic
		benchmark_result["peak_resident_chunks"]=benchmark_peak_chunks
		benchmark_result["stream_peak_ms"]=world.sample_stream_peak_ms
		benchmark_result["stream_mean_ms"]=(world.stream_total_ms-benchmark_start_total_ms)/maxi(1,world.stream_count-benchmark_start_chunks)
		benchmark_result["stream_chunks"]=world.stream_count-benchmark_start_chunks
		benchmark_result["prefetch_events"]=world.prefetch_count-benchmark_start_prefetch
		var file:=FileAccess.open("user://performance_report.json",FileAccess.WRITE)
		if file:file.store_string(JSON.stringify(benchmark_result))
		screen.notice="Performance: %.1f FPS average | %.1f ms p95"%[benchmark_result["mean_fps"],benchmark_result["p95_ms"]]
		print("DEVICE PERFORMANCE REPORT ",benchmark_result)

func summarize_frames(samples: PackedFloat32Array) -> Dictionary:
	if samples.is_empty():return {"mean_fps":0.0,"median_fps":0.0,"p95_ms":0.0,"p99_ms":0.0,"max_frame_ms":0.0,"longest_stall_ms":0.0,"hitches":0,"frames":0}
	var ordered:=samples.duplicate()
	ordered.sort()
	var total:=0.0
	var hitches:=0
	var stall:=0.0
	var longest_stall:=0.0
	for ms in samples:
		total+=ms
		if ms>=50.0:
			hitches+=1
			stall+=ms
			longest_stall=maxf(longest_stall,stall)
		else:
			stall=0.0
	var count:=ordered.size()
	var median_ms:=(ordered[(count-1)/2]+ordered[count/2])*0.5
	return {
		"mean_fps":1000.0*float(count)/maxf(1.0,total),
		"median_fps":1000.0/maxf(0.001,median_ms),
		"p95_ms":ordered[ceili(float(count)*0.95)-1],
		"p99_ms":ordered[ceili(float(count)*0.99)-1],
		"max_frame_ms":ordered[count-1],
		"longest_stall_ms":longest_stall,
		"hitches":hitches,
		"frames":count,
	}

func measure_vehicle_step(before: Vector3, delta: float) -> void:
	if delta<=0.0:return
	var displacement:=Vector2(car.position.x-before.x,car.position.z-before.z)
	benchmark_peak_measured_kmh=maxf(benchmark_peak_measured_kmh,displacement.length()*3.6/delta)
	benchmark_peak_hud_kmh=maxf(benchmark_peak_hud_kmh,absf(car.speed)*3.6)
	if car.streaming_limited:benchmark_stream_limit_seconds+=delta

func _physics_process(delta: float) -> void:
	if not loaded or not is_instance_valid(screen):return
	if screen.panel_open or photo_mode:return
	var was_limited:=car.streaming_limited
	var before:=car.position
	car.drive(delta,screen.held("gas"),screen.held("brake"),screen.held("left"),screen.held("right"),screen.analog_steer,screen.held("handbrake"))
	if benchmark_active and not benchmark_app_paused:measure_vehicle_step(before,delta)
	if car.streaming_limited and not was_limited:
		screen.notice="Slowing while road data streams"
	trip_km+=absf(car.speed)*delta/1000.0
	progression.record_step(before,car.position,delta)
	save_elapsed+=delta
	if save_elapsed>10.0:
		save_elapsed=0.0
		save_profile()
	world.update_around(car.position,false,car.velocity)
	update_traffic_schedule(delta)
	traffic.tick(delta)
	world.update_signals(traffic.signal_time)
	pedestrians.density=pedestrian_budget
	pedestrians.tick(delta)
	update_performance(delta)
	if cursor<route.size():
		update_route_progress(Vector2(car.position.x,car.position.z),delta)
	if jobs.active():
		update_job(delta)
	if parking.tick(car.position,car.rotation.y,car.speed,car.collision_shape.size,delta):
		clear_parking_route()
		screen.notice="Parking practice complete"
		save_profile()
	update_monsoon(delta)
	nav_elapsed+=delta
	if nav_elapsed>=0.25:
		nav_elapsed=0.0
		update_maneuver()
	frame_stats_elapsed+=delta
	if frame_stats_elapsed>=1.0:
		frame_stats_elapsed=0.0
		last_draw_calls=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		last_triangles=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	update_camera(delta)
	hud_elapsed+=delta
	if hud_elapsed>=0.033:
		hud_elapsed=0.0
		screen.queue_redraw()

func update_route_progress(pos: Vector2,delta: float) -> void:
	if cursor>=route.size():return
	advance_route(pos)
	if cursor>=route.size():
		screen.notice="Destination reached"
		return
	reroute_elapsed+=delta
	if reroute_elapsed<=4.0:return
	reroute_elapsed=0.0
	if not off_route(pos):return
	var new_path:=atlas.route(pos,route_target,car.position.y-0.05,route_target_height)
	if new_path.is_empty():return
	route=new_path
	cursor=0
	advance_route(pos)
	prepare_route()
	if cursor>=route.size():screen.notice="Destination reached"

func route_height(point: Vector2) -> float:
	return float(atlas.grades.heights.get(point,0.0))

func off_route(pos: Vector2) -> bool:
	var a:=route[maxi(0,cursor-1)]
	var b:=route[cursor]
	var nearest:=Geometry2D.get_closest_point_to_segment(pos,a,b) if a!=b else a
	if nearest.distance_squared_to(pos)>60.0*60.0:return true
	if not atlas.grades.contains_point(nearest):return false
	var along:=a.distance_to(nearest)/maxf(0.01,a.distance_to(b))
	var expected:=lerpf(route_height(a),route_height(b),along)
	return absf(car.position.y-0.05-expected)>2.0

func advance_route(pos: Vector2) -> void:
	# Do not skip a succession of closely-spaced turns within a 25 m radius.
	while cursor<route.size():
		if absf(route_height(route[cursor])-(car.position.y-0.05))>2.0 and atlas.grades.contains_point(route[cursor]):
			break
		if pos.distance_to(route[cursor])<=7.0:
			cursor+=1
			continue
		if cursor==0 and route.size()>1:
			var start:=route[0]
			var exit:=route[1]
			var direction:=(exit-start).normalized()
			var heading:=Vector2(-car.global_basis.z.x,-car.global_basis.z.z)
			var along:=(pos-start).dot(direction)
			var distance:=Geometry2D.get_closest_point_to_segment(pos,start,exit).distance_to(pos)
			# The nearest routing node may be behind a car already driving
			# along the first legal edge. Join it without requesting a U-turn.
			if heading.dot(direction)>0.25 and along>0.0 and distance<8.0:
				cursor=1
				continue
		if cursor>0 and cursor<route.size()-1:
			var previous:=route[cursor-1]
			var current:=route[cursor]
			var dir:=(current-previous).normalized()
			var along:=(pos-current).dot(dir)
			var next:=route[cursor+1]
			if along>0.0 and Geometry2D.get_closest_point_to_segment(pos,current,next).distance_to(pos)<8.0:
				cursor+=1
				continue
		break

func set_destination(p: Array) -> void:
	if not loaded or p.size()<3:return
	var start := Vector2(car.position.x,car.position.z)
	var target := Vector2(float(p[1]),float(p[2]))
	if p.size()>=7:
		var landmark:=featured_spawn(p)
		if landmark.is_empty():
			screen.notice="No clear approach to this location"
			return
		target=landmark["position"]
	if not target.is_finite():return
	route_target=target
	route_target_height=0.0
	if atlas.grades.corridors.has(p[0]) or p[0]==atlas.grades.UNDERPASS:
		var reference:= -6.0 if p[0]==atlas.grades.UNDERPASS else 6.0
		var elevation: float=atlas.grades.sample(target,reference,6.0)
		if is_finite(elevation):route_target_height=elevation
	route = atlas.route(start,target,car.position.y-0.05,route_target_height)
	cursor = 0
	reroute_elapsed=0.0
	prepare_route()
	dest_name = "" if route.is_empty() else str(p[0])
	screen.notice = "No connected road route in this extract" if route.is_empty() else "Route set: "+dest_name
	if route.is_empty():screen.close_panel()
	else:screen.open_route_map()

func begin_job(index: int) -> bool:
	if index<0 or index>=Jobs.JOBS.size() or not loaded:return false
	var definition: Array=Jobs.JOBS[index]
	var pickup:=featured_spawn(Featured.PLACES[definition[2]])
	var dropoff:=featured_spawn(Featured.PLACES[definition[3]])
	if pickup.is_empty() or dropoff.is_empty():
		screen.notice="No usable road for this job"
		return false
	var start:=Vector2(car.position.x,car.position.z)
	var origin: Vector2=pickup["position"]
	var destination: Vector2=dropoff["position"]
	var inbound:=atlas.route(start,origin,car.position.y-0.05,0.0)
	var outbound:=atlas.route(origin,destination)
	if inbound.is_empty() or outbound.size()<2:
		screen.notice="No connected road for this job"
		return false
	var distance:=0.0
	for i in range(1,outbound.size()):distance+=outbound[i-1].distance_to(outbound[i])
	parking.cancel()
	jobs.start(index,origin,destination,clampf(distance/8.0+65.0,120.0,900.0))
	set_job_route(inbound)
	screen.close_panel()
	save_profile()
	return true

func start_parking() -> bool:
	if jobs.active() or not parking.fits(car.collision_shape.size):return false
	var pos:=Vector2(car.position.x,car.position.z)
	var inbound:=atlas.route(pos,Parking.APPROACH,car.position.y-0.05,0.0)
	if inbound.is_empty() and pos.distance_to(Parking.BAY)>35.0:return false
	parking.active=true
	parking.held_time=0.0
	route_target=Parking.APPROACH
	route_target_height=0.0
	route=inbound
	cursor=0
	reroute_elapsed=0.0
	dest_name=Parking.TITLE
	prepare_route()
	screen.close_panel()
	save_profile()
	return true

func end_parking() -> void:
	parking.cancel()
	clear_parking_route()
	save_profile()

func clear_parking_route() -> void:
	if dest_name!=Parking.TITLE:return
	route.clear()
	cursor=0
	dest_name=""
	prepare_route()

func set_job_route(path: PackedVector2Array) -> void:
	route_target=jobs.arrival_point()
	route_target_height=0.0
	route=path
	cursor=0
	reroute_elapsed=0.0
	dest_name=jobs.arrival_label()
	prepare_route()

func route_job_waypoint() -> void:
	var position:=Vector2(car.position.x,car.position.z)
	var path:=atlas.route(position,jobs.arrival_point(),car.position.y-0.05,0.0)
	if not path.is_empty():set_job_route(path)

func update_job(delta: float) -> void:
	if not jobs.update(car.global_position,car.speed,car.last_impact,delta):return
	if jobs.active():
		route_job_waypoint()
	else:
		remove_job_route()
		screen.notice=jobs.status()
		var unlocked:=progression.award_for_jobs(jobs.completed)
		if unlocked==progression.SHUTTLE_REWARD:screen.notice+=" · Pearl finish unlocked"
		elif unlocked==progression.CARGO_REWARD:screen.notice+=" · Teal plate unlocked"
	save_profile()

func end_job() -> void:
	remove_job_route()
	jobs.cancel()
	screen.notice="Job cancelled"
	save_profile()

func remove_job_route() -> void:
	if dest_name!=jobs.arrival_label():return
	route.clear()
	cursor=0
	dest_name=""
	prepare_route()

func prepare_route() -> void:
	route_revision+=1
	route_suffix.resize(route.size())
	var distance:=0.0
	for i in range(route.size()-1,-1,-1):
		route_suffix[i]=distance
		if i>0:distance+=route[i].distance_to(route[i-1])
	update_maneuver()

func remaining() -> float:
	if route.is_empty() or cursor>=route.size():return 0.0
	if route_suffix.size()!=route.size():prepare_route()
	return Vector2(car.position.x,car.position.z).distance_to(route[cursor])+route_suffix[cursor]

func update_maneuver() -> void:
	maneuver_text=""
	maneuver_distance=10000.0
	if cursor>=route.size():return
	var pos:=Vector2(car.position.x,car.position.z)
	var distance:=pos.distance_to(route[cursor])
	var start:=maxi(1,cursor)
	for i in range(start,mini(route.size()-1,cursor+45)):
		if i>cursor:distance+=route[i-1].distance_to(route[i])
		var incoming:=route[i]-route[i-1]
		var outgoing:=route[i+1]-route[i]
		if incoming.length()<2.5 or outgoing.length()<2.5:continue
		var turn:=incoming.angle_to(outgoing)
		if absf(turn)<0.62:continue
		maneuver_distance=distance
		var instruction:="Turn right" if turn>0.0 else "Turn left"
		if absf(turn)>2.60:instruction="Sharp turn"
		maneuver_text="%s in %d m"%[instruction,maxi(5,int(roundf(distance/5.0)*5))]
		return
	maneuver_text="Follow blue route"

func setup_mirror() -> void:
	mirror=SubViewport.new()
	mirror.size=Vector2i(320,100)
	mirror.own_world_3d=false
	mirror.world_3d=get_viewport().world_3d
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(mirror)
	mirror_camera=Camera3D.new()
	mirror_camera.fov=76.0
	mirror_camera.far=160.0
	mirror.add_child(mirror_camera)
	mirror_camera.make_current()

func update_mirror() -> void:
	if not is_instance_valid(mirror):return
	var on:=mirror_enabled and camera_mode==1 and not photo_mode and (not is_instance_valid(screen) or not screen.panel_open)
	if not on:
		mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
		mirror_elapsed=1.0
		return
	if on:
		if not OS.has_feature("android"):mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		mirror_elapsed+=get_physics_process_delta_time()
		if mirror_elapsed>=0.067:
			mirror_elapsed=0.0
			if OS.has_feature("android"):mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
		var dimensions:=Catalog.SIZES[car.model]
		mirror_camera.global_position=car.global_transform*Vector3(0,dimensions.y+0.18,dimensions.z*0.5+0.3)
		mirror_camera.look_at(mirror_camera.global_position+car.global_transform.basis.z*25.0,Vector3.UP)

func update_camera(delta: float) -> void:
	var widened:=clampf((absf(car.speed)*3.6-220.0)/280.0,0.0,1.0)
	camera.fov=lerpf(camera.fov,62.0+(6.0*widened if car.transmission.unlimited_limit>0.0 else 0.0),minf(delta*3.0,1.0))
	var dimensions := Catalog.SIZES[car.model]
	var offset := Vector3(0,dimensions.y+1.65,dimensions.z+2.15)
	if camera_mode==1:offset=car.cabin.eye if is_instance_valid(car.cabin) else Vector3(0.27 if car.model!=9 else 0.0,dimensions.y*0.94,-dimensions.z*0.15)
	elif camera_mode==2:offset=Vector3(0,dimensions.y*0.70,-dimensions.z*0.48)
	elif camera_mode==3:offset=Vector3(dimensions.z*1.1,dimensions.y+1.8,dimensions.z*0.7)
	var camera_frame: Transform3D=car.cabin.global_transform if camera_mode==1 and is_instance_valid(car.cabin) else car.global_transform
	var desired:=camera_frame*offset
	if camera_mode in [0,3]:
		var anchor:=car.global_position+Vector3(0,dimensions.y*0.8,0)
		if camera_mode==3:
			var best:=camera_clearance(anchor,desired)
			var best_fraction:=best.distance_to(anchor)/maxf(0.01,desired.distance_to(anchor))
			if best_fraction<0.94:
				for candidate in [Vector3(-offset.x,offset.y,offset.z),Vector3(offset.x*0.65,offset.y+1.2,offset.z+1.8),Vector3(-offset.x*0.65,offset.y+1.2,offset.z+1.8)]:
					var wanted: Vector3=car.global_transform*candidate
					var alternate:=camera_clearance(anchor,wanted)
					var fraction:=alternate.distance_to(anchor)/maxf(0.01,wanted.distance_to(anchor))
					if fraction>best_fraction+0.04:
						best=alternate
						best_fraction=fraction
			desired=best
		else:desired=camera_clearance(anchor,desired)
		camera.global_position=camera_clearance(anchor,camera.global_position.lerp(desired,minf(delta*8.0,1.0)))
	else:camera.global_position=desired
	var target:=Vector3(0,dimensions.y*0.60,-9)
	if camera_mode==1:target=Vector3(offset.x,offset.y,-20)
	elif camera_mode==3:target=Vector3(0,dimensions.y*0.5,0)
	camera.look_at(camera_frame*target,Vector3.UP)
	update_mirror()

func camera_clearance(anchor: Vector3,desired: Vector3) -> Vector3:
	if anchor.distance_squared_to(desired)<0.01:return desired
	var space:=get_world_3d().direct_space_state
	var query:=PhysicsRayQueryParameters3D.create(anchor,desired,1|8)
	query.hit_back_faces=true
	var hit:=space.intersect_ray(query)
	if hit.is_empty():return desired
	var point: Vector3=hit["position"]
	var distance:=maxf(0.45,anchor.distance_to(point)-0.35)
	return anchor+(desired-anchor).normalized()*distance

func toggle_camera() -> void:
	camera_mode = (camera_mode+1)%4
	car.set_cockpit(camera_mode in [1,2],camera_mode==1)
	update_camera(1.0)

func toggle_photo() -> void:
	photo_mode=not photo_mode
	screen.clear_controls()
	car.speed=0.0
	car.velocity=Vector3.ZERO
	if photo_mode:
		photo_angle=0.0
		car.set_cockpit(false)
		orbit_photo(0.0)
	else:
		car.set_cockpit(camera_mode in [1,2],camera_mode==1)
		update_camera(1.0)
	update_mirror()
	screen.queue_redraw()

func orbit_photo(amount: float) -> void:
	if not photo_mode:return
	photo_angle+=amount
	var angle:=car.rotation.y+photo_angle
	var radius:=maxf(5.0,Catalog.SIZES[car.model].z*1.35)
	var anchor:=car.global_position+Vector3(0,0.85,0)
	camera.global_position=camera_clearance(anchor,car.global_position+Vector3(sin(angle)*radius,2.1,cos(angle)*radius))
	camera.look_at(car.global_position+Vector3(0,0.85,0),Vector3.UP)

func update_traffic_schedule(delta: float) -> void:
	traffic.demand_target=traffic_schedule.advance(delta,mini(traffic.density,traffic.active_budget))

func toggle_traffic_schedule() -> void:
	traffic_schedule.enabled=not traffic_schedule.enabled
	update_traffic_schedule(0.0)
	save_profile()

func toggle_traffic() -> void:
	traffic_level=(traffic_level+1)%4
	traffic.set_density([0,16,24,8][traffic_level])

func cycle_weather() -> void:
	weather=(weather+1)%4
	var sky:=environment.sky.sky_material as ShaderMaterial
	var top: Array[Color]=[Color("3c79bd"),Color("805f7a"),Color("13263e"),Color("687f8d")]
	var horizon: Array[Color]=[Color("aebecb"),Color("e7a577"),Color("35465b"),Color("abb6bc")]
	sky.set_shader_parameter("zenith",top[weather])
	sky.set_shader_parameter("horizon",horizon[weather])
	sky.set_shader_parameter("cloud_tint",[Color("e0e6ee"),Color("f7bc8c"),Color("273447"),Color("a1abb3")][weather])
	sky.set_shader_parameter("cloud_cover",[0.42,0.48,0.28,0.85][weather])
	sky.set_shader_parameter("sun_strength",[0.75,0.9,0.0,0.10][weather])
	environment.fog_light_color=horizon[weather]
	base_fog_density=[0.00085,0.001,0.0015,0.003][weather]
	base_ambient_energy=[0.48,0.42,0.24,0.55][weather]
	base_sun_energy=[1.05,0.78,0.16,0.52][weather]
	light.light_color=Color("ffc28f") if weather==1 else (Color("a3b8e4") if weather==2 else Color("fff0d4"))
	light.rotation_degrees.x=-13.0 if weather==1 else -36.0
	car.set_headlights(weather>=2)
	world.apply_weather(weather)
	monsoon_clouds=false
	update_monsoon_look()

func toggle_monsoon() -> void:
	if monsoon.remaining>0.0:
		monsoon.stop()
	else:
		monsoon.start()

func update_monsoon(delta: float) -> void:
	if monsoon.active() and monsoon.advance(delta):update_monsoon_look()

func update_monsoon_look() -> void:
	var amount: float=monsoon.visual_step
	car.drive_grip=lerpf(1.0,0.78,1.0 if weather==3 else amount)
	environment.fog_density=lerpf(base_fog_density,0.0056 if weather==2 else 0.0045,amount)
	environment.ambient_light_energy=base_ambient_energy*lerpf(1.0,0.66,amount)
	light.light_energy=base_sun_energy*lerpf(1.0,0.44,amount)
	var heavy:=amount>=0.33
	if heavy!=monsoon_clouds:
		monsoon_clouds=heavy
		# Change the sky once per phase. Updating it on every step would
		# repeatedly invalidate the sky's radiance map.
		var sky:=environment.sky.sky_material as ShaderMaterial
		var cover: float=[0.42,0.48,0.28,0.85][weather]
		var tint: Color=[Color("e0e6ee"),Color("f7bc8c"),Color("273447"),Color("a1abb3")][weather]
		sky.set_shader_parameter("cloud_cover",0.93 if heavy else cover)
		sky.set_shader_parameter("cloud_tint",(Color("222c38") if weather==2 else Color("647681")) if heavy else tint)
	var road:=world.road_mesh.material as StandardMaterial3D
	var concrete:=world.concrete_road_mesh.material as StandardMaterial3D
	var earth:=world.earth_road_mesh.material as StandardMaterial3D
	road.roughness=lerpf(0.42 if weather==3 else 0.86,0.50 if weather==2 else 0.38,amount)
	road.metallic_specular=lerpf(0.50,0.20 if weather==2 else 0.37,amount)
	road.albedo_color=(Color("737b80") if weather==3 else Color("969897")).lerp(Color("53616a"),amount)
	concrete.roughness=lerpf(0.57 if weather==3 else 0.86,0.42,amount)
	earth.albedo_color=(Color("86755d") if weather==3 else Color("ab9477")).lerp(Color("675844"),amount)

func featured_spawn(p: Array) -> Dictionary:
	return atlas.road_spawn(Vector2(float(p[1]),float(p[2])),230.0,false,0.0,maxf(9.0,Catalog.SIZES[car.model].z))

func spawn_place(p: Array) -> void:
	var reference:=-6.0 if p[0]==atlas.grades.UNDERPASS else 0.0
	var requires_clearance: bool=p.size()>=7 or (p.size()>3 and p[3]=="Expansion")
	var spawn:=featured_spawn(p) if requires_clearance else atlas.road_spawn(Vector2(float(p[1]),float(p[2])),180.0,false,reference)
	if spawn.is_empty():
		screen.notice="No road available on that level"
		screen.close_panel()
		return
	if jobs.active():end_job()
	car.teleport(spawn["position"],float(spawn["yaw"]),float(spawn.get("height",0.0)))
	world.update_around(car.position,true)
	traffic.reset_nearby()
	pedestrians.reset_nearby()
	route.clear()
	cursor=0
	prepare_route()
	dest_name=""
	screen.close_panel()
	update_camera(1.0)

func reset_to_road() -> void:
	var spawn:=atlas.road_spawn(Vector2(car.position.x,car.position.z),150.0,false,car.position.y-car.ROAD_Y)
	if spawn.is_empty():
		screen.notice="No recovery road on this level"
		return
	car.teleport(spawn["position"],float(spawn["yaw"]),float(spawn.get("height",0.0)))
	world.update_around(car.position,true)
	traffic.reset_nearby()
	pedestrians.reset_nearby()
	update_camera(1.0)

func garage_style(index: int) -> Vector2i:
	return progression.allowed_style(styles.for_vehicle(index))

func choose_vehicle(index: int,paint: int,style: Variant=null) -> void:
	if style is Vector2i:styles.apply(index,progression.allowed_style(style))
	car.select_vehicle(index,paint,garage_style(index))
	car.set_cockpit(camera_mode in [1,2],camera_mode==1)
	update_camera(1.0)
	if style is Vector2i:save_profile()

func toggle_quality() -> void:
	quality=(quality+1)%3
	apply_quality()

func apply_quality() -> void:
	car.set_smooth_exterior(quality==0)
	live_scale=[0.58,0.72,1.0][quality]
	get_viewport().scaling_3d_scale=live_scale
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
	light.shadow_enabled=quality!=0
	light.directional_shadow_max_distance=[45.0,75.0,125.0][quality]
	camera.far=[420.0,650.0,900.0][quality]
	traffic.active_budget=[6,10,20][quality]
	pedestrian_budget=[6,12,22][quality]
	traffic.detail_budget=[0,2,4][quality]
	traffic.detail_distance=[0.0,48.0,72.0][quality]
	traffic.configure_detail(quality>0)
	traffic.update_lod()
	world.set_quality(quality,car.position)
	low_fps_samples=0
	high_fps_samples=0
	apply_renderer_features()

func update_performance(dt: float) -> void:
	if not adaptive_graphics or not OS.has_feature("android"):return
	performance_elapsed+=dt
	if performance_elapsed<2.0:return
	performance_elapsed=0.0
	var fps:=Engine.get_frames_per_second()
	if fps<float(target_fps)*0.84:
		low_fps_samples+=1
		high_fps_samples=0
	elif fps>float(target_fps)*0.95:
		high_fps_samples+=1
		low_fps_samples=0
	else:
		low_fps_samples=0
		high_fps_samples=0
	if low_fps_samples>=2:
		low_fps_samples=0
		live_scale=maxf(0.50,live_scale-0.07)
		get_viewport().scaling_3d_scale=live_scale
		traffic.active_budget=maxi(4,traffic.active_budget-2)
		traffic.detail_budget=maxi(0,traffic.detail_budget-1)
		pedestrian_budget=maxi(2,pedestrian_budget-2)
		if live_scale<=0.57:
			light.shadow_enabled=false
			get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	elif high_fps_samples>=6:
		high_fps_samples=0
		live_scale=minf([0.58,0.72,1.0][quality],live_scale+0.04)
		get_viewport().scaling_3d_scale=live_scale
		traffic.active_budget=mini([6,10,20][quality],traffic.active_budget+1)
		traffic.detail_budget=mini([0,2,4][quality],traffic.detail_budget+1)
		pedestrian_budget=mini([6,12,22][quality],pedestrian_budget+1)
		if live_scale>=0.68 and quality>0:light.shadow_enabled=true
		if live_scale>=0.90 and quality==2:
			get_viewport().msaa_3d=Viewport.MSAA_2X


func apply_renderer_features() -> void:
	var renderer:=RenderingServer.get_current_rendering_method()
	# Forward+ effects are only activated on the separate experimental high-end build.
	if renderer=="forward_plus":
		environment.ssao_enabled=quality>=1
		environment.ssil_enabled=quality==2
		environment.ssr_enabled=quality==2
		environment.glow_enabled=quality>=1
		environment.glow_intensity=0.35
		environment.ssao_radius=1.2
	elif renderer=="mobile":
		environment.glow_enabled=quality==2
		environment.glow_intensity=0.30
	print("RENDER PROFILE ",renderer," quality=",quality)

func apply_audio_settings() -> void:
	car.sound_gain=AUDIO_LEVELS[engine_volume]
	car.horn_gain=AUDIO_LEVELS[horn_volume]

func apply_driving_experience() -> void:
	car.set_driving_experience(unlimited_drive,Driver.Gearbox.FREE_LIMITS[unlimited_preset],high_speed_assist)

func save_profile() -> void:
	if not profile_ready or not loaded:return
	if "--atlas-preview" in OS.get_cmdline_user_args() or "--graphics-preview" in OS.get_cmdline_user_args():return
	car.save_progress()
	var cfg:=ConfigFile.new()
	cfg.set_value("drive","model",car.model)
	cfg.set_value("drive","paint",car.paint_index)
	cfg.set_value("drive","trip",trip_km)
	cfg.set_value("drive","weather",weather)
	cfg.set_value("drive","traffic",traffic_level)
	cfg.set_value("drive","quality",quality)
	cfg.set_value("drive","fps",target_fps)
	cfg.set_value("drive","adaptive",adaptive_graphics)
	cfg.set_value("drive","unlimited_drive",unlimited_drive)
	cfg.set_value("drive","unlimited_preset",unlimited_preset)
	cfg.set_value("drive","high_speed_assist",high_speed_assist)
	cfg.set_value("drive","engine_volume",engine_volume)
	cfg.set_value("drive","horn_volume",horn_volume)
	cfg.set_value("drive","camera",camera_mode)
	cfg.set_value("drive","destination",route_target)
	cfg.set_value("drive","destination_height",route_target_height)
	cfg.set_value("drive","has_route",not route.is_empty() and cursor<route.size())
	cfg.set_value("drive","name",dest_name)
	jobs.save_to(cfg)
	parking.save_to(cfg)
	styles.save_to(cfg)
	progression.save_to(cfg)
	traffic_schedule.save_to(cfg)
	var status:=ProfileStorage.replace_text(PROFILE,cfg.encode_to_text())
	if status!=OK:push_warning("Could not save NCR profile: "+error_string(status))

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED:
		benchmark_app_paused=true
		benchmark_last_usec=0
	elif what==NOTIFICATION_APPLICATION_RESUMED:
		benchmark_app_paused=false
		benchmark_last_usec=0
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if profile_ready:save_profile()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if profile_ready:save_profile()
		await close_game()

var closing := false
func close_game() -> void:
	if closing:return
	closing = true
	if is_instance_valid(car):car.stop_audio()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

var changing_scene := false
func leave() -> void:
	if changing_scene or closing:return
	changing_scene = true
	if loaded:
		save_profile()
		car.stop_audio()
		await get_tree().create_timer(0.15).timeout
	get_tree().change_scene_to_file("res://main.tscn")

func capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("atlas-home.png")
	if loaded:
		screen.open_pause()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-pause.png")
		screen.open_garage()
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-garage.png")
		screen.open_search()
		screen.query.text = "New Colony"
		screen.refresh_search("New Colony")
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-search.png")
		var hits := atlas.search("New Colony Gurugram")
		if not hits.is_empty():set_destination(hits[0])
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-route.png")
		screen.close_panel()
		await get_tree().create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-driving.png")
		toggle_camera()
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-cockpit.png")
		camera_mode=0
		car.set_cockpit(false)
		update_camera(1.0)
		choose_vehicle(19,3)
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-supercar.png")
		camera_mode=3
		update_camera(1.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-cinematic.png")
		camera_mode=0
		cycle_weather()
		update_camera(1.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-sunset.png")
		cycle_weather()
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-night.png")
	get_tree().quit()

func capture_graphics() -> void:
	if not loaded:
		get_tree().quit(1)
		return
	# Captures a consistent 3D scene with real data, no mockup or postprocessing.
	screen.close_panel()
	traffic.tick(0.6)
	for i in range(8):pedestrians.tick(0.6)
	await get_tree().physics_frame
	choose_vehicle(0,3)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("atlas-graphics-day.png")
	camera_mode=3
	update_camera(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("atlas-graphics-car.png")
	choose_vehicle(15,5)
	update_camera(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("atlas-graphics-offroad.png")
	choose_vehicle(21,4)
	update_camera(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("atlas-graphics-wedge.png")
	# Second actual location view, using the same offline road graph.
	var places:=atlas.search("New Colony Gurugram")
	if not places.is_empty():
		spawn_place(places[0])
		await get_tree().physics_frame
		for i in range(8):pedestrians.tick(0.6)
		camera_mode=0
		update_camera(1.0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-graphics-gurugram.png")
	var business_places:=atlas.search("Cyber City")
	for place in business_places:
		if String(place[3])!="locality":continue
		spawn_place(place)
		await get_tree().physics_frame
		camera_mode=0
		update_camera(1.0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-graphics-business.png")
		break
	for index in [2,11,22]:
		var source:=preload("res://scripts/vehicle_art.gd").daily_car_path(index)
		if not ResourceLoader.exists(source):continue
		choose_vehicle(index,[0,5,2][[2,11,22].find(index)])
		camera_mode=3
		update_camera(1.0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-daily-%d.png"%index)
	camera_mode=0
	cycle_weather()
	update_camera(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("atlas-graphics-sunset.png")
	# Genuine map screenshots with a current heading and destination, not mockups.
	var destinations:=atlas.search("Malviya Nagar Metro Station")
	if not destinations.is_empty():
		set_destination(destinations[0])
		if screen.panel_open and is_instance_valid(screen.active_route_map):
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("atlas-map-local.png")
			screen.active_route_map.fit_route()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("atlas-map-full.png")
	get_tree().quit()
