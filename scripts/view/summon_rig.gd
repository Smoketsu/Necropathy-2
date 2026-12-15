## One live skin per occupied host slot. Replaced on class or evolution change.
## Manual animation sampling keeps flight and contact tied to the simulation clock.
extends Node3D

## Rig paths and animation names.
const MD := preload("res://scripts/data/model_data.gd")
## Shared spectral shader, with a separate tint per form.
const GHOST := preload("res://shaders/ghost_model.gdshader")

## Model ID currently occupying this slot.
var form: String = ""
## The current rig, owned by this slot.
var body: Node3D
## The rig's manually driven animation player.
var animator: AnimationPlayer
## Shader specific to this form, used to keep the player visible.
var material: ShaderMaterial
## Phase of the walk or idle, cycles.
var phase: float = 0.0
## Set by sample and consumed by WorldModels.finish once per view update.
var drawn: bool = false


## Replace only the changed figure. The old form cannot overlap for a frame.
func equip(id: String, tint: Color, slot: int) -> void:
	if form == id:
		return
	if body != null:
		body.free()
	form = id
	phase = fposmod(float(slot) * 0.618034, 1.0)
	body = (load(MD.CAST + id + ".glb") as PackedScene).instantiate() as Node3D
	add_child(body)
	animator = body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var mesh := body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var src := mesh.get_active_material(0) as BaseMaterial3D
	material = ShaderMaterial.new()
	material.shader = GHOST
	material.set_shader_parameter("tex", src.albedo_texture)
	material.set_shader_parameter("glow", src.emission_texture)
	material.set_shader_parameter("tint", tint)
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Returns whether this figure should snap toward the attack target. Flight is
## normalised over the entire round trip. Other timers are in seconds.
func sample(delta: float, rate: float, age: float, timer: float, flight: float) -> bool:
	var clip: StringName = MD.WALK_ANIM if rate > 0.0 else MD.IDLE_ANIM
	var length: float = animator.get_animation(clip).length
	phase = fposmod(phase + delta * (rate if rate > 0.0 else 1.0) / length, 1.0)
	var at: float = phase * length
	var attack: float = animator.get_animation(MD.ATTACK_ANIM).length
	var contact: float = MD.CONTACT_PHASE * attack
	if flight >= 0.0:
		clip = MD.ATTACK_ANIM
		at = flight * attack
	elif age < attack - contact:
		clip = MD.ATTACK_ANIM
		at = contact + age
	elif timer > 0.0 and timer <= contact:
		clip = MD.ATTACK_ANIM
		at = contact - timer
	if animator.current_animation != clip:
		animator.play(clip)
	animator.seek(at, true)
	drawn = true
	return clip == MD.ATTACK_ANIM
