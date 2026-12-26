class_name Sac
extends Entite
## Sac posé au sol : objets jetés, butin, ou sac d'un joueur capturé.

var contenu := []


func initialiser() -> void:
	nom = donnees.get("nom", "Sac")
	collision_layer = 0
	collision_mask = 0
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.maille("ressources/food-flour")
	var b := mi.mesh.get_aabb()
	mi.scale = Vector3.ONE * 0.55 / b.size.y
	add_child(mi)
	if donnees.get("joueur", false):
		var l := OmniLight3D.new()
		l.light_color = Color(0.4, 0.8, 1.0)
		l.omni_range = 5.0
		l.position.y = 1.0
		add_child(l)
