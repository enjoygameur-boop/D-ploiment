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
suivants se reduisent a `rr_u64(pbm) == g_k_pbm` (rr_game.c:1798). Le cache est vide par
`local_identity_drop` (1726), donc a chaque changement de monde et au reattachement.

## Passe 6 - S1 a S7

Outillage : `tools/xref.py` (specifie : capstone, E8 rel32 et FF 15) et son jumeau executable sur
cette machine `tools/scan.ps1` + `tools/scan.cs` (aucun Python installe : `python`, `py` et
`python3` absents). Limite mesuree : sur ce binaire les constructions passent par pointeurs, les
appels E8/FF15 vers setters, getters et constructeurs rendent 0 hit ; l outil reste juste (verifie
sur 0x773ED4, 117 hits).

### S1. H1 - qui ecrit Player 0xD0

- Setter : RVA 0x91E0B0, dump.cs:238698 (`mov [rcx+0xD0], rdx; ret` verifie a 0x91E0B0).
- Xrefs E8, E9 et FF15 sur 0x91E0B0 : 0 appelant. Le setter est inline partout.
- Seules deux ecritures de +0xD0 existent dans tout .text : 0x6FED50 (copie du corps du setter) et
  0x73FBCB, dans une routine d initialisation a zero (0x73FB30, `33 D2` puis series de
  `48 89 91 <off>` sur 0xC8 a 0x108, dont 0xD0).
- Le constructeur de BattleEntitiesModel (0x91DBD0, dump.cs:238710) se termine en 0x91E06B et
  n ecrit jamais 0xD0 : il prend un PlayerBattleModel (stocke en 0x18), pas un PlayerEntityModel.
- Le seul producteur de PlayerEntityModel est CreatePlayer (0x919930, dump.cs:238716), qui passe
  l id recu (EDX, sauve en R14D) au constructeur 0xC3B4C0 (dump.cs:362771).

Conclusion : l ecriture n est pas attribuable statiquement a un site precis, seule la valeur
transmise par l appelant (invisible car inline) decide. H1 reste donc une hypothese nommee, avec
la ligne 238670 et cette lacune precise.

### S2. H2 - stabilite de l EntityId

`BattleCharacterModel.Id` est une propriete get-only (dump.cs:196682 `public int Id { get; }`),
adossée a un champ `readonly` (196476). Le constructeur prend l id en premier parametre (196787) et
aucun set_Id n existe pour cette classe. Affectation a la construction seule : H2 tranchee, l
EntityId ne bouge pas a la mort, au respawn ni a la reanimation. Le verdict d ecart peut rester sur
l Id.

### S3. Quelle copie minss s execute

Corps inspectes : ApplySettings 0xA691D0-0xA69440 et ApplyMaterialProperties 0xA69050-0xA691D0.
Aucun des deux n appelle l autre (recherche E8 cible croisee, 0 hit dans les deux sens). Les deux
ecrivent des proprietes de shader et portent la meme sequence minss suivie d un appel de setter.
Aucune copie n est morte de facon demontrable : les deux patches restent, aucune n est retiree.

### S4. PHASE_KNOCKEDOUT 0x08

Champ : `KnockoutPhaseDescription.<KnockedOut>k__BackingField`, statique, classe dump.cs:91049,
champ dump.cs:91054, offset 0x08 confirme. Lecteur : `get_KnockedOut()` RVA 0x43F7730
(dump.cs:91072-91073), acces statique du cctor. La semantique de blob statique est confirmee : la
valeur est un pointeur d instance statique, pas un index.

### S5. CopPublicId 0x40

Champ unique de PlayerBattleData, dump.cs:216947, `IPrimitiveData<long>`, propriete get-only
(dump.cs:217144), getter 0x7EBFB0 (dump.cs:217264). Aucun CopPublicId sur PlayerEntityModel ; les
identifiants toujours renseignes sont PlayerEntityModel.PublicId 0x28 (362762) et le PublicId de
slot 0x28 (213635). Le « reserve aux policiers » reste une deduction de nom, non infirmee : la voie
0x4A0 ne fournit qu un identifiant conditionnel, donc P4 n est pas reouvert.

### S6. Audit complet des constantes

`_dump/2026-12-02/audit_constantes.md`, une ligne par constante (146), statut calcule contre le
dump. Deux ecarts reels corriges :

| constante | ancienne | nouvelle | ligne de dump | fichier:ligne |
|---|---|---|---|---|
| RR_OFF_GAME_MODEL | 0xD0 (BuiltInModel) | 0xD8 | 1706247 | robrun_sdk_offsets.h:84 |
| RR_OFF_CHAR_ISDEAD (etat) | 0xF0 | RR_OFF_STATE_ISDEAD 0x10 | 195140 | robrun_sdk_offsets.h:37 |

Le premier cassait le chemin UnityEntry -> GameModel en 3 sites (rr_game.c:674, 948, 1225). Le
second masquait le champ d etat derriere un nom deja pris par BattleCharacterModel.IsDead 0xF0.
Commentaires corriges sans changement de valeur : `_data_1` -> `_data` (dump.cs:195244, 153718) et
`Player (PlayerEntityModel)` -> `Player` (238670). Les quatre RR_SF_* restent non verifiables par
le dump (RVA de global, pas des offsets).

### S7. Distrib

Tag v-test1 sur la branche, aucun push sur main. RobRunPort et RobRunAIO reconstruits, BUILD_OK
tous deux. Paquet `distrib/v-test1/` : RobRunPort.exe, RobRunAIO.exe, WebView2Loader.dll, _wl.txt,
CHANGELOG.md, MANIFESTE.sha256. Exclus : _dump, sources, journaux, _licence, installateur,
configuration locale. Aucun chemin absolu ni nom de machine dans les binaires (recherche de
`C:/Users`, `C:\Users`, `Desktop/Cheats`, `Desktop\Cheats` et du nom de machine : absents).

## Passe 7 - P1 a P5

### P1. ISDEAD - changement de base

Porteur du pointeur d etat : `BattleCharacterModel.StateModel`, 0x1E8, dump.cs:196584.
Champ de mort : `BattleCharacterStateModel._isDeadModel`, 0x10, dump.cs:195140.
Valeur : `IPrimitiveModel<bool>` puis bool a +0x18 (`RR_OFF_PRIM_VALUE`).

0xF0 de BattleCharacterModel est `IsDead`, un `IPrimitiveModel<bool>` (dump.cs:196522) : un
pointeur, donc jamais lisible comme booleen. Aucun site ne le lisait ainsi ; la constante
`RR_OFF_CHAR_ISDEAD` 0xF0 restait inutilisee.

Site traite : `fill_entry`, extraction de la mort. Avant, `c->dead` n existait pas dans ENT_CACHE.
Apres :

```c
    {
        uint64_t state = rr_u64(p + RR_OFF_CHAR_STATE);
        if (PL(state) && u_is(state, "BattleCharacterStateModel")) {
            uint64_t dm = rr_u64(state + RR_OFF_STATE_ISDEAD);
            uint8_t b = 0;
            if (PL(dm) && rr_read(dm + RR_OFF_PRIM_VALUE, &b, 1)) c->dead = b ? 1 : 0;
        }
    }
```

Diffusion vers l instantane : `p->dead = snap[i].dead;` dans game_snapshot. La base est le pointeur
d etat, jamais le personnage. `rr_esp.c:534` (`p->dead = (i == 4)`) reste la valeur de
demonstration.

### P2. GAME_MODEL - meme controle

`Game` porte `<GameModel>` a 0xD8 (dump.cs:1706247) ; 0xD0 est `BuiltInModel` (1706245), objet
valide : sans controle, le chemin suivrait BuiltInModel comme un GameModel.

