class_name WorkJob
extends RefCounted

var target: Object
var property: StringName
var rate: int
var goal: int


static func create(job_target: Object, job_property: StringName, job_rate: int, job_goal: int) -> WorkJob:
	var job := WorkJob.new()
	job.target = job_target
	job.property = job_property
	job.rate = job_rate
	job.goal = job_goal
	return job


func get_time_to_goal() -> int:
	var missing: int = goal - int(target.get(property))
	return maxi(1, (missing + rate - 1) / rate)


func accrue(step_ms: int) -> void:
	target.set(property, mini(goal, int(target.get(property)) + rate * step_ms))
