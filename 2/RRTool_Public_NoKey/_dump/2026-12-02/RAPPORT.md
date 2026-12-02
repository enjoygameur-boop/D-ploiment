# Rapport de correction d offsets - mise a jour du 2026-12-02

Analyse statique seule. Jeu jamais lance, selftest produit non execute.
Branche : fix/offsets-postupdate-2026-12-02 (depart main 5820bf075581565133ecdf6cef12c576b2a312ba).

## Artefacts

| Element | Chemin | SHA-256 |
|---|---|---|
| GameAssembly.dll | C:\Program Files (x86)\Steam\steamapps\common\Rob Run\GameAssembly.dll | 1ACC9A95CCC2FC2A5C4D202B41124B612A63E155A61D83201ED4F1458E4BF2D5 |
| global-metadata.dat | ...\ROB RUN_Data\il2cpp_data\Metadata\global-metadata.dat | 3D8BDF0153E4CB055028AF9064CD380D15D0BE67D9330E6A159FD9B353EFCA60 |

Dump : Il2CppDumper v6.8.2, sortie _dump/2026-12-02 (dump.cs, MANIFEST.txt, sondes RVA).
Metadata 39, x86_64. Delta RVA/fichier dans .text sur cette build : 0xC00 (la note 0x1A00 de
MAINTENANCE_fast_scan.txt ne vaut plus).

## Cause racine confirmee

dump.cs:196612 ArrestTargetModel = 0x258, dump.cs:196614 PlayerBattleModel = 0x260.
0x258 porte desormais un modele present sur tout le roster : le test de non-nullite seul rendait
chaque personnage local (« You » partout, ESP sans Self).

## Corrections

| Offset | Ancienne valeur | Nouvelle valeur | Ligne de dump | Fichier:ligne |
|---|---|---|---|---|
| RR_OFF_CHAR_PBM | 0x258 | 0x260 | 196614 | 2_src_port/robrun_offsets.h:48 |
| test local fill_entry | non-nullite | classe PlayerBattleModel sur 0x260 | 196614, 167142 | 2_src_port/rr_game.c:1774 |
| decision locale | test de classe | identite : EntityId, puis PublicId de slot, puis EOS de slot | 238670, 362761, 362762, 213635 | 2_src_port/rr_game.c:1743-1770 |
| rafraichissement identite | aucune | local_identity_refresh() une fois par passe | 238670 | 2_src_port/rr_game.c:3014, 3073 |
| remise a zero | aucune | memset au reattachement | 362762 | 2_src_port/rr_game.c:3419 |
| RR_OFF_BATTLE_PLAYER / PLAYER_SERVER / PLAYER_PUBLIC / SLOT_PUBLIC_ID | absentes | 0xD0 / 0x20 / 0x28 / 0x28 | 238670 / 362761 / 362762 / 213635 | 2_src_port/robrun_sdk_offsets.h:87-90 |
| EXP_DLY2B_RVA / EXP_DLY3B_RVA | absentes | 0xA6914C / 0xA6917E, seconde copie patchee | 307629 | 2_src_port/rr_exp.c:1038-1039 |
| test local world_scan_thread | non-nullite | idem via char_is_local() | 196614 | 2_src_port/rr_game.c:2598 |
| RR_OFF_CHAR_INVEH | 0x1C8 | 0x1D0 | 196578 | 2_src_port/robrun_sdk_offsets.h:33 |
| RR_OFF_CHAR_STATE | 0x1E0 | 0x1E8 | 196584 | 2_src_port/robrun_sdk_offsets.h:34 |
| RR_OFF_CHAR_STANCE | 0x1F0 | 0x1F8 | 196588 | 2_src_port/robrun_offsets.h:47 |
| RR_OFF_SLOT_USER_ID | 0x40 (HasChatAccess) | 0x38 (EOSProductUserId) | 213639 | 2_src_port/robrun_sdk_offsets.h:69 |
| RR_OFF_SLOT_NICKNAME | 0x30 sur BattleCharacterSlotData (devenu ClanTag) | 0x20 sur BattleCharacterSlotModel (chaine directe) | 195248 | 2_src_port/robrun_sdk_offsets.h:68 |
| lecture pseudo roster | data+0x30 puis data+0x38 | slot+0x20 puis data+0x30 (ClanTag) | 195248, 213637 | 2_src_port/rr_game.c:2749-2754 |
| lecture pseudo hide | data+0x30 deref +0x18 | slot+0x20 deref | 195248 | 2_src_port/rr_hiding.h:100 |
| EXP_GET_RVA | 0x843A30 | 0x8465D0 | 307512 | 2_src_port/rr_exp.c:1015 |
| EXP_SET_RVA | 0x900920 | 0x9089A0 | 307516 | 2_src_port/rr_exp.c:1016 |
| EXP_DLY1_RVA | 0xA5D5C4 | 0xA68264 (= 0xA67100 + 0x1164) | 307788 | 2_src_port/rr_exp.c:1031 |
| EXP_DLY2_RVA | 0xA5E722 | 0xA693C2 (= 0xA691D0 + 0x1F2) | 307614 | 2_src_port/rr_exp.c:1032 |
| EXP_DLY3_RVA | 0xA5E754 | 0xA693F4 (= 0xA691D0 + 0x224) | 307614 | 2_src_port/rr_exp.c:1033 |

