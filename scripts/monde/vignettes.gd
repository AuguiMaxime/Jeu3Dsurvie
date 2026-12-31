class_name Vignettes
## Images de l'éditeur, rangées par planches de 16 × 16 dans assets/vignettes (faites par tools/vignettes.gd).

const COTE := 96
static var _planches := {}
static var _images := {}


static func image(cle: String) -> Texture2D:
	if MobilierCasino.connait(cle):          # leur planche à part : « tools/vignettes.tscn -- casino »
		var k: int = MobilierCasino.MEUBLES.values().find(cle)
		if k >= 0 and not _images.has(cle):
			var t := AtlasTexture.new()
			t.atlas = _planches.get_or_add("casino", load("res://assets/vignettes/casino.webp"))
			t.region = Rect2(k % 16 * COTE, k / 16 * COTE, COTE, COTE)
			_images[cle] = t
		return _images.get(cle)
	if not VignettesDonnees.OU.has(cle):
		return null
	if not _images.has(cle):
		var k: int = VignettesDonnees.OU[cle]
		var t := AtlasTexture.new()
		t.atlas = _planches.get_or_add(k / 256, load("res://assets/vignettes/%d.webp" % (k / 256)))
		t.region = Rect2(k % 16 * COTE, k % 256 / 16 * COTE, COTE, COTE)
		_images[cle] = t
	return _images[cle]
