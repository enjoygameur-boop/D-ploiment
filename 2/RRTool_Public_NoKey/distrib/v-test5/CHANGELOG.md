# v-test5 - 2026-12-02

Version de test issue de la branche fix/offsets-postupdate-2026-12-02, base main 5820bf0.
Remplace v-test4 ; v-test1 a v-test4 restent disponibles.

## Prerequis - a installer AVANT tout lancement

Le runtime Microsoft Edge WebView2 est obligatoire, sinon le menu reste blanc. Installation
officielle : https://developer.microsoft.com/microsoft-edge/webview2/ (page « Microsoft Edge
WebView2 », section Evergreen Bootstrapper). Verifier ensuite la premiere ligne de selftest.log :
elle doit porter la version v-test5, le tag v-test5 et le SHA court du commit.

## Contenu

RobRunPort.exe, RobRunAIO.exe, WebView2Loader.dll, _wl.txt, CHANGELOG.md, MANIFESTE.sha256.
MANIFESTE.sha256 couvre **tous** les fichiers du paquet, _wl.txt et CHANGELOG.md compris ; il ne se
couvre pas lui-meme. Un fichier retouche se detecte par `Get-FileHash` ligne par ligne.

## Offsets touches depuis main

PlayerBattleModel 0x258 -> 0x260 ; InVehicleModel 0x1C8 -> 0x1D0 ; StateModel 0x1E0 -> 0x1E8 ;
BattleStanceModel 0x1F0 -> 0x1F8 ; EOSProductUserId 0x40 -> 0x38 ; Nickname deplace sur le modele
de slot 0x20 ; GameModel 0xD0 -> 0xD8 ; _isDeadModel renomme RR_OFF_STATE_ISDEAD 0x10 ; lecture de
la mort basee sur le pointeur d etat ; RVAs fast scan get 0x8465D0, set 0x9089A0, dly1 0xA68264,
dly2 0xA693C2 et 0xA6914C, dly3 0xA693F4 et 0xA6917E.

Nouveau dans v-test3 : cache du klass BattleCharacterStateModel, version et tag graves par le build
depuis le tag git, premiere ligne de selftest avec version, tag et SHA, controles associes.

## Risques connus

1. Le joueur local est identifie par BattleEntitiesModel.Player 0xD0 ; la semantique n est pas
   prouvee par le dump (hypothese H1). Les huit sites d appel virtuels examines ne tranchent pas.
2. Un repli de classe (PlayerBattleModel) reste actif quand aucun identifiant n est disponible ;
   s il est renseigne pour les distants, tout le roster repasse en local.
3. La seconde copie des minss est patchee sans preuve qu elle s execute.
4. La lecture de mort n a pas encore ete observee en jeu.

Nouveau dans v-test4 : le selftest verifie que le tag est un ancetre du HEAD.
Nouveau dans v-test5 : l egalite SHA de tag / SHA de build est retiree (le tag est deplace apres le build) ;
seuls le prefixe version/tag, la presence des deux SHA et l ancetre sont exiges.

## Signatures d echec a transmettre

Signaler immediatement, avec selftest.log et rr_exp.log :
- ESP vide alors que show_self est actif ;
- entites distantes marquees You alors qu une seule devrait l etre ;
- l aim accroche les corps au sol (origine rr_aim.c:34, critere `p->dead`).

## Procedure de test

1. Selftest exige avant toute partie : RobRunPort.exe --selftest --nohide --no-pause. Code de
   sortie 0 et SELFTEST OK requis, premiere ligne verifiee (version, tag, build).
2. Partie avec show_self actif : une seule entite Self, les autres non marquees You.
3. Meme scene avec show_self desactive : le joueur local disparait, les autres restent.
4. Mort, respawn, reanimation : l etiquette Self reste sur le bon personnage a chaque etape.
5. Fast scan : cocher, verifier un contenant, decocher, recuperer %LOCALAPPDATA%\Temp\rr_exp.log.

Ne pas fermer le jeu avec Fast scan encore coche.

## Hypothese H3 a trancher

« Player 0xD0 est un champ serialise par Unity, sans ecrivain manage ; il peut rester nul en
permanence. » Si c est le cas, la chaine d identite n est jamais engagee, le repli de classe reste
permanent et tout le roster est marque local. Le testeur tranche avec show_self actif : une seule
entite Self attendue, toute autre etiquette You signale H3.