Octets d origine verifies sur le nouveau binaire (sondes rva_scan.txt, ctx.txt) :
get F3 0F 10 41 58 C3, set F3 0F 11 49 58 C3, dly1 F3 0F 5F 83 A0 00 00 00,
dly2 F3 0F 5F 53 38, dly3 F3 0F 5F 53 3C. Identiques aux constantes EXP_*_ORIG.


## Point 1 - point d application du test

Etat lu avant : `c->local = char_is_local(p);` puis, dans char_is_local,
`uint64_t pbm = PL(p) ? rr_u64(p + RR_OFF_CHAR_PBM) : 0;` et
`return PL(pbm) && u_is(pbm, "PlayerBattleModel");`.
RR_OFF_CHAR_PBM vaut 0x260 (robrun_offsets.h:49, dump 196614) et le klass compare est bien
PlayerBattleModel (167142). Il ne restait donc aucun 0x258 ni ArrestTargetModel dans le test.
Aucun correctif de code n etait du, seul le commentaire a ete fige sur ces references (commit
f63c535).

## Point 2 - frontiere du decalage et re-audit

Point d'insertion : le champ neuf `BattleCharacterModel.Nickname` a **0x1C0**, dump.cs:196574.
Il n existait pas dans le dump precedent (out_robrun, 104 champs ; nouvelle build 105 champs) et
decale de +8 tous les champs suivants jusqu a `TimeFalling` 0x350, fin de classe. Les 54 champs
au-dessous de 0x1C0 n ont pas bouge.

Verification exhaustive : aucun champ decale n a de constante dans les en-tetes, sauf les quatre
deja corrigees (InVehicle, StateModel, BattleStance, PlayerBattleModel). Aucune regression
restante. Les 51 champs de la zone decalee sont listes ci-dessous avec leur statut.

