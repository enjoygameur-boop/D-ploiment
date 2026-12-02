# v-test2 - 2026-12-02

Version de test issue de la branche fix/offsets-postupdate-2026-12-02, base main 5820bf0.
Remplace v-test1, conservee pour comparaison.

## Prerequis - a installer AVANT tout lancement

Le runtime Microsoft Edge WebView2 est obligatoire, sinon le menu reste blanc. Installation
officielle : https://developer.microsoft.com/microsoft-edge/webview2/ (page « Microsoft Edge
WebView2 », section Evergreen Bootstrapper). Verifier ensuite la premiere ligne de selftest.log :
elle doit porter la version, le tag v-test2 et l horodatage de build.

## Contenu

RobRunPort.exe, RobRunAIO.exe, WebView2Loader.dll, _wl.txt, MANIFESTE.sha256, ce fichier.
Le manifeste couvre les trois binaires du paquet, pas les fichiers texte : un MANIFESTE.sha256
modifie ou un binaire retouche se detecte par `Get-FileHash` sur chaque ligne.

## Offsets touches depuis main

PlayerBattleModel 0x258 -> 0x260 ; InVehicleModel 0x1C8 -> 0x1D0 ; StateModel 0x1E0 -> 0x1E8 ;
BattleStanceModel 0x1F0 -> 0x1F8 ; EOSProductUserId 0x40 -> 0x38 ; Nickname deplace sur le modele
de slot 0x20 ; GameModel 0xD0 -> 0xD8 ; _isDeadModel renomme RR_OFF_STATE_ISDEAD 0x10 ; lecture de
la mort basee sur le pointeur d etat ; RVAs fast scan get 0x8465D0, set 0x9089A0, dly1 0xA68264,
dly2 0xA693C2 et 0xA6914C, dly3 0xA693F4 et 0xA6917E.

## Risques connus

1. Le joueur local est identifie par BattleEntitiesModel.Player 0xD0 ; la semantique n est pas
   prouvee par le dump (hypothese H1, limite d analyse ecrite au rapport).
2. Un repli de classe (PlayerBattleModel) reste actif quand aucun identifiant n est disponible ;
   s il est renseigne pour les distants, tout le roster repasse en local.
3. La seconde copie des minss est patchee sans preuve qu elle s execute.
4. `RR_OFF_GAME_MODEL` est passe de 0xD0 a 0xD8 : le chemin UnityEntry est corrige, mais non
   revalide en jeu.

## Signature d echec a transmettre

Signaler immediatement, avec selftest.log et rr_exp.log :
- ESP vide alors que show_self est actif ;
- entites distantes marquees You alors qu une seule devrait l etre.

## Procedure de test

1. Selftest exige avant toute partie : RobRunPort.exe --selftest --nohide --no-pause. Code de
   sortie 0 et SELFTEST OK requis, premiere ligne verifiee (version, tag, build).
2. Partie avec show_self actif : une seule entite Self, les autres non marquees You.
3. Meme scene avec show_self desactive : le joueur local disparait, les autres restent.
4. Mort, respawn, reanimation : l etiquette Self reste sur le bon personnage a chaque etape.
5. Fast scan : cocher, verifier un contenant, decocher, recuperer %LOCALAPPDATA%\Temp\rr_exp.log.

Ne pas fermer le jeu avec Fast scan encore coche.
