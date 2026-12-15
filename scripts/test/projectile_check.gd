## Headless regression for projectile ownership. Exercise the actual sprite layers and
## additive instance buffer, including live setting changes and shots aimed at the camera.
extends SceneTree

## Simulation pool limits for the saturation check.
const C := preload("res://scripts/data/combat_data.gd")
const HD := preload("res://scripts/data/hostile_data.gd")

## Number of failed checks, used for the process exit code.
var failures: int = 0


func _initialize() -> void:
	call_deferred("_check")


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _count(sprites: WorldSprites, key: String) -> int:
	var layer: MultiMesh = sprites.layers.get(key)
	return layer.visible_instance_count if layer != null else 0


func _frame(sim: Sim, sprites: WorldSprites, fx: WorldFx, enabled: bool) -> void:
	fx.effects_enabled = enabled
	sprites.update(sim, MovementData.TICK, Vector3.RIGHT, 1.0, fx.effects_enabled)
	fx.update(sim, sprites, MovementData.TICK)


func _check() -> void:
	var sim := Sim.new(1)
	var sprites := WorldSprites.new()
	var fx := WorldFx.new()
	var cam := Camera3D.new()
	root.add_child(sprites)
	root.add_child(fx)
	root.add_child(cam)
	cam.position = Vector3.BACK * 10.0
	cam.current = true
	var path: String = Arsenal.weapon_row("shadow_bolt")["sprite"]
	var spr: int = sim.shots.sprite_id(path)
	sim.shots.fire("shadow_bolt", spr, Vector3.ZERO, Vector3.RIGHT, 24.0, 2.0, 1.0, 0.3)
	sim.shots.fire("meteor_call", spr, Vector3.UP, Vector3.DOWN, 10.0, 2.0, 0.0, 0.0)
	sim.shots.fire("shadow_blast", spr, Vector3.ZERO, Vector3.LEFT, 10.0, 2.0, 0.0, 0.0)
	sim.hostile_shots.fire(Vector3.ZERO, Vector3.BACK * 10.0, 2.0, 1.0, 0.3)
	_frame(sim, sprites, fx, true)
	_expect(fx.drawn == 3 and fx.visible, "First frame needs bolt, meteor and hostile cores")
	_expect(not sprites.layers.has("s:" + path) and not sprites.layers.has("h:"), "Loaded legacy shot textures with FX on")
	_frame(sim, sprites, fx, true)
	_expect(fx.drawn == 4, "Only the cross-camera shot should gain a trail")
	var orb: Weapon = sim.arsenal.add_weapon("orb_shield")
	var wheel := sim.arsenal.add_weapon("wheel_of_eyes") as WheelOfEyesSpell
	wheel.at.append(Vector3.RIGHT)
	wheel.dir.append(Vector2.RIGHT)
	var mine := sim.arsenal.add_weapon("bone_mines") as BoneMinesSpell
	mine.at.append(Vector3.LEFT)
	mine.age.append(0.0)
	for enabled: bool in [false, true, false, true]:
		_frame(sim, sprites, fx, enabled)
		_expect(_count(sprites, "s:" + path) == (0 if enabled else 3), "Wrong friendly shot count")
		_expect(_count(sprites, "h:") == (0 if enabled else 1), "Wrong enemy shot count")
		_expect(_count(sprites, "b:" + str(orb.row["sprite"])) == (0 if enabled else sprites.body_at.size()), "Orb fallback")
		_expect(_count(sprites, "p:" + str(wheel.row["sprite"])) == (0 if enabled else 1), "Wheel fallback")
		_expect(_count(sprites, "p:" + str(mine.row["sprite"])) == 1, "Missing stationary mine")
		_expect(fx.visible == enabled and (fx.mm.visible_instance_count > 0) == enabled, "Stale FX batch")
	# Every slot needs room for a core plus a wake, even in the presence of other effects.
	sim.shots.life.fill(0.0)
	sim.hostile_shots.life.fill(0.0)
	for i in C.SHOT_POOL:
		sim.shots.fire("bone_spear", spr, Vector3.ZERO, Vector3.RIGHT, 24.0, 2.0, 1.0, 0.3)
	for i in HD.SHOT_POOL:
		sim.hostile_shots.fire(Vector3.ZERO, Vector3.LEFT * 10.0, 2.0, 1.0, 0.3)
	_frame(sim, sprites, fx, true)
	_frame(sim, sprites, fx, true)
	_expect(fx.drawn > 2 * (C.SHOT_POOL + HD.SHOT_POOL), "FX buffer clipped at full shot count")
	fx.free()
	sprites.free()
	cam.free()
	print("projectile_check: slots=%d failures=%d" % [C.SHOT_POOL + HD.SHOT_POOL, failures])
	quit(1 if failures else 0)
