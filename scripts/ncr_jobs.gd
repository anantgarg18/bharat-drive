extends RefCounted

enum Stage { IDLE, PICKUP, IN_TRANSIT, COMPLETE, FAILED }
enum Type { SHUTTLE, CARGO }

const JOBS := [
	["Neighbourhood shuttle","Pick up a passenger in New Colony. Reach Sector 4 before the ride time expires.",3,1],
	["Market cargo","Collect a shipment at Sector 7 Extension Road. Deliver it to New Colony without losing the cargo.",2,3],
]
const STOP_RADIUS:=18.0
const STOP_SPEED:=1.4
const STOP_SECONDS:=0.8

var type:=Type.SHUTTLE
var stage:=Stage.IDLE
var pickup:=Vector2.ZERO
var dropoff:=Vector2.ZERO
var time_left:=0.0
var integrity:=100.0
var dwell:=0.0
var completed: Array[int]=[0,0]

func active() -> bool:
	return stage==Stage.PICKUP or stage==Stage.IN_TRANSIT

func start(index: int,origin: Vector2,destination: Vector2,ride_time: float) -> void:
	type=index
	stage=Stage.PICKUP
	pickup=origin
	dropoff=destination
	time_left=ride_time
	integrity=100.0
	dwell=0.0

func cancel() -> void:
	stage=Stage.IDLE
	dwell=0.0

func arrival_point() -> Vector2:
	return pickup if stage==Stage.PICKUP else dropoff

func arrival_label() -> String:
	var destination: Array=JOBS[type]
	return ("Pickup" if stage==Stage.PICKUP else "Drop-off")+" · "+str(destination[0])

func update(position: Vector3,speed: float,impact: float,delta: float) -> bool:
	if not active():return false
	if stage==Stage.IN_TRANSIT:
		if type==Type.SHUTTLE:
			time_left=maxf(0.0,time_left-delta)
			if time_left<=0.0:
				stage=Stage.FAILED
				return true
		elif impact>0.0:
			integrity=maxf(0.0,integrity-impact*5.0)
			if integrity<=0.0:
				stage=Stage.FAILED
				return true
	var point:=Vector2(position.x,position.z)
	if point.distance_squared_to(arrival_point())>STOP_RADIUS*STOP_RADIUS or absf(position.y-0.05)>1.6 or absf(speed)>STOP_SPEED:
		dwell=0.0
		return false
	dwell+=delta
	if dwell<STOP_SECONDS:return false
	dwell=0.0
	if stage==Stage.PICKUP:
		stage=Stage.IN_TRANSIT
	else:
		stage=Stage.COMPLETE
		completed[type]+=1
	return true

func status() -> String:
	match stage:
		Stage.PICKUP:return "Stop at the pickup"
		Stage.IN_TRANSIT:
			if type==Type.CARGO:return "Cargo condition %d%% · Stop at drop-off"%ceili(integrity)
			return "Passenger on board · %d:%02d left"%[ceili(time_left)/60,ceili(time_left)%60]
		Stage.COMPLETE:return "Passenger dropped off" if type==Type.SHUTTLE else "Cargo delivered"
		Stage.FAILED:return "Passenger ride timed out" if type==Type.SHUTTLE else "Cargo damaged"
	return ""

func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("jobs","type",type)
	cfg.set_value("jobs","stage",stage)
	cfg.set_value("jobs","pickup",pickup)
	cfg.set_value("jobs","dropoff",dropoff)
	cfg.set_value("jobs","time_left",time_left)
	cfg.set_value("jobs","integrity",integrity)
	cfg.set_value("jobs","completed",completed)

func restore_from(cfg: ConfigFile) -> void:
	if not cfg.has_section("jobs"):return
	type=clampi(int(cfg.get_value("jobs","type",0)),0,JOBS.size()-1)
	stage=clampi(int(cfg.get_value("jobs","stage",0)),Stage.IDLE,Stage.FAILED) # Both enums are serialized as integers.
	completed.assign([0,0])
	var totals: Variant=cfg.get_value("jobs","completed",[])
	if totals is Array:
		for index in range(mini(totals.size(),completed.size())):
			completed[index]=maxi(0,int(totals[index]))
	var from: Variant=cfg.get_value("jobs","pickup",Vector2.INF)
	var to: Variant=cfg.get_value("jobs","dropoff",Vector2.INF)
	if not valid_point(from) or not valid_point(to):
		cancel()
		return
	pickup=from
	dropoff=to
	time_left=bounded_number(cfg.get_value("jobs","time_left",0.0),0.0,900.0)
	integrity=bounded_number(cfg.get_value("jobs","integrity",100.0),0.0,100.0)

func valid_point(value: Variant) -> bool:
	return value is Vector2 and value.is_finite() and value.length_squared()<20000.0*20000.0

func bounded_number(value: Variant,minimum: float,maximum: float) -> float:
	if (value is float or value is int) and is_finite(float(value)):return clampf(float(value),minimum,maximum)
	return minimum
