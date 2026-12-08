## Sfx: the game's sound (GDD §12, §15.0 "Sound"), one node in the view. It
##   * makes the Music and SFX buses (sending to Master) with AudioServer.set_bus_count(), never
##     add_bus() (Godot 4.3's Web player inserts an added bus before Master and mutes everything);
##   * plays one-shot samples (SoundData.SOUNDS: N1's Kenney-built files, a random take each) through
##     a pool of MAX_VOICES players, with a per-sound cooldown and voice cap and a priority for the
##     full pool (a sound at its cap steals its own oldest voice; a full pool steals the oldest voice
##     of the lowest priority only if it is not above the new sound's, else the new sound is
##     dropped), so 300 deaths in a frame cost a handful of voices. Voices are counted by their
##     computed end time, so it behaves the same with a dummy audio driver. Positional sounds are
##     quieter with distance from the necromancer and culled past CULL_DISTANCE (no panning);
##   * reads, each frame, the fight's FxEvents (before WorldFx drains them: casts, hits, deaths,
##     blasts, bites, chain links) and detects the rest from the Sim's plain data: the ghosts'
##     slashes and arrows, hops (a pitch ladder up the chain), hard landings, Grave Steps, crystals
##     and gold collected, level-ups, damage taken, the boss's arrival, new enemy telegraphs, the
##     Reckoning, death and the clear; Main calls play() for unlock banners and the card pick, and
##     every Button and Slider gets hover / click sounds by itself (SceneTree.node_added);
##   * loops two sounds generated in code (filtered noise, a fixed seed): wind whose volume and
##     pitch follow horizontal speed (louder in a Grave Step), and a scrape while sliding;
##   * plays the music (SoundData.TRACKS): the title song, the graveyard song in a run, the Crimson
##     March while Sir Alaric lives or the Reckoning runs, crossfaded, ducked under the card screen,
##     the debug menu and the settings.
## On the Web nothing plays before the first click or key (the browser's audio gesture), so `?bot`
## with no click stays silent without errors. Main never makes one in the autotest or the
## self-check. View only: it reads the Sim and never changes it; its randomness (takes, pitch) is
## its own RandomNumberGenerator, never the sim's. `-- --sfx-log` prints what played, how often,
## what was dropped and the most voices of each sound at once (every 30 s and on exit).
class_name Sfx
extends Node

const SD := preload("res://scripts/data/sound_data.gd")

## The one-shot players (MAX_VOICES).
var voices: Array[AudioStreamPlayer] = []
## Sound id each voice plays ("" = never used).
var voice_id: PackedStringArray = PackedStringArray()
## Start and computed end of each voice, ms (Time.get_ticks_msec; view only).
var voice_start: PackedInt64Array = PackedInt64Array()
## See voice_start.
var voice_end: PackedInt64Array = PackedInt64Array()
## Priority of each voice's sound.
var voice_prio: PackedInt32Array = PackedInt32Array()
## Loaded takes per sound id: id -> Array of AudioStream.
var takes: Dictionary = {}
## Last start of each sound id, ms.
var last_play: Dictionary = {}
## Per sound id: [started, dropped, most voices at once] (the --sfx-log report).
var counts: Dictionary = {}
## Pitch and take randomness (view only, never the sim's RNG).
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## False on the Web until the first click or key (nothing plays before the browser allows audio).
var unlocked: bool = true
## True: print the report (`-- --sfx-log`).
var log_on: bool = false
## Real time of the next report, ms.
var next_log: int = 0
## Where positional sounds are heard from (the necromancer), m.
var listener: Vector3 = Vector3.ZERO
## A ui_confirm click asked for before this time is skipped (another UI sound replaced it), ms.
var confirm_quiet_until: int = 0

## Music players by track id.
var music: Dictionary = {}
## Crossfade gain of each track, 0..1.
var music_gain: Dictionary = {}
## The track that should be playing ("" = none).
var music_target: String = ""
## Current duck, dB (0 = none, down to MUSIC_DUCK_DB).
var duck_db: float = 0.0

