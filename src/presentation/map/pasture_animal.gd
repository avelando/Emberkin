class_name PastureAnimal
extends Sprite2D

const TEXTURE_PATH := "res://assets/world/animals/%s.svg"
const TEXTURE_SCALE := 1.25
const ORIGIN := Vector2(-50.0, -84.0)
const BREATH_SPEED := 2.2
const BREATH_AMOUNT := 0.025

var kind: StringName

var _elapsed := 0.0


func setup(animal_kind: StringName, spot: Vector2, is_mirrored: bool, phase: float) -> void:
	kind = animal_kind
	texture = load(TEXTURE_PATH % animal_kind)
	centered = false
	offset = ORIGIN * TEXTURE_SCALE
	position = spot
	scale = Vector2(-1.0 if is_mirrored else 1.0, 1.0) / TEXTURE_SCALE
	_elapsed = phase


func _process(delta: float) -> void:
	_elapsed += delta
	scale.y = (1.0 + sin(_elapsed * BREATH_SPEED) * BREATH_AMOUNT) / TEXTURE_SCALE
