extends RefCounted
const ProfileStorage = preload("res://scripts/profile_storage.gd")
const Catalog = preload("res://scripts/catalog.gd")
const SAVE := "user://career_v3.json"
const TITLES: Array[String] = ["First drive","Market delivery","Business express","Park tour","Capital shuttle","Northbound cargo","Evening circuit","City explorer","Heritage visit","West district run","Airport shuttle","Local courier","Metro connection","Expressway challenge","Industrial delivery","City grand tour","Old Delhi loop","Corporate shuttle","Park and return","NCR master route","Market morning","Metro feeder","Ring road express","Office park commute","Residential rounds","North plaza run","Sunset courier","Heritage circuit","West side delivery","City connections","Outer loop tour","Warehouse transfer","City night run","Garden district","Cross-city express","Service station run","Business district rounds","Eastern corridor","Long haul city","Capital delivery","Plaza parking","Boulevard sprint","NCR perimeter","Morning shuttle","Old town express","Urban marathon","Metro district tour","City logistics","Grand capital drive","Final NCR circuit"]
# Checkpoints are on the road grid, at the left-hand lane near junctions.
const STOPS: Array[Vector2] = [Vector2(-5,600),Vector2(-5,400),Vector2(-5,200),Vector2(-5,0),Vector2(-5,-200),Vector2(-5,-400),Vector2(-5,-600),Vector2(-205,-400),Vector2(-405,-200),Vector2(-605,0),Vector2(-405,400),Vector2(-205,600),Vector2(195,400),Vector2(395,200),Vector2(595,0),Vector2(395,-400),Vector2(195,-600),Vector2(5,800),Vector2(840,0),Vector2(0,-840),Vector2(-840,0),Vector2(0,840),Vector2(400,600),Vector2(-400,-600),Vector2(600,200),Vector2(-600,200)]
var sandbox := false
var fuel_sim := false
var damage_sim := false
var traffic_density := 2
var ghost := false
var spawn_index := 0
var free_destination := Vector2.ZERO
var has_destination := false
var auto_cycle := false
var cruise_limit := 0
var unlimited_drive:=false
var unlimited_preset:=3
var high_speed_assist:=true
var handling := 1
var engine_volume := 2
var cash := 2500
var completed: Array[int] = []
var vehicle := 0
var paint := 0
var odometer := 0.0
var fuel := 100.0
var health := 100.0
var mission := -1
var stage := 0
var elapsed := 0.0
var best_speed := 0.0
var wheel_control := true
var weather := 0
var quality := 1
var fps_cap := 30
var timed_bonus := 0