## The wind loop's player and the slide scrape's player.
var wind: AudioStreamPlayer
## See wind.
var slide: AudioStreamPlayer
## Smoothed loop volumes, dB.
var wind_db: float = -80.0
## See wind_db.
var slide_db: float = -80.0
## Loudest each loop got, dB (the --sfx-log report).
var wind_peak: float = -80.0
## See wind_peak.
var slide_peak: float = -80.0

# --- What was already heard from the Sim (detected moments fire on a change) -------------

## The sim being watched (a new one resets the counters below).
var watched: Sim = null
## Crystals and gold collected, level, damage taken, chained hops, landings, Grave Steps when last seen.
var seen_crystals: int = 0
## See seen_crystals.
var seen_gold: int = 0
## See seen_crystals.
var seen_level: int = 1
## Weapons evolved so far (Arsenal.evolved_at.size()): a new one plays "evolve".
var seen_evolved: int = 0
## Altar challenges failed so far on the stage (summed over its altars): a new one plays "altar_fail".
var seen_altar_fails: int = 0
## See seen_crystals, HP.
var seen_taken: float = 0.0
## See seen_crystals.
var seen_hops: int = 0
## See seen_crystals.
var seen_landings: int = 0
## See seen_crystals.
var seen_steps: int = 0
## Latest sim tick whose ghost slashes were heard.
var seen_tick: int = 0
## The necromancer's jump flag last frame (NecroMotor.jumped); its vertical speed last frame, m/s.
var was_jumped: bool = false
## See was_jumped.
var prev_vy: float = 0.0
## A boss was alive last frame; the Reckoning was running last frame; the run's end was heard.
var boss_seen: bool = false
## See boss_seen.
var reckoning_seen: bool = false
## See boss_seen.
var end_heard: bool = false
## Charge lanes and slam discs on the ground last frame (a rise plays the telegraph).
var seen_marks: int = 0
## The debug menu or the settings were open last frame (open / close sounds).
var panel_was_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	log_on = OS.get_cmdline_user_args().has("--sfx-log")
	unlocked = not OS.has_feature("web")
	_setup_buses()
	for i in SD.MAX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = SD.BUS_SFX
		add_child(p)
		voices.append(p)
	voice_id.resize(SD.MAX_VOICES)
	voice_start.resize(SD.MAX_VOICES)
	voice_end.resize(SD.MAX_VOICES)
	voice_prio.resize(SD.MAX_VOICES)
	for id: String in SD.SOUNDS:
		var row: Dictionary = SD.SOUNDS[id]
		var list: Array = []
		for k in int(row["takes"]):
			var s: AudioStream = load(SD.SFX_DIR + String(row["file"]) + ("" if k == 0 else "_%d" % (k + 1)) + ".ogg")
			if s != null:
				list.append(s)
		takes[id] = list
	wind = _loop_player(make_loop(SD.WIND_LOWPASS, SD.WIND_GUST, 0.0, 17))
	slide = _loop_player(make_loop(SD.SLIDE_LOWPASS, 0.0, SD.SLIDE_GRIT, 29))
	get_tree().node_added.connect(_on_node_added)
	get_tree().auto_accept_quit = false
	next_log = Time.get_ticks_msec() + 30000


func _exit_tree() -> void:
	if log_on:
		report()


## A window close quits through quit_cleanly() (auto_accept_quit is off while Sfx exists).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_cleanly()


## Stops every player, lets the audio thread release the playbacks, then quits: a playback still
## alive at quit is reported as a leaked instance and its streams as resources still in use.
func quit_cleanly() -> void:
	unlocked = false
	for c: Node in get_children():
		(c as AudioStreamPlayer).stop()
	await get_tree().create_timer(SD.QUIT_DRAIN, true, false, true).timeout
	get_tree().quit()


