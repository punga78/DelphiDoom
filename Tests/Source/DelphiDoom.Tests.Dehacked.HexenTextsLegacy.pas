{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Hexen - the old variables of xn_strings   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Dehacked.HexenTextsLegacy;

{$I DelphiDoom.Tests.inc}

interface

type
  /// <summary>
  ///   The old mechanism of the texts of Hexen, before issue #278, copied mechanically from the base commit
  ///   824b95887: the declarations of IdTech1\Hexen\xn_strings.pas (variables, writable typed constants and the arrays
  ///   filled by its initialization, taken as they were) and the DEH_AddString calls of IdTech1\Hexen\deh_main.pas that
  ///   pointed to them (name, address, in the same order, the loops written out)
  /// </summary>
  TLegacyHexenTexts = class sealed
  public
    type
      /// <summary>A text or an element of an array of the old xn_strings, by name</summary>
      TVariable = record
        Name: string;
        Text: PString;
      end;

      /// <summary>
      ///   A DEH name of the old deh_main and the text it changed; Run is the number of the run of consecutive entries
      ///   of texts in the old table (0: QUITMSG, 1: the messages of the HUD, 2: automap and cheats of the status bar,
      ///   3: the others), -1 for the entries that pointed to an element of an array of xn_strings
      /// </summary>
      TEntry = record
        Name: string;
        Text: PString;
        Run: Integer;
      end;
  public
    /// <summary>The 165 texts of the old xn_strings, in the order of the declarations</summary>
    class function Variables: TArray<TVariable>; static;
    /// <summary>
    ///   The 55 elements of the arrays of the old xn_strings (TextKeyMessages, startmsg, fourthWeaponText,
    ///   weaponPieceText, artifactMessages), filled by the copied initialization
    /// </summary>
    class function Copies: TArray<TVariable>; static;
    /// <summary>
    ///   The 175 entries of the old deh_main that pointed to a text or to an element of an array of xn_strings, in
    ///   their order
    /// </summary>
    class function Entries: TArray<TEntry>; static;
  end;

implementation

uses
  doomdef;

// The declarations of the old xn_strings, as they were (base 824b95887); Doom32.inc gave {$J+} to the game
{$WRITEABLECONST ON}
// Misc. other strings.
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
    'CD-ROM Version: hexen.cfg from c:\hexen.cd' + #13#10;

//
//  M_Menu.C
//
  PRESSKEY: string =
    'press a key.';
  PRESSYN: string =
    'press y or n.';

  QUITMSG: string =
    'are you sure you want to' + #13#10 + 'quit this great game?';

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

  MSGOFF: string =
    'Messages OFF';
  MSGON: string =
    'Messages ON';

  NETEND: string =
    'you can''t end a netgame!' + #13#10;
  SENDGAME : string =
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
  TXT_MANA_1: string = 'BLUE MANA';
  TXT_MANA_2: string = 'GREEN MANA';
  TXT_MANA_BOTH: string = 'COMBINED MANA';

// Keys

  TXT_KEY_STEEL: string = 'STEEL KEY';
  TXT_KEY_CAVE: string = 'CAVE KEY';
  TXT_KEY_AXE: string = 'AXE KEY';
  TXT_KEY_FIRE: string = 'FIRE KEY';
  TXT_KEY_EMERALD: string = 'EMERALD KEY';
  TXT_KEY_DUNGEON: string = 'DUNGEON KEY';
  TXT_KEY_SILVER: string = 'SILVER KEY';
  TXT_KEY_RUSTED: string = 'RUSTED KEY';
  TXT_KEY_HORN: string = 'HORN KEY';
  TXT_KEY_SWAMP: string = 'SWAMP KEY';
  TXT_KEY_CASTLE: string = 'CASTLE KEY';

var
  TextKeyMessages: array[0..Ord(NUMKEYCARDS) - 1] of string;

const
// Artifacts

  TXT_ARTIINVULNERABILITY: string = 'ICON OF THE DEFENDER';
  TXT_ARTIHEALTH: string = 'QUARTZ FLASK';
  TXT_ARTISUPERHEALTH: string = 'MYSTIC URN';
  TXT_ARTISUMMON: string = 'DARK SERVANT';
  TXT_ARTITORCH: string = 'TORCH';
  TXT_ARTIEGG: string = 'PORKALATOR';
  TXT_ARTIFLY: string = 'WINGS OF WRATH';
  TXT_ARTITELEPORT: string = 'CHAOS DEVICE';
  TXT_ARTIPOISONBAG: string = 'FLECHETTE';
  TXT_ARTITELEPORTOTHER: string = 'BANISHMENT DEVICE';
  TXT_ARTISPEED: string = 'BOOTS OF SPEED';
  TXT_ARTIBOOSTMANA: string = 'KRATER OF MIGHT';
  TXT_ARTIBOOSTARMOR: string = 'DRAGONSKIN BRACERS';
  TXT_ARTIBLASTRADIUS: string = 'DISC OF REPULSION';
  TXT_ARTIHEALINGRADIUS: string = 'MYSTIC AMBIT INCANT';
  TXT_ARTIALL: string = 'ALL ARIFACTS';
  TXT_ARTIALLPUZZLE: string = 'ALL PUZZLE ARIFACTS';

// Puzzle artifacts

  TXT_ARTIPUZZSKULL: string = 'YORICK''S SKULL';
  TXT_ARTIPUZZGEMBIG: string = 'HEART OF D''SPARIL';
  TXT_ARTIPUZZGEMRED: string = 'RUBY PLANET';
  TXT_ARTIPUZZGEMGREEN1: string = 'EMERALD PLANET';
  TXT_ARTIPUZZGEMGREEN2: string = 'EMERALD PLANET';
  TXT_ARTIPUZZGEMBLUE1: string = 'SAPPHIRE PLANET';
  TXT_ARTIPUZZGEMBLUE2: string = 'SAPPHIRE PLANET';
  TXT_ARTIPUZZBOOK1: string = 'DAEMON CODEX';
  TXT_ARTIPUZZBOOK2: string = 'LIBER OSCURA';
  TXT_ARTIPUZZSKULL2: string = 'FLAME MASK';
  TXT_ARTIPUZZFWEAPON: string = 'GLAIVE SEAL';
  TXT_ARTIPUZZCWEAPON: string = 'HOLY RELIC';
  TXT_ARTIPUZZMWEAPON: string = 'SIGIL OF THE MAGUS';
  TXT_ARTIPUZZGEAR: string = 'CLOCK GEAR';
  TXT_USEPUZZLEFAILED: string = 'YOU CANNOT USE THIS HERE';

// Items

  TXT_ITEMHEALTH: string = 'CRYSTAL VIAL';
  TXT_ITEMBAGOFHOLDING: string = 'BAG OF HOLDING';
  TXT_ITEMSHIELD1: string = 'SILVER SHIELD';
  TXT_ITEMSHIELD2: string = 'ENCHANTED SHIELD';
  TXT_ITEMSUPERMAP: string = 'MAP SCROLL';
  TXT_ARMOR1: string = 'MESH ARMOR';
  TXT_ARMOR2: string = 'FALCON SHIELD';
  TXT_ARMOR3: string = 'PLATINUM HELMET';
  TXT_ARMOR4: string = 'AMULET OF WARDING';

// Weapons

  TXT_WEAPON_F2: string = 'TIMON''S AXE';
  TXT_WEAPON_F3: string = 'HAMMER OF RETRIBUTION';
  TXT_WEAPON_F4: string = 'QUIETUS ASSEMBLED';
  TXT_WEAPON_C2: string = 'SERPENT STAFF';
  TXT_WEAPON_C3: string = 'FIRESTORM';
  TXT_WEAPON_C4: string = 'WRAITHVERGE ASSEMBLED';
  TXT_WEAPON_M2: string = 'FROST SHARDS';
  TXT_WEAPON_M3: string = 'ARC OF DEATH';
  TXT_WEAPON_M4: string = 'BLOODSCOURGE ASSEMBLED';
  TXT_QUIETUS_PIECE: string = 'SEGMENT OF QUIETUS';
  TXT_WRAITHVERGE_PIECE: string = 'SEGMENT OF WRAITHVERGE';
  TXT_BLOODSCOURGE_PIECE: string = 'SEGMENT OF BLOODSCOURGE';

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
  TXT_CHEATMASSACRE: string = 'MONSTERS KILLED';
  TXT_CHEATIDDQD: string = 'TRYING TO CHEAT, EH?  NOW YOU DIE!';
  TXT_CHEATIDKFA: string = 'CHEATER - YOU DON''T DESERVE WEAPONS';
  TXT_CHEATPIG: string = 'SQUEAL!!';

  MSGSECRETSECTOR: string = 'A Secret is revealed!';

//
// G_game.C
//
var
  GGSAVED: string = 'game saved.';
  GACCESSDENIEDDEMO: string = 'access denied -- demo';

const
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

  STSTR_NCON: string = 'No Clipping Mode ON';
  STSTR_NCOFF: string = 'No Clipping Mode OFF';

  STSTR_CHOPPERS: string = '... doesn''t suck - GM';
  STSTR_CLEV: string = 'Changing Level...';

  STSTR_WLEV: string = 'Level specified not found';

var
  MSG_MODIFIEDGAME: string =
      '===========================================================================' + #13#10 +
      'ATTENTION:  This version of HEXEN has been modified.' + #13#10 +
      '===========================================================================' + #13#10;

  MSG_SHAREWARE: string =
      '===============================================================================' + #13#10 +
      '                             Hexen:  Beyond Heretic' + #13#10 +
      '' + #13#10 +
      '                              %d Level Demo Version' + #13#10 +
      '                           Press any key to continue.' + #13#10 +
      '===============================================================================' + #13#10;

  MSG_COMMERCIAL: string =
        '===========================================================================' + #13#10 +
        '                 Commercial product - do not distribute!' + #13#10 +
        '         Please report software piracy to the SPA: 1-800-388-PIR8' + #13#10 +
        '===========================================================================' + #13#10;

  MSG_HEXDD: string =
        '===========================================================================' + #13#10 +
        '               Death Kings of the Dark Citadel expansion' + #13#10 +
        '===========================================================================' + #13#10;

  MSG_UNDETERMINED: string =
        '===========================================================================' + #13#10 +
        '                       Undetermined version! (Ouch)' + #13#10 +
        '===========================================================================' + #13#10;

var
  startmsg: array[0..NUM_STARTUPMESSAGES - 1] of string;

var
  fourthWeaponText: array[0..2] of string;
  weaponPieceText: array[0..2] of string;
  artifactMessages: array[0..Ord(NUMARTIFACTS) - 1] of string;
{$WRITEABLECONST OFF}

{$TYPEDADDRESS ON}
const
  CVariables: array[0..164] of TLegacyHexenTexts.TVariable = (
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
    (Name: 'TXT_MANA_1'; Text: @TXT_MANA_1),
    (Name: 'TXT_MANA_2'; Text: @TXT_MANA_2),
    (Name: 'TXT_MANA_BOTH'; Text: @TXT_MANA_BOTH),
    (Name: 'TXT_KEY_STEEL'; Text: @TXT_KEY_STEEL),
    (Name: 'TXT_KEY_CAVE'; Text: @TXT_KEY_CAVE),
    (Name: 'TXT_KEY_AXE'; Text: @TXT_KEY_AXE),
    (Name: 'TXT_KEY_FIRE'; Text: @TXT_KEY_FIRE),
    (Name: 'TXT_KEY_EMERALD'; Text: @TXT_KEY_EMERALD),
    (Name: 'TXT_KEY_DUNGEON'; Text: @TXT_KEY_DUNGEON),
    (Name: 'TXT_KEY_SILVER'; Text: @TXT_KEY_SILVER),
    (Name: 'TXT_KEY_RUSTED'; Text: @TXT_KEY_RUSTED),
    (Name: 'TXT_KEY_HORN'; Text: @TXT_KEY_HORN),
    (Name: 'TXT_KEY_SWAMP'; Text: @TXT_KEY_SWAMP),
    (Name: 'TXT_KEY_CASTLE'; Text: @TXT_KEY_CASTLE),
    (Name: 'TXT_ARTIINVULNERABILITY'; Text: @TXT_ARTIINVULNERABILITY),
    (Name: 'TXT_ARTIHEALTH'; Text: @TXT_ARTIHEALTH),
    (Name: 'TXT_ARTISUPERHEALTH'; Text: @TXT_ARTISUPERHEALTH),
    (Name: 'TXT_ARTISUMMON'; Text: @TXT_ARTISUMMON),
    (Name: 'TXT_ARTITORCH'; Text: @TXT_ARTITORCH),
    (Name: 'TXT_ARTIEGG'; Text: @TXT_ARTIEGG),
    (Name: 'TXT_ARTIFLY'; Text: @TXT_ARTIFLY),
    (Name: 'TXT_ARTITELEPORT'; Text: @TXT_ARTITELEPORT),
    (Name: 'TXT_ARTIPOISONBAG'; Text: @TXT_ARTIPOISONBAG),
    (Name: 'TXT_ARTITELEPORTOTHER'; Text: @TXT_ARTITELEPORTOTHER),
    (Name: 'TXT_ARTISPEED'; Text: @TXT_ARTISPEED),
    (Name: 'TXT_ARTIBOOSTMANA'; Text: @TXT_ARTIBOOSTMANA),
    (Name: 'TXT_ARTIBOOSTARMOR'; Text: @TXT_ARTIBOOSTARMOR),
    (Name: 'TXT_ARTIBLASTRADIUS'; Text: @TXT_ARTIBLASTRADIUS),
    (Name: 'TXT_ARTIHEALINGRADIUS'; Text: @TXT_ARTIHEALINGRADIUS),
    (Name: 'TXT_ARTIALL'; Text: @TXT_ARTIALL),
    (Name: 'TXT_ARTIALLPUZZLE'; Text: @TXT_ARTIALLPUZZLE),
    (Name: 'TXT_ARTIPUZZSKULL'; Text: @TXT_ARTIPUZZSKULL),
    (Name: 'TXT_ARTIPUZZGEMBIG'; Text: @TXT_ARTIPUZZGEMBIG),
    (Name: 'TXT_ARTIPUZZGEMRED'; Text: @TXT_ARTIPUZZGEMRED),
    (Name: 'TXT_ARTIPUZZGEMGREEN1'; Text: @TXT_ARTIPUZZGEMGREEN1),
    (Name: 'TXT_ARTIPUZZGEMGREEN2'; Text: @TXT_ARTIPUZZGEMGREEN2),
    (Name: 'TXT_ARTIPUZZGEMBLUE1'; Text: @TXT_ARTIPUZZGEMBLUE1),
    (Name: 'TXT_ARTIPUZZGEMBLUE2'; Text: @TXT_ARTIPUZZGEMBLUE2),
    (Name: 'TXT_ARTIPUZZBOOK1'; Text: @TXT_ARTIPUZZBOOK1),
    (Name: 'TXT_ARTIPUZZBOOK2'; Text: @TXT_ARTIPUZZBOOK2),
    (Name: 'TXT_ARTIPUZZSKULL2'; Text: @TXT_ARTIPUZZSKULL2),
    (Name: 'TXT_ARTIPUZZFWEAPON'; Text: @TXT_ARTIPUZZFWEAPON),
    (Name: 'TXT_ARTIPUZZCWEAPON'; Text: @TXT_ARTIPUZZCWEAPON),
    (Name: 'TXT_ARTIPUZZMWEAPON'; Text: @TXT_ARTIPUZZMWEAPON),
    (Name: 'TXT_ARTIPUZZGEAR'; Text: @TXT_ARTIPUZZGEAR),
    (Name: 'TXT_USEPUZZLEFAILED'; Text: @TXT_USEPUZZLEFAILED),
    (Name: 'TXT_ITEMHEALTH'; Text: @TXT_ITEMHEALTH),
    (Name: 'TXT_ITEMBAGOFHOLDING'; Text: @TXT_ITEMBAGOFHOLDING),
    (Name: 'TXT_ITEMSHIELD1'; Text: @TXT_ITEMSHIELD1),
    (Name: 'TXT_ITEMSHIELD2'; Text: @TXT_ITEMSHIELD2),
    (Name: 'TXT_ITEMSUPERMAP'; Text: @TXT_ITEMSUPERMAP),
    (Name: 'TXT_ARMOR1'; Text: @TXT_ARMOR1),
    (Name: 'TXT_ARMOR2'; Text: @TXT_ARMOR2),
    (Name: 'TXT_ARMOR3'; Text: @TXT_ARMOR3),
    (Name: 'TXT_ARMOR4'; Text: @TXT_ARMOR4),
    (Name: 'TXT_WEAPON_F2'; Text: @TXT_WEAPON_F2),
    (Name: 'TXT_WEAPON_F3'; Text: @TXT_WEAPON_F3),
    (Name: 'TXT_WEAPON_F4'; Text: @TXT_WEAPON_F4),
    (Name: 'TXT_WEAPON_C2'; Text: @TXT_WEAPON_C2),
    (Name: 'TXT_WEAPON_C3'; Text: @TXT_WEAPON_C3),
    (Name: 'TXT_WEAPON_C4'; Text: @TXT_WEAPON_C4),
    (Name: 'TXT_WEAPON_M2'; Text: @TXT_WEAPON_M2),
    (Name: 'TXT_WEAPON_M3'; Text: @TXT_WEAPON_M3),
    (Name: 'TXT_WEAPON_M4'; Text: @TXT_WEAPON_M4),
    (Name: 'TXT_QUIETUS_PIECE'; Text: @TXT_QUIETUS_PIECE),
    (Name: 'TXT_WRAITHVERGE_PIECE'; Text: @TXT_WRAITHVERGE_PIECE),
    (Name: 'TXT_BLOODSCOURGE_PIECE'; Text: @TXT_BLOODSCOURGE_PIECE),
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
    (Name: 'TXT_CHEATPIG'; Text: @TXT_CHEATPIG),
    (Name: 'MSGSECRETSECTOR'; Text: @MSGSECRETSECTOR),
    (Name: 'GGSAVED'; Text: @GGSAVED),
    (Name: 'GACCESSDENIEDDEMO'; Text: @GACCESSDENIEDDEMO),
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
    (Name: 'STSTR_NCON'; Text: @STSTR_NCON),
    (Name: 'STSTR_NCOFF'; Text: @STSTR_NCOFF),
    (Name: 'STSTR_CHOPPERS'; Text: @STSTR_CHOPPERS),
    (Name: 'STSTR_CLEV'; Text: @STSTR_CLEV),
    (Name: 'STSTR_WLEV'; Text: @STSTR_WLEV),
    (Name: 'MSG_MODIFIEDGAME'; Text: @MSG_MODIFIEDGAME),
    (Name: 'MSG_SHAREWARE'; Text: @MSG_SHAREWARE),
    (Name: 'MSG_COMMERCIAL'; Text: @MSG_COMMERCIAL),
    (Name: 'MSG_HEXDD'; Text: @MSG_HEXDD),
    (Name: 'MSG_UNDETERMINED'; Text: @MSG_UNDETERMINED));

const
  CCopies: array[0..54] of TLegacyHexenTexts.TVariable = (
    (Name: 'TextKeyMessages[0]'; Text: @TextKeyMessages[0]),
    (Name: 'TextKeyMessages[1]'; Text: @TextKeyMessages[1]),
    (Name: 'TextKeyMessages[2]'; Text: @TextKeyMessages[2]),
    (Name: 'TextKeyMessages[3]'; Text: @TextKeyMessages[3]),
    (Name: 'TextKeyMessages[4]'; Text: @TextKeyMessages[4]),
    (Name: 'TextKeyMessages[5]'; Text: @TextKeyMessages[5]),
    (Name: 'TextKeyMessages[6]'; Text: @TextKeyMessages[6]),
    (Name: 'TextKeyMessages[7]'; Text: @TextKeyMessages[7]),
    (Name: 'TextKeyMessages[8]'; Text: @TextKeyMessages[8]),
    (Name: 'TextKeyMessages[9]'; Text: @TextKeyMessages[9]),
    (Name: 'TextKeyMessages[10]'; Text: @TextKeyMessages[10]),
    (Name: 'startmsg[0]'; Text: @startmsg[0]),
    (Name: 'startmsg[1]'; Text: @startmsg[1]),
    (Name: 'startmsg[2]'; Text: @startmsg[2]),
    (Name: 'startmsg[3]'; Text: @startmsg[3]),
    (Name: 'startmsg[4]'; Text: @startmsg[4]),
    (Name: 'fourthWeaponText[0]'; Text: @fourthWeaponText[0]),
    (Name: 'fourthWeaponText[1]'; Text: @fourthWeaponText[1]),
    (Name: 'fourthWeaponText[2]'; Text: @fourthWeaponText[2]),
    (Name: 'weaponPieceText[0]'; Text: @weaponPieceText[0]),
    (Name: 'weaponPieceText[1]'; Text: @weaponPieceText[1]),
    (Name: 'weaponPieceText[2]'; Text: @weaponPieceText[2]),
    (Name: 'artifactMessages[0]'; Text: @artifactMessages[0]),
    (Name: 'artifactMessages[1]'; Text: @artifactMessages[1]),
    (Name: 'artifactMessages[2]'; Text: @artifactMessages[2]),
    (Name: 'artifactMessages[3]'; Text: @artifactMessages[3]),
    (Name: 'artifactMessages[4]'; Text: @artifactMessages[4]),
    (Name: 'artifactMessages[5]'; Text: @artifactMessages[5]),
    (Name: 'artifactMessages[6]'; Text: @artifactMessages[6]),
    (Name: 'artifactMessages[7]'; Text: @artifactMessages[7]),
    (Name: 'artifactMessages[8]'; Text: @artifactMessages[8]),
    (Name: 'artifactMessages[9]'; Text: @artifactMessages[9]),
    (Name: 'artifactMessages[10]'; Text: @artifactMessages[10]),
    (Name: 'artifactMessages[11]'; Text: @artifactMessages[11]),
    (Name: 'artifactMessages[12]'; Text: @artifactMessages[12]),
    (Name: 'artifactMessages[13]'; Text: @artifactMessages[13]),
    (Name: 'artifactMessages[14]'; Text: @artifactMessages[14]),
    (Name: 'artifactMessages[15]'; Text: @artifactMessages[15]),
    (Name: 'artifactMessages[16]'; Text: @artifactMessages[16]),
    (Name: 'artifactMessages[17]'; Text: @artifactMessages[17]),
    (Name: 'artifactMessages[18]'; Text: @artifactMessages[18]),
    (Name: 'artifactMessages[19]'; Text: @artifactMessages[19]),
    (Name: 'artifactMessages[20]'; Text: @artifactMessages[20]),
    (Name: 'artifactMessages[21]'; Text: @artifactMessages[21]),
    (Name: 'artifactMessages[22]'; Text: @artifactMessages[22]),
    (Name: 'artifactMessages[23]'; Text: @artifactMessages[23]),
    (Name: 'artifactMessages[24]'; Text: @artifactMessages[24]),
    (Name: 'artifactMessages[25]'; Text: @artifactMessages[25]),
    (Name: 'artifactMessages[26]'; Text: @artifactMessages[26]),
    (Name: 'artifactMessages[27]'; Text: @artifactMessages[27]),
    (Name: 'artifactMessages[28]'; Text: @artifactMessages[28]),
    (Name: 'artifactMessages[29]'; Text: @artifactMessages[29]),
    (Name: 'artifactMessages[30]'; Text: @artifactMessages[30]),
    (Name: 'artifactMessages[31]'; Text: @artifactMessages[31]),
    (Name: 'artifactMessages[32]'; Text: @artifactMessages[32]));

// The DEH_AddString calls of the old deh_main that pointed to xn_strings (base 824b95887, DEH_Init)
const
  CEntries: array[0..174] of TLegacyHexenTexts.TEntry = (
    (Name: 'FOURTHWEAPONTEXT_0'; Text: @fourthWeaponText[0]; Run: -1),
    (Name: 'FOURTHWEAPONTEXT_1'; Text: @fourthWeaponText[1]; Run: -1),
    (Name: 'FOURTHWEAPONTEXT_2'; Text: @fourthWeaponText[2]; Run: -1),
    (Name: 'WEAPONPIECETEXT_0'; Text: @weaponPieceText[0]; Run: -1),
    (Name: 'WEAPONPIECETEXT_1'; Text: @weaponPieceText[1]; Run: -1),
    (Name: 'WEAPONPIECETEXT_2'; Text: @weaponPieceText[2]; Run: -1),
    (Name: 'QUITMSG'; Text: @QUITMSG; Run: 0),
    (Name: 'STARTUP0'; Text: @startmsg[0]; Run: -1),
    (Name: 'STARTUP00'; Text: @startmsg[0]; Run: -1),
    (Name: 'STARTUP1'; Text: @startmsg[1]; Run: -1),
    (Name: 'STARTUP01'; Text: @startmsg[1]; Run: -1),
    (Name: 'STARTUP2'; Text: @startmsg[2]; Run: -1),
    (Name: 'STARTUP02'; Text: @startmsg[2]; Run: -1),
    (Name: 'STARTUP3'; Text: @startmsg[3]; Run: -1),
    (Name: 'STARTUP03'; Text: @startmsg[3]; Run: -1),
    (Name: 'STARTUP4'; Text: @startmsg[4]; Run: -1),
    (Name: 'STARTUP04'; Text: @startmsg[4]; Run: -1),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @HUSTR_TALKTOSELF1; Run: 1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @HUSTR_TALKTOSELF2; Run: 1),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @HUSTR_TALKTOSELF3; Run: 1),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @HUSTR_TALKTOSELF4; Run: 1),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @HUSTR_TALKTOSELF5; Run: 1),
    (Name: 'HUSTR_MESSAGESENT'; Text: @HUSTR_MESSAGESENT; Run: 1),
    (Name: 'HUSTR_MSGU'; Text: @HUSTR_MSGU; Run: 1),
    (Name: 'HUSTR_PLRGREEN'; Text: @HUSTR_PLRGREEN; Run: 1),
    (Name: 'HUSTR_PLRINDIGO'; Text: @HUSTR_PLRINDIGO; Run: 1),
    (Name: 'HUSTR_PLRBROWN'; Text: @HUSTR_PLRBROWN; Run: 1),
    (Name: 'HUSTR_PLRRED'; Text: @HUSTR_PLRRED; Run: 1),
    (Name: 'AMSTR_FOLLOWON'; Text: @AMSTR_FOLLOWON; Run: 2),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @AMSTR_FOLLOWOFF; Run: 2),
    (Name: 'AMSTR_GRIDON'; Text: @AMSTR_GRIDON; Run: 2),
    (Name: 'AMSTR_GRIDOFF'; Text: @AMSTR_GRIDOFF; Run: 2),
    (Name: 'AMSTR_ROTATEON'; Text: @AMSTR_ROTATEON; Run: 2),
    (Name: 'AMSTR_ROTATEOFF'; Text: @AMSTR_ROTATEOFF; Run: 2),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @AMSTR_MARKEDSPOT; Run: 2),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @AMSTR_MARKSCLEARED; Run: 2),
    (Name: 'STSTR_MUS'; Text: @STSTR_MUS; Run: 2),
    (Name: 'STSTR_NOMUS'; Text: @STSTR_NOMUS; Run: 2),
    (Name: 'STSTR_KFAADDED'; Text: @STSTR_KFAADDED; Run: 2),
    (Name: 'STSTR_NCON'; Text: @STSTR_NCON; Run: 2),
    (Name: 'STSTR_NCOFF'; Text: @STSTR_NCOFF; Run: 2),
    (Name: 'STSTR_CHOPPERS'; Text: @STSTR_CHOPPERS; Run: 2),
    (Name: 'STSTR_CLEV'; Text: @STSTR_CLEV; Run: 2),
    (Name: 'STSTR_LGON'; Text: @STSTR_LGON; Run: 2),
    (Name: 'STSTR_LGOFF'; Text: @STSTR_LGOFF; Run: 2),
    (Name: 'TXT_GOTKEY_0'; Text: @TextKeyMessages[0]; Run: -1),
    (Name: 'TXT_GOTKEY_1'; Text: @TextKeyMessages[1]; Run: -1),
    (Name: 'TXT_GOTKEY_2'; Text: @TextKeyMessages[2]; Run: -1),
    (Name: 'TXT_GOTKEY_3'; Text: @TextKeyMessages[3]; Run: -1),
    (Name: 'TXT_GOTKEY_4'; Text: @TextKeyMessages[4]; Run: -1),
    (Name: 'TXT_GOTKEY_5'; Text: @TextKeyMessages[5]; Run: -1),
    (Name: 'TXT_GOTKEY_6'; Text: @TextKeyMessages[6]; Run: -1),
    (Name: 'TXT_GOTKEY_7'; Text: @TextKeyMessages[7]; Run: -1),
    (Name: 'TXT_GOTKEY_8'; Text: @TextKeyMessages[8]; Run: -1),
    (Name: 'TXT_GOTKEY_9'; Text: @TextKeyMessages[9]; Run: -1),
    (Name: 'TXT_GOTKEY_10'; Text: @TextKeyMessages[10]; Run: -1),
    (Name: 'TXT_ARTIINVULNERABILITY'; Text: @artifactMessages[1]; Run: -1),
    (Name: 'TXT_ARTIHEALTH'; Text: @artifactMessages[2]; Run: -1),
    (Name: 'TXT_ARTISUPERHEALTH'; Text: @artifactMessages[3]; Run: -1),
    (Name: 'TXT_ARTIHEALINGRADIUS'; Text: @artifactMessages[4]; Run: -1),
    (Name: 'TXT_ARTISUMMON'; Text: @artifactMessages[5]; Run: -1),
    (Name: 'TXT_ARTITORCH'; Text: @artifactMessages[6]; Run: -1),
    (Name: 'TXT_ARTIEGG'; Text: @artifactMessages[7]; Run: -1),
    (Name: 'TXT_ARTIFLY'; Text: @artifactMessages[8]; Run: -1),
    (Name: 'TXT_ARTIBLASTRADIUS'; Text: @artifactMessages[9]; Run: -1),
    (Name: 'TXT_ARTIPOISONBAG'; Text: @artifactMessages[10]; Run: -1),
    (Name: 'TXT_ARTITELEPORTOTHER'; Text: @artifactMessages[11]; Run: -1),
    (Name: 'TXT_ARTISPEED'; Text: @artifactMessages[12]; Run: -1),
    (Name: 'TXT_ARTIBOOSTMANA'; Text: @artifactMessages[13]; Run: -1),
    (Name: 'TXT_ARTIBOOSTARMOR'; Text: @artifactMessages[14]; Run: -1),
    (Name: 'TXT_ARTITELEPORT'; Text: @artifactMessages[15]; Run: -1),
    (Name: 'TXT_ARTIPUZZSKULL'; Text: @artifactMessages[16]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEMBIG'; Text: @artifactMessages[17]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEMRED'; Text: @artifactMessages[18]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEMGREEN1'; Text: @artifactMessages[19]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEMGREEN2'; Text: @artifactMessages[20]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEMBLUE1'; Text: @artifactMessages[21]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEMBLUE2'; Text: @artifactMessages[22]; Run: -1),
    (Name: 'TXT_ARTIPUZZBOOK1'; Text: @artifactMessages[23]; Run: -1),
    (Name: 'TXT_ARTIPUZZBOOK2'; Text: @artifactMessages[24]; Run: -1),
    (Name: 'TXT_ARTIPUZZSKULL2'; Text: @artifactMessages[25]; Run: -1),
    (Name: 'TXT_ARTIPUZZFWEAPON'; Text: @artifactMessages[26]; Run: -1),
    (Name: 'TXT_ARTIPUZZCWEAPON'; Text: @artifactMessages[27]; Run: -1),
    (Name: 'TXT_ARTIPUZZMWEAPON'; Text: @artifactMessages[28]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEAR'; Text: @artifactMessages[29]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEAR'; Text: @artifactMessages[30]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEAR'; Text: @artifactMessages[31]; Run: -1),
    (Name: 'TXT_ARTIPUZZGEAR'; Text: @artifactMessages[32]; Run: -1),
    (Name: 'TXT_ARTIALL'; Text: @TXT_ARTIALL; Run: 3),
    (Name: 'TXT_ARTIALLPUZZLE'; Text: @TXT_ARTIALLPUZZLE; Run: 3),
    (Name: 'TXT_ITEMHEALTH'; Text: @TXT_ITEMHEALTH; Run: 3),
    (Name: 'TXT_ITEMBAGOFHOLDING'; Text: @TXT_ITEMBAGOFHOLDING; Run: 3),
    (Name: 'TXT_ITEMSHIELD1'; Text: @TXT_ITEMSHIELD1; Run: 3),
    (Name: 'TXT_ITEMSHIELD2'; Text: @TXT_ITEMSHIELD2; Run: 3),
    (Name: 'TXT_ITEMSUPERMAP'; Text: @TXT_ITEMSUPERMAP; Run: 3),
    (Name: 'TXT_WEAPON_F2'; Text: @TXT_WEAPON_F2; Run: 3),
    (Name: 'TXT_WEAPON_F3'; Text: @TXT_WEAPON_F3; Run: 3),
    (Name: 'TXT_WEAPON_F4'; Text: @TXT_WEAPON_F4; Run: 3),
    (Name: 'TXT_WEAPON_C2'; Text: @TXT_WEAPON_C2; Run: 3),
    (Name: 'TXT_WEAPON_C3'; Text: @TXT_WEAPON_C3; Run: 3),
    (Name: 'TXT_WEAPON_C4'; Text: @TXT_WEAPON_C4; Run: 3),
    (Name: 'TXT_WEAPON_M2'; Text: @TXT_WEAPON_M2; Run: 3),
    (Name: 'TXT_WEAPON_M3'; Text: @TXT_WEAPON_M3; Run: 3),
    (Name: 'TXT_WEAPON_M4'; Text: @TXT_WEAPON_M4; Run: 3),
    (Name: 'TXT_QUIETUS_PIECE'; Text: @TXT_QUIETUS_PIECE; Run: 3),
    (Name: 'TXT_WRAITHVERGE_PIECE'; Text: @TXT_WRAITHVERGE_PIECE; Run: 3),
    (Name: 'TXT_BLOODSCOURGE_PIECE'; Text: @TXT_BLOODSCOURGE_PIECE; Run: 3),
    (Name: 'TXT_CHEATGODON'; Text: @TXT_CHEATGODON; Run: 3),
    (Name: 'TXT_CHEATGODOFF'; Text: @TXT_CHEATGODOFF; Run: 3),
    (Name: 'TXT_CHEATNOCLIPON'; Text: @TXT_CHEATNOCLIPON; Run: 3),
    (Name: 'TXT_CHEATNOCLIPOFF'; Text: @TXT_CHEATNOCLIPOFF; Run: 3),
    (Name: 'TXT_CHEATWEAPONS'; Text: @TXT_CHEATWEAPONS; Run: 3),
    (Name: 'TXT_CHEATFLIGHTON'; Text: @TXT_CHEATFLIGHTON; Run: 3),
    (Name: 'TXT_CHEATFLIGHTOFF'; Text: @TXT_CHEATFLIGHTOFF; Run: 3),
    (Name: 'TXT_CHEATPOWERON'; Text: @TXT_CHEATPOWERON; Run: 3),
    (Name: 'TXT_CHEATPOWEROFF'; Text: @TXT_CHEATPOWEROFF; Run: 3),
    (Name: 'TXT_CHEATHEALTH'; Text: @TXT_CHEATHEALTH; Run: 3),
    (Name: 'TXT_CHEATKEYS'; Text: @TXT_CHEATKEYS; Run: 3),
    (Name: 'TXT_CHEATSOUNDON'; Text: @TXT_CHEATSOUNDON; Run: 3),
    (Name: 'TXT_CHEATSOUNDOFF'; Text: @TXT_CHEATSOUNDOFF; Run: 3),
    (Name: 'TXT_CHEATTICKERON'; Text: @TXT_CHEATTICKERON; Run: 3),
    (Name: 'TXT_CHEATTICKEROFF'; Text: @TXT_CHEATTICKEROFF; Run: 3),
    (Name: 'TXT_CHEATARTIFACTS1'; Text: @TXT_CHEATARTIFACTS1; Run: 3),
    (Name: 'TXT_CHEATARTIFACTS2'; Text: @TXT_CHEATARTIFACTS2; Run: 3),
    (Name: 'TXT_CHEATARTIFACTS3'; Text: @TXT_CHEATARTIFACTS3; Run: 3),
    (Name: 'TXT_CHEATARTIFACTSFAIL'; Text: @TXT_CHEATARTIFACTSFAIL; Run: 3),
    (Name: 'TXT_CHEATWARP'; Text: @TXT_CHEATWARP; Run: 3),
    (Name: 'TXT_CHEATSCREENSHOT'; Text: @TXT_CHEATSCREENSHOT; Run: 3),
    (Name: 'TXT_CHEATCHICKENON'; Text: @TXT_CHEATCHICKENON; Run: 3),
    (Name: 'TXT_CHEATCHICKENOFF'; Text: @TXT_CHEATCHICKENOFF; Run: 3),
    (Name: 'TXT_CHEATMASSACRE'; Text: @TXT_CHEATMASSACRE; Run: 3),
    (Name: 'TXT_CHEATIDDQD'; Text: @TXT_CHEATIDDQD; Run: 3),
    (Name: 'TXT_CHEATIDKFA'; Text: @TXT_CHEATIDKFA; Run: 3),
    (Name: 'TXT_CHEATPIG'; Text: @TXT_CHEATPIG; Run: 3),
    (Name: 'MSG_MODIFIEDGAME'; Text: @MSG_MODIFIEDGAME; Run: 3),
    (Name: 'MSG_HEXDD'; Text: @MSG_HEXDD; Run: 3),
    (Name: 'MSG_SHAREWARE'; Text: @MSG_SHAREWARE; Run: 3),
    (Name: 'MSG_COMMERCIAL'; Text: @MSG_COMMERCIAL; Run: 3),
    (Name: 'MSG_UNDETERMINED'; Text: @MSG_UNDETERMINED; Run: 3),
    (Name: 'MSGSECRETSECTOR'; Text: @MSGSECRETSECTOR; Run: 3),
    (Name: 'DETAILULTRA'; Text: @DETAILULTRA; Run: 3),
    (Name: 'DETAILHI'; Text: @DETAILHI; Run: 3),
    (Name: 'DETAILHIGH'; Text: @DETAILHI; Run: 3),
    (Name: 'DETAILNORM'; Text: @DETAILNORM; Run: 3),
    (Name: 'DETAILNORMAL'; Text: @DETAILNORM; Run: 3),
    (Name: 'DETAILMED'; Text: @DETAILMED; Run: 3),
    (Name: 'DETAILMEDIUM'; Text: @DETAILMED; Run: 3),
    (Name: 'DETAILLO'; Text: @DETAILLOW; Run: 3),
    (Name: 'DETAILLOW'; Text: @DETAILLOW; Run: 3),
    (Name: 'DETAILLOWEST'; Text: @DETAILLOWEST; Run: 3),
    (Name: 'GAMMALVL0'; Text: @GAMMALVL0; Run: 3),
    (Name: 'GAMMALVL1'; Text: @GAMMALVL1; Run: 3),
    (Name: 'GAMMALVL2'; Text: @GAMMALVL2; Run: 3),
    (Name: 'GAMMALVL3'; Text: @GAMMALVL3; Run: 3),
    (Name: 'GAMMALVL4'; Text: @GAMMALVL4; Run: 3),
    (Name: 'EMPTYSTRING'; Text: @EMPTYSTRING; Run: 3),
    (Name: 'D_DEVSTR'; Text: @D_DEVSTR; Run: 3),
    (Name: 'D_CDROM'; Text: @D_CDROM; Run: 3),
    (Name: 'PRESSKEY'; Text: @PRESSKEY; Run: 3),
    (Name: 'PRESSYN'; Text: @PRESSYN; Run: 3),
    (Name: 'LOADNET'; Text: @LOADNET; Run: 3),
    (Name: 'QLOADNET'; Text: @QLOADNET; Run: 3),
    (Name: 'QSAVESPOT'; Text: @QSAVESPOT; Run: 3),
    (Name: 'SAVEDEAD'; Text: @SAVEDEAD; Run: 3),
    (Name: 'QSPROMPT'; Text: @QSPROMPT; Run: 3),
    (Name: 'QLPROMPT'; Text: @QLPROMPT; Run: 3),
    (Name: 'SNEWGAME'; Text: @SNEWGAME; Run: 3),
    (Name: 'SNIGHTMARE'; Text: @SNIGHTMARE; Run: 3),
    (Name: 'MSGOFF'; Text: @MSGOFF; Run: 3),
    (Name: 'MSGON'; Text: @MSGON; Run: 3),
    (Name: 'NETEND'; Text: @NETEND; Run: 3),
    (Name: 'SENDGAME'; Text: @SENDGAME; Run: 3),
    (Name: 'DOSY'; Text: @DOSY; Run: 3),
    (Name: 'GGSAVED'; Text: @GGSAVED; Run: 3),
    (Name: 'GACCESSDENIEDDEMO'; Text: @GACCESSDENIEDDEMO; Run: 3));
{$TYPEDADDRESS OFF}

