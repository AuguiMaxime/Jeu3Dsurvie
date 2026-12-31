class_name ParolesBlobage
extends RefCounted
## Tout ce qui se dit autour de « blober ». Le mot s'emploie comme « schtroumpfer » et ne s'explique jamais :
## des réponses à côté, des objets sans rapport, rien d'équivoque. Le blob ne sait dire que « blob ».
## À enrichir librement, en gardant cette règle.

## Dans la rue : l'habitant commence, le blob répond, chacun son tour.
const RENCONTRES := [
	["Hmm, j'vais te blober, toi !", "Blob ?", "Oui, toi. T'as une tête à bien blober.", "Blob !", "Allez, hop, en route."],
	["Dis donc, tu blobes, toi ?", "Blob blob.", "Le mardi aussi ?", "Blob.", "Parfait, on est jeudi."],
	["Ah, un blobeur ! J'en cherchais un.", "Blob ?", "Ma tante a encore perdu la louche.", "Bloob...", "Je savais que tu comprendrais."],
	["Combien pour blober ?", "Blob.", "Quoi ? L'an dernier, c'était deux blobs !", "Blob blob.", "Bon, d'accord, mais tu fournis le chapeau."],
	["Toi, tu blobes à gauche ou à droite ?", "Blob !", "À gauche... Un professionnel.", "Blob.", "Suis-moi. Enfin non, je te porte."],
	["Il paraît que tu blobes mieux que ton cousin.", "Blob ?!", "C'est lui qui le dit.", "BLOB !", "Tu vas me montrer ça."],
	["Excuse-moi, c'est pour blober.", "Blob ?", "Non, sans moutarde.", "Blob.", "Avec, alors. Tu es dur en affaires."],
	["Hé ! Le docteur m'a dit de blober plus.", "Blob blob ?", "Trois fois par semaine, le dos bien droit.", "Blob !", "On commence tout de suite."],
	["Tu as le nez rouge. Donc tu blobes.", "Blob.", "J'ai fait des études.", "Bloob !", "Merci. Allez, viens là."],
	["Ça fait une semaine que rien n'est blobé chez moi.", "Blob ?!", "Je sais, j'ai honte.", "Blob blob.", "Tu es gentil. On y va."],
]
## En le portant.
const EN_ROUTE := ["Pardon, pardon, blobage urgent !", "Tu pèses ton poids, toi.", "J'espère que j'ai rangé les casseroles.", "Laissez passer, il a son chapeau !", "Attends, j'ai pris la clé ou le canard ?", "On blobera à l'ombre, c'est mieux pour le teint.", "Ne regardez pas, c'est du blobage.", "La dernière fois, il a neigé. Dans la cuisine."]
## En sortant : l'habitant, puis le blob.
const FINI := [["Voilà. C'est blobé.", "Blob."], ["Deux fois à gauche, une fois à droite. Blobé !", "Blob blob !"], ["Ma grand-mère blobait plus vite, mais bon.", "Blob ?!"], ["Et encore un jeudi de blobé.", "Blob !"], ["Impeccable. Même le plafond est blobé.", "Blobiblob !"], ["Garde la louche, tu l'as méritée.", "BLOB !"], ["Tiens, voilà pour toi. Et pas un mot sur le canard.", "Blob."], ["Je me sens carré. C'est normal ?", "Blob blob."]]
const OCCUPE := ["Oh, y a du monde. On blobera demain.", "Bon, tant pis, la maison est prise."]
const BRUITS := ["Boing !", "Pouet ?", "Gling gling !", "Cot cot !", "Tagada tagada", "Plaf !", "Ding !", "Blob ?!", "Coin !", "Tut tut !", "Blob blob !", "La louche ! Passe la louche !", "Non, l'autre louche !", "Qui a mis un canard ici ?", "Sept ! J'ai dit sept !", "C'est à l'envers !"]

# --- Quand c'est le joueur qui va blober ---

const ACCUEIL := [
	["Blob ? Blob blob.", "Il désigne son chapeau, puis toi, puis son chapeau. Il a l'air de demander si tu viens blober."],
	["Blob !", "Il te serre la main avec beaucoup de sérieux. C'est donc ici que l'on blobe."],
	["Blob, blob, blob... blob ?", "Il compte sur ses doigts, se trompe, recommence. Il attend ta réponse."],
	["Bloob.", "Il te regarde des pieds à la tête et hoche la sienne. Tu ferais, paraît-il, un blobeur correct."],
]
const EXPLIQUE := [
	["Blob.", "Te voilà bien avancé."],
	["Blob blob blob. Blob ? Blob !", "L'explication dure un bon moment. Tu retiens surtout « blob »."],
	["Blob ?!", "Il a l'air choqué que tu ne le saches pas. Un passant lève les yeux au ciel."],
	["Bloob...", "Il te montre une louche, un nuage et le chiffre sept. Tout s'éclaire. Ah non."],
]
const DETAIL := [
	["Blob blob ?", "Avant de blober, il faut choisir. Il te tend trois choses invisibles."],
	["Blob ? Blob ?", "Il pose une question très précise. À son air, la réponse compte beaucoup."],
]
const CHOIX := ["À gauche", "À droite", "Avec la louche"]
const REACTIONS := [
	["Blob !", "À gauche. Il approuve gravement, et part à droite."],
	["Blob ?!", "À droite. Il hésite, retourne son chapeau, et t'emmène quand même."],
	["BLOB !", "Avec la louche ! Il n'osait pas te le demander."],
]
const APRES := [
	"C'est blobé. Tu ne sais pas ce qui vient de se passer, mais tes lacets sont noués ensemble.",
	"C'est blobé. Tu as de la farine jusqu'aux coudes et tu connais maintenant le prénom d'un canard.",
	"C'est blobé. Tu te souviens d'une louche, d'un trombone et de l'odeur du dimanche.",
	"C'est blobé. Tu es sûr d'une seule chose : il y avait sept chaises.",
	"C'est blobé. Le blob te félicite. Tu as gagné, mais tu ignores à quoi.",
]


static func refus() -> Array:
	return [["Blob.", "Il hausse les épaules. Enfin, il hausse tout."], ["Bloob...", "Il range une louche que tu n'avais pas vue."]].pick_random()
