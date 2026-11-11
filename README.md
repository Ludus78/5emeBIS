# 5EME BIS

Les meilleurs équipements selon ton **niveau** et la **spé** que tu veux jouer, pour les 9 classes.
Exemple : chaman niveau 15 en Restauration, puis niveau 40 en Amélioration.

## Utilisation

- `/bis` (ou `/5bis`) ouvre ou ferme la fenêtre. `/bis 40` l'ouvre directement au niveau 40. `/bis moi` revient à ta classe et ton niveau.
- Au premier lancement, **classe, niveau et spé (d'après tes talents) sont détectés tout seuls**. Le bouton « Paramètres » permet de tout changer à la main (Automatique : non) ; `/bis auto` revient à la détection. La priorité (DPS / Survie / HC) reste toujours visible.
- Dans les paramètres : choisis la classe, la spé, le niveau (champ + boutons), le **style** puis l'**orientation**, puis la source : Tout / Quêtes / Butin-autre.
- Styles : deux mains, double main, une main + bouclier (guerrier, paladin, chaman, voleur), école Ombre/Feu (démoniste), Nature/Feu/Givre (chaman élémentaire), bâton ou arme + bouclier (chaman restauration).
- Orientations (3 par spé) : DPS (ou Soins, ou Tank), **Survie** (garde 55 % de l'offensif, pousse endurance/armure/esquive) et **HC** (Hardcore : survivre avant tout, l'offensif compte à peine). Une spé tank (guerrier/paladin Protection) propose aussi un « DPS » complet.
- Deux colonnes : récompenses de quête (avec le nom et le niveau de la quête) et le reste (butin, artisanat, vendeur).
- Survol : tooltip de l'objet. Maj+clic : lien dans le chat. « (équipé) » si tu le portes déjà.

## Ce que les données disent (et ne disent pas)

- Source : wowforever.gg, client 1.60.1 (11 571 objets, 528 quêtes avec récompenses d'objets).
- Le niveau requis tient compte du type d'armure (mailles/plaques à 40) et de la quête qui donne l'objet.
- **D'où vient l'objet** : récompense de quête (nom de la quête), butin d'un boss ou d'un monstre (nom, lieu, pourcentage) ou vendeur, d'après les fiches PNJ du site. Quand aucune origine n'est connue à ce niveau, l'addon propose quand même des objets, marqués « Source inconnue ».
- Les scores sont des pondérations de stats que j'ai estimées par spé (le site ne fournit que des poids d'exemple). Ils classent, ils ne remplacent pas ton jugement.
- Armes sans type lisible dans les données : ignorées. Reliques et effets de bijoux : non scorés (les bijoux ressortent peu).
- Quêtes de l'autre faction masquées quand la réputation les identifie ; sinon elles peuvent apparaître.
- Testé hors du jeu avec un interpréteur Lua et une API simulée (74 variantes, aucune erreur) ; pas encore lancé dans WoW.

## Régénérer les données

Les données brutes sont dans `data/wowforever/` (base SQLite partagée, voir son README). `data/cyclopbis/build_bis.py` la lit, calcule les scores et écrit `Data.lua`.
