#!/bin/bash
# Lance les essais en parallèle, chacun avec son propre dossier de sauvegarde.
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
D=$(mktemp -d)
for g in ${@:-generation textes base survie detruire cultures combat styles zombies assommer captifs hordes defense armes tir pieges animaux elevage ordres survivant tenue plans vehicules vol blobs economie ville panique prison crochetage prouts sons factions nations bagne gouverner guerre acheteurs rescapes batir fonder monde aerodromes vie rencontres services refuge commerces blober convois evenements regrets bruit souterrains camps editeur casino}; do
	[[ $g == coop* ]] && continue
	XDG_DATA_HOME=$D/$g timeout ${DUREE:-170} $GODOT --headless --path . res://tests/essai.tscn -- $g > $D/$g.txt 2>&1 &
	P[$!]=$g
done
if [ $# -eq 0 ] || [[ " $* " == *" coop "* ]]; then
	for g in hote invite; do
		XDG_DATA_HOME=$D/$g timeout 110 $GODOT --headless --path . res://tests/coop.tscn -- $g > $D/$g.txt 2>&1 &
		P[$!]=$g
	done
fi
# Coop sur la grande carte : à demander
if [[ " $* " == *" coop_grande "* ]]; then
	for g in hote invite; do
		XDG_DATA_HOME=$D/$g timeout ${DUREE:-170} $GODOT --headless --path . res://tests/coop.tscn -- $g grande > $D/$g.txt 2>&1 &
		P[$!]=$g
	done
fi
# Coop : fonder chacun sa ville
if [ $# -eq 0 ] || [[ " $* " == *" coop_ville "* ]]; then
	for g in hote invite; do
		XDG_DATA_HOME=$D/v$g timeout 150 $GODOT --headless --path . res://tests/coop.tscn -- $g ville > $D/v$g.txt 2>&1 &
		P[$!]=v$g
	done
fi
# PvP : deux joueurs s'affrontent
if [ $# -eq 0 ] || [[ " $* " == *" coop_pvp "* ]]; then
	for g in hote invite; do
		XDG_DATA_HOME=$D/p$g timeout 150 $GODOT --headless --path . res://tests/coop.tscn -- $g pvp > $D/p$g.txt 2>&1 &
		P[$!]=p$g
	done
fi
# Coop : l'invité joue au casino, à demander
if [[ " $* " == *" coop_casino "* ]]; then
	for g in hote invite; do
		XDG_DATA_HOME=$D/c$g timeout 110 $GODOT --headless --path . res://tests/coop.tscn -- $g casino > $D/c$g.txt 2>&1 &
		P[$!]=c$g
	done
fi
R=0
for p in ${!P[@]}; do
	wait $p || R=1
	echo "=== ${P[$p]}"
	grep -v '^\s*$' $D/${P[$p]}.txt | grep -v '^Godot Engine' | head -${LIGNES:-70}
done
exit $R