| # | offset actuel | champ | en-tete | statut | ligne de dump |
|---|---|---|---|---|---|
| 55 | 0x1C0 | Nickname | aucune | point d insertion (champ neuf) | 196574 |
| 56 | 0x1C8 | WeaponClickTickIndex | aucune | identique | 196576 |
| 57 | 0x1D0 | InVehicleModel | RR_OFF_CHAR_INVEH = 0x1D0 | corrige | 196578 |
| 58 | 0x1D8 | CarInput | aucune | identique | 196580 |
| 59 | 0x1E0 | HelicopterInput | aucune | identique | 196582 |
| 60 | 0x1E8 | StateModel | RR_OFF_CHAR_STATE = 0x1E8 | corrige | 196584 |
| 61 | 0x1F0 | RigidBodyEnabled | aucune | identique | 196586 |
| 62 | 0x1F8 | BattleStanceModel | RR_OFF_CHAR_STANCE = 0x1F8 | corrige | 196588 |
| 63 | 0x200 | ArmedModel | aucune | identique | 196590 |
| 64 | 0x208 | IsBackgroundReload | aucune | identique | 196592 |
| 65 | 0x210 | Role | aucune | identique | 196594 |
| 66 | 0x218 | RestoreHealthModel | aucune | identique | 196596 |
| 67 | 0x220 | ChangeRoleTickIndexModel | aucune | identique | 196598 |
| 68 | 0x228 | DeserterModel | aucune | identique | 196600 |
| 69 | 0x230 | DesiredYawModel | aucune | identique | 196602 |
| 70 | 0x238 | CustomizationModel | aucune | identique | 196604 |
| 71 | 0x240 | CustomizationVersionModel | aucune | identique | 196606 |
| 72 | 0x248 | AoiModel | aucune | identique | 196608 |
| 73 | 0x250 | SurrenderCommandModel | aucune | identique | 196610 |
| 74 | 0x258 | ArrestTargetModel | aucune | identique | 196612 |
| 75 | 0x260 | PlayerBattleModel | RR_OFF_CHAR_PBM = 0x260 | corrige | 196614 |
| 76 | 0x268 | BecomeRobberModel | aucune | identique | 196616 |
| 77 | 0x270 | RobberInventoryCostModel | aucune | identique | 196618 |
| 78 | 0x278 | ThreatenTs | aucune | identique | 196620 |
| 79 | 0x280 | LootNotification | aucune | identique | 196622 |
| 80 | 0x288 | ShotDebugInfoModel | aucune | identique | 196624 |
| 81 | 0x290 | MeleeAttackModel | aucune | identique | 196626 |
| 82 | 0x298 | CenterPosition | aucune | identique | 196628 |
| 83 | 0x2A0 | KnockoutModel | aucune | identique | 196630 |
| 84 | 0x2A8 | RevivalModel | aucune | identique | 196632 |
| 85 | 0x2B0 | SubscribeEntities | aucune | identique | 196634 |
| 86 | 0x2B8 | RoleTimeModel | aucune | identique | 196636 |
| 87 | 0x2C0 | ClientNotifications | aucune | identique | 196638 |
| 88 | 0x2C8 | BreakColliderModel | aucune | identique | 196640 |
| 89 | 0x2D0 | CopCustomizeModel | aucune | identique | 196642 |
| 90 | 0x2D8 | KnockdownModel | aucune | identique | 196644 |
| 91 | 0x2E0 | KnockdownLeaveStateModel | aucune | identique | 196646 |
| 92 | 0x2E8 | EmotionModel | aucune | identique | 196648 |
| 93 | 0x2F0 | CargoModel | aucune | identique | 196650 |
| 94 | 0x2F8 | ValidationModel | aucune | identique | 196652 |
| 95 | 0x300 | BlindedEffectModel | aucune | identique | 196654 |
| 96 | 0x308 | YawTowardsWorldObjectsModel | aucune | identique | 196656 |
| 97 | 0x310 | CurrentWeaponSkin | aucune | identique | 196658 |
| 98 | 0x318 | SurrenderStateModel | aucune | identique | 196660 |
| 99 | 0x320 | CapsuleColliderParams | aucune | identique | 196662 |
| 100 | 0x328 | ImmuneStateModel | aucune | identique | 196664 |
| 101 | 0x330 | IsLeftShoulderView | aucune | identique | 196666 |
| 102 | 0x338 | HasMovementIntention | aucune | identique | 196668 |
| 103 | 0x340 | BribeModel | aucune | identique | 196670 |
| 104 | 0x348 | ProlongedInteractionModel | aucune | identique | 196672 |
| 105 | 0x350 | TimeFalling | aucune | identique | 196674 |

Sondes : _dump/2026-12-02/bcm_diff.txt (comparaison champ a champ ancien dump contre nouveau) et
bcm_diff.ps1, table_p2.ps1, table_p2.md.

