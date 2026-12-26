class_name Pnj
extends Entite
## Habitant du village.

func initialiser() -> void:
	nom = donnees["nom"]
	collision_layer = 8
	collision_mask = 1
	clips = {"repos": "Idle_Neutral", "salut": "Wave"}
	charger_modele(donnees["modele"], donnees.get("hauteur", 1.75))
	capsule(0.35, 1.75)
	var l := Label3D.new()
	l.text = nom
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = 2.1
	l.font_size = 44
	l.outline_size = 12
	l.pixel_size = 0.005
	l.visibility_range_end = 18.0
	l.modulate = Color(1.0, 0.9, 0.6)
	add_child(l)


func _physics_process(delta: float) -> void:
	animer(delta)
