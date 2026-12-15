## Headless visual dispatch check. Exercise the real weapon classes and inspect the actual
## MultiMesh buffer without loading a level, drawing UI or changing user data.
extends SceneTree

## Weapon definitions and spell motif IDs.
const W := preload("res://scripts/data/weapon_data.gd")
## View-only constants.
const FX := preload("res://scripts/data/fx_data.gd")
## Existing simulation fixture with a deterministic stream of targets.
const Fight := preload("res://scripts/test/evolution_check.gd")


func _initialize() -> void:
	call_deferred("_check")


func _check() -> void:
	var failures: int = 0
	var seen: Dictionary = {}
	for row: Dictionary in W.ROWS:
		var id: String = row["id"]
		if not FX.SPELL_MOTIFS.has(id):
			continue
		for form: int in 2:
			var motif: int = int(FX.SPELL_MOTIFS[id]) + form
			var ok: bool = _fires(id, form == 1, motif)
			if not ok or seen.has(motif):
				push_error("Missing or repeated spell motif %s form %d" % [id, form])
				failures += 1
			else:
				seen[motif] = true
	print("spell_fx: motifs=%d failed=%d" % [seen.size(), failures])
	quit(0 if failures == 0 and seen.size() == 34 else 1)


func _fires(id: String, evolved: bool, wanted: int) -> bool:
	var sim := Sim.new(1)
	var w: Weapon = sim.arsenal.weapon(id)
	if w == null:
		w = sim.arsenal.add_weapon(id)
	if evolved:
		w.evolve(Arsenal.evolution_row(id))
	sim.god = true
	sim.fx = FxEvents.new()
	var inp := PlayerInput.new()
	var fx := WorldFx.new()
	var sprites := WorldSprites.new()
	root.add_child(fx)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0, 10, 10)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	if id == "bone_mines":
		inp.move = Vector2.DOWN
	var found: bool = false
	while sim.t < Fight.EVOLVED_FIGHT:
		if sim.state == Sim.State.CARDS:
			sim.pick(0)
			continue
		if sim.ticks % Fight.FIGHT_SPAWN_TICKS == 0:
			var angle: float = float(sim.ticks) * 0.16
			var target := Vector2(sim.motor.pos.x, sim.motor.pos.z) + Vector2.from_angle(angle) * Fight.FIGHT_SPAWN_DISTANCE
			sim.spawner.spawn_at(sim, Fight.FIGHT_KIND, target, 1.0 if id == "corpse_explosion" else Fight.FIGHT_HP_MULT)
		sim.step(inp)
		sprites.player_pos = sim.motor.pos
		sprites.body_off.clear()
		w.bodies(sim, sprites.body_off)
		sprites.body_at.clear()
		sprites.body_src.clear()
		for offset: Vector3 in sprites.body_off:
			sprites.body_at.append(sim.motor.pos + offset)
			sprites.body_src.append(w.id)
		fx.update(sim, sprites, 1.0 / 60.0)
		for index: int in fx.drawn:
			var encoded: int = int(fx.buf[index * WorldFx.STRIDE + 16])
			if (encoded >> WorldFx.SHAPE_BITS) == wanted:
				found = true
				break
		if found:
			break
	sprites.free()
	fx.free()
	camera.free()
	return found