func route(index: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var count := 2 + int(clampi(index,0,49)/7.0)
	if index<20:
		count = 2 + int(index/5.0)
	for i in range(count):
		var pool := 18 if index<20 else STOPS.size()
		out.append(STOPS[posmod(index*3+i*5,pool)])
	return out

func job_type(index: int) -> String:
	if index%3==1: return "PARK & DELIVER"
	if index%3==2: return "TIMED ROUTE"
	return "CHECKPOINT TOUR"

func time_goal(index: int) -> float:
	return 75.0+float(route(index).size())*45.0

func target() -> Vector2:
	if mission<0:
		return Vector2.ZERO
	var r := route(mission)
	return r[clampi(stage,0,r.size()-1)]

func start(index: int) -> void:
	if sandbox: return
	mission = clampi(index,0,TITLES.size()-1)
	stage = 0
	elapsed = 0.0

func cancel() -> void:
	mission = -1
	stage = 0

func advance(pos: Vector2,speed: float,dt: float) -> String:
	odometer += absf(speed)*dt/1000.0
	best_speed = maxf(best_speed,absf(speed)*3.6)
	if not sandbox or fuel_sim:
		fuel = maxf(0.0,fuel-absf(speed)*dt/1000.0*1.1)
	else:
		fuel = 100.0
	if sandbox: return ""
	if mission<0:
		return ""
	elapsed += dt
	if pos.distance_to(target())>18.0:
		return ""
	if mission%3==1 and stage==route(mission).size()-1 and absf(speed)>1.4:
		return ""
	stage += 1
	if stage<route(mission).size():
		return "Checkpoint cleared"
	var reward := 350+mission*65
	timed_bonus = 150 if mission%3==2 and elapsed<=time_goal(mission) else 0
	reward += timed_bonus
	cash += reward
	if not completed.has(mission):
		completed.append(mission)
	mission = -1
	stage = 0
	save()
	return "Job complete! + Rs %d"%reward

func impact(amount: float) -> void:
	if not sandbox or damage_sim:
		health = clampf(health-amount,0.0,100.0)

func service() -> String:
	if not sandbox and cash<100:
		return "Need Rs 100 for service"
	if not sandbox: cash -= 100
	fuel = 100.0
	health = 100.0
	save()
	return "Free refuel and repair" if sandbox else "Refuelled and repaired"

func save_path() -> String:
	return "user://sandbox_v4.json" if sandbox else SAVE

func save() -> void:
	var status:=ProfileStorage.replace_text(save_path(),JSON.stringify({"cash":cash,"completed":completed,"vehicle":vehicle,"paint":paint,"odometer":odometer,"fuel":fuel,"health":health,"best_speed":best_speed,"mission":mission,"stage":stage,"elapsed":elapsed,"wheel_control":wheel_control,"weather":weather,"quality":quality,"fps_cap":fps_cap,"fuel_sim":fuel_sim,"damage_sim":damage_sim,"traffic_density":traffic_density,"ghost":ghost,"spawn_index":spawn_index,"unlimited_drive":unlimited_drive,"unlimited_preset":unlimited_preset,"high_speed_assist":high_speed_assist,"cruise_limit":cruise_limit,"handling":handling,"engine_volume":engine_volume,"has_destination":has_destination,"dest_x":free_destination.x,"dest_y":free_destination.y,"auto_cycle":auto_cycle}))
	if status!=OK:push_warning("Could not save career profile: "+error_string(status))

func restore() -> void:
	if not FileAccess.file_exists(save_path()):
		return
	var file := FileAccess.open(save_path(),FileAccess.READ)
	if not file:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return
	cash = maxi(0,int(data.get("cash",2500)))
	vehicle = clampi(int(data.get("vehicle",0)),0,Catalog.NAMES.size()-1)
	paint = clampi(int(data.get("paint",0)),0,Catalog.PAINTS.size()-1)
	odometer = maxf(0.0,float(data.get("odometer",0)))
	fuel = clampf(float(data.get("fuel",100)),0.0,100.0)
	health = clampf(float(data.get("health",100)),0.0,100.0)
	best_speed = clampf(float(data.get("best_speed",0)),0.0,300.0)
	mission = clampi(int(data.get("mission",-1)),-1,TITLES.size()-1)
	stage = 0 if mission<0 else clampi(int(data.get("stage",0)),0,route(mission).size()-1)
	elapsed = maxf(0.0,float(data.get("elapsed",0.0)))
	wheel_control = bool(data.get("wheel_control",true))
	weather = clampi(int(data.get("weather",0)),0,4)
	quality = clampi(int(data.get("quality",1)),0,2)
	fps_cap = 60 if int(data.get("fps_cap",30))==60 else 30
	fuel_sim = bool(data.get("fuel_sim",false))
	damage_sim = bool(data.get("damage_sim",false))
	traffic_density = clampi(int(data.get("traffic_density",2)),0,3)
	ghost = bool(data.get("ghost",false))
	spawn_index = clampi(int(data.get("spawn_index",0)),0,6)
	has_destination = bool(data.get("has_destination",false))
	free_destination = Vector2(float(data.get("dest_x",0.0)),float(data.get("dest_y",0.0)))
	if not free_destination.is_finite() or free_destination.length()>995.0: has_destination = false
	auto_cycle = bool(data.get("auto_cycle",false))
	unlimited_drive=bool(data.get("unlimited_drive",false))
	unlimited_preset=clampi(int(data.get("unlimited_preset",3)),0,5)
	high_speed_assist=bool(data.get("high_speed_assist",true))
	cruise_limit = clampi(int(data.get("cruise_limit",0)),0,3)
	handling = clampi(int(data.get("handling",1)),0,2)
	engine_volume = clampi(int(data.get("engine_volume",2)),0,3)
	if sandbox: cancel()
	completed.clear()
	var raw: Variant = data.get("completed",[])
	if raw is Array:
		for v in raw:
			var n := int(v)
			if n>=0 and n<TITLES.size() and not completed.has(n):
				completed.append(n)
