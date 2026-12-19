extends SceneTree

const Monsoon=preload("res://scripts/monsoon.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var scene:=preload("res://atlas.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	await process_frame
	var ok: bool=scene.loaded
	for quality in range(3):
		scene.quality=quality
		scene.apply_quality()
		for weather in [0,2]:
			ok=scenario(scene,quality,weather) and ok
	scene.car.stop_audio()
	await create_timer(0.15).timeout
	scene.queue_free()
	await process_frame
	if not ok:push_error("Monsoon lighting, surface restoration, state or streaming regression")
	else:print("PASS: repeated day/night showers in all three presets, exact fade and unchanged streaming/light budgets")
	quit(0 if ok else 1)

func scenario(scene: Node,quality: int,weather: int) -> bool:
	scene.weather=posmod(weather-1,4)
	scene.cycle_weather()
	var base_density: float=scene.environment.fog_density
	var base_lamps:=real_time_lights(scene)
	var initial_chunks: Array=scene.world.chunks.keys()
	var road: StandardMaterial3D=scene.world.road_mesh.material
	var dry_color:=road.albedo_color
	var dry_roughness:=road.roughness
	var guard: float=scene.world.resident_speed_limit(scene.car.position,Vector3.FORWARD,500.0/3.6,1.0/60.0)
	scene.screen.open_settings()
	var started:=false
	for control in scene.screen.body.find_children("*","Button",true,false):
		if control.text=="Start monsoon shower":
			control.pressed.emit()
			started=true
			break
	scene.update_monsoon(3.0)
	var mid: float=scene.monsoon.visual_step
	var progressing: bool=mid>0.0 and mid<1.0 and not scene.screen.panel_open
	scene.update_monsoon(3.0)
	var wet: bool=is_equal_approx(scene.monsoon.visual_step,1.0) and road.roughness<dry_roughness and road.albedo_color!=dry_color and scene.environment.fog_density>base_density
	var lights_same:=base_lamps==real_time_lights(scene)
	var chunks_same: bool=scene.world.chunks.keys()==initial_chunks
	var speed_same:=is_equal_approx(guard,scene.world.resident_speed_limit(scene.car.position,Vector3.FORWARD,500.0/3.6,1.0/60.0))
	scene.update_monsoon(Monsoon.HOLD_SECONDS)
	var held: bool=scene.monsoon.visual_step==1.0
	scene.update_monsoon(Monsoon.FADE_SECONDS*0.5)
	var fading: bool=scene.monsoon.visual_step>0.0 and scene.monsoon.visual_step<1.0
	scene.update_monsoon(Monsoon.FADE_SECONDS)
	var restored: bool=road.albedo_color==dry_color and is_equal_approx(road.roughness,dry_roughness) and is_equal_approx(scene.environment.fog_density,base_density) and not scene.monsoon.active()
	print("MONSOON preset ",quality," weather ",weather," | active lights ",base_lamps," | resident chunks ",initial_chunks.size())
	return started and progressing and wet and lights_same and chunks_same and speed_same and held and fading and restored

func real_time_lights(root_node: Node) -> int:
	var count:=0
	if root_node is Light3D and root_node.is_visible_in_tree():count=1
	for child in root_node.get_children():count+=real_time_lights(child)
	return count
