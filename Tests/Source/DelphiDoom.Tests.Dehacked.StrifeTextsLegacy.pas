{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Strife - the old variables of d_englsh    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Dehacked.StrifeTextsLegacy;

{$I DelphiDoom.Tests.inc}

interface

type
  /// <summary>
  ///   The old mechanism of the texts of Strife, before issue #278, copied mechanically from the base commit
  ///   824b95887: the variables of IdTech1\Strife\d_englsh.pas (declarations taken as they were), the
  ///   DEH_AddString calls of IdTech1\Strife\deh_main.pas that pointed to them (name, address, in the same order)
  ///   and what DEH_AddString kept of every entry for DEH_GetString (the original text and its hash)
  /// </summary>
  TLegacyStrifeTexts = class sealed
  public
    type
      /// <summary>A variable of the old d_englsh, by name</summary>
      TVariable = record
        Name: string;
        Text: PString;
      end;

      /// <summary>
      ///   A DEH name of the old deh_main and the variable it changed; Run is the number of the run of consecutive
      ///   entries of d_englsh in the old table (0: QUITMSG, 1: the messages of the HUD, 2: the others)
      /// </summary>
      TEntry = record
        Name: string;
        Text: PString;
        Run: Integer;
      end;

      /// <summary>The original text as deh_string_t.original of deh_main keeps it</summary>
      TOriginal = string[255];
  public
    /// <summary>The 119 variables of the old d_englsh, in the order of the declarations</summary>
    class function Variables: TArray<TVariable>; static;
    /// <summary>The 118 entries of the old deh_main that pointed to a variable of d_englsh, in their order</summary>
    class function Entries: TArray<TEntry>; static;
    /// <summary>The hash of a text in DEH_AddString and DEH_GetString of the old deh_main (loselose)</summary>
    class function Hash(const AText: string): Byte; static;
    /// <summary>The original text that DEH_AddString of the old deh_main kept (ShortString(pstr^))</summary>
    class function Original(const AText: string): TOriginal; static;
  end;

implementation

// The declarations of the old d_englsh, as they were (base 824b95887)
//
// D_Main.C
//

var
  D_DEVSTR: string =
    'Development mode ON.' + #13#10;
  D_CDROM: string =
    'CD-ROM Version: Accessing strife.cd' + #13#10;

//
//  M_Menu.C
//
  PRESSKEY: string =
    'press a key.';
  PRESSYN: string =
    'press y or n.';

  QUITMSG: string =
    'are you sure you want to' + #13#10 +
    'quit this great game?';

  LOADNET: string =
    'you can''t load while in a net game!' + #13#10;

  QLOADNET: string =
    'you can''t quickload during a netgame!' + #13#10;

  QSAVESPOT: string =
    'you haven''t picked a' + #13#10 + 'quicksave slot yet!' + #13#10;

  SAVEDEAD: string =
    'you ''re not playing a game' + #13#10;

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
  SENDGAME: string =
    'are you sure you want' + #13#10 + 'to end the game?' + #13#10;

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
  GOTARMOR: string = 'Picked up the armor.';
  GOTMEGA: string = 'Picked up the MegaArmor!';
  GOTHTHBONUS: string = 'Picked up a health bonus.';
  GOTARMBONUS: string = 'Picked up an armor bonus.';
  GOTSTIM: string = 'Picked up a stimpack.';
  GOTMEDINEED: string = 'Picked up a medikit that you REALLY need!';
  GOTMEDIKIT: string = 'Picked up a medikit.';
  GOTSUPER: string = 'Supercharge!';

  GOTBLUECARD: string = 'Picked up a blue keycard.';
  GOTYELWCARD: string = 'Picked up a yellow keycard.';
  GOTREDCARD: string = 'Picked up a red keycard.';
  GOTBLUESKUL: string = 'Picked up a blue skull key.';
  GOTYELWSKUL: string = 'Picked up a yellow skull key.';
  GOTREDSKULL: string = 'Picked up a red skull key.';

  GOTINVUL: string = 'Invulnerability!';
  GOTBERSERK: string = 'Berserk!';
  GOTINVIS: string = 'Partial Invisibility';
  GOTSUIT: string = 'Radiation Shielding Suit';
  GOTMAP: string = 'Computer Area Map';
  GOTVISOR: string = 'Light Amplification Visor';
  GOTMSPHERE: string = 'MegaSphere!';

  GOTCLIP: string = 'Picked up a clip.';
  GOTCLIPBOX: string = 'Picked up a box of bullets.';
  GOTROCKET: string = 'Picked up a rocket.';
  GOTROCKBOX: string = 'Picked up a box of rockets.';
  GOTCELL: string = 'Picked up an energy cell.';
  GOTCELLBOX: string = 'Picked up an energy cell pack.';
  GOTSHELLS: string = 'Picked up 4 shotgun shells.';

  GOTSHELLBOX: string = 'Picked up a box of shotgun shells.';
  GOTBACKPACK: string = 'Picked up a backpack full of ammo!';

  GOTBFG9000: string = 'You got the BFG9000!  Oh, yes.';
  GOTCHAINGUN: string = 'You got the chaingun!';
  GOTCHAINSAW: string = 'A chainsaw!  Find some meat!';
  GOTLAUNCHER: string = 'You got the rocket launcher!';
  GOTPLASMA: string = 'You got the plasma gun!';
  GOTSHOTGUN: string = 'You got the shotgun!';
  GOTSHOTGUN2: string = 'You got the super shotgun!';

  MSGSECRETSECTOR: string = 'You found a secret area.';

//
// P_Doors.C
//
var
//jff 02/05/98 Create messages specific to card and skull keys
  PD_ANY: string = 'Any key will open this door';
  PD_ALL6: string = 'You need all keys to open this door';

//
// G_game.C
//
var
  GGSAVED: string = 'game saved.';

var
  HUSTR_PLAYER1: string = '1: ';
  HUSTR_PLAYER2: string = '2: ';
  HUSTR_PLAYER3: string = '3: ';
  HUSTR_PLAYER4: string = '4: ';
  HUSTR_PLAYER5: string = '5: ';
  HUSTR_PLAYER6: string = '6: ';
  HUSTR_PLAYER7: string = '7: ';
  HUSTR_PLAYER8: string = '8: ';

var
  HUSTR_TALKTOSELF1: string = 'You mumble to yourself';
  HUSTR_TALKTOSELF2: string = 'Who''s there?';
  HUSTR_TALKTOSELF3: string = 'You scare yourself';
  HUSTR_TALKTOSELF4: string = 'You start to rave';
  HUSTR_TALKTOSELF5: string = 'You''ve lost it...';

  HUSTR_MESSAGESENT: string = '[Message Sent]';
  HUSTR_MSGU: string = '[Message unsent]';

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
//  ST_stuff.C
//
  STSTR_MUS: string = 'Music Change';
  STSTR_NOMUS: string = 'IMPOSSIBLE SELECTION';
  STSTR_DQDON: string = 'You''re Invincible';
  STSTR_DQDOFF: string = 'You''re a looney';
  STSTR_LGON: string = 'Low Gravity Mode On';
  STSTR_LGOFF: string = 'Low Gravity Mode Off';

  STSTR_KEYSADDED: string = 'Keys Added';
  STSTR_KFAADDED: string = 'Very Happy Ammo Added';
  STSTR_FAADDED: string = 'Ammo (no keys) Added';

  STSTR_NCON: string = 'No Clipping Mode ON';
  STSTR_NCOFF: string = 'No Clipping Mode OFF';

  STSTR_BEHOLD: string = 'inVuln, Str, Inviso, Rad, Allmap, or Lite-amp';
  STSTR_BEHOLDX: string = 'Power-up Toggled';

  STSTR_CHOPPERS: string = '... doesn''t suck - GM';
  STSTR_CLEV: string = 'Changing Level...';

  STSTR_WLEV: string = 'Level specified not found';

  STSTR_MASSACRE: string = 'Massacre';

var
  MSG_MODIFIEDGAME: string =
    '===========================================================================' + #13#10 +
    'ATTENTION:  This version of STRIFE has extra files added to it.' + #13#10 +
    '        You will not receive technical support for modified games.' + #13#10 +
    '===========================================================================' + #13#10;

  MSG_SHAREWARE: string =
    '===========================================================================' + #13#10 +
    '                                Shareware!' + #13#10 +
    '===========================================================================' + #13#10;

  MSG_COMMERCIAL: string =
    '===========================================================================' + #13#10 +
    '             This version is NOT SHAREWARE, do not distribute!' + #13#10 +
    '         Please report software piracy to the SPA: 1-800-388-PIR8' + #13#10 +
    '===========================================================================' + #13#10;

  MSG_UNDETERMINED: string =
        '===========================================================================' + #13#10 +
        '                       Undetermined version! (Ouch)' + #13#10 +
        '===========================================================================' + #13#10;

const
  CVariables: array[0..118] of TLegacyStrifeTexts.TVariable = (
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
    (Name: 'GOTARMOR'; Text: @GOTARMOR),
    (Name: 'GOTMEGA'; Text: @GOTMEGA),
    (Name: 'GOTHTHBONUS'; Text: @GOTHTHBONUS),
    (Name: 'GOTARMBONUS'; Text: @GOTARMBONUS),
    (Name: 'GOTSTIM'; Text: @GOTSTIM),
    (Name: 'GOTMEDINEED'; Text: @GOTMEDINEED),
    (Name: 'GOTMEDIKIT'; Text: @GOTMEDIKIT),
    (Name: 'GOTSUPER'; Text: @GOTSUPER),
    (Name: 'GOTBLUECARD'; Text: @GOTBLUECARD),
    (Name: 'GOTYELWCARD'; Text: @GOTYELWCARD),
    (Name: 'GOTREDCARD'; Text: @GOTREDCARD),
    (Name: 'GOTBLUESKUL'; Text: @GOTBLUESKUL),
    (Name: 'GOTYELWSKUL'; Text: @GOTYELWSKUL),
    (Name: 'GOTREDSKULL'; Text: @GOTREDSKULL),
    (Name: 'GOTINVUL'; Text: @GOTINVUL),
    (Name: 'GOTBERSERK'; Text: @GOTBERSERK),
    (Name: 'GOTINVIS'; Text: @GOTINVIS),
    (Name: 'GOTSUIT'; Text: @GOTSUIT),
    (Name: 'GOTMAP'; Text: @GOTMAP),
    (Name: 'GOTVISOR'; Text: @GOTVISOR),
    (Name: 'GOTMSPHERE'; Text: @GOTMSPHERE),
    (Name: 'GOTCLIP'; Text: @GOTCLIP),
    (Name: 'GOTCLIPBOX'; Text: @GOTCLIPBOX),
    (Name: 'GOTROCKET'; Text: @GOTROCKET),
    (Name: 'GOTROCKBOX'; Text: @GOTROCKBOX),
    (Name: 'GOTCELL'; Text: @GOTCELL),
    (Name: 'GOTCELLBOX'; Text: @GOTCELLBOX),
    (Name: 'GOTSHELLS'; Text: @GOTSHELLS),
    (Name: 'GOTSHELLBOX'; Text: @GOTSHELLBOX),
    (Name: 'GOTBACKPACK'; Text: @GOTBACKPACK),
    (Name: 'GOTBFG9000'; Text: @GOTBFG9000),
    (Name: 'GOTCHAINGUN'; Text: @GOTCHAINGUN),
    (Name: 'GOTCHAINSAW'; Text: @GOTCHAINSAW),
    (Name: 'GOTLAUNCHER'; Text: @GOTLAUNCHER),
    (Name: 'GOTPLASMA'; Text: @GOTPLASMA),
    (Name: 'GOTSHOTGUN'; Text: @GOTSHOTGUN),
    (Name: 'GOTSHOTGUN2'; Text: @GOTSHOTGUN2),
    (Name: 'MSGSECRETSECTOR'; Text: @MSGSECRETSECTOR),
    (Name: 'PD_ANY'; Text: @PD_ANY),
    (Name: 'PD_ALL6'; Text: @PD_ALL6),
    (Name: 'GGSAVED'; Text: @GGSAVED),
    (Name: 'HUSTR_PLAYER1'; Text: @HUSTR_PLAYER1),
    (Name: 'HUSTR_PLAYER2'; Text: @HUSTR_PLAYER2),
    (Name: 'HUSTR_PLAYER3'; Text: @HUSTR_PLAYER3),
    (Name: 'HUSTR_PLAYER4'; Text: @HUSTR_PLAYER4),
    (Name: 'HUSTR_PLAYER5'; Text: @HUSTR_PLAYER5),
    (Name: 'HUSTR_PLAYER6'; Text: @HUSTR_PLAYER6),
    (Name: 'HUSTR_PLAYER7'; Text: @HUSTR_PLAYER7),
    (Name: 'HUSTR_PLAYER8'; Text: @HUSTR_PLAYER8),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @HUSTR_TALKTOSELF1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @HUSTR_TALKTOSELF2),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @HUSTR_TALKTOSELF3),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @HUSTR_TALKTOSELF4),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @HUSTR_TALKTOSELF5),
    (Name: 'HUSTR_MESSAGESENT'; Text: @HUSTR_MESSAGESENT),
    (Name: 'HUSTR_MSGU'; Text: @HUSTR_MSGU),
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
    (Name: 'STSTR_DQDON'; Text: @STSTR_DQDON),
    (Name: 'STSTR_DQDOFF'; Text: @STSTR_DQDOFF),
    (Name: 'STSTR_LGON'; Text: @STSTR_LGON),
    (Name: 'STSTR_LGOFF'; Text: @STSTR_LGOFF),
    (Name: 'STSTR_KEYSADDED'; Text: @STSTR_KEYSADDED),
    (Name: 'STSTR_KFAADDED'; Text: @STSTR_KFAADDED),
    (Name: 'STSTR_FAADDED'; Text: @STSTR_FAADDED),
    (Name: 'STSTR_NCON'; Text: @STSTR_NCON),
    (Name: 'STSTR_NCOFF'; Text: @STSTR_NCOFF),
    (Name: 'STSTR_BEHOLD'; Text: @STSTR_BEHOLD),
    (Name: 'STSTR_BEHOLDX'; Text: @STSTR_BEHOLDX),
    (Name: 'STSTR_CHOPPERS'; Text: @STSTR_CHOPPERS),
    (Name: 'STSTR_CLEV'; Text: @STSTR_CLEV),
    (Name: 'STSTR_WLEV'; Text: @STSTR_WLEV),
    (Name: 'STSTR_MASSACRE'; Text: @STSTR_MASSACRE),
    (Name: 'MSG_MODIFIEDGAME'; Text: @MSG_MODIFIEDGAME),
    (Name: 'MSG_SHAREWARE'; Text: @MSG_SHAREWARE),
    (Name: 'MSG_COMMERCIAL'; Text: @MSG_COMMERCIAL),
    (Name: 'MSG_UNDETERMINED'; Text: @MSG_UNDETERMINED));

