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
| test local fill_entry | non-nullite | non-nullite + classe PlayerBattleModel | 196614, 167142 | 2_src_port/rr_game.c:1665-1673, 1681 |
| test local world_scan_thread | non-nullite | idem via char_is_local() | 196614 | 2_src_port/rr_game.c:2505 |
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
Le site rr_game.c:5133 (priv + 0x1F0) vise BattleCharacterPrivateModel.Aiming, autre classe,
et reste juste (dump 195340, champ 0x1F0).

## UNRESOLVED

| Point | Raison |
|---|---|
| dly2/dly3 : seconde copie identique dans InventoryItemIconRevealFxView.ApplyMaterialProperties (0xA6914C et 0xA6917E) | Le code ne patche qu un site par dly. La paire retenue (0xA693C2/0xA693F4) occupe les memes deltas relatifs que l ancien build (ApplySettings 0xA5E530 + 0x1F2/0x224). Si le rendu emprunte l autre copie, le correctif reste partiel. |
| PlayerBattleModel sur les joueurs distants | Le dump ne donne pas les corps de methode ; AddBattleCharacter (238770) recoit un PlayerBattleModel mais rien ne dit que les distants passent null. Si le jeu les renseigne, le test de classe reste insuffisant. |
| RR_OFF_PHASE_KNOCKEDOUT 0x08 | Blob statique de KnockoutPhaseDescription, non tranche par le dump (valeur deja marquee non prouvee). |
| Validite des patches fast scan a l execution | Verification statique seulement : octets d origine concordants, effet non teste en jeu. |
| _wl.txt pour RobRunAIO.exe | _wl.txt ne porte toujours pas RobRunAIO.exe alors que le binaire est reconstruit. |

## Construction

build_port.bat puis build_aio.bat, tous deux BUILD_OK, aucun nouvel avertissement
(seul C4101 rr_exp.c:963 deja connu). Selftest non lance par consigne.
