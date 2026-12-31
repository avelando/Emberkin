class_name HaulingMigration
extends RefCounted


func migrate(village: Dictionary) -> Variant:
	village["next_cargo_id"] = 1
	village["cargo"] = []
	village["roads"] = []
	village["road_credit"] = {}
	return village