Trois sites corriges, chacun exige desormais la classe de `game` puis celle du modele :

```c
uint64_t model = (PL(game) && u_is(game, "Game")) ? rr_u64(game + RR_OFF_GAME_MODEL) : 0;
if (PL(model) && !u_is(model, "GameModel")) model = 0;
```

Le site 674 avait deja le controle sur le modele mais pas sur `game` ; 948 et 1225 n avaient ni
l un ni l autre. Tous trois rejettent maintenant un BuiltInModel.

### P3. Xref - contournement et limite definitive

- CreatePlayer 0x919930 : 0 appelant direct (E8, E9, FF15).
- Ctor PlayerEntityModel 0xC3B4C0 : 0 appelant direct.
- Huit appels indirects `FF 5x 38` (slot 7) inventories : 0x6DFCFC, 0x6F93CA, 0x6FBE2B, 0x6FD41A,
  0x6FDCB6, 0x6FE54A, 0x6FE618, 0x6FE7D3. Contexte type : `48 8B 01`, `48 8B D6`, `FF 50 38`, soit
  un seul argument en RDX, sans identifiant ni store du retour en +0xD0.
- Stores de 0xD0 elargis : tout registre en disp32 (`48 89`), immediat (`48 C7`), 32 bits (`89`),
  SSE (`F3 0F 7F`, `0F 11`). Seuls deux stores 64 bits existent (0x6FED50 thunk du setter et
  0x73FBCB remise a zero) ; aucun `movdqu` a 0xD0 ; aucun store du retour de CreatePlayer.

Limite definitive : le setter est inline partout, la valeur vient d un appelant que ni E8/E9/FF15 ni
les stores ne nomment. Le slot 7 des huit sites est un lookup, pas la fabrique (voir passe 8).

### P4. Distrib v-test2

CHANGELOG.md : prerequis WebView2 en tete avec la page officielle
https://developer.microsoft.com/microsoft-edge/webview2/, portee du manifeste (les trois binaires,
pas les fichiers texte), signature d echec a signaler (ESP vide avec show_self actif ; distants
marques You), selftest exigé avant toute partie, verification de la premiere ligne de selftest.log.

### P5. Version

Le selftest imprime desormais en premiere ligne : version, tag et horodatage de build
(`RobRunESP selftest version 0.2-test tag v-test2 build ...`), par `RR_VERSION` et `RR_TAG`
definis en rr_esp.c. Un log sans cette ligne vient d un autre binaire.



| Point | Raison |
|---|---|
| S1 / H1 - semantique de Player 0xD0 | Non prouvee. Le setter 0x91E0B0 (238698) n a aucun appelant statique et le constructeur n ecrit jamais 0xD0 : seule la valeur passee par l appelant inline decide, et elle n est pas traçable par xref sur ce binaire. SelfPlot (247954) et PlayerBattleModel 0x4A0 (239609) restent ecartes (P4). |
| S1 - outillage xref | Les appels E8/FF15 vers setters, getters et constructeurs rendent 0 hit sur ce binaire (construction par pointeurs, inline massif). L outil est juste par ailleurs (117 hits de controle sur 0x773ED4). Les sites d appel ne sont donc pas une preuve exploitable ici. |
| S3 - copie minss reellement executee | Aucune preuve d execution : les deux corps sont independants et complets, aucun n appelle l autre. Les deux patches sont conserves sans preuve de laquelle tourne. |
| S5 - « CopPublicId reserve aux policiers » | Deduction de nom seulement ; le champ existe toujours, sa valeur n est renseignee que pour le role policier sans preuve statique. |
| P2/P3 - verdict negatif | Avec un repli terminal, un identifiant qui differe n exclut plus l entite. Non mesurable hors jeu. |
| P5 - identifiant 0 | Le dump ne dit pas si 0 est un identifiant valide ; traite comme non assigne (`> 0`). |

## Construction

build_port.bat puis build_aio.bat, tous deux BUILD_OK, aucun nouvel avertissement
(seul C4101 rr_exp.c:963 deja connu). Selftest non lance par consigne.
_wl.txt regenere apres ces builds (v-test3) : RobRunPort.exe 2555392 790E1967..., RobRunAIO.exe 3264512
023ECC7F.... Tag v-test3 pose sur le commit de code, le paquet est commite ensuite.

## Passe 8 - P1 a P6

### P1. RR_OFF_CHAR_STATE - nature du champ

Trois consommateurs, tous en rr_game.c, tous lisant le champ comme pointeur d objet puis
lisant un champ sur le modele d etat :

| site | usage | extrait |
|---|---|---|
| rr_game.c:1505 | hidden_object_find | `state = rr_u64(character + RR_OFF_CHAR_STATE); if (!state_model(state)) return 0; hidden = rr_u64(state + RR_OFF_STATE_HIDDEN);` |
| rr_game.c:1590 | rr_char_is_knocked | `state = rr_u64(character + RR_OFF_CHAR_STATE); if (!state_model(state)) return 0; model = rr_u64(state + RR_OFF_CHAR_KNOCK_MODEL);` |
| rr_game.c:1895 | fill_entry, mort | `state = rr_u64(p + RR_OFF_CHAR_STATE); if (state_model(state)) { dm = rr_u64(state + RR_OFF_STATE_ISDEAD); ... }` |

Aucun site ne compare la valeur d etat. Le champ est BattleCharacterModel.StateModel, 0x1E8,
dump.cs:196584 : pointeur, jamais entier. Rien a corriger sur la nature, seule la resolution de
klass a change (P6).


### P2. dead - defaut et consommateurs

`fill_entry` commence par `memset(c, 0, sizeof(*c));` (rr_game.c:1824) : `dead` est nul a
l allocation, aucune remise a zero explicite n est necessaire.

Consommateurs : rr_draw.c:42 (couleur de mort), :98 (cache de rendu), :225 (recopie du cache),
:365 (point de radar), :549 et :668 (panneaux) ; rr_aim.c:34 (rejet de visee) ; rr_esp.c:758
(hachage de rendu), :1268 (sonde), :2111 (filtre de sortie). Tous l apparentent a une donnee de
rendu et de selection : le champ est maintenu.

### P3. H1 - les huit sites virtuels

| site | origine de RSI | type en RCX | retour du slot 7 |
|---|---|---|---|
| 0x6DFCFC | prologue `48 8B F2` en 0x6DFC8A, RSI = 2e argument | `[rbx+8]`, objet non type statiquement | valeur en RAX, renvoyee par la fonction |
| 0x6F93CA | `49 8B 04 24` puis `48 8B D6`, RSI du prologue | `[r12]` | enchaine sur un autre appel virtuel |
| 0x6FBE2B | meme forme, RSI du prologue | `[r14]` | idem |
| 0x6FD41A | `48 8B D7` | `[rdi]` | branche alternative slot 6 |
| 0x6FDCB6 | RSI du prologue | `[rcx]` derive de `this` | `test eax,eax` puis 0/1/2 |
| 0x6FE54A | `48 8B D7` | `[rcx]` | `cmp eax,-1` |
| 0x6FE618 | RSI du prologue | `[rcx]` | consommateur de l entier |
| 0x6FE7D3 | RSI du prologue | `[rcx]` | `cmp eax,-1` puis `mov [r14],al` |

Le slot 7 rend un entier avec sentinelle -1 et un `out` en R8 sur trois sites : c est un lookup
type `TryGet`, pas `CreatePlayer`. Le slot 7 de la vtable de BattleEntitiesModel est bien
CreatePlayer (dump.cs:238715), mais les huit sites ne passent pas par cette vtable.

