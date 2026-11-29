extends Node3D

const KNIGHT = preload("res://assets/characters/knight.glb")
const SHIELD = preload("res://assets/weapons/open_gate.glb")
const COUNTS := [60, 180, 360]
var crowd_index := 1
var hero_animation: AnimationPlayer
var crowd_frames := 0
var selection: OptionButton
var spacing := {}


class Troop:
	var body: Node3D
	var velocity := Vector3.ZERO
	var hp := 2
	var delay := 0.0
	var fade := 0.8
	var captain := false
	var animation: AnimationPlayer

var troops: Array[Troop] = []
var struck := {}
var hero := Node3D.new()
var camera := Camera3D.new()
var facing := Vector3.FORWARD
var hud := Label.new()
var health := 100
var kills := 0
var best := 0
var cooldown := 0.0
var charge := 0.0
var charge_hits := 0
var invulnerable := 0.0
var flash := 0.0
var burst: MeshInstance3D
var move_pad := Vector2.ZERO
var finger := -1
var pad_origin := Vector2.ZERO

func material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	return result

func box(parent: Node3D, size: Vector3, at: Vector3, surface: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = surface
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	parent.add_child(instance)
	instance.position = at
	return instance

func dress(body: Node3D, player: bool) -> AnimationPlayer:
	var model := KNIGHT.instantiate() as Node3D
	body.add_child(model)
	model.rotation.y = PI
	var helmet := model.find_child("Knight_Helmet", true, false) as Node3D
	if player and helmet:
		helmet.hide()
	for name_to_hide in ["1H_Sword_Offhand","Badge_Shield","Rectangle_Shield","Round_Shield","Spike_Shield","2H_Sword"]:
		var item := model.find_child(name_to_hide,true,false) as Node3D
		if item:
			item.hide()
	if player:
		var shield := SHIELD.instantiate() as Node3D
		var socket := model.find_child("Badge_Shield",true,false) as Node3D
		if socket:
			socket.get_parent().add_child(shield)
			shield.transform = socket.transform
		else:
			body.add_child(shield)
			shield.position = Vector3(-.43,1.0,-.38)
	var animator := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	for clip in ["Idle","Walking_A","Running_A"]:
		if animator.has_animation(clip):
			animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animate(animator,"Idle")
	return animator

func animate(animator: AnimationPlayer, clip: String) -> void:
	if animator.current_animation != clip and animator.has_animation(clip):
		animator.play(clip,.08)

func _ready() -> void:
	var grass := material(Color("#536548"))
	var stone := material(Color("#737c7c"))
	var gold := material(Color("#e9b955"))
	var armor := material(Color("#7e403c"))
	var metal := material(Color("#adb8ba"))
	box(self, Vector3(104,.2,94), Vector3(0,-.15,11), grass)
	box(self, Vector3(14,.04,56), Vector3(0,-.025,9), material(Color("#88775a")))
	box(self, Vector3(104,.03,10), Vector3(0,0,-32), material(Color("#385e6b")))
	box(self, Vector3(10,.55,13), Vector3(0,.02,-32), stone)
	for side in [-1,1]:
		box(self, Vector3(.48,1,13), Vector3(side*4.8,.6,-32), stone)
		box(self, Vector3(2.7,4,2.7), Vector3(side*6,2,-26), stone)
		for index in range(12):
			var x: float = side * (12.0 + float(index % 4)*7.1)
			var z := -22.0 + float(index / 4)*12.2
			box(self, Vector3(1.3,.65,1.7), Vector3(x,.25,z), stone).rotation.y = index*.7
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-42,-35,0)
	sun.light_energy = 1.25
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#d2ddf3")
	world.environment.ambient_light_energy = .58
	add_child(world)
	add_child(hero)
	hero.position.z = 15
	hero_animation = dress(hero, true)
	add_child(camera)
	camera.current = true
	camera.position = hero.position + Vector3(0,9,12)
	camera.rotation_degrees.x = -27
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and int(args[0]) in COUNTS:
		crowd_index = COUNTS.find(int(args[0]))
	else:
		var config := ConfigFile.new()
		if config.load("user://battle.cfg") == OK:
			crowd_index = clampi(config.get_value("battle","size",1),0,2)
	var rows := int(COUNTS[crowd_index] / 30.0)
	for company in range(3):
		for row in range(rows):
			for column in range(10):
				spawn(Vector3((company-1)*12+(column-4.5)*.98,0,5-row*1.05-abs(company-1)*3), armor, metal)
	spawn(Vector3(0,0,-14), material(Color("#7a456f")), metal, true)
	var ring := TorusMesh.new()
	ring.inner_radius = .83
	ring.outer_radius = 1.0
	ring.material = gold
	burst = MeshInstance3D.new()
	burst.mesh = ring
	add_child(burst)
	burst.hide()
	build_ui()