## Verifie sans changement

| Constante | Valeur | Ligne de dump |
|---|---|---|
| RR_OFF_WORLD_ENTITIES | 0x38 | 149563 |
| RR_OFF_WEM_BATTLE_CHARS | 0x18 | 150163 |
| RR_OFF_WEM_VEHICLES | 0x58 | 150171 |
| RR_OFF_CHAR_ID / DATA / TRANSFORM / REPL_TRANSFORM | 0x38 / 0x40 / 0x58 / 0x60 | 196476 / 196478 / 196484 / 196486 |
| RR_OFF_CHAR_SKELETON / WEAPON / CROUCH | 0x138 / 0x150 / 0x160 | 196540 / 196546 / 196550 |
| RR_OFF_CHAR_ISDEAD | 0xF0 | 196522 |
| RR_OFF_CHAR_KNOCK_MODEL / STATE_HIDDEN / STATE_CTRL | 0x30 / 0x20 / 0x38 | 195144 / 195142 / 195145 |
| RR_OFF_DATA_COMMON / PRIVATE / PUBLIC | 0x20 / 0x28 / 0x30 | 213091 / 213093 / 213095 |
| RR_OFF_COMMON_ROLE / COMMON_ITEM_IN_HANDS | 0x20 / 0xB8 | 212623 / 212661 |
| RR_OFF_PRIVATE_HEALTH / PUBLIC_ARMOR | 0x38 / 0x38 | 213165 / 213577 |
| RR_OFF_WEAPON_ITEM / CROUCH_BOOL | 0x10 / 0x10 | 152277 / 181047 |
| RR_OFF_CAM_POS / ROT / FWD / RIGHT / UP / DIST | 0x10 / 0x1C / 0x3C / 0x48 / 0x54 / 0x60 | 335050 / 335052 / 335056 / 335058 / 335060 / 335062 |
| RR_OFF_CTM_X..ROLL / TRANSFORM_X..RZ / RTRANSFORM_* | inchangees | 156291-156301 / 156406-156411 / 184126-184129 |
| RR_OFF_HEALTH_VALUE / DEAD / MAX | 0x10 / 0x18 / 0x20 | 177232 / 177233 / 177234 |
| RR_OFF_INVEH_ID / INVEH_TYPE | 0x10 / 0x20 | 175958 / 175960 |
| RR_OFF_BATTLE_WORLD | 0x60 | 238652 |
| RR_OFF_BATTLE_WORLD_B | 0x518 | 239639 |
| RR_OFF_BATTLE_ENTITIES / MODELS / SLOTS | 0x90 / 0x50 / 0x80 | 238701 / 238650 / 238659 |
| RR_OFF_VIEWS_BATTLE / VIEWS_CHARACTERS | 0x18 / 0x110 | 239045 / 239076 |
| RR_OFF_SLOTS_DICTIONARY / SLOT_DATA / SLOT_DESC / SLOT_ENTITY_ID | 0x10 / 0x10 / 0x18 / 0x20 | 195318 / 195244 / 195246 / 213633 |
| chaine fast scan 0x68 / 0x540 / 0x58 | inchangee | 239055 / 241255 / 307445 |

Les deux liens de monde sont confirmes simultanement. Aucune valeur de RR_OFF_BATTLE_WORLD ni
RR_OFF_BATTLE_WORLD_B n a bouge ; seul le commentaire de rr_game.h:34-41 cite le dump.
Le site rr_game.c:5230 (priv + 0x1F0) vise BattleCharacterPrivateModel.Aiming, autre classe,
et reste juste (dump 195340, champ 0x1F0).

Controle de frontiere sur ce tableau : tous les champs de BattleCharacterModel qui y figurent
(ID 0x38, DATA 0x40, TRANSFORM 0x58, REPL_TRANSFORM 0x60, ISDEAD 0xF0, SKELETON 0x138,
WEAPON 0x150, CROUCH 0x160) sont situes avant le point d insertion 0x1C0, donc reellement
inchanges. Les champs de la zone decalee sont couverts par le tableau du point 2.