Conclusion : RDX est le deuxieme argument entier de la methode porteuse, donc le parametre id de
CreatePlayer, donc l id. Les huit RVA prouvent le passage de l id au slot 7, pas sa provenance :
ce sont des stubs de code partage, pas des appelants. H1 reste non
tranchee et la limite de la passe 7 est corrigee (le slot 7 y etait presente a tort comme la fabrique).
### P4. Manifeste

MANIFESTE.sha256 couvre desormais tous les fichiers du paquet : binaires, _wl.txt et
CHANGELOG.md. Il ne se couvre pas lui-meme. La portee est ecrite dans le CHANGELOG.

### P5. Version derivee de git

`build_port.bat` exige un tag exact sur HEAD (`git describe --tags --exact-match`), echoue sinon,
puis genere `2_src_port/version.h` depuis `git describe --tags --dirty` et le SHA court. Le
selftest affiche version, tag et SHA en premiere ligne, puis deux controles : prefixe de version
coherent avec le tag, SHA present. `version.h` est ignore par git.

### P6. Cache du klass d etat

`g_k_state` memorise le klass BattleCharacterStateModel au premier succes et les appels suivants
se reduisent a une egalite (rr_game.c:128-135, usage :1505, :1590, :1895). Vide par
`local_identity_drop` (rr_game.c:1744).
### Paquet v-test3

`distrib/v-test3/` : RobRunPort.exe, RobRunAIO.exe, WebView2Loader.dll, _wl.txt, CHANGELOG.md,
MANIFESTE.sha256. Manifeste sur les cinq fichiers, verifie ligne par ligne. Premier selftest attendu
avec `version v-test3 tag v-test3` en tete. Memes exclusions que v-test1 et v-test2.

| fichier | SHA-256 |
|---|---|
| RobRunPort.exe | 790E1967A92BDE96A473D2726C70E0D3BBAB7A4302753C5BF1520E71E5C4146A |
| RobRunAIO.exe | 023ECC7FE30687E037555023AC440EE1DD778EBC5EE67A585788C14DAF459764 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |
| _wl.txt | C691498E4BEFD833B6DB9248F5B204CA3C247E5966875D4D70E452D47BEDB693 |
| CHANGELOG.md | 6E0F186B48F419C85D415A292B25B0FEF079BA6B2B095D2B1640B757AC9D5287 |
## Passe 9 - P1 a P6

### P1. RR_OFF_PRIM_VALUE

Champ `_value` de `BasePrimitiveData<T>` (classe dump.cs:1973159), porte par les generiques
fermes `PrimitiveData<T>` / `BoolData` / `IntData` / `ReferenceData`. Preuve de l offset 0x18 :
constructeur `PrimitiveData<bool>..ctor` a 0x2742F80, instruction `40 88 7B 18`
(`mov [rbx+0x18], dil`) apres l affectation du serialiseur. Offset juste, aucune correction.

Sites de lecture, tous a +0x18 : rr_game.c:1512 (id de camouflage), :1887 (armure), :1899 (mort),
:1929 (accroupi), :3247 (valeur de ReferenceData). Les sites de pointeur de reference
(`RR_OFF_REF_VALUE`, meme valeur) sont en :1599, :1733, :1871, :1881, :1906, :2918, :3679.

### P2. Signature d echec aim

Ajoutee au CHANGELOG : « l aim accroche les corps au sol », origine rr_aim.c:34, ou `p->dead` est
un critere de rejet de visee.

### P3. Slot reel de CreatePlayer

Aucune table de vtable statique dans le fichier : IL2CPP les construit a l execution, la recherche
des 8 octets `0x180919930` dans .data rend 0 hit. Le seul index de reference est donc le champ
`Slot: 7` du dump (dump.cs:238715), soit 7 x 8 = 0x38, ce que les huit sites codent bien.

Les huit sites sont tous sous la premiere methode managed (0x7B9B80), donc dans du code partage
sans nom dans le dump :

| RVA | code | slot |
|---|---|---|
| 0x6DFCFC | partage | 7 (0x38) |
| 0x6F93CA | partage | 7 |
| 0x6FBE2B | partage | 7 |
| 0x6FD41A | partage | 7 |
| 0x6FDCB6 | partage | 7 |
| 0x6FE54A | partage | 7 |
| 0x6FE618 | partage | 7 |
| 0x6FE7D3 | partage | 7 |

`TryGetPlayerInfo` existe (dump.cs:195096, RVA 0x49E9BD0) mais est prive, non virtuel, prend
(entityId, out publicId, out nickname, out clanTag), lit le modele de slots a +0x28 et ne lit jamais
0xD0 : ce n est pas le consommateur cherche.

Conclusion : le slot est confirme par le dump, les appelants restent dans du code partage, et aucun
TryGet du joueur ne passe par 0xD0. H1 reste non tranchee ; la limite s appuie desormais sur ces
trois constats.

### P4. Tag et paquet

Procedure ecrite dans BUILD.md, section « Release tagging and package order » : commit de code,
tag provisoire, build, paquet, commit de paquet, deplacement du tag sur le commit de paquet, puis
`git describe --tags --exact-match HEAD` qui doit reussir. Le tag porte donc le paquet et laisse le
commit de code derriere lui.

### P5. Controle du SHA

`build_port.bat` verifie `git merge-base --is-ancestor <tag>` avant de compiler et grave
`RR_TAG_SHA` et `RR_TAG_ANCESTOR`. Le selftest compare le SHA de build au SHA de tag et exige
l indicateur d ancetre, au lieu de la seule presence.

### P6. state_model(0)

`state_model` commence par `if (!PL(state)) return 0;` et `PL` exige `>= 0x10000` (rr_unity.h:39) :
zero rejete avant toute lecture. Commentaire ajoute (rr_game.c:130).
### Paquet v-test4

`distrib/v-test4/` : cinq fichiers, manifeste complet verifie ligne par ligne, tag porte par ce
commit de paquet avec 37d56ed en ancetre. Builds faits sur le tag provisoire pose sur 37d56ed,
version gravee v-test4 / 37d56ed.

| fichier | SHA-256 |
|---|---|
| RobRunPort.exe | AE7F58B32F4CAAD357D1CF925889D4E8030C94E82011B71B1122BDBDE1E35DCE |
| RobRunAIO.exe | C7CF40D73EB671EC1C91E8E9E3054FEAF9619D0FE37310CB51F0CD60D6BEFB38 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |
| _wl.txt | C9A8DE7ED0E4DA0B28217998D7E2BCA5606E9495C1EE9B140B4D2C1BEFB61B10 |
| CHANGELOG.md | 55BFD44F1460918BACDCBB1E007C6F2AD452B051692E03F02CF543567AE791CE |
## Passe 10 - P1 a P5

### P1. Controle de version

Controles du selftest, rr_esp.c:2621-2627 :

| ligne | comparaison | operateur |
|---|---|---|
| 2621 | `strncmp(RR_VERSION, RR_TAG, strlen(RR_TAG))` | `== 0` |
| 2622 | `RR_BUILD_SHA[0]` | `!= 0` |
| 2626 | `RR_TAG_SHA[0]` | `!= 0` |
| 2627 | `RR_TAG_ANCESTOR` | `== 1` |

SHA grave : `RR_BUILD_SHA` (7 caracteres), au build, depuis `git rev-parse --short HEAD`.
`RR_TAG_SHA` (40 caracteres) est grave au meme moment depuis la cible du tag, et
`RR_TAG_ANCESTOR` vaut 1 apres `git merge-base --is-ancestor`. L egalite tag/build a ete retiree
(2623-2625) : le tag etant deplace sur le commit de paquet apres le build, il ne peut plus
commencer par le SHA de build. L ancetre, verifie par git, couvre la propriete visee.