func spawn(at: Vector3, armor: Material, _metal: Material, captain := false) -> void:
	var troop := Troop.new()
	troop.body = Node3D.new()
	add_child(troop.body)
	troop.body.position = at
	troop.captain = captain
	troop.hp = 16 if captain else 2
	troop.animation = dress(troop.body, false)
	if captain:
		var marker := box(troop.body, Vector3(.27,.19,.27), Vector3(0,2.25,0), armor)
		marker.rotation.z = PI/4
	if captain:
		troop.body.scale *= 1.45
	troops.append(troop)

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.position = Vector2(20,16)
	hud.add_theme_font_size_override("font_size",22)
	hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_x",2)
	hud.add_theme_constant_override("shadow_offset_y",2)
	var row := HBoxContainer.new()
	layer.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.offset_left = -322
	row.offset_top = -65
	var sweep := Button.new()
	sweep.text = "Sweep [J]"
	sweep.custom_minimum_size = Vector2(98,49)
	row.add_child(sweep)
	sweep.pressed.connect(attack.bind(false))
	var bash := Button.new()
	bash.text = "Charge [K]"
	bash.custom_minimum_size = Vector2(110,49)
	row.add_child(bash)
	bash.pressed.connect(attack.bind(true))
	var restart := Button.new()
	restart.text = "Reset [R]"
	restart.custom_minimum_size = Vector2(95,49)
	row.add_child(restart)
	restart.pressed.connect(get_tree().reload_current_scene)
	var hint := Label.new()
	layer.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 18
	hint.offset_top = -46
	hint.text = "WASD / arrows · Drag on left to move"
	selection = OptionButton.new()
	layer.add_child(selection)
	selection.position = Vector2(20,79)
	for count in COUNTS:
		selection.add_item("%d troops" % count)
	selection.select(crowd_index)
	selection.item_selected.connect(change_crowd)

func change_crowd(index: int) -> void:
	var config := ConfigFile.new()
	config.set_value("battle","size",index)
	if config.save("user://battle.cfg") == OK:
		get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_J: attack(false)
			KEY_K: attack(true)
			KEY_R: get_tree().reload_current_scene()
	elif event is InputEventScreenTouch:
		if event.pressed and finger == -1 and event.position.x < get_viewport().get_visible_rect().size.x * .58:
			finger = event.index
			pad_origin = event.position
		elif not event.pressed and event.index == finger:
			finger = -1
			move_pad = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == finger:
		move_pad = ((event.position-pad_origin)/55).limit_length()

func attack(bash: bool) -> void:
	if cooldown > 0 or health == 0 or kills == troops.size():
		return
	if bash:
		cooldown = .85
		charge = .38
		charge_hits = 0
		struck.clear()
		animate(hero_animation,"Block_Attack")
		return
	cooldown = .31
	animate(hero_animation,"1H_Melee_Attack_Slice_Horizontal")
	best = maxi(best, hit(false))
	show_impact(2.8)

func show_impact(radius: float) -> void:
	burst.position = hero.position + Vector3.UP*.15 + facing*.8
	burst.scale = Vector3(radius,1,radius)
	flash = .12
	burst.show()

