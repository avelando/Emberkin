class_name BuildPanel
extends SidePanel

signal placement_requested(definition_id: StringName)

var cards: Dictionary[StringName, BuildCard] = {}


func refresh() -> void:
	super()
	if not can_refresh():
		return
	set_title(UiText.translate("build.title"))
	var simulation := session.simulation
	var buildings := simulation.catalog.buildings
	var open: Array[BuildCard] = []
	var maxed: Array[BuildCard] = []
	for index in buildings.size():
		var definition := buildings[index]
		if not definition.is_buildable:
			continue
		var card := _card_for(definition.id)
		card.refresh(simulation, definition, index)
		var is_maxed := VillageQueries.check_build_option(simulation, definition).code == CommandResult.Code.MAX_COUNT_REACHED
		card.visible = definition.is_demolishable or not is_maxed
		if is_maxed:
			maxed.append(card)
		else:
			open.append(card)
	var ordered := open + maxed
	for position in ordered.size():
		if ordered[position].get_index() != position:
			body.move_child(ordered[position], position)


func _card_for(definition_id: StringName) -> BuildCard:
	if not cards.has(definition_id):
		var card := BuildCard.new()
		card.chosen.connect(func(chosen_id: StringName) -> void: placement_requested.emit(chosen_id))
		body.add_child(card)
		cards[definition_id] = card
	return cards[definition_id]