## Passe 3 - A a G

### A. Gardes nul-nul

Avant : niveau 1 teste `g_local_id.id > 0` mais `return id == g_local_id.id` et `return 0` sur
les niveaux 2 et 3 des qu un des deux est absent, et un EntityId local a 0 validait un id lu a 0.

Apres, extrait complet :

```c
static int char_is_local(uint64_t p) {
    int32_t id = -1;
    int compared = 0;

    if (!PL(p)) return 0;

    /* Level 1: EntityId, when the local id is assigned. */
    if (g_local_id.known && g_local_id.id > 0 &&
        rr_read(p + RR_OFF_CHAR_ID, &id, sizeof(id)) && id > 0) {
        compared = 1;
        if (id == g_local_id.id) return 1;
    }

    /* Level 2: slot PublicId, when the local public id is non-zero. */
    if (g_local_id.known && g_local_id.public_id) {
        uint64_t data = id > 0 ? slot_data_for(id) : 0;
        int64_t pub = 0;
        if (PL(data) && rr_read(data + RR_OFF_SLOT_PUBLIC_ID, &pub, sizeof(pub))) {
            compared = 1;
            if (pub && pub == g_local_id.public_id) return 1;
        }
    }

    /* Level 3: slot EOS user id, when the local string is non-empty. */
    if (g_local_id.known && g_local_id.eos[0]) {
        char eos[40];
        slot_eos(id > 0 ? slot_data_for(id) : 0, eos, sizeof(eos));
        if (eos[0]) {
            compared = 1;
            if (!strcmp(eos, g_local_id.eos)) return 1;
        }
    }

    if (compared) return 0;
    {
        uint64_t pbm = rr_u64(p + RR_OFF_CHAR_PBM);
        return PL(pbm) && u_is(pbm, "PlayerBattleModel");
    }
}
```

Chaque niveau exige sa valeur locale non nulle ou non vide. Chaque deref porte son PL. Repli
de classe permanent quand aucun niveau n a pu comparer (commit 33eb71c).

### B. Semantique de Player 0xD0 - HYPOTHESE NOMMEE

Recensement des candidats :

| Candidat | Offset | Ligne | Portee |
|---|---|---|---|
| BattleEntitiesModel.Player (PlayerEntityModel) | 0xD0 | 238670 | propriete de l interface IBattleEntitiesModel (247953), voisine de SelfPlot (238672, 247954) |
| BattleModel.PlayerBattleModel | 0x4A0 | 239609 | modele de session, pas d EntityId ; sa Data (216935 suite) ne porte que CopPublicId 0x40, specifique au role policier |
| BattleEntitiesModel.EntityModels | 0xE0 | 238674 | dictionnaire complet, pas de marqueur local |
| aucun LocalPlayer, ControlledEntity, index de roster | — | — | absents du dump sous ces noms |

Aucun candidat n est plus sur : Player est le seul a mener directement a un EntityId, et le
dictionnaire de session ne fournit pas d identifiant exploitable. Player est donc conserve, mais
la semantique n est pas prouvee par le dump. **Hypothese nommee H1** : `BattleEntitiesModel.Player`
designe le joueur local, par analogie avec `SelfPlot` porte par le meme objet et par le contrat
d interface `Player` / `SelfPlot` (247953-247954). Renseignement hors partie : rien ne l exclut,
mais rien ne le prouve non plus ; le garde `PL(g_battle)` et le controle de classe PlayerEntityModel
empechent une lecture hors partie de produire une identite fausse, et la fenetre retombe alors
sur le repli de classe.

### C. Litteraux inline 0x1C0-0x350