## On the Web the first click, key or pad button unlocks the audio (the browser's gesture rule).
func _input(event: InputEvent) -> void:
	if unlocked:
		return
	if (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		unlocked = true
		var t: String = music_target
		music_target = ""
		set_music(t)


## Sets the bus volumes from linear levels 0..1 (the settings); 0 mutes the bus.
func set_volumes(master: float, music_level: float, sfx_level: float) -> void:
	var levels: Array[float] = [master, music_level, sfx_level]
	var names: Array[StringName] = [&"Master", SD.BUS_MUSIC, SD.BUS_SFX]
	for i in 3:
		var bi: int = AudioServer.get_bus_index(names[i])
		if bi < 0:
			continue
		AudioServer.set_bus_mute(bi, levels[i] <= 0.001)
		AudioServer.set_bus_volume_db(bi, linear_to_db(maxf(levels[i], 0.001)))


## Plays sound `id` (a SoundData.SOUNDS row); `at` is a world position for distance attenuation
## (Vector3.INF = heard everywhere at full volume); `pitch` multiplies the row's pitch.
func play(id: String, at: Vector3 = Vector3.INF, pitch: float = 1.0) -> void:
	if not unlocked or not SD.SOUNDS.has(id):
		return
	var row: Dictionary = SD.SOUNDS[id]
	var c: Array = counts.get(id, [0, 0, 0])
	counts[id] = c
	var now: int = Time.get_ticks_msec()
	var list: Array = takes[id]
	if list.is_empty() or now - int(last_play.get(id, -100000)) < int(row["gap"]):
		c[1] += 1
		return
	if id == "ui_confirm" and now < confirm_quiet_until:
		return
	var db: float = row["db"]
	if at != Vector3.INF:
		var d: float = at.distance_to(listener)
		if d > SD.CULL_DISTANCE:
			c[1] += 1
			return
		db -= SD.DISTANCE_ATTEN_DB * d / SD.CULL_DISTANCE
	var prio: int = row["prio"]
	var v: int = _pick_voice(id, int(row["voices"]), prio, now)
	if v < 0:
		c[1] += 1
		return
	last_play[id] = now
	var p: AudioStreamPlayer = voices[v]
	p.stream = list[rng.randi() % list.size()]
	p.volume_db = db
	var pv: float = row["var"]
	p.pitch_scale = maxf(0.05, float(row["pitch"]) * pitch * (1.0 + rng.randf_range(-pv, pv)))
	p.play()
	voice_id[v] = id
	voice_start[v] = now
	voice_end[v] = now + int(p.stream.get_length() / p.pitch_scale * 1000.0) + 1
	voice_prio[v] = prio
	c[0] += 1
	var same: int = 0
	for i in SD.MAX_VOICES:
		if voice_id[i] == id and now < voice_end[i]:
			same += 1
	c[2] = maxi(c[2], same)


## Plays a UI sound that replaces the generic click of the same press (the card pick): a click
## that just started is cut and one asked for right after is skipped.
func play_ui(id: String) -> void:
	var now: int = Time.get_ticks_msec()
	for i in SD.MAX_VOICES:
		if voice_id[i] == "ui_confirm" and now < voice_end[i] and now - voice_start[i] < 150:
			voices[i].stop()
			voice_end[i] = 0
	confirm_quiet_until = now + 150
	play(id)


## The voice to use for `id`, or -1 to drop it (see the header).
func _pick_voice(id: String, max_same: int, prio: int, now: int) -> int:
	var same: int = 0
	var oldest_same: int = -1
	var free: int = -1
	var victim: int = -1
	for i in SD.MAX_VOICES:
		if now >= voice_end[i]:
			if free < 0:
				free = i
			continue
		if voice_id[i] == id:
			same += 1
			if oldest_same < 0 or voice_start[i] < voice_start[oldest_same]:
				oldest_same = i
		if victim < 0 or voice_prio[i] < voice_prio[victim] \
				or (voice_prio[i] == voice_prio[victim] and voice_start[i] < voice_start[victim]):
			victim = i
	if same >= max_same:
		return oldest_same
	if free >= 0:
		return free
	if victim >= 0 and voice_prio[victim] <= prio:
		return victim
	return -1


## Crossfades to music track `id` (a SoundData.TRACKS key; "" = silence).
func set_music(id: String) -> void:
	if id == music_target:
		return
	music_target = id
	if not unlocked or id == "" or music.has(id):
		return
	var row: Dictionary = SD.TRACKS[id]
	var s := load(SD.MUSIC_DIR + String(row["file"])) as AudioStreamOggVorbis
	if s == null:
		return
	s.loop = true
	s.loop_offset = float(row["loop"])
	var p := AudioStreamPlayer.new()
	p.bus = SD.BUS_MUSIC
	p.stream = s
	p.volume_db = -80.0
	add_child(p)
	p.play()
	music[id] = p
	music_gain[id] = 0.0


## Each frame: the music's crossfade and duck (`ducked`: a menu covers the game), and, in a run
## (`sim` not null), the sounds detected from the Sim and its events, and the movement loops.
## `listener_at`: the necromancer's drawn position; `marks`: this frame's telegraphs (HazardMarks).
func update(sim: Sim, listener_at: Vector3, marks: Array, ducked: bool, panel_open: bool, delta: float) -> void:
	listener = listener_at
	if panel_open != panel_was_open:
		play("panel_open" if panel_open else "panel_close")
		panel_was_open = panel_open
	duck_db = move_toward(duck_db, SD.MUSIC_DUCK_DB if ducked else 0.0, absf(SD.MUSIC_DUCK_DB) * delta / SD.DUCK_TIME)
	if sim != null:
		_watch(sim, marks, delta)
	for id: String in music.keys():
		var g: float = move_toward(float(music_gain[id]), 1.0 if id == music_target else 0.0, delta / SD.MUSIC_FADE)
		music_gain[id] = g
		var p: AudioStreamPlayer = music[id]
		if g <= 0.0 and id != music_target:
			p.queue_free()
			music.erase(id)
			music_gain.erase(id)
			continue
		p.volume_db = float(SD.TRACKS[id]["db"]) + linear_to_db(maxf(g, 0.0001)) + duck_db
	if log_on and Time.get_ticks_msec() >= next_log:
		next_log = Time.get_ticks_msec() + 30000
		report()


## Detects this frame's moments from the Sim and plays them.
func _watch(sim: Sim, marks: Array, delta: float) -> void:
	var m: NecroMotor = sim.motor
	if sim != watched:
		watched = sim
		seen_crystals = sim.crystals
		seen_gold = sim.gold_picked
		seen_level = sim.level
		seen_evolved = sim.arsenal.evolved_at.size()
		seen_taken = sim.damage_taken
		seen_hops = m.hops_total
		seen_landings = m.landings
		seen_steps = m.steps_used
		seen_tick = sim.ticks
		was_jumped = m.jumped
	_events(sim)
	# The ghosts' attacks since the last frame: a warrior's slash, an archer's arrow, a mage's lob, a rogue's dash, a gargoyle's dive.
	var host: GhostHost = sim.host
	var heard: Dictionary = {}  # sound ids to play once each this frame (only membership is read)
	for g in host.size():
		var gw := sim.arsenal.weapons[host.owner[g]] as SummonClass
		var tk: int = host.slash_tick[g]
		if tk > seen_tick and tk <= sim.ticks:
			heard[SD.GHOST_SOUNDS.get(gw.id, "slash" if gw.stats.has("arc") else "arrow")] = true
		var lt: int = host.pounce_tick[g]
		if lt > seen_tick and lt <= sim.ticks:
			heard[SD.GHOST_LEAP_SOUNDS.get(gw.id, "")] = true
	seen_tick = sim.ticks
	for snd: String in heard:
		if snd != "":
			play(snd)
	# Movement.
	var hopped: bool = m.hops_total > seen_hops or (m.jumped and not was_jumped)
	if m.landings > seen_landings and -prev_vy > SD.LAND_MIN_FALL:
		play("land")
	if hopped:
		play("hop", Vector3.INF, 1.0 + minf(float(m.chain) * SD.HOP_LADDER_STEP, SD.HOP_LADDER_MAX))
	if m.steps_used > seen_steps:
		play("grave_step")
	seen_hops = m.hops_total
	seen_landings = m.landings
	seen_steps = m.steps_used
	was_jumped = m.jumped
	prev_vy = m.vel.y
	# Pickups, level, damage.
	if sim.crystals > seen_crystals:
		play("crystal")
	if sim.gold_picked > seen_gold:
		play("gold")
	if sim.level > seen_level:
		play("level_up")
	if sim.arsenal.evolved_at.size() > seen_evolved:
		play("evolve")
	seen_evolved = sim.arsenal.evolved_at.size()
	var fails: int = 0
	for o: MapObject in sim.objects:
		if o is EvoAltar:
			fails += (o as EvoAltar).fails
	if fails > seen_altar_fails:
		play("altar_fail")
	seen_altar_fails = fails
	if sim.damage_taken > seen_taken:
		play("hurt")
	seen_crystals = sim.crystals
	seen_gold = sim.gold_picked
	seen_level = sim.level
	seen_taken = sim.damage_taken
	# Telegraphs: a new charge lane, slam disc or a boss's lane, disc or Judgment.
	var n: int = 0
	var newest: Vector3 = Vector3.INF
	for mk: Dictionary in marks:
		var ty: String = mk["type"]
		if ty == "lane" or ty == "disc" or ty == "judge":
			n += 1
			newest = Vector3(float(mk["x"]), listener.y, float(mk["z"]))
	if n > seen_marks:
		play("telegraph", newest)
	seen_marks = n
	# The boss, the Reckoning, the end.
	var boss: bool = false
	for b: EnemyBehavior in sim.spawner.behaviours:
		if b != null:
			var d: Dictionary = b.bar(sim)
			if not d.is_empty() and bool(d["boss"]):
				boss = true
	if boss and not boss_seen:
		play("boss_arrive")
	boss_seen = boss
	if sim.reckoning.active and not reckoning_seen:
		play("reckoning")
	reckoning_seen = sim.reckoning.active
	if not end_heard and (sim.state == Sim.State.DEAD or sim.state == Sim.State.CLEARED):
		end_heard = true
		play("death" if sim.state == Sim.State.DEAD else "victory")
	set_music("boss" if boss or sim.reckoning.active else String(SD.STAGE_MUSIC.get(sim.stage["id"], "run")))
	_loops(m, sim.state == Sim.State.PLAYING, delta)


## Plays the sounds of the fight events waiting in the Sim's FxEvents (WorldFx drains them after).
func _events(sim: Sim) -> void:
	var ev: FxEvents = sim.fx
	if ev == null:
		return
	for e in ev.size():
		var src: String = ev.src[e]
		match ev.kind[e]:
			FxEvents.Kind.HIT:
				play(SD.HIT_SOUNDS.get(src, SD.HIT_DEFAULT), ev.pos[e])
			FxEvents.Kind.DEATH:
				play(SD.DEATH_SOUND, ev.pos[e])
			FxEvents.Kind.BLAST:
				play(SD.BLAST_SOUNDS.get(src, SD.BLAST_DEFAULT), ev.pos[e])
			FxEvents.Kind.CAST:
				play(SD.CAST_SOUNDS.get(src, SD.CAST_DEFAULT))
			FxEvents.Kind.ARC:
				play(SD.ARC_SOUND, ev.to[e])


## The wind (horizontal speed, a Grave Step boost) and the slide scrape (sliding on the ground).
func _loops(m: NecroMotor, playing: bool, delta: float) -> void:
	var spd: float = Vector2(m.vel.x, m.vel.z).length()
	var k: float = clampf((spd - SD.WIND_SPEED_START) / (SD.WIND_SPEED_FULL - SD.WIND_SPEED_START), 0.0, 1.0)
	var smooth: float = 1.0 - exp(-delta / SD.LOOP_SMOOTH)
	var w_target: float = lerpf(SD.WIND_DB_LOW, SD.WIND_DB_HIGH, k) + (SD.WIND_STEP_BOOST_DB if m.step_left > 0.0 else 0.0)
	if not playing or spd < SD.WIND_SPEED_START:
		w_target = -80.0
	wind_db = lerpf(wind_db, w_target, smooth)
	wind.pitch_scale = lerpf(SD.WIND_PITCH_LOW, SD.WIND_PITCH_HIGH, k)
	_drive(wind, wind_db)
	var ks: float = clampf(spd / SD.WIND_SPEED_FULL, 0.0, 1.0)
	var s_target: float = lerpf(SD.SLIDE_DB_LOW, SD.SLIDE_DB_HIGH, ks) if playing and m.sliding and m.on_ground and spd > 1.0 else -80.0
	slide_db = lerpf(slide_db, s_target, smooth)
	slide.pitch_scale = lerpf(SD.SLIDE_PITCH_LOW, SD.SLIDE_PITCH_HIGH, ks)
	_drive(slide, slide_db)
	wind_peak = maxf(wind_peak, wind_db)
	slide_peak = maxf(slide_peak, slide_db)


## Sets a loop's volume, starting it when it becomes audible and stopping it when it goes quiet.
func _drive(p: AudioStreamPlayer, db: float) -> void:
	p.volume_db = db
	var on: bool = unlocked and db > SD.LOOP_SILENT_DB
	if on and not p.playing:
		p.play()
	elif not on and p.playing:
		p.stop()


## A player on the SFX bus for a generated loop.
func _loop_player(s: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = SD.BUS_SFX
	p.stream = s
	p.volume_db = -80.0
	add_child(p)
	return p


## A seamless loop of filtered noise (SoundData LOOP_*): a one-pole low-pass at `lowpass`, slow
## gusts of share `gust`, sparse crackle of share `grit`, from a fixed seed (the same sound every
## launch); its tail is crossfaded into its head so the loop point cannot be heard.
static func make_loop(lowpass: float, gust: float, grit: float, seed_value: int) -> AudioStreamWAV:
	var n: int = int(SD.LOOP_RATE * SD.LOOP_SECONDS)
	var f: int = int(n * SD.LOOP_XFADE)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var raw := PackedFloat32Array()
	raw.resize(n + f)
	var y: float = 0.0
	for i in n + f:
		var x: float = r.randf() * 2.0 - 1.0
		if grit > 0.0 and r.randf() < grit * 0.02:
			x *= 6.0
		y += lowpass * (x - y)
		var g: float = 1.0 - gust * 0.5 * (1.0 + sin(TAU * SD.WIND_GUST_HZ * float(i) / float(SD.LOOP_RATE)))
		raw[i] = y * g
	for i in f:
		var k: float = float(i) / float(f)
		raw[i] = raw[i] * sqrt(k) + raw[n + i] * sqrt(1.0 - k)
	var peak: float = 0.0001
	for i in n:
		peak = maxf(peak, absf(raw[i]))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(raw[i] / peak * 0.9, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SD.LOOP_RATE
	w.stereo = false
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


## Adds the Music and SFX buses if missing, with set_bus_count() (see the header).
static func _setup_buses() -> void:
	for bus_name: StringName in [SD.BUS_MUSIC, SD.BUS_SFX]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.set_bus_count(idx + 1)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")


## Hover and click sounds on every Button and Slider that enters the tree.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var b := node as BaseButton
		b.mouse_entered.connect(play.bind("ui_hover"))
		b.focus_entered.connect(play.bind("ui_hover"))
		var back: bool = b is Button and (b as Button).text == "Back"
		b.pressed.connect(play.bind("ui_back" if back else "ui_confirm"))
	elif node is Slider:
		var s := node as Slider
		s.focus_entered.connect(play.bind("ui_hover"))
		s.value_changed.connect(func(_v: float) -> void: play("ui_slider"))


## Prints, per sound, how often it started, how often it was dropped (cooldown, cap, distance)
## and the most voices it held at once against its cap.
func report() -> void:
	var ids: Array = counts.keys()
	ids.sort()
	var parts := PackedStringArray()
	for id: String in ids:
		var c: Array = counts[id]
		parts.append("%s %d/%d peak %d/%d" % [id, c[0], c[1], c[2], int(SD.SOUNDS[id]["voices"])])
	print("[sfx] music=%s loudest wind %.0f dB slide %.0f dB; started/dropped, peak/cap: " % [music_target, wind_peak, slide_peak], ", ".join(parts))
