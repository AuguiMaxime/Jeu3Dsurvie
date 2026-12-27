class_name Meubles
extends RefCounted
## Meubles des intérieurs. Repère de chaque meuble : dos contre le mur (z = 0), devant vers +Z, centré en x.

# nom : [largeur, profondeur, hauteur qui bloque, usage]. usage : ce qu'un habitant vient y faire
const FICHES := {
	"lit": [1.05, 2.1, 0.55, "lit"], "lit_double": [1.6, 2.1, 0.55, "lit"], "superpose": [1.05, 2.1, 1.9, "lit"], "lit_soin": [1.0, 2.1, 0.7, "soin"],
	"table_repas": [1.9, 1.95, 0.78, "assis"], "table_longue": [2.6, 1.95, 0.78, "assis"], "table_ronde": [1.6, 1.6, 0.78, "assis"],
	"bureau": [1.5, 1.45, 0.78, "travail"], "comptoir": [3.2, 1.5, 1.08, "travail"], "cuisine": [2.7, 0.65, 0.95, "travail"], "armoire": [1.15, 0.6, 2.0, ""], "commode": [1.0, 0.48, 0.85, ""],
	"rayonnage": [2.0, 0.65, 2.1, "travail"], "bibliotheque": [1.6, 0.38, 2.2, "debout"], "banc_eglise": [2.4, 1.0, 0.9, "assis"], "autel": [2.2, 1.2, 1.05, "travail"],
	"forge": [1.8, 1.2, 1.1, "travail"], "enclume": [1.0, 0.9, 0.85, "travail"], "ratelier": [1.8, 0.45, 1.7, "debout"], "cheminee": [1.7, 0.6, 2.6, "debout"], "etabli": [2.0, 0.85, 0.95, "travail"],
	"four_pain": [1.8, 1.4, 2.0, "travail"], "sacs": [1.7, 0.95, 0.8, ""], "caisses": [1.3, 1.3, 1.1, ""], "caisses_nourriture": [1.8, 0.8, 0.9, ""], "reserve": [1.3, 0.85, 0.95, "reserve"], "tonneaux": [2.1, 1.05, 1.1, ""],
	"foin": [2.2, 1.4, 1.2, "travail"], "registre": [1.0, 0.7, 1.1, "registre"], "poele": [0.8, 0.8, 1.2, "debout"], "tableau_noir": [2.2, 0.2, 0.0, "travail"],
	"canape": [2.75, 1.0, 0.8, "assis"], "canape_petit": [1.85, 0.9, 0.7, "assis"], "fauteuil": [0.95, 0.9, 0.8, "assis"], "buffet": [2.45, 0.58, 0.7, ""], "etagere_chene": [1.1, 0.42, 1.55, ""],
	"etagere_acier": [0.62, 0.55, 2.1, ""], "etagere_haute": [2.4, 0.78, 2.3, ""], "chevet": [0.55, 0.5, 0.55, ""], "plante": [0.75, 0.75, 0.8, ""], "pupitres": [1.6, 1.45, 0.75, "assis"], "vide": [0.6, 0.1, 0.0, ""], "coffre": [0.95, 0.56, 0.6, ""],
}
# Où l'on s'assoit : [x, z, rotation]
const SIEGES := {
	"table_repas": [[-0.45, 1.6, PI], [0.45, 1.6, PI]], "table_longue": [[-0.85, 1.6, PI], [0.0, 1.6, PI], [0.85, 1.6, PI]], "table_ronde": [[0.26, 1.41, PI + 0.4]],
	"canape": [[-0.6, 0.5, 0.0], [0.6, 0.5, 0.0]], "canape_petit": [[-0.4, 0.48, 0.0], [0.4, 0.48, 0.0]], "fauteuil": [[0.0, 0.45, 0.0]], "banc_eglise": [[-0.6, 0.38, 0.0], [0.6, 0.38, 0.0]],
	"pupitres": [[-0.36, 0.42, 0.0], [0.36, 0.42, 0.0]],
}
const BOIS := ["bois", Color(1.0, 0.76, 0.52)]
const BOIS_FONCE := ["bois", Color(0.78, 0.57, 0.39)]
const FER := ["metal", Color(0.24, 0.245, 0.25)]
const ACIER := ["metal", Color(0.55, 0.56, 0.57)]
const TISSUS := [Color(0.42, 0.16, 0.13), Color(0.17, 0.26, 0.33), Color(0.28, 0.32, 0.18), Color(0.50, 0.38, 0.20), Color(0.33, 0.24, 0.33)]
const LIVRES := [Color(0.35, 0.13, 0.10), Color(0.14, 0.22, 0.28), Color(0.20, 0.26, 0.15), Color(0.42, 0.33, 0.18), Color(0.16, 0.14, 0.13)]


