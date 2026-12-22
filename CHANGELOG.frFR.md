# Nouveautés

Ce que chaque version a changé, la plus récente d'abord.

## 1.4.0

- infobulles BiS en jeu : au survol de n'importe quel objet (sacs, butin, quête, vendeur), affiche son rang BiS (#1 à #3) ou son futur niveau #1 BiS et son score pour ta spé (activable dans Paramètres ou `/bis tooltip`)
- affichage du #2 alternatif dans la fiche d'objet et écart de score par rapport à la pièce actuellement équipée
- entrée du menu des addons déclarée dans le TOC sans taint (suppression de `AddonCompartmentFrame:RegisterAddon` qui pouvait bloquer les popups Blizzard) et correction du chemin d'icône
- mise à jour immédiate du niveau au ding (`PLAYER_LEVEL_UP`)

## 1.3.0

- dit comment l'ouvrir la première fois et ajoute une entrée dans le menu des addons ; la fenêtre parle les 11 langues du jeu, avec une police lisible en russe, coréen et chinois ; `/bis scale 0,8` et `/bis me` fonctionnent.
