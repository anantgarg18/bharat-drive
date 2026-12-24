extends RefCounted

# The bay lies inside a source-mapped surface lot in Cyber City. The outline is authored.
const BAY:=Vector2(-2419.78,-761.32)
const APPROACH:=Vector2(-2409.0,-775.1)
const YAW:=2.47774
const SIZE:=Vector2(3.25,6.40)
const HOLD_TIME:=1.0
const TITLE:="Cyber City parking practice"

var active:=false
var completed:=0
var held_time:=0.0

func fits(dimensions: Vector3) -> bool:
	return dimensions.x<SIZE.x-0.20 and dimensions.z<SIZE.y-0.20

func tick(position: Vector3,yaw: float,speed: float,dimensions: Vector3,delta: float) -> bool:
	if not active:return false
	var angle:=yaw-YAW
	var parked:=absf(position.y-0.05)<0.30 and absf(speed)<0.27 and absf(cos(angle))>=0.956 and fits(dimensions)
	if parked:
		var offset:=(Vector2(position.x,position.z)-BAY).rotated(YAW).abs()
		var extent:=Vector2(absf(cos(angle))*dimensions.x+absf(sin(angle))*dimensions.z,
			absf(sin(angle))*dimensions.x+absf(cos(angle))*dimensions.z)*0.5
		parked=offset.x+extent.x<=SIZE.x*0.5 and offset.y+extent.y<=SIZE.y*0.5
	held_time=held_time+delta if parked else 0.0
	if held_time<HOLD_TIME:return false
	completed+=1
	cancel()
	return true

func cancel() -> void:
	active=false
	held_time=0.0

func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("parking","active",active)
	cfg.set_value("parking","completed",completed)

func restore_from(cfg: ConfigFile) -> void:
	completed=maxi(0,int(cfg.get_value("parking","completed",0)))
	active=bool(cfg.get_value("parking","active",false))