Premiere ligne attendue pour v-test5 :

`RobRunESP selftest version v-test5 tag v-test5 sha <sha7 du commit de code> build <date> <heure>`

Elle passe sans execution : `strncmp("v-test5", "v-test5", 6)` vaut 0, le SHA de build est non vide,
le SHA de tag est non vide, l indicateur d ancetre vaut 1 par construction.

### P2. Formulation de la passe 8

Corrigee : RDX est le deuxieme argument entier, donc le parametre id de CreatePlayer, donc l id.
Les huit RVA sont qualifiees de stubs de code partage, pas d appelants.

### P3. Hypothese H3

`Player 0xD0 est un champ serialise par Unity, sans ecrivain manage ; il peut rester nul en
permanence.` Signature d echec associee : chaine d identite jamais engagee, repli de classe
permanent, tout le roster marque local. Le testeur tranche avec show_self actif. Portee dans le
CHANGELOG v-test5 et ci-dessous en UNRESOLVED.

### P4. TryGetPlayerInfo

Xref 0x49E9BD0 : 0 appelant direct (E8, E9, FF15). Le corps recoit l entityId en EDX, le sauve en
EBP, lit le modele de slots a `[rbx+0x28]`, pousse `lea r8,[rsp+0x50]` et appelle un helper de
lookup avec `edx = ebp`. Retour booleen, trois sorties (publicId, nickname, clanTag). Aucune
lecture de 0xD0.

Conclusion : l id vient entierement de l appelant inline, la fonction ne fournit aucune source
d id locale hors roster.

### P5. ReferenceData et +0x18

| site | lecture | type attendu | verdict |
|---|---|---|---|
| rr_game.c:1512 | 4 octets | int de BattleEntityIdData / IntData | correct |
| rr_game.c:1887 | 1 octet | bool de HasArmor | correct |
| rr_game.c:1899 | 1 octet | bool de _isDeadModel | correct |
| rr_game.c:1929 | 1 octet | bool de _isCrouching | correct |
| rr_game.c:3247 | 8 octets | pointeur de ReferenceData | correct |

Aucun site ne lit un booleen sur un type reference ni l inverse, rien a corriger. Les lectures de
pointeur passent par `RR_OFF_REF_VALUE`, meme valeur, et sont toutes en 8 octets (1599, 1733, 1871,
1881, 1906, 2918, 3679).
### Paquet v-test5

`distrib/v-test5/` : cinq fichiers, manifeste complet verifie ligne par ligne. Tag provisoire sur
2d2ca71, builds, paquet, puis tag deplace sur ce commit de paquet ; 2d2ca71 reste ancetre.
Premiere ligne du selftest : `RobRunESP selftest version v-test5 tag v-test5 sha 2d2ca71 build ...`,
qui satisfait les quatre controles (prefixe, SHA present, SHA de tag present, ancetre a 1).

| fichier | SHA-256 |
|---|---|
| RobRunPort.exe | 42EB4D079B3346FE7E721C543F58A0D55243774276658B5B8F1D3B135EBD3F9C |
| RobRunAIO.exe | 438EA625D6DC429EE45F4C1EC2053142557C186A37C358CD66DC70964AC28C5E |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |
| _wl.txt | 3A46686D2DA8D7C38A0917DD032A10D96941EAA41342A22C5E74EC70217D3F9F |
| CHANGELOG.md | 7712BABC50C9912216B90774069415ED5B8F1F939FC5D65AE7EA285E78D60AD9 |
## Passe 11 - fast scan par ecriture de donnees

### D1. Champs verifies

| demande | dump | ligne | verdict |
|---|---|---|---|
| Description.TimeToOneCellBorder 0x58 | InventoryRevealViewDescriptions.<TimeToOneCellBorder> 0x58 | 307445 | conforme |
| Description.ShineView 0x18 | <ShineSettings> (struct RevealShineFxSettings, 461561) 0x18 | 307356 | conforme |
| ShineView.Duration 0x28 | RevealShineFxSettings.Duration 0x28 (relatif) | 461575 | conforme, absolu desc+0x40 |
| Description.IconView 0x50 | <IconRevealSettings> (struct IconRevealFxSettings, 461459) 0x50 | 307359 | conforme |
| IconView.Duration 0x18 | IconRevealFxSettings.Duration 0x18 (relatif) | 461469 | conforme, absolu desc+0x68 |

Ecart : la reference ecrit aussi 0.0f a desc+0x58. Sur cette build, 0x58 = 0x50 + 8 =
IconRevealFxSettings.GlowColor, et `PaletteColor` est une classe (dump.cs:2056080) : c est une
reference, pas un float. L ecriture de 4 octets n y met que la moitie basse du pointeur. Ecrit
comme demande, signale en UNRESOLVED.

### D2. Chemin

| maillon | dump | etat |
|---|---|---|
| updater+0x70 (_battleModel) | 239056 | existe, essaye en premier |
| updater+0x68 (_battleScreenContent) | 239055 | repli |
| battle+0x540 | 239649 ConstraintSolverData | ne porte pas la description |
| content+0x540 | 241255 RevealViewDescriptions | retenu apres `name_ok` |
| content+0x18 | 240801 KeyboardContent | ne sert pas ici |

Le +0x70 mene a BattleModel dont 0x540 est ConstraintSolverData : le candidat est donc rejete par
le controle de nom et le +0x68 prend la main. Les deux sont essayes, le premier valide gagne.

### D3. Ecriture de donnees

`chain_collect` tient l objet, `hold` ecrit a chaque passe : 0.0001f sur hold+0x58, puis parcours
du dictionnaire (entries hold+0x20 -> +0x18, compte +0x20, longueur entries+0x18, valeur +0x10) avec
repli liste (items+0x10, taille+0x18, valeur+0x10) ; pour chaque valeur : 0.0f sur desc+0x58,
desc+0x40, desc+0x68. Bornes 500, garde de finitude sur chacune des trois valeurs avant ecriture.

### D4. Patch de code

Desactive par `EXP_USE_CODE_PATCH 0` (rr_exp.c:30). Les constantes, les tableaux d octets,
`patch_site`, `exp_patch` et `exp_unpatch` restent en place ; seuls les appels sont sous `#if`.

### D5. Securite

Chaque ecriture passe par `write_f` : retour de `rr_write` puis relecture comparee. Compteurs
`g_writes` et `g_touched` remis a zero par passe et journalises : `PASS hold=... touched=...
writes=...` dans rr_exp.log.
| Point | Raison |
|---|---|
| D1 - desc+0x58 n est pas un float | 0x58 tombe sur IconRevealFxSettings.GlowColor, `PaletteColor` etant une classe (dump.cs:2056080). L ecriture de 0.0f n y couvre que 4 octets d une reference. A trancher en jeu : contenant qui ne s ouvre plus ou couleurs cassees. |
| D2 - +0x70 inexploitable seul | BattleModel+0x540 est ConstraintSolverData (239649), pas une description. Le candidat est rejete par controle de nom ; si le jeu deplace 0x540, le repli +0x68 reste le seul sur. |

### Paquet v-test6

`distrib/v-test6/` : cinq fichiers, manifeste complet verifie ligne par ligne. Tag provisoire sur
fe01eba, builds, paquet, tag deplace sur ce commit ; fe01eba reste ancetre. Version gravee
v-test6-dirty (arbre de travail modifie pendant le build), prefixe conforme.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 24ED99E01802B8FC3C0779845CBA5A9BF9B50E40F3FB2B336B66746A99681A00 |
| CHANGELOG.md | 4A8DFEDFB79908E5034BFC07BB1D61804DFD51186A5C361104B0CAF7A862D1FE |
| RobRunAIO.exe | BA7385AC0CE0C04BF7120B55E193DA79C993E094840B760E6CD7EE418CD2014E |
| RobRunPort.exe | 679A09B2BE2CE020BA65D3612269EBA75AFEDFBDEA20748EAC78FC917B7BF8D9 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 12 - P1 a P5

