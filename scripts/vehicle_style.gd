extends RefCounted

const FINISHES: Array[String]=["Factory","Matte","Gloss","Pearl"]
const PLATES: Array[String]=["Stock","Ivory","Charcoal","Teal"]

var saved: Dictionary={}

func for_vehicle(index: int) -> Vector2i:
	return saved.get(index,Vector2i.ZERO)

func apply(index: int,style: Vector2i) -> void:
	if index<0 or index>=preload("res://scripts/catalog.gd").NAMES.size():return
	var valid:=Vector2i(clampi(style.x,0,FINISHES.size()-1),clampi(style.y,0,PLATES.size()-1))
	if valid==Vector2i.ZERO:saved.erase(index)
	else:saved[index]=valid

func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("garage","styles",saved)

func restore_from(cfg: ConfigFile) -> void:
	saved.clear()
	var records: Variant=cfg.get_value("garage","styles",{})
	if not records is Dictionary:return
	for index in records:
		if index is int and records[index] is Vector2i:apply(index,records[index])