func hit(bash: bool) -> int:
	var count := 0
	for troop in troops:
		if troop.hp <= 0 or (bash and struck.has(troop)):
			continue
		var offset := troop.body.position - hero.position
		var forward := offset.dot(facing)
		var side := (offset - facing*forward).length()
		if bash:
			if forward < -.75 or forward > 2.2 or side > 1.65:
				continue
		elif offset.length() > 3.4 or forward < -.35:
			continue
		struck[troop] = true
		count += 1
		troop.hp -= 2 if bash else 1
		troop.delay = .34
		troop.velocity = (offset + facing*.8).normalized() * (14.0 if bash else 7.0)
		troop.velocity.y = 4.3 if bash else 2.1
		if troop.hp <= 0:
			kills += 1
			animate(troop.animation,"Death_A")
		else:
			animate(troop.animation,"Hit_A")
	return count

func _physics_process(dt: float) -> void:
	if health == 0 or kills == troops.size():
		hud.text = ("Hartbridge secured" if health > 0 else "Ilyra fell") + "   ·   Best hit %d   ·   Reset to retry" % best
		return
	cooldown -= dt
	flash -= dt
	invulnerable -= dt
	if flash <= 0: burst.hide()
	var move := move_pad + Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	move.x += float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	move.y += float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	if charge > 0:
		charge -= dt
		hero.position += facing * 22.0 * dt
		var count := hit(true)
		if count > 0:
			charge_hits += count
			best = maxi(best, charge_hits)
			show_impact(1.7)
	elif move.length() > .08:
		var direction := move.limit_length()
		facing = Vector3(direction.x,0,direction.y).normalized()
		hero.position += Vector3(direction.x,0,direction.y) * 7.2 * dt
	hero.position.x = clampf(hero.position.x,-48,48)
	hero.position.z = clampf(hero.position.z,-25,52)
	hero.rotation.y = lerp_angle(hero.rotation.y,atan2(-facing.x,-facing.z),minf(dt*18,1))
	camera.position = camera.position.lerp(hero.position+Vector3(0,9,12),minf(dt*7,1))
	if cooldown <= 0:
		animate(hero_animation,"Running_A" if move.length() > .08 else "Idle")
	spacing.clear()
	for troop in troops:
		if troop.hp > 0:
			var cell := crowd_cell(troop.body.position)
			if not spacing.has(cell):
				spacing[cell] = []
			spacing[cell].append(troop)
	for troop in troops:
		update_troop(troop,dt)
	hud.text = "HARTBRIDGE  ·  ILYRA VALE\nHP %d   ·   Defeated %d / %d   ·   Best hit %d   ·   %d FPS" % [health,kills,troops.size(),best,Engine.get_frames_per_second()]

func crowd_cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x),floori(at.z))

func update_troop(troop: Troop, dt: float) -> void:
	if not troop.body.visible:
		return
	troop.delay -= dt
	troop.body.position += troop.velocity*dt
	troop.velocity.x *= exp(-5*dt)
	troop.velocity.z *= exp(-5*dt)
	troop.velocity.y -= 16*dt
	if troop.body.position.y <= 0:
		troop.body.position.y = 0
		troop.velocity.y = 0
	if troop.hp <= 0:
		troop.fade -= dt
		troop.body.rotation.x = minf(PI/2,troop.body.rotation.x+dt*7)
		if troop.fade <= 0: troop.body.hide()
		return
	var offset := hero.position-troop.body.position
	offset.y = 0
	var distance := offset.length()
	if distance > 17:
		if troop.delay <= 0:
			animate(troop.animation,"Idle")
		return
	if troop.delay > 0:
		return
	var direction := offset.normalized()
	troop.body.rotation.y = atan2(-direction.x,-direction.z)
	var reach := 1.8 if troop.captain else 1.15
	if distance > reach:
		var travel := direction
		animate(troop.animation,"Walking_A")
		var cell := crowd_cell(troop.body.position)
		for x in range(-1,2):
			for z in range(-1,2):
				for other: Troop in spacing.get(cell+Vector2i(x,z),[]):
					if other == troop:
						continue
					var away := troop.body.position - other.body.position
					var gap := away.length_squared()
					if gap > .001 and gap < .65:
						travel += away.normalized() * (.8-sqrt(gap))
		troop.body.position += travel.limit_length() * (4.4 if troop.captain else 2.8) * dt
	elif invulnerable <= 0 and charge <= 0:
		animate(troop.animation,"1H_Melee_Attack_Chop")
		health = maxi(0,health-(15 if troop.captain else 3))
		invulnerable = .46
		troop.delay = .6