### P1. Carte de la classe Description et sort de 0x58

`InventoryRevealViewDescriptions.RevealViewDescription` (classe, dump 307348), champs complets :

| offset | nom | type | ligne |
|---|---|---|---|
| 0x10 | Sound | Event | 307353 |
| 0x18 | ShineSettings | RevealShineFxSettings (struct) | 307356 |
| 0x50 | IconRevealSettings | IconRevealFxSettings (struct) | 307359 |

`TimeToOneCellBorder` n est pas un champ de la Description : il est porte par l objet
InventoryRevealViewDescriptions lui-meme (0x58, dump 307445), comme `_list` 0x18 (307422) et
`_dictionary` 0x20 (307423). L ecriture desc+0x58 vise donc bien le mauvais objet.

Autre motif pour la retirer : 0x58 = 0x50 + 8 tombe sur IconRevealFxSettings.GlowColor (dump 461463),
de type `PaletteColor`, et PaletteColor est une classe (dump 2056080), pas un struct : 4 octets sur
le pointeur n en couvrent que la moitie basse. Un 4 octets le corrompt donc bel et bien.

Decision : l ecriture desc+0x58 est supprimee, hold+0x58 reste. C est le deuxieme terme de
l alternative demandee.

### P2. Types des settings

`RevealShineFxSettings` : **struct** (dump 461561). `IconRevealFxSettings` : **struct** (461459).
Les deux sont donc stockes en ligne dans la Description, les sommes restent absolues :
0x18 + 0x28 = **0x40** (Duration du bloc shine, 461575) et 0x50 + 0x18 = **0x68** (Duration du bloc
icone, 461469). Nouvelle carte de Description, sans champs au-dela de 0x50 hors ces blocs : rien a
recalculer, 0x40 et 0x68 sont confirmes.

### P4. Ecriture conditionnelle

`set_f` lit d abord, saute si la valeur est deja dans la cible (tolerance 0.001 pour 0x40 et 0x68,
0.00001 pour hold+0x58), refuse une valeur non finie, puis ecrit et relit. Une passe sans changement
rend `writes=0`.

### P5. Compteurs

`g_w58`, `g_w40`, `g_w68` separes, remis a zero a chaque passe, journalises :
`PASS hold=... touched=... w58=... w40=... w68=... writes=...`. w58 ne compte plus que hold+0x58 depuis v-test7.

### Paquet v-test7

`distrib/v-test7/` : cinq fichiers, manifeste complet verifie. Version gravee v-test7-dirty a cause du
paquet en cours ; le tag est deplace sur le commit de paquet ensuite.

| fichier | SHA-256 |
|---|---|
| _wl.txt | B56E5A8B71F1D5DEBD1EE9B6473BA646EF23F493FB2B5133B8CA20E2F8A24388 |
| CHANGELOG.md | E7D8D11313F88EA9AF98F08ABFA11F829BABF3313279759410EF3E04DDF02630 |
| RobRunAIO.exe | 39A5B0018E2CDAA92447460BC75930013EDEAD38A1B7DC0CC089BB4851150306 |
| RobRunPort.exe | 60E038C8B549BA1A7B244610731DB6ADD1BD9C353B0BE6C4B059152811903B1B |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 13 - P1 a P3

### P1. Liste contre dictionnaire

Choix : rr_exp.c:1307 (`dump_ok = dict_ready(...)`), bascule : rr_exp.c:1322 (`if (!g_touched)`).
Le chemin est journalise par passe : `via=dict`, `via=list` ou `via=aucun` (rr_exp.c:1338), avec
les deux indicateurs de lisibilite `dict=` et `list=` pour distinguer un pointeur mort d un
conteneur vide. Une source qui rend zero element laisse la main a l autre avant toute sortie.

Le dictionnaire est lu comme un `ReferenceMapData` : entree unique a +0x18 puis +0x20, compte a
+0x20, longueur du tableau a +0x18 (helper `dict_ready`, rr_exp.c:1280-1287). `rr_unity.h` est
desormais inclus par rr_exp.c pour les constantes de conteneur.

### P2. Version

`version.h` est ecrit par `build_port.bat` a chaque build, avant que `_wl.txt` ne soit copie dans le
paquet : la copie du paquet et la regeneration des hashes se font apres le build, donc aucun SHA
perime n entre dans le paquet. Le suffixe `-dirty` est conserve : il signale un arbre modifie, et le
controle de prefixe `strncmp(RR_VERSION, RR_TAG, strlen(RR_TAG))` reste conforme puisque la
construction est `%DESC%` puis `%TAG%`, soit le tag en tete. Premiere ligne attendue :
`RobRunESP selftest version v-test8-dirty tag v-test8 sha <sha7> build <date>` ; `v-test8` prefixe
`v-test8-dirty`, le controle passe.

### P3. CHANGELOG

Le Fast scan passe en derniere position, avec un seul conteneur au premier essai et la mention que
le crash est le symptome attendu en cas d echec.

### Paquet v-test8

