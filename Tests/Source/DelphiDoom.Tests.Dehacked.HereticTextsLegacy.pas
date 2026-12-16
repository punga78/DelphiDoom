{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Heretic - the old variables of h_strings  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Dehacked.HereticTextsLegacy;

{$I DelphiDoom.Tests.inc}

interface

type
  /// <summary>
  ///   The old mechanism of the texts of Heretic, before issue #278, copied mechanically from the base commit
  ///   824b95887: the interface part of IdTech1\Heretic\h_strings.pas as it was (variables, constants and the
  ///   initialization of startmsg) and the DEH_AddString calls of IdTech1\Heretic\deh_main.pas that pointed to them
  ///   (name, address, in the same order)
  /// </summary>
  TLegacyHereticTexts = class sealed
  public
    type
      /// <summary>A variable of the old h_strings, by name</summary>
      TVariable = record
        Name: string;
        Text: PString;
      end;

      /// <summary>
      ///   A DEH name of the old deh_main and the variable it changed; Run is the number of the run of consecutive
      ///   entries of h_strings in the old table (0: QUITMSG .. HUSTR_PLRRED, 1: AMSTR_FOLLOWON .. SAVEGAMENAME). The
      ///   entry with an empty name stands for the loop of the STARTUP names of startmsg
      /// </summary>
      TEntry = record
        Name: string;
        Text: PString;
        Run: Integer;
      end;
  public
    /// <summary>The 143 variables of the old h_strings and the 5 of startmsg, in the order of the declarations</summary>
    class function Variables: TArray<TVariable>; static;
    /// <summary>The entries of the old deh_main that pointed to a variable of h_strings, in their order</summary>
    class function Entries: TArray<TEntry>; static;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections;

// The interface part of the old h_strings, as it was (base 824b95887)

// Misc. other strings.
var
  SAVEGAMENAME: string = 'HTICSAV';

const
//
// File locations,
// relative to current position.
// Path names are OS-sensitive.
//
  DEVMAPS = 'devmaps';

// Not done in french?

// Start-up messages
  NUM_STARTUPMESSAGES = 5;

var
  D_DEVSTR: string =
    'Development mode ON.' + #13#10;
  D_CDROM: string =
    'CD-ROM Version: heretic.cfg from c:\heretic.cd' + #13#10;

//
//  M_Menu.C
//
  PRESSKEY: string =
    'press a key.';
  PRESSYN: string =
    'press y or n.';

  QUITMSG: string =
    'are you sure you want to quit?';

  LOADNET: string =
    'you can''t do load while in a net game!' + #13#10;

  QLOADNET: string =
    'you can''t quickload during a netgame!' + #13#10;

  QSAVESPOT: string =
    'you haven''t picked a quicksave slot yet!' + #13#10;

  SAVEDEAD: string =
    'you can''t save if you aren''t playing!' + #13#10;

  QSPROMPT: string =
    'quicksave over your game named' + #13#10 + #13#10 +
    '''%s''?' + #13#10;

  QLPROMPT: string =
    'do you want to quickload the game named' + #13#10 + #13#10 +
    '''%s''?' + #13#10;

  SNEWGAME: string =
    'you can''t start a new game' + #13#10 +
    'while in a network game.' + #13#10;

  SNIGHTMARE: string =
    'are you sure? this skill level' + #13#10 +
    'isn''t even remotely fair.';

  SWSTRING: string =
    'this is the shareware version of Heretic.' + #13#10 +
    'you need to order the entire trilogy.';

  MSGOFF: string =
    'Messages OFF';
  MSGON: string =
    'Messages ON';

  NETEND: string =
    'you can''t end a netgame!' + #13#10;
  SENDGAME: string =
    'are you sure you want to end the game?' + #13#10;

  DOSY: string =
    '(press y to quit)';

var
  DETAILULTRA: string = 'Ultra detail';
  DETAILHI: string = 'High detail';
  DETAILNORM: string = 'Normal detail';
  DETAILMED: string = 'Medium detail';
  DETAILLOW: string = 'Low detail';
  DETAILLOWEST: string = 'Lowest detail';
  GAMMALVL0: string = 'Gamma correction OFF';
  GAMMALVL1: string = 'Gamma correction level 1';
  GAMMALVL2: string = 'Gamma correction level 2';
  GAMMALVL3: string = 'Gamma correction level 3';
  GAMMALVL4: string = 'Gamma correction level 4';
  EMPTYSTRING: string = 'empty slot';

//
//  P_inter.C
//
var
  TXT_GOTBLUEKEY: string = 'BLUE KEY';
  TXT_GOTYELLOWKEY: string = 'YELLOW KEY';
  TXT_GOTGREENKEY: string = 'GREEN KEY';

// Artifacts

  TXT_ARTIHEALTH: string = 'QUARTZ FLASK';
  TXT_ARTIFLY: string = 'WINGS OF WRATH';
  TXT_ARTIINVULNERABILITY: string = 'RING OF INVINCIBILITY';
  TXT_ARTITOMEOFPOWER: string = 'TOME OF POWER';
  TXT_ARTIINVISIBILITY: string = 'SHADOWSPHERE';
  TXT_ARTIEGG: string = 'MORPH OVUM';
  TXT_ARTISUPERHEALTH: string = 'MYSTIC URN';
  TXT_ARTITORCH: string = 'TORCH';
  TXT_ARTIFIREBOMB: string = 'TIME BOMB OF THE ANCIENTS';
  TXT_ARTITELEPORT: string = 'CHAOS DEVICE';
  TXT_ARTIALL: string = 'ALL ARIFACTS';

// Items

  TXT_ITEMHEALTH: string = 'CRYSTAL VIAL';
  TXT_ITEMBAGOFHOLDING: string = 'BAG OF HOLDING';
  TXT_ITEMSHIELD1: string = 'SILVER SHIELD';
  TXT_ITEMSHIELD2: string = 'ENCHANTED SHIELD';
  TXT_ITEMSUPERMAP: string = 'MAP SCROLL';

// Ammo

  TXT_AMMOGOLDWAND1: string = 'WAND CRYSTAL';
  TXT_AMMOGOLDWAND2: string = 'CRYSTAL GEODE';
  TXT_AMMOMACE1: string = 'MACE SPHERES';
  TXT_AMMOMACE2: string = 'PILE OF MACE SPHERES';
  TXT_AMMOCROSSBOW1: string = 'ETHEREAL ARROWS';
  TXT_AMMOCROSSBOW2: string = 'QUIVER OF ETHEREAL ARROWS';
  TXT_AMMOBLASTER1: string = 'CLAW ORB';
  TXT_AMMOBLASTER2: string = 'ENERGY ORB';
  TXT_AMMOSKULLROD1: string = 'LESSER RUNES';
  TXT_AMMOSKULLROD2: string = 'GREATER RUNES';
  TXT_AMMOPHOENIXROD1: string = 'FLAME ORB';
  TXT_AMMOPHOENIXROD2: string = 'INFERNO ORB';

// Weapons

  TXT_WPNMACE: string = 'FIREMACE';
  TXT_WPNCROSSBOW: string = 'ETHEREAL CROSSBOW';
  TXT_WPNBLASTER: string = 'DRAGON CLAW';
  TXT_WPNSKULLROD: string = 'HELLSTAFF';
  TXT_WPNPHOENIXROD: string = 'PHOENIX ROD';
  TXT_WPNGAUNTLETS: string = 'GAUNTLETS OF THE NECROMANCER';

//---------------------------------------------------------------------------
//
// SB_bar.c
//
//---------------------------------------------------------------------------

  TXT_CHEATGODON: string = 'GOD MODE ON';
  TXT_CHEATGODOFF: string = 'GOD MODE OFF';
  TXT_CHEATNOCLIPON: string = 'NO CLIPPING ON';
  TXT_CHEATNOCLIPOFF: string = 'NO CLIPPING OFF';
  TXT_CHEATWEAPONS: string = 'ALL WEAPONS';
  TXT_CHEATFLIGHTON: string = 'FLIGHT ON';
  TXT_CHEATFLIGHTOFF: string = 'FLIGHT OFF';
  TXT_CHEATPOWERON: string = 'POWER ON';
  TXT_CHEATPOWEROFF: string = 'POWER OFF';
  TXT_CHEATHEALTH: string = 'FULL HEALTH';
  TXT_CHEATKEYS: string = 'ALL KEYS';
  TXT_CHEATSOUNDON: string = 'SOUND DEBUG ON';
  TXT_CHEATSOUNDOFF: string = 'SOUND DEBUG OFF';
  TXT_CHEATTICKERON: string = 'TICKER ON';
  TXT_CHEATTICKEROFF: string = 'TICKER OFF';
  TXT_CHEATARTIFACTS1: string = 'CHOOSE AN ARTIFACT ( A - J )';
  TXT_CHEATARTIFACTS2: string = 'HOW MANY ( 1 - 9 )';
  TXT_CHEATARTIFACTS3: string = 'YOU GOT IT';
  TXT_CHEATARTIFACTSFAIL: string = 'BAD INPUT';
  TXT_CHEATWARP: string = 'LEVEL WARP';
  TXT_CHEATSCREENSHOT: string = 'SCREENSHOT';
  TXT_CHEATCHICKENON: string = 'CHICKEN ON';
  TXT_CHEATCHICKENOFF: string = 'CHICKEN OFF';
  TXT_CHEATMASSACRE: string = 'MASSACRE';
  TXT_CHEATIDDQD: string = 'TRYING TO CHEAT, EH?  NOW YOU DIE!';
  TXT_CHEATIDKFA: string = 'CHEATER - YOU DON''T DESERVE WEAPONS';

  MSGSECRETSECTOR: string = 'You found a secret area.';

//---------------------------------------------------------------------------
//
// P_doors.c
//
//---------------------------------------------------------------------------

  TXT_NEEDBLUEKEY: string = 'YOU NEED A BLUE KEY TO OPEN THIS DOOR';
  TXT_NEEDGREENKEY: string = 'YOU NEED A GREEN KEY TO OPEN THIS DOOR';
  TXT_NEEDYELLOWKEY: string = 'YOU NEED A YELLOW KEY TO OPEN THIS DOOR';

//
// G_game.C
//
var
  GGSAVED: string = 'game saved.';

const
//
//  HU_stuff.C
//
  HUSTR_E1M1 = 'E1M1:  THE DOCKS';
  HUSTR_E1M2 = 'E1M2:  THE DUNGEONS';
  HUSTR_E1M3 = 'E1M3:  THE GATEHOUSE';
  HUSTR_E1M4 = 'E1M4:  THE GUARD TOWER';
  HUSTR_E1M5 = 'E1M5:  THE CITADEL';
  HUSTR_E1M6 = 'E1M6:  THE CATHEDRAL';
  HUSTR_E1M7 = 'E1M7:  THE CRYPTS';
  HUSTR_E1M8 = 'E1M8:  HELL''S MAW';
  HUSTR_E1M9 = 'E1M9:  THE GRAVEYARD';
  // EPISODE 2 - HELL''S MAW
  HUSTR_E2M1 = 'E2M1:  THE CRATER';
  HUSTR_E2M2 = 'E2M2:  THE LAVA PITS';
  HUSTR_E2M3 = 'E2M3:  THE RIVER OF FIRE';
  HUSTR_E2M4 = 'E2M4:  THE ICE GROTTO';
  HUSTR_E2M5 = 'E2M5:  THE CATACOMBS';
  HUSTR_E2M6 = 'E2M6:  THE LABYRINTH';
  HUSTR_E2M7 = 'E2M7:  THE GREAT HALL';
  HUSTR_E2M8 = 'E2M8:  THE PORTALS OF CHAOS';
  HUSTR_E2M9 = 'E2M9:  THE GLACIER';
  // EPISODE 3 - THE DOME OF D''SPARIL
  HUSTR_E3M1 = 'E3M1:  THE STOREHOUSE';
  HUSTR_E3M2 = 'E3M2:  THE CESSPOOL';
  HUSTR_E3M3 = 'E3M3:  THE CONFLUENCE';
  HUSTR_E3M4 = 'E3M4:  THE AZURE FORTRESS';
  HUSTR_E3M5 = 'E3M5:  THE OPHIDIAN LAIR';
  HUSTR_E3M6 = 'E3M6:  THE HALLS OF FEAR';
  HUSTR_E3M7 = 'E3M7:  THE CHASM';
  HUSTR_E3M8 = 'E3M8:  D''SPARIL''S KEEP';
  HUSTR_E3M9 = 'E3M9:  THE AQUIFER';
  // EPISODE 4: THE OSSUARY
  HUSTR_E4M1 = 'E4M1:  CATAFALQUE';
  HUSTR_E4M2 = 'E4M2:  BLOCKHOUSE';
  HUSTR_E4M3 = 'E4M3:  AMBULATORY';
  HUSTR_E4M4 = 'E4M4:  SEPULCHER';
  HUSTR_E4M5 = 'E4M5:  GREAT STAIR';
  HUSTR_E4M6 = 'E4M6:  HALLS OF THE APOSTATE';
  HUSTR_E4M7 = 'E4M7:  RAMPARTS OF PERDITION';
  HUSTR_E4M8 = 'E4M8:  SHATTERED BRIDGE';
  HUSTR_E4M9 = 'E4M9:  MAUSOLEUM';
  // EPISODE 5: THE STAGNANT DEMESNE
  HUSTR_E5M1 = 'E5M1:  OCHRE CLIFFS';
  HUSTR_E5M2 = 'E5M2:  RAPIDS';
  HUSTR_E5M3 = 'E5M3:  QUAY';
  HUSTR_E5M4 = 'E5M4:  COURTYARD';
  HUSTR_E5M5 = 'E5M5:  HYDRATYR';
  HUSTR_E5M6 = 'E5M6:  COLONNADE';
  HUSTR_E5M7 = 'E5M7:  FOETID MANSE';
  HUSTR_E5M8 = 'E5M8:  FIELD OF JUDGEMENT';
  HUSTR_E5M9 = 'E5M9:  SKEIN OF D''SPARIL';

  HUSTR_CHATMACRO1 = 'I''m ready to kick butt!';
  HUSTR_CHATMACRO2 = 'I''m OK.';
  HUSTR_CHATMACRO3 = 'I''m not looking too good!';
  HUSTR_CHATMACRO4 = 'Help!';
  HUSTR_CHATMACRO5 = 'You suck!';
  HUSTR_CHATMACRO6 = 'Next time, scumbag...';
  HUSTR_CHATMACRO7 = 'Come here!';
  HUSTR_CHATMACRO8 = 'I''ll take care of it.';
  HUSTR_CHATMACRO9 = 'Yes';
  HUSTR_CHATMACRO0 = 'No';

var
  HUSTR_TALKTOSELF1: string = 'You mumble to yourself';
  HUSTR_TALKTOSELF2: string = 'Who''s there?';
  HUSTR_TALKTOSELF3: string = 'You scare yourself';
  HUSTR_TALKTOSELF4: string = 'You start to rave';
  HUSTR_TALKTOSELF5: string = 'You''ve lost it...';

  HUSTR_MESSAGESENT: string = '[Message Sent]';
  HUSTR_MSGU: string = '[Message unsent]';

  { The following should NOT be changed unless it seems }
  { just AWFULLY necessary }
  HUSTR_PLRGREEN: string = 'Green:';
  HUSTR_PLRINDIGO: string = 'Indigo:';
  HUSTR_PLRBROWN: string = 'Brown:';
  HUSTR_PLRRED: string = 'Red:';

  HUSTR_KEYGREEN: string = 'g';
  HUSTR_KEYINDIGO: string = 'i';
  HUSTR_KEYBROWN: string = 'b';
  HUSTR_KEYRED: string = 'r';

//
//  AM_map.C
//
  AMSTR_FOLLOWON: string = 'Follow Mode ON';
  AMSTR_FOLLOWOFF: string = 'Follow Mode OFF';
  AMSTR_GRIDON: string = 'Grid ON';
  AMSTR_GRIDOFF: string = 'Grid OFF';
  AMSTR_ROTATEON: string = 'Rotate ON';
  AMSTR_ROTATEOFF: string = 'Rotate OFF';
  AMSTR_MARKEDSPOT: string = 'Marked Spot';
  AMSTR_MARKSCLEARED: string = 'All Marks Cleared';

//
//  st_bar
//
  STSTR_MUS: string = 'Music Change';
  STSTR_NOMUS: string = 'IMPOSSIBLE SELECTION';
  STSTR_LGON: string = 'Low Gravity Mode On';
  STSTR_LGOFF: string = 'Low Gravity Mode Off';

  STSTR_KFAADDED: string = 'Very Happy Ammo Added';
  STSTR_FAADDED: string = 'Ammo (no keys) Added';

  STSTR_NCON: string = 'No Clipping Mode ON';
  STSTR_NCOFF: string = 'No Clipping Mode OFF';

  STSTR_CHOPPERS: string = '... doesn''t suck - GM';
  STSTR_CLEV: string = 'Changing Level...';

  STSTR_WLEV: string = 'Level specified not found';

//
// f_finale
//
  E1TEXT: string =
    'with the destruction of the iron' + #13#10 +
    'liches and their minions, the last' + #13#10 +
    'of the undead are cleared from this' + #13#10 +
    'plane of existence.' + #13#10 + #13#10 +
    'those creatures had to come from' + #13#10 +
    'somewhere, though, and you have the' + #13#10 +
    'sneaky suspicion that the fiery' + #13#10 +
    'portal of hell''s maw opens onto' + #13#10 +
    'their home dimension.' + #13#10 + #13#10 +
    'to make sure that more undead' + #13#10 +
    '(or even worse things) don''t come' + #13#10 +
    'through, you''ll have to seal hell''s' + #13#10 +
    'maw from the other side. of course' + #13#10 +
    'this means you may get stuck in a' + #13#10 +
    'very unfriendly world, but no one' + #13#10 +
    'ever said being a Heretic was easy!';

  E2TEXT: string =
    'the mighty maulotaurs have proved' + #13#10 +
    'to be no match for you, and as' + #13#10 +
    'their steaming corpses slide to the' + #13#10 +
    'ground you feel a sense of grim' + #13#10 +
    'satisfaction that they have been' + #13#10 +
    'destroyed.' + #13#10 + #13#10 +
    'the gateways which they guarded' + #13#10 +
    'have opened, revealing what you' + #13#10 +
    'hope is the way home. but as you' + #13#10 +
    'step through, mocking laughter' + #13#10 +
    'rings in your ears.' + #13#10 + #13#10 +
    'was some other force controlling' + #13#10 +
    'the maulotaurs? could there be even' + #13#10 +
    'more horrific beings through this' + #13#10 +
    'gate? the sweep of a crystal dome' + #13#10 +
    'overhead where the sky should be is' + #13#10 +
    'certainly not a good sign....';

  E3TEXT: string =
    'the death of d''sparil has loosed' + #13#10 +
    'the magical bonds holding his' + #13#10 +
    'creatures on this plane, their' + #13#10 +
    'dying screams overwhelming his own' + #13#10 +
    'cries of agony.' + #13#10 + #13#10 +
    'your oath of vengeance fulfilled,' + #13#10 +
    'you enter the portal to your own' + #13#10 +
    'world, mere moments before the dome' + #13#10 +
    'shatters into a million pieces.' + #13#10 + #13#10 +
    'but if d''sparil''s power is broken' + #13#10 +
    'forever, why don''t you feel safe?' + #13#10 +
    'was it that last shout just before' + #13#10 +
    'his death, the one that sounded' + #13#10 +
    'like a curse? or a summoning? you' + #13#10 +
    'can''t really be sure, but it might' + #13#10 +
    'just have been a scream.' + #13#10 + #13#10 +
    'then again, what about the other' + #13#10 +
    'serpent riders?';

  E4TEXT: string =
    'you thought you would return to your' + #13#10 +
    'own world after d''sparil died, but' + #13#10 +
    'his final act banished you to his' + #13#10 +
    'own plane. here you entered the' + #13#10 +
    'shattered remnants of lands' + #13#10 +
    'conquered by d''sparil. you defeated' + #13#10 +
    'the last guardians of these lands,' + #13#10 +
    'but now you stand before the gates' + #13#10 +
    'to d''sparil''s stronghold. until this' + #13#10 +
    'moment you had no doubts about your' + #13#10 +
    'ability to face anything you might' + #13#10 +
    'encounter, but beyond this portal' + #13#10 +
    'lies the very heart of the evil' + #13#10 +
    'which invaded your world. d''sparil' + #13#10 +
    'might be dead, but the pit where he' + #13#10 +
    'was spawned remains. now you must' + #13#10 +
    'enter that pit in the hopes of' + #13#10 +
    'finding a way out. and somewhere,' + #13#10 +
    'in the darkest corner of d''sparil''s' + #13#10 +
    'demesne, his personal bodyguards' + #13#10 +
    'await your arrival ...';

  E5TEXT: string =
    'as the final maulotaur bellows his' + #13#10 +
    'death-agony, you realize that you' + #13#10 +
    'have never come so close to your own' + #13#10 +
    'destruction. not even the fight with' + #13#10 +
    'd''sparil and his disciples had been' + #13#10 +
    'this desperate. grimly you stare at' + #13#10 +
    'the gates which open before you,' + #13#10 +
    'wondering if they lead home, or if' + #13#10 +
    'they open onto some undreamed-of' + #13#10 +
    'horror. you find yourself wondering' + #13#10 +
    'if you have the strength to go on,' + #13#10 +
    'if nothing but death and pain await' + #13#10 +
    'you. but what else can you do, if' + #13#10 +
    'the will to fight is gone? can you' + #13#10 +
    'force yourself to continue in the' + #13#10 +
    'face of such despair? do you have' + #13#10 +
    'the courage? you find, in the end,' + #13#10 +
    'that it is not within you to' + #13#10 +
    'surrender without a fight. eyes' + #13#10 +
    'wide, you go to meet your fate.';

var
  MSG_MODIFIEDGAME: string =
      '===========================================================================' + #13#10 +
      'ATTENTION:  This version of HERETIC has been modified.' + #13#10 +
      '===========================================================================' + #13#10;

  MSG_SHAREWARE: string =
        '===========================================================================' + #13#10 +
        '                                Shareware!' + #13#10 +
        '===========================================================================' + #13#10;

  MSG_COMMERCIAL: string =
        '===========================================================================' + #13#10 +
        '                 Commercial product - do not distribute!' + #13#10 +
        '         Please report software piracy to the SPA: 1-800-388-PIR8' + #13#10 +
        '===========================================================================' + #13#10;

  MSG_UNDETERMINED: string =
        '===========================================================================' + #13#10 +
        '                       Undetermined version! (Ouch)' + #13#10 +
        '===========================================================================' + #13#10;

var
  startmsg: array[0..NUM_STARTUPMESSAGES - 1] of string;


const
  CVariables: array[0..147] of TLegacyHereticTexts.TVariable = (
    (Name: 'SAVEGAMENAME'; Text: @SAVEGAMENAME),
    (Name: 'D_DEVSTR'; Text: @D_DEVSTR),
    (Name: 'D_CDROM'; Text: @D_CDROM),
    (Name: 'PRESSKEY'; Text: @PRESSKEY),
    (Name: 'PRESSYN'; Text: @PRESSYN),
    (Name: 'QUITMSG'; Text: @QUITMSG),
    (Name: 'LOADNET'; Text: @LOADNET),
    (Name: 'QLOADNET'; Text: @QLOADNET),
    (Name: 'QSAVESPOT'; Text: @QSAVESPOT),
    (Name: 'SAVEDEAD'; Text: @SAVEDEAD),
    (Name: 'QSPROMPT'; Text: @QSPROMPT),
    (Name: 'QLPROMPT'; Text: @QLPROMPT),
    (Name: 'SNEWGAME'; Text: @SNEWGAME),
    (Name: 'SNIGHTMARE'; Text: @SNIGHTMARE),
    (Name: 'SWSTRING'; Text: @SWSTRING),
    (Name: 'MSGOFF'; Text: @MSGOFF),
    (Name: 'MSGON'; Text: @MSGON),
    (Name: 'NETEND'; Text: @NETEND),
    (Name: 'SENDGAME'; Text: @SENDGAME),
    (Name: 'DOSY'; Text: @DOSY),
    (Name: 'DETAILULTRA'; Text: @DETAILULTRA),
    (Name: 'DETAILHI'; Text: @DETAILHI),
    (Name: 'DETAILNORM'; Text: @DETAILNORM),
    (Name: 'DETAILMED'; Text: @DETAILMED),
    (Name: 'DETAILLOW'; Text: @DETAILLOW),
    (Name: 'DETAILLOWEST'; Text: @DETAILLOWEST),
    (Name: 'GAMMALVL0'; Text: @GAMMALVL0),
    (Name: 'GAMMALVL1'; Text: @GAMMALVL1),
    (Name: 'GAMMALVL2'; Text: @GAMMALVL2),
    (Name: 'GAMMALVL3'; Text: @GAMMALVL3),
    (Name: 'GAMMALVL4'; Text: @GAMMALVL4),
    (Name: 'EMPTYSTRING'; Text: @EMPTYSTRING),
    (Name: 'TXT_GOTBLUEKEY'; Text: @TXT_GOTBLUEKEY),
    (Name: 'TXT_GOTYELLOWKEY'; Text: @TXT_GOTYELLOWKEY),
    (Name: 'TXT_GOTGREENKEY'; Text: @TXT_GOTGREENKEY),
    (Name: 'TXT_ARTIHEALTH'; Text: @TXT_ARTIHEALTH),
    (Name: 'TXT_ARTIFLY'; Text: @TXT_ARTIFLY),
    (Name: 'TXT_ARTIINVULNERABILITY'; Text: @TXT_ARTIINVULNERABILITY),
    (Name: 'TXT_ARTITOMEOFPOWER'; Text: @TXT_ARTITOMEOFPOWER),
    (Name: 'TXT_ARTIINVISIBILITY'; Text: @TXT_ARTIINVISIBILITY),
    (Name: 'TXT_ARTIEGG'; Text: @TXT_ARTIEGG),
    (Name: 'TXT_ARTISUPERHEALTH'; Text: @TXT_ARTISUPERHEALTH),
    (Name: 'TXT_ARTITORCH'; Text: @TXT_ARTITORCH),
    (Name: 'TXT_ARTIFIREBOMB'; Text: @TXT_ARTIFIREBOMB),
    (Name: 'TXT_ARTITELEPORT'; Text: @TXT_ARTITELEPORT),
    (Name: 'TXT_ARTIALL'; Text: @TXT_ARTIALL),
    (Name: 'TXT_ITEMHEALTH'; Text: @TXT_ITEMHEALTH),
    (Name: 'TXT_ITEMBAGOFHOLDING'; Text: @TXT_ITEMBAGOFHOLDING),
    (Name: 'TXT_ITEMSHIELD1'; Text: @TXT_ITEMSHIELD1),
    (Name: 'TXT_ITEMSHIELD2'; Text: @TXT_ITEMSHIELD2),
    (Name: 'TXT_ITEMSUPERMAP'; Text: @TXT_ITEMSUPERMAP),
    (Name: 'TXT_AMMOGOLDWAND1'; Text: @TXT_AMMOGOLDWAND1),
    (Name: 'TXT_AMMOGOLDWAND2'; Text: @TXT_AMMOGOLDWAND2),
    (Name: 'TXT_AMMOMACE1'; Text: @TXT_AMMOMACE1),
    (Name: 'TXT_AMMOMACE2'; Text: @TXT_AMMOMACE2),
    (Name: 'TXT_AMMOCROSSBOW1'; Text: @TXT_AMMOCROSSBOW1),
    (Name: 'TXT_AMMOCROSSBOW2'; Text: @TXT_AMMOCROSSBOW2),
    (Name: 'TXT_AMMOBLASTER1'; Text: @TXT_AMMOBLASTER1),
    (Name: 'TXT_AMMOBLASTER2'; Text: @TXT_AMMOBLASTER2),
    (Name: 'TXT_AMMOSKULLROD1'; Text: @TXT_AMMOSKULLROD1),
    (Name: 'TXT_AMMOSKULLROD2'; Text: @TXT_AMMOSKULLROD2),
    (Name: 'TXT_AMMOPHOENIXROD1'; Text: @TXT_AMMOPHOENIXROD1),
    (Name: 'TXT_AMMOPHOENIXROD2'; Text: @TXT_AMMOPHOENIXROD2),
    (Name: 'TXT_WPNMACE'; Text: @TXT_WPNMACE),
    (Name: 'TXT_WPNCROSSBOW'; Text: @TXT_WPNCROSSBOW),
    (Name: 'TXT_WPNBLASTER'; Text: @TXT_WPNBLASTER),
    (Name: 'TXT_WPNSKULLROD'; Text: @TXT_WPNSKULLROD),
    (Name: 'TXT_WPNPHOENIXROD'; Text: @TXT_WPNPHOENIXROD),
    (Name: 'TXT_WPNGAUNTLETS'; Text: @TXT_WPNGAUNTLETS),
    (Name: 'TXT_CHEATGODON'; Text: @TXT_CHEATGODON),
    (Name: 'TXT_CHEATGODOFF'; Text: @TXT_CHEATGODOFF),
    (Name: 'TXT_CHEATNOCLIPON'; Text: @TXT_CHEATNOCLIPON),
    (Name: 'TXT_CHEATNOCLIPOFF'; Text: @TXT_CHEATNOCLIPOFF),
    (Name: 'TXT_CHEATWEAPONS'; Text: @TXT_CHEATWEAPONS),
    (Name: 'TXT_CHEATFLIGHTON'; Text: @TXT_CHEATFLIGHTON),
    (Name: 'TXT_CHEATFLIGHTOFF'; Text: @TXT_CHEATFLIGHTOFF),
    (Name: 'TXT_CHEATPOWERON'; Text: @TXT_CHEATPOWERON),
    (Name: 'TXT_CHEATPOWEROFF'; Text: @TXT_CHEATPOWEROFF),
    (Name: 'TXT_CHEATHEALTH'; Text: @TXT_CHEATHEALTH),
    (Name: 'TXT_CHEATKEYS'; Text: @TXT_CHEATKEYS),
    (Name: 'TXT_CHEATSOUNDON'; Text: @TXT_CHEATSOUNDON),
    (Name: 'TXT_CHEATSOUNDOFF'; Text: @TXT_CHEATSOUNDOFF),
    (Name: 'TXT_CHEATTICKERON'; Text: @TXT_CHEATTICKERON),
    (Name: 'TXT_CHEATTICKEROFF'; Text: @TXT_CHEATTICKEROFF),
    (Name: 'TXT_CHEATARTIFACTS1'; Text: @TXT_CHEATARTIFACTS1),
    (Name: 'TXT_CHEATARTIFACTS2'; Text: @TXT_CHEATARTIFACTS2),
    (Name: 'TXT_CHEATARTIFACTS3'; Text: @TXT_CHEATARTIFACTS3),
    (Name: 'TXT_CHEATARTIFACTSFAIL'; Text: @TXT_CHEATARTIFACTSFAIL),
    (Name: 'TXT_CHEATWARP'; Text: @TXT_CHEATWARP),
    (Name: 'TXT_CHEATSCREENSHOT'; Text: @TXT_CHEATSCREENSHOT),
    (Name: 'TXT_CHEATCHICKENON'; Text: @TXT_CHEATCHICKENON),
    (Name: 'TXT_CHEATCHICKENOFF'; Text: @TXT_CHEATCHICKENOFF),
    (Name: 'TXT_CHEATMASSACRE'; Text: @TXT_CHEATMASSACRE),
    (Name: 'TXT_CHEATIDDQD'; Text: @TXT_CHEATIDDQD),
    (Name: 'TXT_CHEATIDKFA'; Text: @TXT_CHEATIDKFA),
    (Name: 'MSGSECRETSECTOR'; Text: @MSGSECRETSECTOR),
    (Name: 'TXT_NEEDBLUEKEY'; Text: @TXT_NEEDBLUEKEY),
    (Name: 'TXT_NEEDGREENKEY'; Text: @TXT_NEEDGREENKEY),
    (Name: 'TXT_NEEDYELLOWKEY'; Text: @TXT_NEEDYELLOWKEY),
    (Name: 'GGSAVED'; Text: @GGSAVED),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @HUSTR_TALKTOSELF1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @HUSTR_TALKTOSELF2),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @HUSTR_TALKTOSELF3),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @HUSTR_TALKTOSELF4),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @HUSTR_TALKTOSELF5),
    (Name: 'HUSTR_MESSAGESENT'; Text: @HUSTR_MESSAGESENT),
    (Name: 'HUSTR_MSGU'; Text: @HUSTR_MSGU),
    (Name: 'HUSTR_PLRGREEN'; Text: @HUSTR_PLRGREEN),
    (Name: 'HUSTR_PLRINDIGO'; Text: @HUSTR_PLRINDIGO),
    (Name: 'HUSTR_PLRBROWN'; Text: @HUSTR_PLRBROWN),
    (Name: 'HUSTR_PLRRED'; Text: @HUSTR_PLRRED),
    (Name: 'HUSTR_KEYGREEN'; Text: @HUSTR_KEYGREEN),
    (Name: 'HUSTR_KEYINDIGO'; Text: @HUSTR_KEYINDIGO),
    (Name: 'HUSTR_KEYBROWN'; Text: @HUSTR_KEYBROWN),
    (Name: 'HUSTR_KEYRED'; Text: @HUSTR_KEYRED),
    (Name: 'AMSTR_FOLLOWON'; Text: @AMSTR_FOLLOWON),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @AMSTR_FOLLOWOFF),
    (Name: 'AMSTR_GRIDON'; Text: @AMSTR_GRIDON),
    (Name: 'AMSTR_GRIDOFF'; Text: @AMSTR_GRIDOFF),
    (Name: 'AMSTR_ROTATEON'; Text: @AMSTR_ROTATEON),
    (Name: 'AMSTR_ROTATEOFF'; Text: @AMSTR_ROTATEOFF),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @AMSTR_MARKEDSPOT),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @AMSTR_MARKSCLEARED),
    (Name: 'STSTR_MUS'; Text: @STSTR_MUS),
    (Name: 'STSTR_NOMUS'; Text: @STSTR_NOMUS),
    (Name: 'STSTR_LGON'; Text: @STSTR_LGON),
    (Name: 'STSTR_LGOFF'; Text: @STSTR_LGOFF),
    (Name: 'STSTR_KFAADDED'; Text: @STSTR_KFAADDED),
    (Name: 'STSTR_FAADDED'; Text: @STSTR_FAADDED),
    (Name: 'STSTR_NCON'; Text: @STSTR_NCON),
    (Name: 'STSTR_NCOFF'; Text: @STSTR_NCOFF),
    (Name: 'STSTR_CHOPPERS'; Text: @STSTR_CHOPPERS),
    (Name: 'STSTR_CLEV'; Text: @STSTR_CLEV),
    (Name: 'STSTR_WLEV'; Text: @STSTR_WLEV),
    (Name: 'E1TEXT'; Text: @E1TEXT),
    (Name: 'E2TEXT'; Text: @E2TEXT),
    (Name: 'E3TEXT'; Text: @E3TEXT),
    (Name: 'E4TEXT'; Text: @E4TEXT),
    (Name: 'E5TEXT'; Text: @E5TEXT),
    (Name: 'MSG_MODIFIEDGAME'; Text: @MSG_MODIFIEDGAME),
    (Name: 'MSG_SHAREWARE'; Text: @MSG_SHAREWARE),
    (Name: 'MSG_COMMERCIAL'; Text: @MSG_COMMERCIAL),
    (Name: 'MSG_UNDETERMINED'; Text: @MSG_UNDETERMINED),
    (Name: 'startmsg[0]'; Text: @startmsg[0]),
    (Name: 'startmsg[1]'; Text: @startmsg[1]),
    (Name: 'startmsg[2]'; Text: @startmsg[2]),
    (Name: 'startmsg[3]'; Text: @startmsg[3]),
    (Name: 'startmsg[4]'; Text: @startmsg[4]));