// The DEH_AddString calls of the old deh_main that pointed to a variable of d_englsh (base 824b95887)
const
  CEntries: array[0..117] of TLegacyStrifeTexts.TEntry = (
    (Name: 'QUITMSG'; Text: @QUITMSG; Run: 0),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @HUSTR_TALKTOSELF1; Run: 1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @HUSTR_TALKTOSELF2; Run: 1),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @HUSTR_TALKTOSELF3; Run: 1),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @HUSTR_TALKTOSELF4; Run: 1),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @HUSTR_TALKTOSELF5; Run: 1),
    (Name: 'HUSTR_MESSAGESENT'; Text: @HUSTR_MESSAGESENT; Run: 1),
    (Name: 'HUSTR_MSGU'; Text: @HUSTR_MSGU; Run: 1),
    (Name: 'HUSTR_PLAYER1'; Text: @HUSTR_PLAYER1; Run: 1),
    (Name: 'HUSTR_PLAYER2'; Text: @HUSTR_PLAYER2; Run: 1),
    (Name: 'HUSTR_PLAYER3'; Text: @HUSTR_PLAYER3; Run: 1),
    (Name: 'HUSTR_PLAYER4'; Text: @HUSTR_PLAYER4; Run: 1),
    (Name: 'HUSTR_PLAYER5'; Text: @HUSTR_PLAYER5; Run: 1),
    (Name: 'HUSTR_PLAYER6'; Text: @HUSTR_PLAYER6; Run: 1),
    (Name: 'HUSTR_PLAYER7'; Text: @HUSTR_PLAYER7; Run: 1),
    (Name: 'HUSTR_PLAYER8'; Text: @HUSTR_PLAYER8; Run: 1),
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
    (Name: 'STSTR_DQDON'; Text: @STSTR_DQDON; Run: 2),
    (Name: 'STSTR_DQDOFF'; Text: @STSTR_DQDOFF; Run: 2),
    (Name: 'STSTR_KEYSADDED'; Text: @STSTR_KEYSADDED; Run: 2),
    (Name: 'STSTR_KFAADDED'; Text: @STSTR_KFAADDED; Run: 2),
    (Name: 'STSTR_FAADDED'; Text: @STSTR_FAADDED; Run: 2),
    (Name: 'STSTR_NCON'; Text: @STSTR_NCON; Run: 2),
    (Name: 'STSTR_NCOFF'; Text: @STSTR_NCOFF; Run: 2),
    (Name: 'STSTR_BEHOLD'; Text: @STSTR_BEHOLD; Run: 2),
    (Name: 'STSTR_BEHOLDX'; Text: @STSTR_BEHOLDX; Run: 2),
    (Name: 'STSTR_CHOPPERS'; Text: @STSTR_CHOPPERS; Run: 2),
    (Name: 'STSTR_CLEV'; Text: @STSTR_CLEV; Run: 2),
    (Name: 'STSTR_LGON'; Text: @STSTR_LGON; Run: 2),
    (Name: 'STSTR_LGOFF'; Text: @STSTR_LGOFF; Run: 2),
    (Name: 'STSTR_MASSACRE'; Text: @STSTR_MASSACRE; Run: 2),
    (Name: 'MSG_MODIFIEDGAME'; Text: @MSG_MODIFIEDGAME; Run: 2),
    (Name: 'MSG_SHAREWARE'; Text: @MSG_SHAREWARE; Run: 2),
    (Name: 'MSG_COMMERCIAL'; Text: @MSG_COMMERCIAL; Run: 2),
    (Name: 'MSG_UNDETERMINED'; Text: @MSG_UNDETERMINED; Run: 2),
    (Name: 'GOTARMOR'; Text: @GOTARMOR; Run: 2),
    (Name: 'GOTMEGA'; Text: @GOTMEGA; Run: 2),
    (Name: 'GOTHTHBONUS'; Text: @GOTHTHBONUS; Run: 2),
    (Name: 'GOTARMBONUS'; Text: @GOTARMBONUS; Run: 2),
    (Name: 'GOTSTIM'; Text: @GOTSTIM; Run: 2),
    (Name: 'GOTMEDINEED'; Text: @GOTMEDINEED; Run: 2),
    (Name: 'GOTMEDIKIT'; Text: @GOTMEDIKIT; Run: 2),
    (Name: 'GOTSUPER'; Text: @GOTSUPER; Run: 2),
    (Name: 'GOTBLUECARD'; Text: @GOTBLUECARD; Run: 2),
    (Name: 'GOTYELWCARD'; Text: @GOTYELWCARD; Run: 2),
    (Name: 'GOTREDCARD'; Text: @GOTREDCARD; Run: 2),
    (Name: 'GOTBLUESKUL'; Text: @GOTBLUESKUL; Run: 2),
    (Name: 'GOTYELWSKUL'; Text: @GOTYELWSKUL; Run: 2),
    (Name: 'GOTREDSKULL'; Text: @GOTREDSKULL; Run: 2),
    (Name: 'GOTINVUL'; Text: @GOTINVUL; Run: 2),
    (Name: 'GOTBERSERK'; Text: @GOTBERSERK; Run: 2),
    (Name: 'GOTINVIS'; Text: @GOTINVIS; Run: 2),
    (Name: 'GOTSUIT'; Text: @GOTSUIT; Run: 2),
    (Name: 'GOTMAP'; Text: @GOTMAP; Run: 2),
    (Name: 'GOTVISOR'; Text: @GOTVISOR; Run: 2),
    (Name: 'GOTMSPHERE'; Text: @GOTMSPHERE; Run: 2),
    (Name: 'GOTCLIP'; Text: @GOTCLIP; Run: 2),
    (Name: 'GOTCLIPBOX'; Text: @GOTCLIPBOX; Run: 2),
    (Name: 'GOTROCKET'; Text: @GOTROCKET; Run: 2),
    (Name: 'GOTROCKBOX'; Text: @GOTROCKBOX; Run: 2),
    (Name: 'GOTCELL'; Text: @GOTCELL; Run: 2),
    (Name: 'GOTCELLBOX'; Text: @GOTCELLBOX; Run: 2),
    (Name: 'GOTSHELLS'; Text: @GOTSHELLS; Run: 2),
    (Name: 'GOTSHELLBOX'; Text: @GOTSHELLBOX; Run: 2),
    (Name: 'GOTBACKPACK'; Text: @GOTBACKPACK; Run: 2),
    (Name: 'GOTBFG9000'; Text: @GOTBFG9000; Run: 2),
    (Name: 'GOTCHAINGUN'; Text: @GOTCHAINGUN; Run: 2),
    (Name: 'GOTCHAINSAW'; Text: @GOTCHAINSAW; Run: 2),
    (Name: 'GOTLAUNCHER'; Text: @GOTLAUNCHER; Run: 2),
    (Name: 'GOTPLASMA'; Text: @GOTPLASMA; Run: 2),
    (Name: 'GOTSHOTGUN'; Text: @GOTSHOTGUN; Run: 2),
    (Name: 'GOTSHOTGUN2'; Text: @GOTSHOTGUN2; Run: 2),
    (Name: 'MSGSECRETSECTOR'; Text: @MSGSECRETSECTOR; Run: 2),
    (Name: 'DETAILULTRA'; Text: @DETAILULTRA; Run: 2),
    (Name: 'DETAILHI'; Text: @DETAILHI; Run: 2),
    (Name: 'DETAILHIGH'; Text: @DETAILHI; Run: 2),
    (Name: 'DETAILNORM'; Text: @DETAILNORM; Run: 2),
    (Name: 'DETAILNORMAL'; Text: @DETAILNORM; Run: 2),
    (Name: 'DETAILMED'; Text: @DETAILMED; Run: 2),
    (Name: 'DETAILMEDIUM'; Text: @DETAILMED; Run: 2),
    (Name: 'DETAILLO'; Text: @DETAILLOW; Run: 2),
    (Name: 'DETAILLOW'; Text: @DETAILLOW; Run: 2),
    (Name: 'DETAILLOWEST'; Text: @DETAILLOWEST; Run: 2),
    (Name: 'GAMMALVL0'; Text: @GAMMALVL0; Run: 2),
    (Name: 'GAMMALVL1'; Text: @GAMMALVL1; Run: 2),
    (Name: 'GAMMALVL2'; Text: @GAMMALVL2; Run: 2),
    (Name: 'GAMMALVL3'; Text: @GAMMALVL3; Run: 2),
    (Name: 'GAMMALVL4'; Text: @GAMMALVL4; Run: 2),
    (Name: 'EMPTYSTRING'; Text: @EMPTYSTRING; Run: 2),
    (Name: 'D_DEVSTR'; Text: @D_DEVSTR; Run: 2),
    (Name: 'D_CDROM'; Text: @D_CDROM; Run: 2),
    (Name: 'PRESSKEY'; Text: @PRESSKEY; Run: 2),
    (Name: 'PRESSYN'; Text: @PRESSYN; Run: 2),
    (Name: 'LOADNET'; Text: @LOADNET; Run: 2),
    (Name: 'QLOADNET'; Text: @QLOADNET; Run: 2),
    (Name: 'QSAVESPOT'; Text: @QSAVESPOT; Run: 2),
    (Name: 'SAVEDEAD'; Text: @SAVEDEAD; Run: 2),
    (Name: 'QSPROMPT'; Text: @QSPROMPT; Run: 2),
    (Name: 'QLPROMPT'; Text: @QLPROMPT; Run: 2),
    (Name: 'SNEWGAME'; Text: @SNEWGAME; Run: 2),
    (Name: 'SNIGHTMARE'; Text: @SNIGHTMARE; Run: 2),
    (Name: 'MSGOFF'; Text: @MSGOFF; Run: 2),
    (Name: 'MSGON'; Text: @MSGON; Run: 2),
    (Name: 'NETEND'; Text: @NETEND; Run: 2),
    (Name: 'SENDGAME'; Text: @SENDGAME; Run: 2),
    (Name: 'DOSY'; Text: @DOSY; Run: 2),
    (Name: 'PD_ANY'; Text: @PD_ANY; Run: 2),
    (Name: 'PD_ALL6'; Text: @PD_ALL6; Run: 2),
    (Name: 'GGSAVED'; Text: @GGSAVED; Run: 2));

class function TLegacyStrifeTexts.Variables: TArray<TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CVariables));
  for LIndex := Low(CVariables) to High(CVariables) do
    Result[LIndex] := CVariables[LIndex];
end;

class function TLegacyStrifeTexts.Entries: TArray<TEntry>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CEntries));
  for LIndex := Low(CEntries) to High(CEntries) do
    Result[LIndex] := CEntries[LIndex];
end;

// loselose of the old deh_main: the sum of the characters wraps in a byte on purpose
{$Q-}
{$R-}
class function TLegacyStrifeTexts.Hash(const AText: string): Byte;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 1 to Length(AText) do
    Result := Result + Ord(AText[LIndex]);
end;

class function TLegacyStrifeTexts.Original(const AText: string): TOriginal;
begin
  // as deh_strings._array[...].original := ShortString(pstr^): a text longer than 255 characters is cut
  Result := ShortString(AText);
end;

end.