`distrib/v-test8/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur 6e52f7c, builds,
paquet, tag deplace sur ce commit ; 6e52f7c reste ancetre. Premiere ligne attendue :
`RobRunESP selftest version v-test8-dirty tag v-test8 sha 6e52f7c build ...`.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 3018D057C11E5311758E8CA0A2CA30F45492E4C18784DCA6A563FBF8185562B1 |
| CHANGELOG.md | 3C9648D96B3B291D509BC7858799413D7C8EE47FB96E29246B6E79FC800556AD |
| RobRunAIO.exe | 609561771DCCFF60D183A14E36EF9528B35532B685E590B22351CEAA9313C6BF |
| RobRunPort.exe | B294F09AADA5BE6512481341A682F07A04B831404CD328722658F64A7A8265BC |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 14 - diagnostic cible KeyNotFoundException

### D1. Cartographie depuis la pile

`InventoryCellsRevealSlotUpdater` (internal, dump 307236) : `_model` (IRevealContainerModel) 0x20
(307239), `_viewDescriptions` (InventoryRevealViewDescriptions) 0x28 (307240), `_inventoryView`
(ScrolledCellsUiView) 0x30 (307241), `_uiSoundObject` (GameObject) 0x38 (307242), `_templateContent`
(PooledLoadedComponentContent<InventoryCellsRevealView>) 0x40 (307243), `_context`
(IInventoryItemMoveContext) 0x48 (307244), `_inventorySlotModel` (IInventoryItemModel) 0x50
(307245), `_slotIndex` (int) 0x58 (307246), `_inventoryCellsSizeDescription` 0x60 (307247),
`_inventoryItemViewDescriptions` (InventoryItemViewDescriptions) 0x68 (307248), `_content`
(IDisposableContent<InventoryCellsRevealView>) 0x70 (307249), `_currentItem`
(InventoryItemDescription) 0x78 (307250), `_state` (RevealState) 0x80 (307251), `_scanDuration`
(float) 0x84 (307252), `_shineDuration` (Nullable<float>) 0x88 (307253), `_iconRevealDuration`
(Nullable<float>) 0x90 (307254), `_scanEndTime` / `_shineEndTime` / `_iconRevealEndTime` (float)
0x98 / 0x9C / 0xA0 (307255-307257).

**Aucun dictionnaire ni aucune cle dans cette classe.** La cle lui vient de l exterieur : la lecture
`48 8B 4F 40` de OnUpdate (0xA67AE0) puis un appel virtuel d acces par cle, et `48 8B 48 20` en
0xA67B80 pour le modele.

La cle est de type **RarityItem** : `InventoryRevealViewDescriptions.get_Item(RarityItem rarity)`
(dump 307519), sur `ReadOnly.Dictionary<RarityItem, RevealViewDescription>` 0x20 (dump 307423).
RarityItem est une classe ; -1920615040 est la projection 32 bits d un pointeur.

Cle de type pointeur tronque en int : **confirme**. La cle est un pointeur d objet managé dont on ne
garde que les 32 bits bas, elle ne peut donc pas se retrouver avec les memes valeurs que les cles
installees.

`InventoryCellsRevealUpdater` (307293) : `_updaters` (List<IUpdater>) 0x20 (307296) est la liste des
slots ; SlotUpdater y est ajoute par `TryAddInventoryRevealUpdaters` (dump 307339) et alimente par
`Init` (0xA68600, dump 307305) via `InventoryCellsRevealSlotUpdater.Init` (0xA67810, dump 307262).

### D2. Confrontation avec nos ecritures

Champs ecrits : `hold+0x58` (TimeToOneCellBorder de l objet), `desc+0x40` et `desc+0x68`
(durees de RevealShineFxSettings et IconRevealFxSettings). Aucun n est la cle et aucun ne la contient :
la cle est un RarityItem, les durees sont des floats sans lien avec elle.

Les slots portent bien `_viewDescriptions` en 0x28, et la classe Description ne porte aucun
RarityItem : l identite de la cle vient du pair de liste ou du dictionnaire amont, pas des champs
reecrits. **La cause du KeyNotFoundException n est donc pas, directement, une de nos ecritures.**

### D3. Strategie

Une seule ecriture par conteneur : `g_last_hold` memorise le hold, sortie immediate s il n a pas
change (rr_exp.c:1326-1327), remise a zero au retrait et a chaque re-resolution. La valeur de
hold+0x58 passse par `EXP_TIME`, montee par defaut a 0.005f (rr_exp.c:64). Journal :
`NEW hold=... time=... mode=...` a la decouverte, puis `WRITE via=...` par conteneur.

### D4. Bissection

Trois drapeaux exclusifs : `FS_HOLD_ONLY` (hold+0x58), `FS_HOLD_SHINE` (plus desc+0x40), `FS_ALL`
(les trois, defaut), selectionnes en tete de rr_exp.c:65-77. `zero_desc` est coupe par `#if`.

### Paquet v-test9

`distrib/v-test9/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur 09bbcad, builds, paquet,
tag deplace sur ce commit ; 09bbcad reste ancetre. Premiere ligne attendue :
`RobRunESP selftest version v-test9-dirty tag v-test9 sha 09bbcad build ...`.

| fichier | SHA-256 |
|---|---|
| _wl.txt | BA3B231F0372A592F3B13B98715AD8EBCDD273016B7884D244D03ED446B08794 |
| CHANGELOG.md | 24D5C4A85EC76CD67D8D56011E2127EB7D20060BE4BD9E4B6E9475DC85F279D0 |
| RobRunAIO.exe | BDFE76CC78117F5C1331555AC4317EBF00E8C48E7AA2DE5289E4260E66FB85C1 |
| RobRunPort.exe | 37653B5411211DF0BBC3BB37EDB33030E8166227758B564B6D8D1AC27CA02A7F |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 15 - rythme

### P1. Mode a l execution

Plus de drapeaux de compilation : cle `exp_mode` du CoreRR.cfg, valeurs textuelles `hold`,
`hold_shine`, `all`, numerique acceptee en repli, defaut `hold` (menu_bridge.h:54). Parseur dedie
`cfg_load_exp` (rr_esp.c:337-357) : le corps commun rejette les valeurs textuelles. Journal du mode
retenu au demarrage : `tick alive mode=...` (rr_exp.c:1427) et `MODE ...` a chaque changement
(rr_exp.c:1442). Un changement de mode force la reecriture du conteneur courant (rr_exp.c:75).

### P2. Plancher

Plus de 0.0f : `EXP_FLOOR` 0.001f (rr_exp.c:65), applique a desc+0x40 (1247) et desc+0x68 (1249),
et plancher de hold+0x58 par `EXP_TIME > EXP_FLOOR ? EXP_TIME : EXP_FLOOR` (1325).

### P3. EXP_TIME

0.02f par defaut (rr_exp.c:64), valeur effectivement utilisee journalisee dans NEW (1326).

### P4. Ordre d ecriture

Impossible a prouver statiquement que l ecriture du hold precede l Init des slots : `game_views_updater`
ne nominee le updater que par la chaine, le corps de `BattleScreensUpdater.OnUpdate` (slot indirect)
n est pas traçable, et l ouverture d un conteneur cree le SlotUpdater a la demande, apres coup. Le
hold est donc ecrit des que le pointeur est publie, sans garantie d antériorité sur Init.

Valeurs courantes de desc+0x40 et desc+0x68 journalisees avant ecriture, en mode all seulement :
`CUR <desc> shine=... icon=...` (rr_exp.c:1244).

### P5. Anti-regression

Le mecanisme ecrit est identique pour les trois champs : seul le nombre change. La difference de
symptome entre modes separe donc le hold des durees.

### Paquet v-test10

`distrib/v-test10/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur 252e7d5, builds,
paquet, tag deplace ; 252e7d5 reste ancetre.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 58C7B8F5E71742332A96604DFF172972061B2EF5046DD18E6380BFEB2E7D3891 |
| CHANGELOG.md | 081B7CCF23EED024406939C9731283122A3A7BA29D62D5F3FF1210998F59B284 |
| RobRunAIO.exe | DCBA652B6FA006984A18C3B89443C05A10FEACA1DA0AE4A43F13CC3DA51DDDDB |
| RobRunPort.exe | F2316DF87E5C1F99A3B68BBF3EAACD30859BFC18A391C4EE15539F267CA4D3E5 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 16 - plancher, persistance

### P1. Plancher et rapport frame/duree

`EXP_FLOOR` porte a **0.02f** (rr_exp.c:65), `EXP_TIME` a 0.02f (rr_exp.c:64).

Rapport frame/duree : une frame dure 16,7 ms a 60 FPS (1000 / 60). Tout plancher inferieur a
0,0167 s expire donc potentiellement dans la meme frame que l ecriture : le slot se termine avant
que la cellule suivante ait pu lire une cle valide. Le plancher de 0.02f couvre une frame entiere
avec une marge d une demi-frame. L ancien 0.001f, et a fortiori 0.0f des prerequises, ne la couvraient
pas.

### P2. Persistance de exp_mode

Le chemin de sauvegarde est `br_config_save` (rr_esp.c:416) -> `cfg_save_at` (314) : la boucle
generique ecrit `cle=int`, donc `exp_mode=0` et non `hold`.

Ligne corrigee : **rr_esp.c:323-329**, dans `cfg_save_at`. La cle `exp_mode` est ecrite en clair par
une table locale (`hold`, `hold_shine`, `all`), valeur hors bornes ramenee a `hold`, et les autres
cles gardent la forme numerique.

### Paquet v-test11

