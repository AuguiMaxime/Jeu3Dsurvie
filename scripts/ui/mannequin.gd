class_name Mannequin
extends Control
## Un survivant en 3D dans l'interface. On le fait tourner en glissant la souris dessus.

var modele: Node3D
var camera: Camera3D
var angle := 0.35


func _init() -> void:
	# La vue 3D ne prend pas la souris : c'est ce contrôle qui reçoit les gestes et les objets lâchés
	var cadre := SubViewportContainer.new()
	cadre.stretch = true
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cadre)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	cadre.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	for l: Array in [[Vector3(-35, 35, 0), Color(1.0, 0.93, 0.82), 1.1], [Vector3(-20, 200, 0), Color(1.0, 0.66, 0.35), 0.8]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		vp.add_child(d)
	var socle := MeshInstance3D.new()
	var disque := CylinderMesh.new()
	disque.top_radius = 0.62
	disque.bottom_radius = 0.66
	disque.height = 0.06
	socle.mesh = disque
	socle.material_override = Modeles.materiau(Color(0.16, 0.18, 0.15))
	socle.position.y = -0.03
	vp.add_child(socle)
	modele = Modeles.scene(Apparence.MODELE)
	vp.add_child(modele)
	modele.scale *= 1.8 / Modeles.boite(modele).size.y
	camera = Camera3D.new()
	camera.fov = 30
	vp.add_child(camera)


func _ready() -> void:
	var anim: AnimationPlayer = modele.find_child("AnimationPlayer", true, false)
	anim.get_animation("Idle_Neutral").loop_mode = Animation.LOOP_LINEAR
	anim.play("Idle_Neutral")


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		angle += ev.relative.x * 0.01


func _process(_delta: float) -> void:
	modele.rotation.y = angle
