extends RefCounted

const SHUTTLE_REWARD:=1
const CARGO_REWARD:=2

var rewards:=0
var best_kmh:=0.0

func record_step(before: Vector3,after: Vector3,delta: float) -> void:
	if delta<=0.0:return
	var motion:=Vector2(after.x-before.x,after.z-before.z)
	var record_distance:=best_kmh*delta/3.6
	if motion.length_squared()<=record_distance*record_distance:return
	var speed:=motion.length()*3.6/delta
	if is_finite(speed) and speed<=501.0:
		best_kmh=maxf(best_kmh,minf(500.0,speed))

func award_for_jobs(completed: Array[int]) -> int:
	var previous:=rewards
	if completed[0]>0:rewards|=SHUTTLE_REWARD
	if completed[1]>0:rewards|=CARGO_REWARD
	return rewards ^ previous

func style_limits() -> Vector2i:
	return Vector2i(3+int((rewards & SHUTTLE_REWARD)!=0),3+int((rewards & CARGO_REWARD)!=0))

func allowed_style(value: Vector2i) -> Vector2i:
	var limits:=style_limits()
	return Vector2i(value.x if value.x>=0 and value.x<limits.x else 0,value.y if value.y>=0 and value.y<limits.y else 0)

func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("progression","rewards",rewards)
	cfg.set_value("progression","best_kmh",best_kmh)

func restore_from(cfg: ConfigFile, completed: Array[int]) -> void:
	var saved: Variant=cfg.get_value("progression","rewards",0)
	rewards=(saved & 3) if saved is int else 0
	var speed: Variant=cfg.get_value("progression","best_kmh",0.0)
	best_kmh=clampf(float(speed),0.0,500.0) if (speed is float or speed is int) and is_finite(float(speed)) else 0.0
	award_for_jobs(completed)