`distrib/v-test11/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur b6a73ea, builds,
paquet, tag deplace ; b6a73ea reste ancetre.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 0142C1C9103F9307835139FC40DC79754C7413804220F60884A274D6E1BDE13C |
| CHANGELOG.md | DB46D4C405A4B25A8CC210E4ABB7956FA1A7C082802BEDB36AFA6BF5683B9150 |
| RobRunAIO.exe | 76AC42EFEA1BFD7228C16FEE06F27336394EED5C18F7313DA41EC7C4267AF223 |
| RobRunPort.exe | FCDA70D498545FD01392235BE39F4097FE3728061F7EDC078E64D4BFDF5EF9A7 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 18 - calibrage automatique

### M1. Periode de passe

`period_sample` mesure l ecart entre passes, anneau de 8, moyenne `g_period8`, mesures nulles ou
superieures a 5 s rejetees (rr_exp.c:80-95). Tant qu un conteneur est ouvert, la boucle ne dort plus
500 ms mais complete a 8 ms : `Sleep(spent < EXP_STEP_MS ? EXP_STEP_MS - spent : 1)` (rr_exp.c:1490).
La periode est journalisee dans NEW.

### M2. Frame du jeu

`frame_sample` (rr_exp.c:99-114) lit `_scanEndTime` 0x98 (dump 307255) a deux passes consecutives,
l ecart est la frame. Si la valeur ne bouge pas : repli sur `_scanDuration` 0x84 (dump 307252), puis
sur la periode de passe. Valeurs non finies ou negatives ignorees. Source retenue journalisee
(`endtime`, `duration`, `period`, `amorce`).

### M3. Duree calculee

`duree = max(4 x periode, 3 x frame)`, bornee dans [EXP_MIN 0.02, EXP_MAX 0.25] (rr_exp.c:118-128),
meme valeur pour le hold et les descriptions (1390, 1310, 1312). `EXP_TIME` et `EXP_FLOOR` sont
renommes EXP_MIN et EXP_MAX, ce sont des bornes.

### M4. Amorçage

`EXP_MAX` tant qu il manque une mesure ou moins de deux frames valides (rr_exp.c:121). Ensuite le
calcule s applique et ne redescend jamais sous 4 x periode (124).

### M5. Journal

Une ligne par conteneur : `NEW hold=... period8=...ms frame=...s src=... dur=... mode=...`, assez
pour refaire le calcul depuis le log.

### Paquet v-test12

`distrib/v-test12/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur 951fa9f, builds,
paquet, tag deplace ; 951fa9f reste ancetre. Ligne de journal type :
`NEW hold=<adresse> period8=8ms frame=0.0160s src=endtime dur=0.0480 mode=hold`.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 7E92E4D82A0F4337A0ACB2DC55623AEA02A853F2F2FBC9A20C7DC011ED7A305F |
| CHANGELOG.md | 4990D15FA015563845A2DF1542A050D6EFA1BEEC3D9BF99F11B4288F7A1643FF |
| RobRunAIO.exe | 08621EA7114F0C3B55018DFCA5B2FC2B08F375F46CF9DE2A2B1059C67E5F897C |
| RobRunPort.exe | E6B38D32E347DB1BD71BA3FC3EE0A97573DFEC16755AC12D843D07D36C6C6BAA |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 19 - duree d origine

### N1. Duree d origine

`desc+0x40` et `desc+0x68` sont lues avant toute ecriture, la valeur est gardee et le tiers est
ecrit (rr_exp.c:1304-1309). Original illisible, non fini ou nul : replie sur `EXP_MAX`. Original
sous `EXP_MIN` : `EXP_MIN`. Meme regle pour le hold (1391).

### N2. Periode

`duree = max(original / 3, 4 x periode)`, bornee [EXP_MIN, EXP_MAX] (rr_exp.c:114-126). La periode
est un plancher de securite pour les machines lentes, jamais une cible.

### N3. Frame

`frame_sample` conserve mais retrograde : `if (2 x frame > dur) dur = 2 x frame` (121-124).
Journal : `src=orig` par defaut, `src=frame` uniquement si la frame a releve la duree (123). Le
repli `_scanDuration` est retire, il vaut mieux l original reel.

### N4. Atteindre _updaters

Impossible en l etat. `hold` est l objet InventoryRevealViewDescriptions ; la liste des slots vit sur
`InventoryCellsRevealUpdater._updaters` (0x20, dump 307296), uneautre classe, creee a l ouverture du
conteneur. Ni l updater ni un slot n est atteignable par la chaine actuelle (updater de vues -> content
-> description). `frame_sample` recoit donc le hold, pas un slot : le delta `_scanEndTime` y mesure un
champ de description, pas une frame. Il reste neutre, et le journal le montre par `src=orig`.

### N5. Raisonnement

Le plancher `4 x periode` protege les machines lentes. L original borne la vitesse : on ne descend
pas sous le tiers de ce que le jeu a prevu. La frame n est qu un raffinement, applique seulement s il
retarde davantage.

### Paquet v-test13

`distrib/v-test13/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur d71aba5, builds,
paquet, tag deplace ; d71aba5 reste ancetre. Ligne de journal type :
`NEW hold=<adresse> period8=8ms frame=0.0000s orig=1.2000 src=orig dur=0.4000 mode=all`.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 1A1B5218AF4D057A2FF48FB90B1A2D3A2623543A6D6C3CBEA9A6F13B0E49B8C6 |
| CHANGELOG.md | B78BD3197BED64D503BEEC0279D7E9C452B1BF9D34AEAF969C1AD1950CF788EB |
| RobRunAIO.exe | 2BC18E3842DEFB78554F9FA70D8591DF378241B36CE36607475348B1AB2BFEA6 |
| RobRunPort.exe | 2518FD0CB82614F085D1862993C7CD921956345E6A23299ADF4B7E1AFB991637 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 20 - diviseur, clamp, integrite

### O1. Ordre exact

`exp_duration` (rr_exp.c:113-128) enchaine dans cet ordre :

1. `orig` non fini ou <= 0 : retour immediat `EXP_MAX` (117).
2. `orig < EXP_MIN` : retour immediat `EXP_MIN` (118).
3. `f = orig / EXP_DIV` (122).
4. `if (4 x periode > f) f = 4 x periode` (123).
5. raffinement frame, inactif en v-test14 (124-127).
6. clamp unique en sortie : `EXP_MIN` puis `EXP_MAX` (128-129).

Le clamp ne precede jamais le calcul : les deux retours d entree sont des cas degeneres, pas un
clamp, et le plancher 4 x periode est applique avant eux.

Ligne NEW reelle, format produit par le binaire (valeurs non executees) :

`NEW hold=0x1F2A9C40 period8=8ms frame=na orig=1.5000 dur=0.1250 mode=hold div=12`

### O2. Diviseur

`EXP_DIV` 12.0f (rr_exp.c:62), utilise en 122. Formule :
`duree = clamp(max(orig / EXP_DIV, 4 x periode), EXP_MIN, EXP_MAX)`.

### O3. Frame

`frame_sample` retire de l appel (ligne 1388 de la passe precedente), garde sous `#if 0`
(rr_exp.c:99-111). Journal : `frame=na`. Le derive `div=` a ete ajoute pour rendre la formule
rejouable depuis le log.

### O4. Integrite

Diff contre le commit precedent sur rr_exp.c : 6 hunks, 10 insertions et 8 suppressions.

| hunk | bloc | nature |
|---|---|---|
| 61 | constantes | `EXP_DIV` ajoute, commentaire |
| 97-98 | `frame_sample` | `#if 0` ouvert, commentaire |
| 112 | `frame_sample` | `#endif` |
| 122 | `exp_duration` | `3.0f` remplace par `EXP_DIV` |
| 1390 | `hold` | appel `frame_sample` retire |
| 1394-1395 | `hold` | format de journal NEW |