## Ajoute le meuble. Les pièces faites main vont dans m, les modèles dans objets [nom, transform].
static func poser(nom: String, t: Transform3D, m: Maillage, objets: Array, alea: RandomNumberGenerator) -> void:
	var f: Array = FICHES[nom]
	if f[2] > 0.0:
		m.boites.append([Vector3(f[0] * 0.94, f[2], f[1] * 0.94), t * Transform3D(Basis(), Vector3(0, f[2] / 2.0, f[1] / 2.0))])
	var tissu := ["tissu", TISSUS[alea.randi() % TISSUS.size()]]
	match nom:
		"lit", "lit_double", "lit_soin":
			var l: float = f[0] - 0.05
			var cadre := FER if nom == "lit_soin" else BOIS
			_b(m, t, cadre, Vector3(l, 0.12, 2.0), Vector3(0, 0.30, 1.02))
			_b(m, t, cadre, Vector3(l, 0.75, 0.07), Vector3(0, 0.5, 0.05))
			_b(m, t, cadre, Vector3(l, 0.45, 0.07), Vector3(0, 0.3, 2.02))
			for x in [-l / 2 + 0.05, l / 2 - 0.05]:
				for z in [0.08, 1.98]:
					_b(m, t, cadre, Vector3(0.07, 0.3, 0.07), Vector3(x, 0.15, z))
			_b(m, t, ["lin", Color(0.78, 0.74, 0.64)], Vector3(l - 0.06, 0.17, 1.88), Vector3(0, 0.44, 1.03))
			_b(m, t, tissu if nom != "lit_soin" else ["lin", Color(0.55, 0.62, 0.60)], Vector3(l + 0.03, 0.08, 1.25), Vector3(0, 0.52, 1.36))
			for k in 2 if nom == "lit_double" else 1:
				_b(m, t, ["lin", Color(0.85, 0.82, 0.74)], Vector3(0.58, 0.12, 0.36), Vector3((k - 0.5) * 0.72 if nom == "lit_double" else 0.0, 0.57, 0.30), Vector3(0.12, 0, 0))
		"superpose":
			for y in [0.38, 1.45]:
				_b(m, t, BOIS, Vector3(1.0, 0.1, 2.0), Vector3(0, y, 1.02))
				_b(m, t, ["lin", Color(0.70, 0.66, 0.56)], Vector3(0.92, 0.13, 1.88), Vector3(0, y + 0.11, 1.03))
				_b(m, t, tissu, Vector3(0.96, 0.07, 1.2), Vector3(0, y + 0.18, 1.38))
				_b(m, t, ["lin", Color(0.82, 0.79, 0.70)], Vector3(0.55, 0.11, 0.32), Vector3(0, y + 0.22, 0.28))
			for x in [-0.48, 0.48]:
				for z in [0.05, 1.99]:
					_b(m, t, BOIS_FONCE, Vector3(0.08, 1.95, 0.08), Vector3(x, 0.975, z))
			for k in 4:
				_b(m, t, BOIS, Vector3(0.05, 0.05, 0.45), Vector3(0.52, 0.55 + k * 0.28, 1.65))
		"table_repas", "table_longue", "bureau", "etabli":
			var l: float = {"table_repas": 1.6, "table_longue": 2.5, "bureau": 1.45, "etabli": 1.95}[nom]
			var z: float = {"bureau": 0.95, "etabli": 0.42}.get(nom, 0.98)
			var p: float = {"bureau": 0.72, "etabli": 0.8}.get(nom, 0.82)
			var h := 0.9 if nom == "etabli" else 0.74
			_b(m, t, BOIS, Vector3(l, 0.05, p), Vector3(0, h, z))
			_b(m, t, BOIS_FONCE, Vector3(l - 0.16, 0.09, p - 0.14), Vector3(0, h - 0.07, z))
			for x in [-l / 2 + 0.08, l / 2 - 0.08]:
				for dz in [-p / 2 + 0.08, p / 2 - 0.08]:
					_b(m, t, BOIS_FONCE, Vector3(0.075, h - 0.02, 0.075), Vector3(x, h / 2 - 0.01, z + dz))
			if nom == "bureau":
				_b(m, t, BOIS_FONCE, Vector3(0.38, 0.55, 0.6), Vector3(-0.48, 0.42, z))
				for k in 3:
					_b(m, t, ["lin", Color(0.80, 0.76, 0.62)], Vector3(0.21, 0.012, 0.29), Vector3(0.1 + k * 0.17, h + 0.03 + k * 0.004, z + 0.02 * k), Vector3(0, 0.2 * k - 0.2, 0))
				_o(objets, t, "mobilier/chaise", Vector3(0, 0, 0.36), 0.0)
				_o(objets, t, "mobilier/livres", Vector3(-0.45, h + 0.025, z), 0.3, 0.8)
			elif nom == "etabli":
				_b(m, t, BOIS, Vector3(l - 0.2, 0.05, p - 0.2), Vector3(0, 0.25, z))
				_b(m, t, FER, Vector3(0.22, 0.2, 0.16), Vector3(-0.75, h + 0.12, z + 0.25))
				_b(m, t, ACIER, Vector3(0.45, 0.03, 0.07), Vector3(0.2, h + 0.04, z), Vector3(0, 0.5, 0))
				_b(m, t, FER, Vector3(0.08, 0.07, 0.16), Vector3(0.7, h + 0.06, z + 0.1))
				_o(objets, t, "ressources/parts-pile-small", Vector3(-0.2, h + 0.02, z - 0.15), 0.6, 0.45)
			else:
				for x in ([-0.45, 0.45] if nom == "table_repas" else [-0.85, 0.0, 0.85]):
					_o(objets, t, "mobilier/chaise", Vector3(x, 0, z - 0.62), 0.0)
					_o(objets, t, "mobilier/chaise", Vector3(x, 0, z + 0.62), PI + alea.randf_range(-0.2, 0.2))
					_assiette(m, t, Vector3(x, h + 0.025, z + 0.2))
				_o(objets, t, "mobilier/vase", Vector3(0, h + 0.025, z), 0.0, 0.7)
		"table_ronde":
			_o(objets, t, "mobilier/table_ronde", Vector3(0, 0, 0.8), 0.0)
			for k in 3:
				var a := k * TAU / 3 + 0.4
				_o(objets, t, "mobilier/chaise", Vector3(sin(a) * 0.66, 0, 0.8 + cos(a) * 0.66), a + PI)
			_assiette(m, t, Vector3(0.12, 0.76, 0.9))
			_choppe(m, t, Vector3(-0.2, 0.755, 0.7))
		"pupitres":
			_b(m, t, BOIS, Vector3(1.5, 0.04, 0.55), Vector3(0, 0.72, 1.1), Vector3(0.08, 0, 0))
			for x in [-0.68, 0.68]:
				_b(m, t, FER, Vector3(0.05, 0.7, 0.45), Vector3(x, 0.35, 1.1))
			for x in [-0.36, 0.36]:
				_o(objets, t, "mobilier/chaise_ecole", Vector3(x, 0, 0.45), 0.0, 0.92)
		"comptoir":
			_b(m, t, BOIS_FONCE, Vector3(3.1, 1.0, 0.5), Vector3(0, 0.5, 1.15))
			_b(m, t, BOIS, Vector3(3.2, 0.06, 0.65), Vector3(0, 1.03, 1.13))
			for k in 5:
				_b(m, t, BOIS, Vector3(0.5, 0.75, 0.03), Vector3(-1.2 + k * 0.6, 0.48, 1.41))
			_b(m, t, BOIS_FONCE, Vector3(3.0, 0.05, 0.32), Vector3(0, 1.45, 0.18))
			_b(m, t, BOIS_FONCE, Vector3(3.0, 0.05, 0.32), Vector3(0, 1.85, 0.18))
			for k in 9:
				var c: Color = [Color(0.16, 0.24, 0.12), Color(0.30, 0.16, 0.08), Color(0.35, 0.36, 0.33)][k % 3]
				for y in [1.475, 1.875]:
					m.cylindre(["uni", c], 0.045, 0.2, t * Vector3(-1.3 + k * 0.32, y, 0.2), false, 7)
					m.cylindre(["uni", c], 0.018, 0.09, t * Vector3(-1.3 + k * 0.32, y + 0.2, 0.2), false, 6)
			for k in 3:
				_choppe(m, t, Vector3(-0.9 + k * 0.8, 1.06, 1.45))
		"cuisine":
			_b(m, t, ["bois_peint", Color(0.42, 0.47, 0.42)], Vector3(1.75, 0.86, 0.58), Vector3(-0.45, 0.43, 0.3))
			_b(m, t, BOIS, Vector3(1.8, 0.05, 0.64), Vector3(-0.45, 0.885, 0.32))
			for k in 3:
				_b(m, t, ["bois_peint", Color(0.48, 0.53, 0.47)], Vector3(0.53, 0.68, 0.025), Vector3(-1.03 + k * 0.58, 0.46, 0.6))
				_b(m, t, FER, Vector3(0.1, 0.02, 0.03), Vector3(-1.03 + k * 0.58, 0.72, 0.63))
			_b(m, t, FER, Vector3(0.75, 0.88, 0.6), Vector3(0.92, 0.44, 0.31))
			_b(m, t, ["metal", Color(0.12, 0.12, 0.12)], Vector3(0.5, 0.35, 0.02), Vector3(0.92, 0.45, 0.62))
			m.cylindre(ACIER, 0.13, 0.2, t * Vector3(0.78, 0.88, 0.32), false, 12)
			m.cylindre(FER, 0.07, 1.8, t * Vector3(1.15, 0.88, 0.12), false, 8)
			_b(m, t, BOIS, Vector3(1.7, 0.04, 0.26), Vector3(-0.45, 1.55, 0.14))
			for k in 5:
				m.cylindre(["uni", [Color(0.55, 0.42, 0.28), Color(0.45, 0.5, 0.45), Color(0.6, 0.55, 0.45)][k % 3]], 0.06, 0.15, t * Vector3(-1.1 + k * 0.32, 1.57, 0.14), false, 8)
			_o(objets, t, "ressources/food-cheese", Vector3(-0.5, 0.91, 0.32), 0.5, 0.45)
		"armoire":
			_b(m, t, BOIS_FONCE, Vector3(1.1, 1.95, 0.55), Vector3(0, 1.0, 0.29))
			for x in [-0.27, 0.27]:
				_b(m, t, BOIS, Vector3(0.49, 1.7, 0.03), Vector3(x, 1.02, 0.575))
				_b(m, t, BOIS_FONCE, Vector3(0.34, 0.62, 0.02), Vector3(x, 1.42, 0.595))
				_b(m, t, BOIS_FONCE, Vector3(0.34, 0.62, 0.02), Vector3(x, 0.62, 0.595))
			_b(m, t, BOIS, Vector3(1.2, 0.08, 0.62), Vector3(0, 2.0, 0.3))
		"coffre":
			_b(m, t, BOIS_FONCE, Vector3(0.88, 0.4, 0.5), Vector3(0, 0.21, 0.27))
			_b(m, t, BOIS, Vector3(0.92, 0.16, 0.54), Vector3(0, 0.49, 0.27))
			for x in [-0.32, 0.32]:
				_b(m, t, FER, Vector3(0.07, 0.59, 0.57), Vector3(x, 0.3, 0.27))
			_b(m, t, ACIER, Vector3(0.16, 0.2, 0.05), Vector3(0, 0.4, 0.56))
			_b(m, t, FER, Vector3(0.035, 0.07, 0.01), Vector3(0, 0.38, 0.588))
		"commode":
			_b(m, t, BOIS_FONCE, Vector3(0.95, 0.8, 0.44), Vector3(0, 0.42, 0.23))
			for k in 3:
				_b(m, t, BOIS, Vector3(0.86, 0.21, 0.025), Vector3(0, 0.19 + k * 0.24, 0.46))
			_o(objets, t, "mobilier/plante_petite", Vector3(0.25, 0.82, 0.22), 0.0, 1.3)
			_o(objets, t, "mobilier/cadre_c", Vector3(0, 1.35, 0.03), 0.0)
		"rayonnage":
			for x in [-0.96, 0.96]:
				for z in [0.05, 0.58]:
					_b(m, t, BOIS_FONCE, Vector3(0.07, 2.1, 0.07), Vector3(x, 1.05, z))
			for y in [0.25, 0.95, 1.65]:
				_b(m, t, BOIS, Vector3(1.98, 0.05, 0.6), Vector3(0, y, 0.31))
				for k in 3:
					var nom_o: String = ["ressources/containers-box-small", "ressources/containers-crate-small-grey", "ressources/textiles-a", "ressources/food-flour", "ressources/containers-crate-small-green", "ressources/containers-box-medium"][alea.randi() % 6]
					_o(objets, t, nom_o, Vector3(-0.62 + k * 0.62, y + 0.025, 0.31), alea.randf_range(-0.15, 0.15), 0.85)
		"bibliotheque":
			_b(m, t, BOIS_FONCE, Vector3(1.55, 2.2, 0.03), Vector3(0, 1.1, 0.02))
			for x in [-0.78, 0.0, 0.78]:
				_b(m, t, BOIS_FONCE, Vector3(0.04, 2.2, 0.34), Vector3(x, 1.1, 0.18))
			for k in 6:
				var y := 0.06 + k * 0.42
				_b(m, t, BOIS, Vector3(1.55, 0.035, 0.34), Vector3(0, y, 0.18))
				if k == 5:
					break
				for x0 in [-0.75, 0.03]:
					var x: float = x0
					while x < x0 + 0.66:
						var l := alea.randf_range(0.03, 0.075)
						var h := alea.randf_range(0.2, 0.32)
						if alea.randf() > 0.12:
							_b(m, t, ["cuir", LIVRES[alea.randi() % LIVRES.size()] * 2.2], Vector3(l - 0.004, h, 0.2), Vector3(x + l / 2, y + 0.018 + h / 2, 0.2))
						x += l
		"banc_eglise":
			_b(m, t, BOIS, Vector3(2.35, 0.05, 0.42), Vector3(0, 0.45, 0.35))
			_b(m, t, BOIS, Vector3(2.35, 0.5, 0.04), Vector3(0, 0.75, 0.13), Vector3(-0.12, 0, 0))
			for x in [-1.15, 1.15]:
				_b(m, t, BOIS_FONCE, Vector3(0.06, 0.95, 0.5), Vector3(x, 0.47, 0.33))
		"autel":
			_b(m, t, ["beton", Color(0.72, 0.68, 0.6)], Vector3(2.0, 0.95, 0.8), Vector3(0, 0.48, 0.5))
			_b(m, t, ["lin", Color(0.85, 0.82, 0.74)], Vector3(2.1, 0.03, 0.9), Vector3(0, 0.98, 0.5))
			_b(m, t, ["tissu", Color(0.38, 0.12, 0.12)], Vector3(0.7, 0.75, 0.02), Vector3(0, 0.62, 0.96))
			for x in [-0.75, 0.75]:
				m.cylindre(["uni", Color(0.85, 0.8, 0.65)], 0.035, 0.28, t * Vector3(x, 1.0, 0.5), false, 8)
				m.cylindre(["braise", Color(1.0, 0.6, 0.2)], 0.018, 0.07, t * Vector3(x, 1.28, 0.5), false, 6, 0.002)
			_b(m, t, BOIS_FONCE, Vector3(0.14, 1.9, 0.1), Vector3(0, 2.3, 0.08))
			_b(m, t, BOIS_FONCE, Vector3(1.05, 0.14, 0.1), Vector3(0, 2.7, 0.08))
		"forge":
			_b(m, t, ["brique", Color(0.75, 0.7, 0.68)], Vector3(1.7, 0.85, 1.05), Vector3(0, 0.43, 0.55))
			_b(m, t, ["braise", Color(1.0, 0.33, 0.06)], Vector3(1.0, 0.05, 0.55), Vector3(0, 0.87, 0.6))
			for k in 14:
				_b(m, t, ["uni", Color(0.06, 0.055, 0.05)], Vector3.ONE * 0.11, Vector3(alea.randf_range(-0.55, 0.55), 0.9, alea.randf_range(0.3, 0.9)), Vector3(k, k * 2.0, 0))
			_b(m, t, FER, Vector3(1.5, 0.08, 1.0), Vector3(0, 1.75, 0.5))
			_b(m, t, ["brique", Color(0.7, 0.65, 0.63)], Vector3(0.7, 1.2, 0.6), Vector3(0, 2.35, 0.32))
		"enclume":
			m.cylindre(BOIS_FONCE, 0.28, 0.5, t * Vector3(0, 0, 0.45), false, 10)
			_b(m, t, FER, Vector3(0.28, 0.14, 0.2), Vector3(0, 0.57, 0.45))
			_b(m, t, FER, Vector3(0.6, 0.13, 0.17), Vector3(0, 0.7, 0.45))
			_b(m, t, ACIER, Vector3(0.16, 0.06, 0.06), Vector3(0.05, 0.80, 0.45), Vector3(0, 0.6, 0))
		"ratelier":
			for y in [0.55, 1.35]:
				_b(m, t, BOIS_FONCE, Vector3(1.75, 0.08, 0.1), Vector3(0, y, 0.12))
			for x in [-0.82, 0.82]:
				_b(m, t, BOIS_FONCE, Vector3(0.08, 1.6, 0.3), Vector3(x, 0.8, 0.17))
			var armes := ["armes/spear-a", "armes/sword-a", "armes/axe-b", "armes/spear-b", "armes/hammer-c", "armes/sword-c"]
			for k in 6:
				objets.append([armes[k], t * Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(-0.62 + k * 0.25, 0.95, 0.24)), 1.6 if k in [0, 3] else 0.95])
		"cheminee":
			_b(m, t, ["brique", Color(0.8, 0.76, 0.74)], Vector3(0.35, 1.1, 0.55), Vector3(-0.65, 0.55, 0.28))
			_b(m, t, ["brique", Color(0.8, 0.76, 0.74)], Vector3(0.35, 1.1, 0.55), Vector3(0.65, 0.55, 0.28))
			_b(m, t, ["brique", Color(0.8, 0.76, 0.74)], Vector3(1.4, 1.55, 0.45), Vector3(0, 1.95, 0.23))
			_b(m, t, BOIS_FONCE, Vector3(1.75, 0.12, 0.62), Vector3(0, 1.15, 0.31))
			_b(m, t, ["uni", Color(0.05, 0.045, 0.04)], Vector3(0.95, 1.1, 0.05), Vector3(0, 0.55, 0.05))
			for k in 3:
				_b(m, t, ["braise", Color(1.0, 0.35, 0.08)] if k == 1 else BOIS_FONCE, Vector3(0.6, 0.1, 0.1), Vector3(0, 0.1 + k * 0.08, 0.25 + k * 0.03), Vector3(0, 0.25 - k * 0.3, 0))
			_o(objets, t, "mobilier/cadre_a", Vector3(0, 1.45, 0.47), 0.0)
		"poele":
			_b(m, t, FER, Vector3(0.6, 0.75, 0.55), Vector3(0, 0.55, 0.42))
			_b(m, t, ["braise", Color(1.0, 0.4, 0.1)], Vector3(0.34, 0.2, 0.02), Vector3(0, 0.5, 0.70))
			for x in [-0.24, 0.24]:
				_b(m, t, FER, Vector3(0.06, 0.2, 0.45), Vector3(x, 0.1, 0.42))
			m.cylindre(FER, 0.07, 2.0, t * Vector3(0, 0.9, 0.25), false, 8)
		"four_pain":
			_b(m, t, ["brique", Color(0.85, 0.8, 0.76)], Vector3(1.75, 1.9, 1.3), Vector3(0, 0.95, 0.67))
			_b(m, t, ["uni", Color(0.05, 0.04, 0.035)], Vector3(0.75, 0.42, 0.04), Vector3(0, 1.15, 1.32))
			_b(m, t, ["braise", Color(1.0, 0.38, 0.08)], Vector3(0.55, 0.12, 0.05), Vector3(0, 1.02, 1.33))
			_b(m, t, ["beton", Color(0.6, 0.57, 0.52)], Vector3(1.0, 0.08, 0.3), Vector3(0, 0.9, 1.4))
		"tableau_noir":
			_b(m, t, BOIS, Vector3(2.2, 1.2, 0.04), Vector3(0, 1.5, 0.03))
			_b(m, t, ["uni", Color(0.07, 0.10, 0.085)], Vector3(2.06, 1.06, 0.04), Vector3(0, 1.5, 0.045))
		"registre":
			_b(m, t, BOIS_FONCE, Vector3(0.7, 1.0, 0.45), Vector3(0, 0.5, 0.35))
			_b(m, t, BOIS, Vector3(0.85, 0.05, 0.6), Vector3(0, 1.05, 0.38), Vector3(0.28, 0, 0))
			_b(m, t, ["cuir", Color(1.6, 1.2, 1.0)], Vector3(0.62, 0.05, 0.42), Vector3(0, 1.1, 0.38), Vector3(0.28, 0, 0))
			_b(m, t, ["lin", Color(0.85, 0.80, 0.66)], Vector3(0.56, 0.03, 0.37), Vector3(0, 1.135, 0.38), Vector3(0.28, 0, 0))
		"sacs":
			for k in 5:
				_o(objets, t, "ressources/food-flour", Vector3(-0.55 + (k % 3) * 0.55, 0.0 if k < 3 else 0.38, 0.45), 0.3 * k, 1.1)
		"caisses":
			_o(objets, t, "ressources/containers-pile-medium", Vector3(0, 0, 0.65), PI / 2 * (alea.randi() % 4))
		"caisses_nourriture":
			_o(objets, t, "ressources/food-crate-large-apples", Vector3(-0.45, 0, 0.4), 0.05)
			_o(objets, t, "ressources/food-basket-b-berries", Vector3(0.35, 0, 0.4), 0.0)
		"reserve":
			_o(objets, t, "ressources/containers-crate-large", Vector3(0, 0, 0.45), 0.0, 0.8)
		"tonneaux":
			_o(objets, t, "ville/tonneau", Vector3(-0.5, 0, 0.52), 0.0, 0.95)
			_o(objets, t, "ville/tonneau", Vector3(0.5, 0, 0.5), 1.0, 0.95)
		"foin":
			for k in 5:
				_b(m, t, ["terre_cuite", Color(0.62, 0.50, 0.22)], Vector3(0.95, 0.45, 0.6), Vector3(-0.55 + (k % 2) * 1.05 + (0.3 if k > 3 else 0.0), 0.23 + k / 2 * 0.46, 0.65), Vector3(0, alea.randf_range(-0.1, 0.1), 0))
		"etagere_haute":
			_o(objets, t, "mobilier/etagere_haute", Vector3(0, 0, 0.38), 0.0)
			for y in [0.45, 1.05, 1.65]:
				_o(objets, t, "ressources/containers-box-small", Vector3(alea.randf_range(-0.7, 0.7), y, 0.38), 0.2, 0.8)
		"canape", "canape_petit", "fauteuil", "buffet", "etagere_chene", "etagere_acier", "chevet", "plante":
			_o(objets, t, "mobilier/" + nom, Vector3(0, 0, f[1] / 2.0), 0.0)
			if nom == "buffet":
				_o(objets, t, "mobilier/plante_petite", Vector3(0.8, 0.68, 0.28), 0.0, 1.2)
				_o(objets, t, "mobilier/livres", Vector3(-0.5, 0.68, 0.28), 0.0)
				_o(objets, t, "mobilier/cadre_b", Vector3(-0.2, 1.15, 0.03), 0.0)


