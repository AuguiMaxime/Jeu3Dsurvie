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