Verification des definitions : 21 fonctions controlee une a une, compte identique avant et apres.
Aucune disparition. Les horodatages `elog`, `set_f`, `write_f`, `finite_ok`, `period_sample`,
`exp_duration`, `chain_collect`, `dict_ready`, `zero_desc`, `resolve`, `resolve_chain`, `restore`,
`hold`, `exp_thread`, `exp_patch`, `exp_unpatch`, `patch_site`, `name_ok` sont toutes presentes.
Ecart inattendu : `exp_tick` et `slot_data_for` ne ressortent pas a l extraction par regex de tete
(definition non en debut de ligne ou signature en C sans `static`), compte identique avant et apres,
donc pas une regression.

### Paquet v-test14

`distrib/v-test14/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur db7ca19, builds,
paquet, tag deplace ; db7ca19 reste ancetre.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 40A685D587E6E7A162E2C959A70B04D5CDE348BDA5D2DCED5B2BCD88B77F9CD3 |
| CHANGELOG.md | D7B2DB2380FE797A010B501823CA7C33D3F23D3EEEE11E109246105259F0B9B5 |
| RobRunAIO.exe | B4A3B6A43584FEC22CE2410246B6364D762050B45013905961368F7A45B0CA36 |
| RobRunPort.exe | 6EC1B07F2D9BE71DF62504AAA12C6D7890911AA216EE3DA66850403DE4654071 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 20 bis - forme a branches unique

`exp_duration` est reecrite sans retour anticipe, source choisie par if / else if / else, puis
plancher de periode, puis clamp unique en sortie (rr_exp.c:121-130). Le plancher s applique donc
aussi au repli `EXP_MAX` et a `EXP_MIN`, ce qui ne peut que relever la duree, jamais la rabaisser.

Forme retenue :

```c
if (!finite_ok(orig) || orig <= 0.0f) f = EXP_MAX;
else if (orig < EXP_MIN) f = EXP_MIN;
else f = orig / EXP_DIV;
if (4.0f * period > f) f = 4.0f * period;
if (g_frame > 0.0f && g_last_pass_used == 1 && 2.0f * g_frame > f) { ... }
if (f < EXP_MIN) f = EXP_MIN;
if (f > EXP_MAX) f = EXP_MAX;
```

Ecart mesure : seule difference de comportement avec la passe 20, le repli `EXP_MAX` et le plancher
`EXP_MIN` passent desormais par le plancher de periode, sans effet visible puisque la periode est de
l ordre de 8 ms et le clamp de sortie a 0.25.

### Paquet v-test15

`distrib/v-test15/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur f5cbdba, builds,
paquet, tag deplace ; f5cbdba reste ancetre. Meme formule que v-test14, seule la forme change.

| fichier | SHA-256 |
|---|---|
| _wl.txt | B7E86D2838757D2AD0DC0D0B88BF4E03DF4F9BD10EEDB86D764AA352EAE99822 |
| CHANGELOG.md | 56B2928A8B1A55FAE98928140B18A9BC6BE5B9F55CF6CD74D4BB4114D6CF1513 |
| RobRunAIO.exe | FA8B801231E28F2B9A9973E995961BCF89BEA4D4824D080367DDB6646FBF4B14 |
| RobRunPort.exe | 37C7B002DBF12E81FD366F665B61470EFEAEF78ED2FD9FC0FD0F64040058CE25 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 23 - constante fixe

### S1. Constante

`EXP_DUR` 0.02f, seule valeur ecrite sur hold+0x58 et sur les deux durees (rr_exp.c:63, 1244, 1246,
1327). Journal : `NEW hold=<adresse> dur=0.0200 mode=<-mode->` (1324).

Supprimes : `exp_duration`, `period_sample`, `g_frame`, `g_frames`, `g_period8`, `g_period_ring`,
`g_period_n`, `g_last_pass`, `g_last_scan_end`, `g_last_scan_valid`, `g_last_pass_used`, `EXP_DIV`,
`EXP_MIN`, `EXP_MAX`, `EXP_STEP_MS`, `EXP_PASS_MS`. Recherche verifiee : zero reference restante a
chacun. La boucle reprend `Sleep(500)` et le pas de 8 ms disparait.

### S2. Nettoyage

`frame_sample` supprime, plus de `#if 0` en attente. La branche dictionnaire est neutralisee :
`dict_ready` et son bloc d appel passent sous `#if 0`, commentaire de reactivation sur place. Effet de
bord corrige : `EXP_MAX_ENTRIES` et `EXP_HOLD_TIME` ne sont plus atteints a la compilation et ont du
etre remontes hors du bloc, sinon reference morte.

### S3. Constat et invalidations

La duree est une constante calibree sur le pire cas mesure, 19 FPS soit 52 ms par frame. Aucune
regulation, ni periode, ni frame, ni original : le calcul adaptatif ne pouvait de toute facon pas
sortir de ses bornes et n apportait rien.

Deux idees sont invalidees par la mesure :

1. Le plancher de frame. 0.02 s est sous 52 ms et fonctionne pourtant. La theorie qui liaisonnait
   la duree a une frame est fausse.
2. Le calcul adaptatif. Ses bornes neutralisaient ses trois sources ; le resultat ne dependait que
   de valeurs deja fixes.

### Paquet v-test17

`distrib/v-test17/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur a936459, builds,
paquet, tag deplace ; a936459 reste ancetre. Ligne de journal type :
`NEW hold=0x1F2A9C40 dur=0.0200 mode=hold`.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 4A4F9BCBF396F5FE6313A86FC2FAFC4D11493F4EB9AA89DBA2B5F47F09C58866 |
| CHANGELOG.md | 69B1AE4715A9F00ED32CFCA1E1FBEDF278B3A7F3233361E791A54A450DE2ED08 |
| RobRunAIO.exe | 5427431870EFDB039C30AD6AB8ACE8047AD5D6F93AD9ADA816E94E8AF6E2115F |
| RobRunPort.exe | CA2E5CD8211F386D14A7BDFADB8E28BE4ADA4312F384C8059CE7C464B01536FD |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |

## Passe 24 - latence et controle

### P1. Latence

Ligne du sommeil conditionnel, rr_exp.c:1423 :

`Sleep(p_qw(g_hold) ? 8 : 500);`

8 ms tant qu un hold vivant est connu, 500 ms au repos. `p_qw` exige un pointeur aligne, donc un hold
mort ou nul retombe seul sur 500 ms.

### P2. Controle

Les deux garde-fous sont presents, rien a remettre :

- `g_last_hold` declare rr_exp.c:69, compare et arme en 1324-1325, vide au retrait 1257, au
  resolve 1384 et au changement de mode 1444. Une seule ecriture par conteneur.
- Ligne WRITE rr_exp.c:1367-1370, avec `via`, `dict`, `list`, `touched` et les compteurs par champ.

### Paquet v-test18

`distrib/v-test18/` : cinq fichiers, manifeste complet verifie. Tag provisoire sur ad16083, builds,
paquet, tag deplace ; ad16083 reste ancetre.

| fichier | SHA-256 |
|---|---|
| _wl.txt | 764A16B7202E131228ED39A0197B6D57CF49A7AFC01EC6953901198198B56696 |
| CHANGELOG.md | 49E16E4BF99CA0064F2EEF06EB4436F4438F3F720F83252A96BB556058F4AC78 |
| RobRunAIO.exe | F13C8B544E5B043D5CC86E8DE65972DD1E3E532685DDD3BAD30B128A51864593 |
| RobRunPort.exe | 59BBE529DC33513F82465770DD29D6EAE4A4EC48C4457E1AC385293BE1BB1506 |
| WebView2Loader.dll | 9468470D6A4D11179EC179183D130465A380E0DEDFDBE1FC2AB404C86C45A85E |
