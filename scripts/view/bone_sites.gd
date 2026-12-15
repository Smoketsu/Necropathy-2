## The stage's vaults and altars in a single static mesh, with one extinguishable
## seal per pact. The ramp surface and approach markers come from the same Ground.
extends Node3D

## One live seal per altar.
var seals: Dictionary = {}
## Temporary stage geometry builder.
var tool := SurfaceTool.new()
## Ivory, basalt, and verdigris vertex colours.
const BONE := Color("ebd9b2")
const STONE := Color("403552")
const JADE := Color("54ecd7")


func build(sim: Sim) -> void:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for o: MapObject in sim.objects:
		if o is RibVault:
			_vault(o, sim.ground)
			any = true
		elif o is PactAltar:
			_altar(o)
			any = true
	if any:
		var body := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		tool.generate_normals()
		body.mesh = tool.commit()
		body.material_override = mat
		add_child(body)
	tool.clear()


func _process(delta: float) -> void:
	for site: PactAltar in seals:
		var seal: MeshInstance3D = seals[site]
		seal.visible = not site.used
		if seal.visible:
			seal.rotate_y(delta)


## Tapered hexagonal tube. Winding follows Godot's clockwise front faces.
func _bone(a: Vector3, b: Vector3, r: float, tip: float, color: Color = BONE) -> void:
	var axis := (b - a).normalized()
	var cross := Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT
	var u := axis.cross(cross).normalized()
	tool.set_color(color)
	for i in 6:
		var v := u.rotated(axis, TAU * (i + 1) / 6.0)
		for pt: Vector3 in [a + u*r, b + u*tip, b + v*tip, a + u*r, b + v*tip, a + v*r]:
			tool.add_vertex(pt)
		u = v


func _altar(o: PactAltar) -> void:
	var p := o.pos
	_bone(p - Vector3.UP * 0.65, p + Vector3.UP * 0.35, 1.65, 1.52, STONE)
	_bone(p + Vector3.UP * 0.35, p + Vector3.UP * 0.49, 1.52, 1.40)
	_bone(p + Vector3.UP * 0.49, p + Vector3.UP * 1.1, 1.40, 0.7, STONE)
	_bone(p + Vector3.UP * 1.1, p + Vector3.UP * 1.22, 0.7, 0.01)
	for i in 6:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0)
		var base := p + d * 1.18 + Vector3.UP * 0.35
		var bend := p + d * 1.58 + Vector3.UP * 1.60
		_bone(base, bend, 0.23, 0.17)
		_bone(bend, p + d * 1.35 + Vector3.UP * (2.4 + i % 2), 0.17, 0.01)
	var gem := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.87
	gem.mesh = cube
	gem.position = p + Vector3.UP * 2.35
	gem.rotation = Vector3(0.615, 0.0, PI / 4)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("cf164c")
	glow.emission_enabled = true
	glow.emission = Color("bc0c3d")
	gem.material_override = glow
	add_child(gem)
	seals[o] = gem


func _vault(o: RibVault, ground: Ground) -> void:
	var ahead := Vector3(o.axis.x, 0, o.axis.y)
	var side := ahead.cross(Vector3.UP)
	for j in 7:
		var k: float = float(j) / 6.0
		var p := o.pos - ahead * o.length * (1.0 - k)
		p.y = ground.height(p.x, p.z)
		for sign_x: float in [-1.0, 1.0]:
			var right := side * sign_x
			var root := p + right * o.width
			root.y = ground.height(root.x, root.z)
			var bend := root + right * 0.54 + Vector3.UP * (0.84 + k)
			var tip := root + Vector3.UP * (1.52 + 1.75*k) - right * 0.46 + ahead * 0.5
			_bone(root - Vector3.UP * 0.38, bend, 0.26, 0.20)
			_bone(bend, tip, 0.20, 0.015)
			_bone(p + right * 0.35, root + Vector3.UP * 0.05, 0.09, 0.15)
			if j % 2 == 0:
				_bone(root + Vector3.UP * 0.12, root + Vector3.UP * 0.32, 0.32, 0.31, JADE)