Recensement complet dans _dump/2026-12-02/litteraux.txt (7 occurrences). Un seul est un offset :
rr_game.c:5247 `priv + 0x1F0`. Classe reelle : BattleCharacterPrivateModel.Aiming (dump 195465),
classe non decalee, acces prive valide, precede d un controle de classe en 5246. Non corrige,
commentaire ajoute. Les six autres sont des tailles de tampon ou bornes de balayage (0x200), pas
des offsets : rr_game.c:1005, 1007 ; rr_esp.c:1272, 1279, 1283. Le septieme est un commentaire
(0x276).

### D. Fenetre de bootstrap

`g_battle` vient de la chaine UnityEntry (`entry_roots_class` via `game_init`, 5163 et 5215) ou de
`battle_scan` qui part du monde et cherche BattleEntitiesModel dont `_worldEntitiesModel` (0x60,
dump 238652) vaut le monde. Aucun des deux ne relit le roster : pas de circularite.
Fenetre bornee : du rattachement jusqu au premier `local_identity_refresh` reussi sur un battle
concordant. Pendant la fenetre, les trois niveaux sont indisponibles et le repli de classe repond.
La fenetre se rouvre a chaque changement de monde puisque l identite est remise a zero.

### E. Chevauchement des patches

Ecritures de 5 octets pour dly2 et dly3, 8 pour dly1. Les sites dly2/dly3 sont espaces de 0x32,
tres au-dessus de 5 : aucun chevauchement, ordre d application et de restauration indifferent.
Point clos.

### F. Point de decision unique

`rr_local_player()` lit `g_cache[i].local`, drapeau pose par `fill_entry` via `char_is_local()`.
Aucun test de type separe, donc aucune divergence possible. Commentaire ajoute sur le lecteur.

### G. Invalidations

Chemins recenses et couverts : roster d un monde recycle (rr_game.c:2177), nouveau monde adopte
par la chaine d entree (2267), monde invalide remplace (2304), nouveau monde par
`find_world_instance` (2349), reattachement (3453), `game_init` (5153). Tous appellent
`local_identity_drop()`. Le refresh par passe (3014, 3073) re-resout ensuite l identite.

## Passe 4 - P1 a P7

### P1. Repli de classe inatteignable

Defaut confirme : `if (compared) return 0;` rendait 0 des qu une comparaison avait eu lieu, donc
le repli n etait atteint que si aucun niveau ne comparait. Il est desormais terminal.

Avant, fin de fonction :

```c
    if (compared) return 0;
    {
        uint64_t pbm = rr_u64(p + RR_OFF_CHAR_PBM);
        return PL(pbm) && u_is(pbm, "PlayerBattleModel");
    }
}
```

Apres, fin de fonction (extrait complet en tete de `char_is_local`) :

```c
    /* Last resort, in every case: the local PlayerBattleModel (dump 196614). */
    {
        uint64_t pbm = rr_u64(p + RR_OFF_CHAR_PBM);
        if (!PL(pbm)) return 0;
        if (g_k_pbm) return rr_u64(pbm) == g_k_pbm;   /* cached klass */
        if (!u_is(pbm, "PlayerBattleModel")) return 0;
        g_k_pbm = u_klass(pbm);
        return 1;
    }
}
```

L echec de `rr_read` ne rend plus rien : le niveau est simplement non concluant et la main passe
aux niveaux suivants puis au repli. Commit df710fe.

### P2. Compteur compared

Code supprime. Il valait 0 a la declaration, passait a 1 dans chacun des trois niveaux et decidait
`if (compared) return 0;`. Sa seule fonction etait de distinguer « compare et different » de
« rien a comparer ». Avec un repli terminal, cette distinction ne change plus le verdict : dans les
deux cas la fonction continue vers le test de classe. Il ne restait donc aucun usage, il est
retire. Verification : plus aucune occurrence de `compared` dans rr_game.c.

Consequence assumee : une comparaison negative n est plus un verdict, elle n est qu une
non-confirmation. Le repli tranche.

### P3. Respawn et mort

Option retenue : rendre le niveau EntityId non bloquant, deja realise au P1 (une egalite rend 1,
un ecart continue vers PublicId, EOS, puis repli). Aucun point d appel supplementaire pour mort,
respawn ou reanimation n a donc ete ajoute.

