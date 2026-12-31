class_name RoadPlan
extends RefCounted

const ERASER := &"eraser"

var tool_id: StringName
var cells: Array[Vector2i] = []
var unchanged: Array[Vector2i] = []
var skipped: Dictionary[Vector2i, CommandResult.Code] = {}
var cost: Dictionary[StringName, int] = {}


func is_erasing() -> bool:
	return tool_id == ERASER


func is_empty() -> bool:
	return cells.is_empty() and skipped.is_empty()


func main_skip_code() -> CommandResult.Code:
	var counts: Dictionary[CommandResult.Code, int] = {}
	var main := CommandResult.Code.OK
	var most := 0
	for code: CommandResult.Code in skipped.values():
		counts[code] = counts.get(code, 0) + 1
		if counts[code] > most:
			most = counts[code]
			main = code
	return main


static func line(start: Vector2i, end: Vector2i, is_x_first: bool) -> Array[Vector2i]:
	var corner := Vector2i(end.x, start.y) if is_x_first else Vector2i(start.x, end.y)
	var found: Array[Vector2i] = [start]
	for target: Vector2i in [corner, end]:
		while found[-1] != target:
			found.append(found[-1] + (target - found[-1]).sign())
	return found


static func make(simulation: VillageSimulation, chosen_tool: StringName, stroke: Array[Vector2i]) -> RoadPlan:
	var plan := RoadPlan.new()
	plan.tool_id = chosen_tool
	var paved: Dictionary[Vector2i, StringName] = {}
	for road in simulation.get_roads():
		paved[road["cell"]] = road["road_id"]
	if plan.is_erasing():
		plan.cells.assign(stroke.filter(func(cell: Vector2i) -> bool: return paved.has(cell)))
		return plan
	var type := _find_type(simulation, chosen_tool)
	for cell in stroke:
		var result := simulation.check_road(cell, chosen_tool)
		if not result.is_ok():
			plan.skipped[cell] = result.code
		elif paved.get(cell, &"") == chosen_tool:
			plan.unchanged.append(cell)
		else:
			var total := _total_cost(type, plan.cells.size() + 1)
			if VillageQueries.find_missing(simulation, total).is_empty():
				plan.cells.append(cell)
				plan.cost = total
			else:
				plan.skipped[cell] = CommandResult.Code.INSUFFICIENT_RESOURCES
	return plan


static func _find_type(simulation: VillageSimulation, road_id: StringName) -> Dictionary:
	for type in simulation.get_road_types():
		if type["id"] == road_id:
			return type
	return {}


static func _total_cost(type: Dictionary, cell_count: int) -> Dictionary[StringName, int]:
	var total: Dictionary[StringName, int] = {}
	if type.is_empty():
		return total
	var unpaid := maxi(0, cell_count - int(type["paid_cells"]))
	var per_cost: int = type["cells_per_cost"]
	var batches := (unpaid + per_cost - 1) / per_cost
	if batches > 0:
		var cost: Dictionary = type["cost"]
		for resource_id: StringName in cost:
			total[resource_id] = int(cost[resource_id]) * batches
	return total
