extends RefCounted

enum Period { NIGHT, DAY, RUSH }
const LABELS: Array[String]=["Night","Daytime","Rush hour"]

var enabled:=false
var minute:=330.0
var allowance:=-1.0

static func period_at(value: float) -> Period:
	var hour:=fposmod(value,1440.0)/60.0
	if hour<6.0 or hour>=22.0:return Period.NIGHT
	if (hour>=7.0 and hour<10.0) or (hour>=16.0 and hour<19.0):return Period.RUSH
	return Period.DAY

func advance(delta: float,capacity: int) -> int:
	if not enabled:
		allowance=-1.0
		return -1
	if is_finite(delta) and delta>0.0:
		minute=fposmod(minute+delta,1440.0)
	else:
		delta=0.0
	if allowance<0.0:allowance=float(capacity)
	var factor: float=[0.40,0.72,1.0][period_at(minute)]
	allowance=move_toward(clampf(allowance,0.0,float(capacity)),float(capacity)*factor,delta*0.32)
	return clampi(roundi(allowance),0,capacity)

func display() -> String:
	if not enabled:return "Off"
	return "%02d:%02d · %s"%[floori(minute/60.0),floori(fmod(minute,60.0)),LABELS[period_at(minute)]]

func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("traffic_schedule","enabled",enabled)
	cfg.set_value("traffic_schedule","minute",minute)

func restore_from(cfg: ConfigFile) -> void:
	enabled=bool(cfg.get_value("traffic_schedule","enabled",false))
	var saved: Variant=cfg.get_value("traffic_schedule","minute",330.0)
	minute=fposmod(float(saved),1440.0) if (saved is float or saved is int) and is_finite(float(saved)) else 330.0
	allowance=-1.0
