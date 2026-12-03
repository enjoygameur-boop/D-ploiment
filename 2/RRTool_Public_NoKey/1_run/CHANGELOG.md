# v1.0-2026-12-03-r3 - 2026-12-03

Version de test issue de la branche fix/offsets-postupdate-2026-12-02, base main 5820bf0.
Depot reconstructible, remplace v-test17 ; v-test1 a v-test18 restent disponibles.

## Prerequis - a installer AVANT tout lancement

Le runtime Microsoft Edge WebView2 est obligatoire, sinon le menu reste blanc. Installation
officielle : https://developer.microsoft.com/microsoft-edge/webview2/ (page « Microsoft Edge
WebView2 », section Evergreen Bootstrapper). Verifier ensuite la premiere ligne de selftest.log :
elle doit porter la version v1.0-2026-12-03, le tag v1.0-2026-12-03 et le SHA court du commit.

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
## Nouveau dans v-test6

Le fast scan n ecrit plus de code : il ecrit des donnees, ce qui evite l exception interne E-0904
constatee a l ouverture d un contenant. A chaque passe : 0.0001f sur TimeToOneCellBorder, puis
0.0f sur les trois durees de chaque description, dictionnaire d abord, liste en repli, bornes 500
et garde de finitude. Journal : `PASS hold=... touched=... writes=...`. Le patch de code des
minss est conserve mais desactive par `EXP_USE_CODE_PATCH 0`.

## Risque connu v-test6

La reference ecrit aussi a desc+0x58, or ce n est pas un float sur cette build : 0x58 tombe sur
IconRevealFxSettings.GlowColor, une reference PaletteColor. Symptome possible : couleur de halo
casse ou contenant muet. Signaler tout contenant qui ne s ouvre plus.
## Nouveau dans v-test7

L ecriture desc+0x58 est retiree : 0x58 n est pas un champ de la Description mais TimeToOneCellBorder
de l objet, et il tombait sur IconRevealSettings.GlowColor, une reference PaletteColor que 4 octets
corrompaient. Seuls desc+0x40 et desc+0x68 sont ecrits (les deux settings sont des structs, les sommes
restent absolues), plus hold+0x58. Ecriture conditionnelle : une valeur deja dans la cible est sautee
(tolerance 0.001, 0.00001 pour hold). Journal par champ : `PASS ... w58= w40= w68= writes=`.

## Risque connu v1.0

Le risque de pointeur GlowColor ecrase disparait. Reste a confirmer en jeu que les deux durees
suffisent a reveler le contenant ; sinon la piste utile est le troisieme bloc, pas 0x58.
## Nouveau dans v1.0

Le chemin d ecriture est journalise a chaque passe (`via=dict`, `via=list`, `via=aucun`), avec les
indicateurs de lisibilite. Un dictionnaire vide bascule sur la liste avant sortie.

## Protocole Fast scan (dernier, un seul conteneur au premier essai)

1. Ouvrir UN seul conteneur, repere et note.
2. Cocher Fast scan, rouvrir ce conteneur, verifier le contenu revele.
3. Laisser tourner dix secondes, rouvrir une seconde fois hors du passage.
4. Decocher, rouvrir, verifier que le contenu revient a l etat normal.
5. Recuperer %LOCALAPPDATA%\Temp\rr_exp.log et l envoyer.

En cas d echec le symptome attendu est le crash constate jusque la (exception interne E-0904)
plutot qu un simple ESP vide : c est le signe que l ecriture a touche le mauvais emplacement.
Texte de v-test8 conserve ci-dessous pour memoire.

## Diagnostic v-test9

La pile du crash est `BattleScreensUpdater` -> `InventoryCellsRevealUpdater.OnUpdate` ->
`InventoryCellsRevealSlotUpdater.OnUpdate`, avec un KeyNotFoundException sur -1920615040. La cle de ce
dictionnaire est un `RarityItem` (classe) : -1920615040 est sa projection 32 bits tronquee. Aucun
des champs que nous ecrivons (TimeToOneCellBorder, duree shine, duree icone) n est cette cle.

Nouveau : une seule ecriture par conteneur, a 0.005f, journal `NEW` puis `WRITE`. Variables de
compilation FS_HOLD_ONLY / FS_HOLD_SHINE / FS_ALL pour bissecter.
Diagnostic v-test9 conserve ci-dessous pour memoire.

## Nouveau dans v1.0

La cause supposee est le rythme, pas la cle : une duree nulle termine le slot sur la meme frame et
la cellule suivante demande une RarityItem au dictionnaire encore incomplet. Plus aucune duree n est
ecrite a 0.0f, plancher 0.001f, hold a 0.02f.

## Bissection par ini

Dans CoreRR.cfg, cote a cote du binaire ou du payload :

```
exp_mode=hold
```

Ordre a suivre, un lancement par etape :

