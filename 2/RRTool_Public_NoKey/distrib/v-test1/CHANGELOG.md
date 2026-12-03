# v-test1 - 2026-12-02

Version de test issue de la branche fix/offsets-postupdate-2026-12-02, base main 5820bf0.

## Contenu

RobRunPort.exe, RobRunAIO.exe, WebView2Loader.dll, _wl.txt, MANIFESTE.sha256.

## Offsets touches depuis main

BattleCharacterModel.PlayerBattleModel 0x258 -> 0x260 ; InVehicleModel 0x1C8 -> 0x1D0 ;
StateModel 0x1E0 -> 0x1E8 ; BattleStanceModel 0x1F0 -> 0x1F8 ; BattleCharacterSlotData.EOSProductUserId
0x40 -> 0x38 ; Nickname deplace sur BattleCharacterSlotModel 0x20 ; GameModel 0xD0 -> 0xD8 ;
_isDeadModel renomme RR_OFF_STATE_ISDEAD 0x10 ; RVAs fast scan get 0x8465D0, set 0x9089A0,
dly1 0xA68264, dly2 0xA693C2 et 0xA6914C, dly3 0xA693F4 et 0xA6917E.

## Risques connus

1. Le joueur local est identifie par BattleEntitiesModel.Player 0xD0. La semantique n est pas
   prouvee par le dump (hypothese H1) : si cette propriete visait un joueur observe, l etiquette
   Self suivrait ce joueur.
2. Un repli de classe (PlayerBattleModel sur 0x260) reste actif quand aucun identifiant n est
   disponible. S il est renseigne aussi pour les distants, tout le roster repasse en local.
3. Une seconde copie des minss est patchee sans preuve qu elle s execute ; sans effet de bord
   puisque les motifs sont identiques.
4. Recherche d appels par xref E8 inexploitable sur ce binaire (construction par pointeurs) :
   les sites d appel de certains offsets ne sont pas statiquement traçables.

## Procedure de test

1. Lancer d abord le selftest : RobRunPort.exe --selftest --nohide --no-pause, verifier code 0
   et SELFTEST OK dans selftest.log.
2. Entrer en partie avec show_self actif : verifier qu une seule entite porte l etiquette Self,
   que les autres joueurs ne sont pas etiquetes You.
3. Rejouer avec show_self desactive : verifier que le joueur local disparait et que les autres
   restent visibles.
4. Mourir, attendre le respawn, puis etre reanime : verifier que l etiquette Self reste sur le
   bon personnage apres chaque etape.
5. Cocher puis decocher Fast scan sur un contenant, puis recuperer
   %LOCALAPPDATA%\Temp\rr_exp.log et l envoyer avec le resultat.

Ne pas fermer le jeu avec Fast scan encore coche.
