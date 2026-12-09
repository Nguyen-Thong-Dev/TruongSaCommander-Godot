extends RefCounted
class_name AircraftColliderUtils

## V11.0.0 — Jolt Physics 60Hz Compound Collider Builder for All 10 Island & Shipborne Aircraft.
## Uses AnimatableBody3D (sync_to_physics = false, collision_layer = 1, collision_mask = 0)
## with multi-box shapes tightly hugging fuselages, wings, tail booms, stabilizers, nacelles & gear.
## Zero per-frame allocations via dirty-guarded CollisionShape3D.disabled updates.


static func build_compound_body(
	parent: Node3D,
	body_name: String,
	box_specs: Array[Dictionary]
) -> Dictionary:
	var body := AnimatableBody3D.new()
	body.name = body_name if not body_name.is_empty() else "AircraftCompoundCollider"
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("no_batch", true)

	var shapes: Array[CollisionShape3D] = []
	for i in range(box_specs.size()):
		var spec: Dictionary = box_specs[i]
		var sz_v: Variant = spec.get("size", Vector3.ONE)
		if not (sz_v is Vector3):
			continue
		var sz := sz_v as Vector3
		if sz.x <= 0.001 or sz.y <= 0.001 or sz.z <= 0.001:
			continue
		var pos_v: Variant = spec.get("pos", Vector3.ZERO)
		var pos := pos_v as Vector3 if pos_v is Vector3 else Vector3.ZERO
		var rot_v: Variant = spec.get("rot", Vector3.ZERO)
		var rot := rot_v as Vector3 if rot_v is Vector3 else Vector3.ZERO

		var col := CollisionShape3D.new()
		col.name = "%s_Box%d" % [body.name, i]
		var box := BoxShape3D.new()
		box.size = sz
		col.shape = box
		col.position = pos
		if rot != Vector3.ZERO:
			col.rotation = rot
		body.add_child(col)
		shapes.append(col)

	if parent != null:
		parent.add_child(body)

	return {
		"body": body,
		"shapes": shapes,
	}


static func set_compound_enabled(collider_data: Dictionary, enabled: bool) -> void:
	if collider_data.is_empty():
		return
	var shapes_v: Variant = collider_data.get("shapes", null)
	if not (shapes_v is Array):
		return
	var want_disabled := not enabled
	var shapes := shapes_v as Array
	for i in range(shapes.size()):
		var col_v: Variant = shapes[i]
		if col_v is CollisionShape3D:
			var col := col_v as CollisionShape3D
			if not is_instance_valid(col):
				continue
			if col.disabled == want_disabled:
				continue
			col.disabled = want_disabled


static func clear_compound_ref(collider_data: Dictionary) -> void:
	if collider_data.is_empty():
		return
	var shapes_v: Variant = collider_data.get("shapes", null)
	if shapes_v is Array:
		(shapes_v as Array).clear()
	collider_data.clear()