static func _b(m: Maillage, t: Transform3D, mat: Array, taille: Vector3, centre: Vector3, rot := Vector3.ZERO) -> void:
	m.boite(mat, taille, centre, rot, false, t)


static func _o(objets: Array, t: Transform3D, nom: String, p: Vector3, rot: float, ech := 1.0) -> void:
	objets.append([nom, t * Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * ech), p)])


static func _assiette(m: Maillage, t: Transform3D, p: Vector3) -> void:
	m.cylindre(["uni", Color(0.66, 0.62, 0.54)], 0.08, 0.02, t * p, false, 10, 0.12)


static func _choppe(m: Maillage, t: Transform3D, p: Vector3) -> void:
	m.cylindre(["bois", Color(0.6, 0.42, 0.27)], 0.05, 0.13, t * p, false, 8)


## Tonneaux et caisses en bois véritable, pour les rues et les réserves.
static func fait_main(nom: String) -> ArrayMesh:
	var m := Maillage.new()
	m.dehors = 1.0
	if nom == "ville/tonneau":
		var rayons := [0.27, 0.33, 0.35, 0.33, 0.27]
		for k in 4:
			m.cylindre(BOIS, rayons[k], 0.225, Vector3(0, k * 0.225, 0), false, 14, rayons[k + 1])
		for y in [0.08, 0.27, 0.6, 0.79]:
			m.cylindre(FER, lerpf(0.29, 0.355, 1.0 - absf(y - 0.45) / 0.45), 0.045, Vector3(0, y, 0), false, 14)
	else:
		for c: Array in [[0.7, Vector3(-0.1, 0, 0), 0.1], [0.55, Vector3(0.62, 0, 0.1), -0.3], [0.5, Vector3(-0.08, 0.7, 0.02), 0.5]]:
			var t: float = c[0]
			var b := Transform3D(Basis(Vector3.UP, c[2]), c[1])
			m.boite(["planches", Color(1.15, 1.0, 0.82)], Vector3(t, t, t) * 0.96, Vector3(0, t / 2, 0), Vector3.ZERO, false, b)
			for x in [-1, 1]:
				for z in [-1, 1]:
					m.boite(BOIS_FONCE, Vector3(0.07, t, 0.07), Vector3(x * (t / 2 - 0.03), t / 2, z * (t / 2 - 0.03)), Vector3.ZERO, false, b)
				for y in [0.04, t - 0.04]:
					m.boite(BOIS_FONCE, Vector3(t - 0.12, 0.07, 0.07), Vector3(0, y, x * (t / 2 - 0.03)), Vector3.ZERO, false, b)
					m.boite(BOIS_FONCE, Vector3(0.07, 0.07, t - 0.12), Vector3(x * (t / 2 - 0.03), y, 0), Vector3.ZERO, false, b)
	return m.finir()
