class_name Matieres
extends RefCounted
## Matières de la ville. Les textures sont des scans Poly Haven (CC0).

const DOSSIER := "res://assets/textures/ville/"

# nom : [texture, mètres couverts, part recolorée, relief]
const BASE := {
	"brique": ["brique", 1.6, 0.0, 1.0],
	"brique_blanche": ["brique_blanche", 2.6, 0.0, 1.0],
	"enduit": ["enduit", 2.4, 1.0, 1.2],
	"beton": ["beton", 2.6, 0.6, 1.0],
	"beton_sol": ["beton_sol", 2.0, 0.8, 1.0],
	"terre_cuite": ["enduit_terre", 2.0, 1.0, 1.0],
	"parquet": ["parquet", 2.0, 0.0, 1.0],
	"planches": ["planches", 2.0, 0.0, 1.0],
	"bois": ["planches", 1.4, 0.7, 0.8],
	"bois_peint": ["bois_gris", 1.2, 1.0, 1.0],
	"carrelage": ["carrelage", 2.2, 0.0, 1.0],
	"lin": ["lin", 0.7, 1.0, 1.0],
	"tissu": ["tissu", 0.8, 1.0, 1.0],
	"cuir": ["cuir", 0.8, 0.0, 1.0],
	"tapis": ["tapis", 1.0, 1.0, 1.0],
}

static var _cache := {}


## Une matière s'écrit [nom, teinte] ou [nom, teinte, part de crépi tombée].
static func obtenir(cle: Array) -> Material:
	if _cache.has(cle):
		return _cache[cle]
	var m: Material
	var nom: String = cle[0]
	match nom:
		"tuiles":
			m = ShaderMaterial.new()
			m.shader = load("res://assets/shaders/tuiles.gdshader")
			m.set_shader_parameter("teinte", cle[1])
			if cle.size() > 2:
				m.set_shader_parameter("mousse", cle[2])
		"vitre":
			m = StandardMaterial3D.new()
			m.albedo_color = Color(0.42, 0.50, 0.52, 0.28)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.08
			m.metallic_specular = 0.8
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"metal":
			m = StandardMaterial3D.new()
			m.albedo_color = cle[1]
			m.metallic = 0.75
			m.roughness = 0.5
		"braise":
			m = StandardMaterial3D.new()
			m.albedo_color = cle[1]
			m.emission_enabled = true
			m.emission = cle[1]
			m.emission_energy_multiplier = 2.5
		"uni":
			m = StandardMaterial3D.new()
			m.albedo_color = cle[1]
			m.roughness = 0.9
		_:
			var b: Array = BASE[nom]
			m = ShaderMaterial.new()
			m.shader = load("res://assets/shaders/facade.gdshader")
			m.set_shader_parameter("couleur", load(DOSSIER + b[0] + "_c.webp"))
			m.set_shader_parameter("relief", load(DOSSIER + b[0] + "_n.webp"))
			m.set_shader_parameter("rugosite", load(DOSSIER + b[0] + "_r.webp"))
			m.set_shader_parameter("metres", b[1])
			m.set_shader_parameter("gris", b[2])
			m.set_shader_parameter("profondeur", b[3])
			m.set_shader_parameter("teinte", cle[1])
			if cle.size() > 2:
				m.set_shader_parameter("ecaille", cle[2])
				m.set_shader_parameter("dessous", load(DOSSIER + "brique_c.webp"))
				m.set_shader_parameter("dessous_relief", load(DOSSIER + "brique_n.webp"))
	_cache[cle] = m
	return m


static var _loin: StandardMaterial3D
static var _moyennes := {}


## Matière unique des bâtiments vus de loin : la couleur est portée par les sommets.
static func loin() -> Material:
	if _loin == null:
		_loin = StandardMaterial3D.new()
		_loin.vertex_color_use_as_albedo = true
		_loin.vertex_color_is_srgb = false
		_loin.roughness = 0.9
		_loin.metallic_specular = 0.3
	return _loin


## Couleur moyenne d'une matière, en linéaire.
static func couleur_loin(cle: Array) -> Color:
	var nom: String = cle[0]
	if nom == "vitre":
		return Color(0.02, 0.025, 0.03)
	var t: Color = (cle[1] as Color).srgb_to_linear()
	if nom == "tuiles":
		return t * 0.8
	if not BASE.has(nom):
		return t
	if not _moyennes.has(nom):
		var im: Image = load(DOSSIER + BASE[nom][0] + "_c.webp").get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGB8)
		im.srgb_to_linear()
		im.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		_moyennes[nom] = im.get_pixel(0, 0)
	var c: Color = _moyennes[nom]
	var g := (c.r * 0.3 + c.g * 0.59 + c.b * 0.11) * 1.6
	return c.lerp(Color(g, g, g), BASE[nom][2]) * t * 0.8