1. `exp_mode=hold` : plus rien ne casse.
2. `exp_mode=hold_shine` : plus de crash aussi.
3. `exp_mode=all` : si ca casse encore, c est la duree icone ; monter EXP_TIME.

Si ca casse meme en hold, monter EXP_TIME (0.02 -> 0.05 -> 0.1) avant de conclure. Le mode est
journalise au demarrage (`tick alive mode=`) et a chaque changement, la valeur utilisee dans `NEW`.
Les valeurs courantes des durees sont journalisees avant ecriture en mode all (`CUR`).
Contenu v-test10 conserve ci-dessous pour memoire.

## Nouveau dans v1.0

Plancher porte a 0.02f : une frame dure 16,7 ms a 60 FPS, un plancher plus bas pouvait expirer
dans la meme frame. `exp_mode` est desormais ecrit en clair dans CoreRR.cfg, il survit a une
sauvegarde du menu.

## Echelle de montee EXP_TIME

Si ca casse encore : 0.02 -> 0.05 -> 0.1. Monter tant que le crash reste. Au-dela de 0.1 le contenu
risque de s afficher trop lentement pour etre utile.

## Protocole, trois essais par conteneur

1. Un conteneur, trois ouvertures, compter les echecs sur trois.
2. Changer de conteneur, recommencer.
3. Un crash intermittent (par exemple 1 sur 3) designe la course entre notre ecriture et l Init du
   slot, pas un mauvais chemin de chaine : un chemin faux echouerait a chaque fois.
4. Un crash systematique (3 sur 3) designe le mode ou le plancher : monter EXP_TIME avant de changer
   de mode.
Contenu v-test11 conserve ci-dessous pour memoire.

## Nouveau dans v1.0 : duree calculee

La duree ecrite n est plus un reglage fixe : elle est calculee a la demande.

- duree = max(4 x periode de passe, 3 x frame du jeu), bornee entre 0.02 s et 0.25 s.
  La periode est mesuree sur nos propres passes (moyenne sur 8), la frame sur le champ
  _scanEndTime du slot, avec repli sur _scanDuration puis sur la periode seule.
- Avant la premiere mesure, la duree vaut le maximum (0.25) ; elle ne redescend jamais sous
  4 x periode.
- La boucle passe a 8 ms tant qu un conteneur est ouvert.
- Chaque conteneur produit une ligne NEW avec periode, frame, source, duree et mode : le calcul
  est rejouable depuis le log seul.

EXP_TIME et EXP_FLOOR n existent plus, ce sont les bornes EXP_MIN 0.02 et EXP_MAX 0.25.

## Si un crash persiste

Avec une duree calculee et plancher 4 x periode, le rythme est couvert par construction. Un crash
qui persiste designe donc la chaine et non le rythme : verifier le log NEW (source, duree) puis
bascule en exp_mode=hold pour isoler.
Contenu v-test12 conserve ci-dessous pour memoire.

## Nouveau dans v1.0

La duree n est plus calculee sur nos seules mesures : la valeur d origine ecrite par le jeu est lue
et divisee par trois. Bornes 0.02 et 0.25. Le plancher 4 x periode protege les machines lentes,
l original borne la vitesse, la frame n est qu un raffinement.

Journal NEW : `orig=` donne l original lu, `frame=na` et `div=12`.
Contenu v-test13 conserve ci-dessous pour memoire.

## Nouveau dans v1.0

L original est divise par 12 (EXP_DIV) au lieu de 3. La mesure de frame est retiree de l appel : le
hold n est pas un slot vivant, le journal porte `frame=na`. Les bornes restent 0.02 et 0.25, le
plancher 4 x periode reste applique avant le clamp.
Contenu v-test14 conserve ci-dessous pour memoire.

## Nouveau dans v1.0

Aucun changement de valeur ni de formule par rapport a v-test14. Le calcul de duree est reecrit en
une seule chaine de branches avec clamp unique en sortie, plus de retour anticipe, et le plancher
de periode passe desormais aussi sur les cas de repli (original illisible, original sous le
plancher). Comportement attendu identique.
Contenu v-test15 conserve ci-dessous pour memoire.

## Nouveau dans v1.0

La duree est fixe : 0.02 s, pas de regulation. Le calcul adaptatif (periodes, frame, division de
l original) est supprime, il ne sortait jamais de ses bornes. Fonctionne sur une machine a 19 FPS.

Si un jour ca casse sur une machine plus lente, c est cette constante qu il faut monter :
`EXP_DUR` dans rr_exp.c, actuellement 0.02f. Monter par pas de 0.01 et retester.
Contenu v-test17 conserve ci-dessous pour memoire.

## Nouveau dans v1.0

La boucle tourne a 8 ms tant qu un conteneur vivant est connu, 500 ms au repos. Aucun changement de
valeur ni de formule : la duree reste fixe a 0.02.