// The DEH_AddString calls of the old deh_main that pointed to a variable of h_strings (base 824b95887)
const
  CEntries: array[0..139] of TLegacyHereticTexts.TEntry = (
    (Name: 'QUITMSG'; Text: @QUITMSG; Run: 0),
    (Name: ''; Text: nil; Run: 0),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @HUSTR_TALKTOSELF1; Run: 0),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @HUSTR_TALKTOSELF2; Run: 0),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @HUSTR_TALKTOSELF3; Run: 0),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @HUSTR_TALKTOSELF4; Run: 0),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @HUSTR_TALKTOSELF5; Run: 0),
    (Name: 'HUSTR_MESSAGESENT'; Text: @HUSTR_MESSAGESENT; Run: 0),
    (Name: 'HUSTR_MSGU'; Text: @HUSTR_MSGU; Run: 0),
    (Name: 'HUSTR_PLRGREEN'; Text: @HUSTR_PLRGREEN; Run: 0),
    (Name: 'HUSTR_PLRINDIGO'; Text: @HUSTR_PLRINDIGO; Run: 0),
    (Name: 'HUSTR_PLRBROWN'; Text: @HUSTR_PLRBROWN; Run: 0),
    (Name: 'HUSTR_PLRRED'; Text: @HUSTR_PLRRED; Run: 0),
    (Name: 'AMSTR_FOLLOWON'; Text: @AMSTR_FOLLOWON; Run: 1),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @AMSTR_FOLLOWOFF; Run: 1),
    (Name: 'AMSTR_GRIDON'; Text: @AMSTR_GRIDON; Run: 1),
    (Name: 'AMSTR_GRIDOFF'; Text: @AMSTR_GRIDOFF; Run: 1),
    (Name: 'AMSTR_ROTATEON'; Text: @AMSTR_ROTATEON; Run: 1),
    (Name: 'AMSTR_ROTATEOFF'; Text: @AMSTR_ROTATEOFF; Run: 1),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @AMSTR_MARKEDSPOT; Run: 1),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @AMSTR_MARKSCLEARED; Run: 1),
    (Name: 'STSTR_MUS'; Text: @STSTR_MUS; Run: 1),
    (Name: 'STSTR_NOMUS'; Text: @STSTR_NOMUS; Run: 1),
    (Name: 'STSTR_KFAADDED'; Text: @STSTR_KFAADDED; Run: 1),
    (Name: 'STSTR_FAADDED'; Text: @STSTR_FAADDED; Run: 1),
    (Name: 'STSTR_NCON'; Text: @STSTR_NCON; Run: 1),
    (Name: 'STSTR_NCOFF'; Text: @STSTR_NCOFF; Run: 1),
    (Name: 'STSTR_CHOPPERS'; Text: @STSTR_CHOPPERS; Run: 1),
    (Name: 'STSTR_CLEV'; Text: @STSTR_CLEV; Run: 1),
    (Name: 'STSTR_LGON'; Text: @STSTR_LGON; Run: 1),
    (Name: 'STSTR_LGOFF'; Text: @STSTR_LGOFF; Run: 1),
    (Name: 'E1TEXT'; Text: @E1TEXT; Run: 1),
    (Name: 'E2TEXT'; Text: @E2TEXT; Run: 1),
    (Name: 'E3TEXT'; Text: @E3TEXT; Run: 1),
    (Name: 'E4TEXT'; Text: @E4TEXT; Run: 1),
    (Name: 'E5TEXT'; Text: @E5TEXT; Run: 1),
    (Name: 'TXT_GOTBLUEKEY'; Text: @TXT_GOTBLUEKEY; Run: 1),
    (Name: 'TXT_GOTYELLOWKEY'; Text: @TXT_GOTYELLOWKEY; Run: 1),
    (Name: 'TXT_GOTGREENKEY'; Text: @TXT_GOTGREENKEY; Run: 1),
    (Name: 'TXT_ARTIHEALTH'; Text: @TXT_ARTIHEALTH; Run: 1),
    (Name: 'TXT_ARTIFLY'; Text: @TXT_ARTIFLY; Run: 1),
    (Name: 'TXT_ARTIINVULNERABILITY'; Text: @TXT_ARTIINVULNERABILITY; Run: 1),
    (Name: 'TXT_ARTITOMEOFPOWER'; Text: @TXT_ARTITOMEOFPOWER; Run: 1),
    (Name: 'TXT_ARTIINVISIBILITY'; Text: @TXT_ARTIINVISIBILITY; Run: 1),
    (Name: 'TXT_ARTIEGG'; Text: @TXT_ARTIEGG; Run: 1),
    (Name: 'TXT_ARTISUPERHEALTH'; Text: @TXT_ARTISUPERHEALTH; Run: 1),
    (Name: 'TXT_ARTITORCH'; Text: @TXT_ARTITORCH; Run: 1),
    (Name: 'TXT_ARTIFIREBOMB'; Text: @TXT_ARTIFIREBOMB; Run: 1),
    (Name: 'TXT_ARTITELEPORT'; Text: @TXT_ARTITELEPORT; Run: 1),
    (Name: 'TXT_ARTIALL'; Text: @TXT_ARTIALL; Run: 1),
    (Name: 'TXT_ITEMHEALTH'; Text: @TXT_ITEMHEALTH; Run: 1),
    (Name: 'TXT_ITEMBAGOFHOLDING'; Text: @TXT_ITEMBAGOFHOLDING; Run: 1),
    (Name: 'TXT_ITEMSHIELD1'; Text: @TXT_ITEMSHIELD1; Run: 1),
    (Name: 'TXT_ITEMSHIELD2'; Text: @TXT_ITEMSHIELD2; Run: 1),
    (Name: 'TXT_ITEMSUPERMAP'; Text: @TXT_ITEMSUPERMAP; Run: 1),
    (Name: 'TXT_AMMOGOLDWAND1'; Text: @TXT_AMMOGOLDWAND1; Run: 1),
    (Name: 'TXT_AMMOGOLDWAND2'; Text: @TXT_AMMOGOLDWAND2; Run: 1),
    (Name: 'TXT_AMMOMACE1'; Text: @TXT_AMMOMACE1; Run: 1),
    (Name: 'TXT_AMMOMACE2'; Text: @TXT_AMMOMACE2; Run: 1),
    (Name: 'TXT_AMMOCROSSBOW1'; Text: @TXT_AMMOCROSSBOW1; Run: 1),
    (Name: 'TXT_AMMOCROSSBOW2'; Text: @TXT_AMMOCROSSBOW2; Run: 1),
    (Name: 'TXT_AMMOBLASTER1'; Text: @TXT_AMMOBLASTER1; Run: 1),
    (Name: 'TXT_AMMOBLASTER2'; Text: @TXT_AMMOBLASTER2; Run: 1),
    (Name: 'TXT_AMMOSKULLROD1'; Text: @TXT_AMMOSKULLROD1; Run: 1),
    (Name: 'TXT_AMMOSKULLROD2'; Text: @TXT_AMMOSKULLROD2; Run: 1),
    (Name: 'TXT_AMMOPHOENIXROD1'; Text: @TXT_AMMOPHOENIXROD1; Run: 1),
    (Name: 'TXT_AMMOPHOENIXROD2'; Text: @TXT_AMMOPHOENIXROD2; Run: 1),
    (Name: 'TXT_WPNMACE'; Text: @TXT_WPNMACE; Run: 1),
    (Name: 'TXT_WPNCROSSBOW'; Text: @TXT_WPNCROSSBOW; Run: 1),
    (Name: 'TXT_WPNBLASTER'; Text: @TXT_WPNBLASTER; Run: 1),
    (Name: 'TXT_WPNSKULLROD'; Text: @TXT_WPNSKULLROD; Run: 1),
    (Name: 'TXT_WPNPHOENIXROD'; Text: @TXT_WPNPHOENIXROD; Run: 1),
    (Name: 'TXT_WPNGAUNTLETS'; Text: @TXT_WPNGAUNTLETS; Run: 1),
    (Name: 'TXT_CHEATGODON'; Text: @TXT_CHEATGODON; Run: 1),
    (Name: 'TXT_CHEATGODOFF'; Text: @TXT_CHEATGODOFF; Run: 1),
    (Name: 'TXT_CHEATNOCLIPON'; Text: @TXT_CHEATNOCLIPON; Run: 1),
    (Name: 'TXT_CHEATNOCLIPOFF'; Text: @TXT_CHEATNOCLIPOFF; Run: 1),
    (Name: 'TXT_CHEATWEAPONS'; Text: @TXT_CHEATWEAPONS; Run: 1),
    (Name: 'TXT_CHEATKEYS'; Text: @TXT_CHEATKEYS; Run: 1),
    (Name: 'TXT_CHEATFLIGHTON'; Text: @TXT_CHEATFLIGHTON; Run: 1),
    (Name: 'TXT_CHEATFLIGHTOFF'; Text: @TXT_CHEATFLIGHTOFF; Run: 1),
    (Name: 'TXT_CHEATPOWERON'; Text: @TXT_CHEATPOWERON; Run: 1),
    (Name: 'TXT_CHEATPOWEROFF'; Text: @TXT_CHEATPOWEROFF; Run: 1),
    (Name: 'TXT_CHEATHEALTH'; Text: @TXT_CHEATHEALTH; Run: 1),
    (Name: 'TXT_CHEATSOUNDON'; Text: @TXT_CHEATSOUNDON; Run: 1),
    (Name: 'TXT_CHEATSOUNDOFF'; Text: @TXT_CHEATSOUNDOFF; Run: 1),
    (Name: 'TXT_CHEATTICKERON'; Text: @TXT_CHEATTICKERON; Run: 1),
    (Name: 'TXT_CHEATTICKEROFF'; Text: @TXT_CHEATTICKEROFF; Run: 1),
    (Name: 'TXT_CHEATARTIFACTS1'; Text: @TXT_CHEATARTIFACTS1; Run: 1),
    (Name: 'TXT_CHEATARTIFACTS2'; Text: @TXT_CHEATARTIFACTS2; Run: 1),
    (Name: 'TXT_CHEATARTIFACTS3'; Text: @TXT_CHEATARTIFACTS3; Run: 1),
    (Name: 'TXT_CHEATARTIFACTSFAIL'; Text: @TXT_CHEATARTIFACTSFAIL; Run: 1),
    (Name: 'TXT_CHEATWARP'; Text: @TXT_CHEATWARP; Run: 1),
    (Name: 'TXT_CHEATSCREENSHOT'; Text: @TXT_CHEATSCREENSHOT; Run: 1),
    (Name: 'TXT_CHEATCHICKENON'; Text: @TXT_CHEATCHICKENON; Run: 1),
    (Name: 'TXT_CHEATCHICKENOFF'; Text: @TXT_CHEATCHICKENOFF; Run: 1),
    (Name: 'TXT_CHEATMASSACRE'; Text: @TXT_CHEATMASSACRE; Run: 1),
    (Name: 'TXT_CHEATIDDQD'; Text: @TXT_CHEATIDDQD; Run: 1),
    (Name: 'TXT_CHEATIDKFA'; Text: @TXT_CHEATIDKFA; Run: 1),
    (Name: 'MSG_MODIFIEDGAME'; Text: @MSG_MODIFIEDGAME; Run: 1),
    (Name: 'MSG_SHAREWARE'; Text: @MSG_SHAREWARE; Run: 1),
    (Name: 'MSG_COMMERCIAL'; Text: @MSG_COMMERCIAL; Run: 1),
    (Name: 'MSG_UNDETERMINED'; Text: @MSG_UNDETERMINED; Run: 1),
    (Name: 'MSGSECRETSECTOR'; Text: @MSGSECRETSECTOR; Run: 1),
    (Name: 'DETAILULTRA'; Text: @DETAILULTRA; Run: 1),
    (Name: 'DETAILHI'; Text: @DETAILHI; Run: 1),
    (Name: 'DETAILHIGH'; Text: @DETAILHI; Run: 1),
    (Name: 'DETAILNORM'; Text: @DETAILNORM; Run: 1),
    (Name: 'DETAILNORMAL'; Text: @DETAILNORM; Run: 1),
    (Name: 'DETAILMED'; Text: @DETAILMED; Run: 1),
    (Name: 'DETAILMEDIUM'; Text: @DETAILMED; Run: 1),
    (Name: 'DETAILLO'; Text: @DETAILLOW; Run: 1),
    (Name: 'DETAILLOW'; Text: @DETAILLOW; Run: 1),
    (Name: 'DETAILLOWEST'; Text: @DETAILLOWEST; Run: 1),
    (Name: 'GAMMALVL0'; Text: @GAMMALVL0; Run: 1),
    (Name: 'GAMMALVL1'; Text: @GAMMALVL1; Run: 1),
    (Name: 'GAMMALVL2'; Text: @GAMMALVL2; Run: 1),
    (Name: 'GAMMALVL3'; Text: @GAMMALVL3; Run: 1),
    (Name: 'GAMMALVL4'; Text: @GAMMALVL4; Run: 1),
    (Name: 'EMPTYSTRING'; Text: @EMPTYSTRING; Run: 1),
    (Name: 'D_DEVSTR'; Text: @D_DEVSTR; Run: 1),
    (Name: 'D_CDROM'; Text: @D_CDROM; Run: 1),
    (Name: 'PRESSKEY'; Text: @PRESSKEY; Run: 1),
    (Name: 'PRESSYN'; Text: @PRESSYN; Run: 1),
    (Name: 'LOADNET'; Text: @LOADNET; Run: 1),
    (Name: 'QLOADNET'; Text: @QLOADNET; Run: 1),
    (Name: 'QSAVESPOT'; Text: @QSAVESPOT; Run: 1),
    (Name: 'SAVEDEAD'; Text: @SAVEDEAD; Run: 1),
    (Name: 'QSPROMPT'; Text: @QSPROMPT; Run: 1),
    (Name: 'QLPROMPT'; Text: @QLPROMPT; Run: 1),
    (Name: 'SNEWGAME'; Text: @SNEWGAME; Run: 1),
    (Name: 'SNIGHTMARE'; Text: @SNIGHTMARE; Run: 1),
    (Name: 'SWSTRING'; Text: @SWSTRING; Run: 1),
    (Name: 'MSGOFF'; Text: @MSGOFF; Run: 1),
    (Name: 'MSGON'; Text: @MSGON; Run: 1),
    (Name: 'NETEND'; Text: @NETEND; Run: 1),
    (Name: 'SENDGAME'; Text: @SENDGAME; Run: 1),
    (Name: 'DOSY'; Text: @DOSY; Run: 1),
    (Name: 'GGSAVED'; Text: @GGSAVED; Run: 1),
    (Name: 'SAVEGAMENAME'; Text: @SAVEGAMENAME; Run: 1));