class function TLegacyHexenTexts.Variables: TArray<TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CVariables));
  for LIndex := Low(CVariables) to High(CVariables) do
    Result[LIndex] := CVariables[LIndex];
end;

class function TLegacyHexenTexts.Copies: TArray<TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CCopies));
  for LIndex := Low(CCopies) to High(CCopies) do
    Result[LIndex] := CCopies[LIndex];
end;

class function TLegacyHexenTexts.Entries: TArray<TEntry>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CEntries));
  for LIndex := Low(CEntries) to High(CEntries) do
    Result[LIndex] := CEntries[LIndex];
end;

// The initialization of the old xn_strings, as it was (base 824b95887)
initialization

  startmsg[0] := '';
  startmsg[1] := '';
  startmsg[2] := '';
  startmsg[3] := '';
  startmsg[4] := '';

  TextKeyMessages[0] := TXT_KEY_STEEL;
  TextKeyMessages[1] := TXT_KEY_CAVE;
  TextKeyMessages[2] := TXT_KEY_AXE;
  TextKeyMessages[3] := TXT_KEY_FIRE;
  TextKeyMessages[4] := TXT_KEY_EMERALD;
  TextKeyMessages[5] := TXT_KEY_DUNGEON;
  TextKeyMessages[6] := TXT_KEY_SILVER;
  TextKeyMessages[7] := TXT_KEY_RUSTED;
  TextKeyMessages[8] := TXT_KEY_HORN;
  TextKeyMessages[9] := TXT_KEY_SWAMP;
  TextKeyMessages[10] := TXT_KEY_CASTLE;

  fourthWeaponText[0] := TXT_WEAPON_F4;
  fourthWeaponText[1] := TXT_WEAPON_C4;
  fourthWeaponText[2] := TXT_WEAPON_M4;

  weaponPieceText[0] := TXT_QUIETUS_PIECE;
  weaponPieceText[1] := TXT_WRAITHVERGE_PIECE;
  weaponPieceText[2] := TXT_BLOODSCOURGE_PIECE;

  artifactMessages[0] := '';
  artifactMessages[1] := TXT_ARTIINVULNERABILITY;
  artifactMessages[2] := TXT_ARTIHEALTH;
  artifactMessages[3] := TXT_ARTISUPERHEALTH;
  artifactMessages[4] := TXT_ARTIHEALINGRADIUS;
  artifactMessages[5] := TXT_ARTISUMMON;
  artifactMessages[6] := TXT_ARTITORCH;
  artifactMessages[7] := TXT_ARTIEGG;
  artifactMessages[8] := TXT_ARTIFLY;
  artifactMessages[9] := TXT_ARTIBLASTRADIUS;
  artifactMessages[10] := TXT_ARTIPOISONBAG;
  artifactMessages[11] := TXT_ARTITELEPORTOTHER;
  artifactMessages[12] := TXT_ARTISPEED;
  artifactMessages[13] := TXT_ARTIBOOSTMANA;
  artifactMessages[14] := TXT_ARTIBOOSTARMOR;
  artifactMessages[15] := TXT_ARTITELEPORT;
  artifactMessages[16] := TXT_ARTIPUZZSKULL;
  artifactMessages[17] := TXT_ARTIPUZZGEMBIG;
  artifactMessages[18] := TXT_ARTIPUZZGEMRED;
  artifactMessages[19] := TXT_ARTIPUZZGEMGREEN1;
  artifactMessages[20] := TXT_ARTIPUZZGEMGREEN2;
  artifactMessages[21] := TXT_ARTIPUZZGEMBLUE1;
  artifactMessages[22] := TXT_ARTIPUZZGEMBLUE2;
  artifactMessages[23] := TXT_ARTIPUZZBOOK1;
  artifactMessages[24] := TXT_ARTIPUZZBOOK2;
  artifactMessages[25] := TXT_ARTIPUZZSKULL2;
  artifactMessages[26] := TXT_ARTIPUZZFWEAPON;
  artifactMessages[27] := TXT_ARTIPUZZCWEAPON;
  artifactMessages[28] := TXT_ARTIPUZZMWEAPON;
  artifactMessages[29] := TXT_ARTIPUZZGEAR;  // All gear pickups use the same text
  artifactMessages[30] := TXT_ARTIPUZZGEAR;
  artifactMessages[31] := TXT_ARTIPUZZGEAR;
  artifactMessages[32] := TXT_ARTIPUZZGEAR;

end.
