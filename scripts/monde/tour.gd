class_name Tour
extends RefCounted
## Carcasse d'immeuble de la ville morte : dalles, poteaux, façade trouée, escaliers jusqu'au toit.

const L := 18.0
const P := 14.0
const H := 3.4
const ESC_L := 5.6
const ESC_P := 1.5
const NOMS := ["tour"]


## Renvoie {dehors, dedans} ; repère local, centre au sol.
static func batir(graine: int, etages: int) -> Dictionary:
	var a := RandomNumberGenerator.new()
	a.seed = graine * 77 + etages
	var ext := Maillage.new()
	var inte := Maillage.new()
	ext.dehors = 1.0
	var beton := ["beton", Color(0.60, 0.58, 0.54)]
	var sombre := ["beton", Color(0.44, 0.42, 0.39)]
	var brique := [["brique", Color(0.78, 0.70, 0.66)], ["enduit", Color(0.66, 0.62, 0.55), 0.4], ["enduit", Color(0.55, 0.60, 0.60), 0.4]][graine % 3] as Array
	var fer := ["metal", Color(0.30, 0.20, 0.14)]
	var x0 := -L / 2
	var z0 := -P / 2
	var tx := x0 + 1.4                 # trémie de l'escalier, contre le mur du fond
	var tz := z0 + 0.45
	for e in etages + 1:
		var y := 0.08 + e * H
		# Dalle, trouée par l'escalier et par le temps
		var pans := [Rect2(x0, z0, L, P)]
		if e > 0:
			pans = [Rect2(x0, tz + ESC_P, L, P - ESC_P - 0.45), Rect2(x0, z0, L, 0.45), Rect2(x0, tz, 1.4, ESC_P), Rect2(tx + ESC_L, tz, L - 1.4 - ESC_L, ESC_P)]
			if e >= 2 and a.randf() < (0.35 if e < etages else 0.9):
				var tl := a.randf_range(3.5, 6.5)
				var tp := a.randf_range(3.0, 5.0)
				pans[0] = Rect2(x0, tz + ESC_P, L, P - ESC_P - 0.45 - tp)
				pans.append(Rect2(x0, z0 + P - tp, L - tl, tp))
				for k in 6:
					ext.boite(fer, Vector3(0.03, 0.03, a.randf_range(0.5, 1.4)), Vector3(L / 2 - tl + (k + 0.5) * tl / 6, y - 0.12, z0 + P - tp + 0.4), Vector3(a.randf_range(-0.4, 0.5), a.randf_range(-0.3, 0.3), 0))
		for r: Rect2 in pans:
			ext.boite(beton if e == etages else sombre, Vector3(r.size.x, 0.26, r.size.y), Vector3(r.get_center().x, y - 0.13, r.get_center().y), Vector3.ZERO, true)
		if e == etages:
			break
		# Poteaux
		for ix in 4:
			for iz in 3:
				var q := Vector3(lerpf(x0 + 0.35, -x0 - 0.35, ix / 3.0), y, lerpf(z0 + 0.22, -z0 - 0.35, iz / 2.0))
				if iz == 1 and ix in [0, 3]:
					continue
				ext.boite(beton, Vector3(0.45, H - 0.26, 0.45), q + Vector3.UP * (H - 0.26) / 2, Vector3.ZERO, true)
		# Escalier
		var n := 17
		for i in n:
			inte.boite(sombre, Vector3(ESC_L / n + 0.02, H / n, ESC_P - 0.06), Vector3(tx + (i + 0.5) * ESC_L / n, y + (i + 0.5) * H / n, tz + ESC_P / 2))
		var ang := atan2(H, ESC_L)
		var b := Basis(Vector3.BACK, ang)
		inte.boites.append([Vector3(Vector2(ESC_L, H).length(), 0.16, ESC_P), Transform3D(b, Vector3(tx + ESC_L / 2, y + H / 2, tz + ESC_P / 2) - b * Vector3(0, 0.07, 0))])
		inte.boite(["metal", Color(0.22, 0.20, 0.18)], Vector3(Vector2(ESC_L, H).length(), 0.05, 0.05), Vector3(tx + ESC_L / 2, y + H / 2 + 0.95, tz + ESC_P), Vector3(0, 0, ang))
		# Façade : des panneaux entre les poteaux, certains arrachés
		for cote in 4:
			var long := L if cote < 2 else P
			var travees := 6 if cote < 2 else 4
			var larg := long / travees
			var base := Transform3D(Basis(Vector3.UP, [0.0, PI, PI / 2, -PI / 2][cote]), Vector3(0, y, 0)) * Transform3D(Basis(), Vector3(0, 0, (P if cote < 2 else L) / 2 - 0.11))
			for t in travees:
				var x := (t + 0.5) * larg - long / 2
				var entree := e == 0 and (cote == 0 and t in [2, 3] or cote == 2 and t == 1)
				if entree or a.randf() < 0.12 + e * 0.03:
					if e > 0 and a.randf() < 0.7:
						ext.boite(["metal", Color(0.25, 0.22, 0.20)], Vector3(larg, 0.05, 0.05), Vector3(x, 0.95, 0), Vector3(0, 0, a.randf_range(-0.05, 0.05)), false, base)
					if e > 0:
						ext.boites.append([Vector3(larg, 1.0, 0.1), base * Transform3D(Basis(), Vector3(x, 0.5, 0))])
					continue
				var plein := a.randf() < 0.16
				var allege := H - 0.26 if plein else 0.95
				ext.boite(brique, Vector3(larg, allege, 0.22), Vector3(x, allege / 2, 0), Vector3.ZERO, true, base)
				if plein:
					continue
				ext.boite(brique, Vector3(larg, 0.55, 0.22), Vector3(x, H - 0.53, 0), Vector3.ZERO, false, base)
				for s in [-1, 1]:
					ext.boite(brique, Vector3(0.35, H - 1.7, 0.22), Vector3(x + s * (larg / 2 - 0.17), 0.95 + (H - 1.7) / 2, 0), Vector3.ZERO, true, base)
				if a.randf() < 0.55:
					ext.boite(["metal", Color(0.20, 0.20, 0.20)], Vector3(0.05, H - 1.7, 0.06), Vector3(x, 0.95 + (H - 1.7) / 2, 0), Vector3.ZERO, false, base)
				if a.randf() < 0.22:
					ext.face(["vitre"], base * Vector3(x - larg / 2 + 0.35, 0.95, 0), base.basis.x * (larg - 0.7), Vector3.UP * (H - 1.7))
		# Restes de cloisons et de mobilier
		for k in 2:
			if a.randf() < 0.6:
				var x := -2.2 + k * 5.6
				inte.boite(["enduit", Color(0.72, 0.68, 0.58), 0.3], Vector3(0.14, a.randf_range(1.0, H - 0.3), a.randf_range(2.0, 4.6)), Vector3(x, 1.0, 1.6) + Vector3(0, y - 0.3, 0), Vector3.ZERO, true)
		for k in 10:
			var t := a.randf_range(0.15, 0.55)
			inte.boite([sombre, brique][k % 2], Vector3(t, t * 0.6, t * 0.8), Vector3(a.randf_range(x0 + 1, -x0 - 1), y + t * 0.25, a.randf_range(tz + ESC_P + 1.4, -z0 - 1)), Vector3(a.randf(), a.randf() * TAU, a.randf()))
	# Sommet : acrotère brisé et citerne
	var yt := 0.08 + etages * H
	for cote in 4:
		var long := L if cote < 2 else P
		var base := Transform3D(Basis(Vector3.UP, [0.0, PI, PI / 2, -PI / 2][cote]), Vector3(0, yt, 0)) * Transform3D(Basis(), Vector3(0, 0, (P if cote < 2 else L) / 2 - 0.12))
		for t in 6:
			if a.randf() < 0.75:
				var h := a.randf_range(0.5, 1.1)
				ext.boite(brique, Vector3(long / 6, h, 0.24), Vector3((t + 0.5) * long / 6 - long / 2, h / 2, 0), Vector3.ZERO, true, base)
	for k in 8:
		ext.boite(fer, Vector3(0.04, a.randf_range(0.8, 2.4), 0.04), Vector3(a.randf_range(x0, -x0), yt + 0.6, a.randf_range(0, -z0)), Vector3(a.randf_range(-0.2, 0.2), 0, a.randf_range(-0.2, 0.2)))
	return {"dehors": ext, "dedans": inte}