class function TLegacyHereticTexts.Variables: TArray<TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CVariables));
  for LIndex := Low(CVariables) to High(CVariables) do
    Result[LIndex] := CVariables[LIndex];
end;

class function TLegacyHereticTexts.Entries: TArray<TEntry>;
var
  LIndex: Integer;
  LStart: Integer;
  LList: TList<TEntry>;
  LEntry: TEntry;
begin
  LList := TList<TEntry>.Create;
  try
    for LIndex := Low(CEntries) to High(CEntries) do
      if CEntries[LIndex].Name <> '' then
        LList.Add(CEntries[LIndex])
      else
        // as the loop of the old deh_main: STARTUP<i> and STARTUP<i with two digits> for every message
        for LStart := 0 to NUM_STARTUPMESSAGES - 1 do
        begin
          LEntry.Text := @startmsg[LStart];
          LEntry.Run := CEntries[LIndex].Run;
          LEntry.Name := 'STARTUP' + IntToStr(LStart);
          LList.Add(LEntry);
          LEntry.Name := 'STARTUP' + Format('%.2d', [LStart]);
          LList.Add(LEntry);
        end;
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;


initialization

  startmsg[0] := '';
  startmsg[1] := '';
  startmsg[2] := '';
  startmsg[3] := '';
  startmsg[4] := '';


end.
