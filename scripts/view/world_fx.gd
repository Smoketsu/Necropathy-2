## WorldFx: the view's cheap combat effects (GDD §11): the Skeleton Warrior's slash arcs.
## Everything is one MultiMesh of 2 × 2 quads with the procedural additive shader
## (shaders/fx.gdshader), so all effects cost one draw call and no textures; each frame
## the instances are written into one float buffer and handed over in one call. View only:
## it reads the Sim (GhostHost's slash record) and WorldSprites' drawn ghost positions,
## never writes either, and uses no RNG. Numbers in FxData.
class_name WorldFx
extends MultiMeshInstance3D

const FX := preload("res://scripts/data/fx_data.gd")

## Shape ids of the shader (INSTANCE_CUSTOM.x).
enum Shape { DOT, RING, CRESCENT, STREAK }

## Floats per instance in the MultiMesh buffer: a 3 × 4 transform, a colour, custom data.
const STRIDE: int = 20

## The instance buffer, rewritten each frame (instance_count × STRIDE floats).
var buf: PackedFloat32Array = PackedFloat32Array()
## Instances written this frame.
var n: int = 0
## The batch's MultiMesh.
var mm: MultiMesh


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)  # unit half-extents: an instance's basis carries its size
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/fx.gdshader")
	mat.set_shader_parameter("sweep_share", FX.SLASH_SWEEP_SHARE)
	quad.material = mat
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = FX.ARC_CAP
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400))  # effects roam the whole map
	buf.resize(mm.instance_count * STRIDE)


## Draws this frame's effects. `sprites` holds where each ghost is drawn.
func update(sim: Sim, sprites: WorldSprites) -> void:
	if not visible:
		return  # effects switched off: no work at all
	n = 0
	_slashes(sim, sprites)
	if n > 0:
		mm.buffer = buf
	mm.visible_instance_count = n


## One crescent per warrior ghost that slashed within SLASH_TIME, at its drawn position,
## sized to its real reach and arc, sweeping across the cone in front of it.
func _slashes(sim: Sim, sprites: WorldSprites) -> void:
	var host: GhostHost = sim.host
	for g in mini(host.size(), sprites.ghost_at.size()):
		if host.slash_tick[g] < 0:
			continue
		var age: float = float(sim.ticks - host.slash_tick[g]) * MovementData.TICK
		if age >= FX.SLASH_TIME:
			continue
		var w := sim.arsenal.weapons[host.owner[g]] as SummonClass
		var r: float = w.reach(sim)
		var yaw: float = host.slash_yaw[g]
		var fwd := Vector3(cos(yaw), 0.0, sin(yaw))
		var right := Vector3(-fwd.z, 0.0, fwd.x)
		var u: float = age / FX.SLASH_TIME
		var col: Color = FX.SLASH_COLOR_EVOLVED if w.evolved else FX.SLASH_COLOR
		col.a *= 1.0 - u * u  # holds, then fades out
		var at: Vector3 = sprites.ghost_at[g] + Vector3(0.0, FX.SLASH_HEIGHT, 0.0)
		emit(Shape.CRESCENT, at, right * r, fwd * r, Vector3.UP * r, col, u, FX.SLASH_INNER, float(w.stats["arc"]))


## Writes one instance: shape, centre, the quad's x / y / z axes (half-extents, m), colour,
## age (0..1) and the shape's two parameters. Past the batch's size the instance is dropped.
func emit(shape: int, at: Vector3, x: Vector3, y: Vector3, z: Vector3, col: Color, age: float, p1: float, p2: float) -> void:
	if n >= mm.instance_count:
		return
	var o: int = n * STRIDE
	buf[o] = x.x
	buf[o + 1] = y.x
	buf[o + 2] = z.x
	buf[o + 3] = at.x
	buf[o + 4] = x.y
	buf[o + 5] = y.y
	buf[o + 6] = z.y
	buf[o + 7] = at.y
	buf[o + 8] = x.z
	buf[o + 9] = y.z
	buf[o + 10] = z.z
	buf[o + 11] = at.z
	buf[o + 12] = col.r
	buf[o + 13] = col.g
	buf[o + 14] = col.b
	buf[o + 15] = col.a
	buf[o + 16] = float(shape)
	buf[o + 17] = age
	buf[o + 18] = p1
	buf[o + 19] = p2
	n += 1