Justification : l EntityId ne change pas quand le personnage meurt, tombe au sol ou est reanime ;
il change avec le monde, deja couvert par les six chemins d invalidation. Ajouter des appels sur
mort et respawn aurait double un mecanisme deja branche sur le changement de monde sans preuve
d un changement d identifiant a ces instants.

### P4. Candidats d identite non evalues

| Voie | Type | Ligne | Verdict |
|---|---|---|---|
| SelfPlot | PlotEntityModel (360519), propriete de IBattleEntitiesModel | 247954 | ecartee : c est l entite du terrain du joueur, pas du personnage ; il faudrait plot -> proprietaire -> PlayerEntityModel, chaine non prouvee |
| BattleModel.PlayerBattleModel | PlayerBattleModel (167142) | 239609 | ecartee : pas d EntityId ; sa Data (0x10, 167146) ne porte que CopPublicId (IPrimitiveData\<long\>, 0x40, 216947), renseigne pour le seul role policier |
| BattleEntitiesModel.Player | PlayerEntityModel (362755) | 238670 | retenue : seul chemin direct vers Id (0x38) et PublicId (0x28) |

CopPublicId est de meme type que le PublicId de slot, donc comparable en principe, mais son
renseignement partiel en fait une source d identite de second rang. Aucune voie ne bat Player,
H1 est maintenue ; les deux autres sont ecartees pour les raisons ci-dessus et non par preference.

### P5. Signe de l identifiant

`BattleCharacterModel.Id` est `private readonly int` (dump 196476), donc signe 32 bits. Le code
utilise deja `int32_t` et le test `> 0`, correct pour un int signe dont -1 marque l absence et 0
l identifiant non assigne. Aucun changement.

### P6. Fenetre de bootstrap et show_self

Comportement attendu, pas un defaut : pendant la fenetre, les trois niveaux sont indisponibles et
le repli de classe marque tout le roster local. Avec show_self desactive, l ESP n affiche donc rien
jusqu au premier `local_identity_refresh` reussi. La fenetre se referme au premier passage de
roster sur un battle concordant, soit un cycle d echantillonnage.

### P7. Cout de u_is

`u_is` resout le nom a chaque appel : `u_klass`, puis `u_class_name` dans un tampon local, puis
`strcmp` (rr_unity.c:45-62). Le repli etant desormais terminal, il serait appele pour chaque
entite refusee a chaque passe de roster. La comparaison de klass est donc mise en cache :
`g_k_pbm` (rr_game.c:1675) memorise le klass PlayerBattleModel au premier succes et les appels
suivants se reduisent a `rr_u64(pbm) == g_k_pbm` (rr_game.c:1793). Le cache est vide par
`local_identity_drop` (1724), donc a chaque changement de monde et au reattachement.

## UNRESOLVED

| Point | Raison |
|---|---|
| B / H1 - semantique de Player 0xD0 (inchange) | Toujours non prouvee : aucun concurrent plus sur, aucun corps de methode pour voir qui ecrit 0xD0 (238699). SelfPlot (247954) et PlayerBattleModel 0x4A0 (239609) ecartes en P4 pour des raisons de chaine, pas par mesure. |
| P2/P3 - verdict negatif | Avec un repli terminal, un identifiant qui differe n exclut plus l entite : le repli peut la marquer locale. Si le PlayerBattleModel etait un jour renseigne pour les distants, tout redeviendrait local. Non mesurable hors jeu. |
| P5 - identifiant 0 | Le dump ne dit pas si 0 est un identifiant valide ; il est traite comme non assigne (`> 0`). |

## Construction

build_port.bat puis build_aio.bat, tous deux BUILD_OK, aucun nouvel avertissement
(seul C4101 rr_exp.c:963 deja connu). Selftest non lance par consigne.
_wl.txt regenere apres ces builds : RobRunPort.exe 2554880 9F237C87..., RobRunAIO.exe 3264000
EBEC97ED....
