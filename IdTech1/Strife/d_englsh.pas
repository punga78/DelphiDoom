//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Printed strings for translation.
//  English language support (default).
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit d_englsh;

{$I Doom32.inc}

interface

//
//  Printed strings for translation
//

const
//
//  HU_stuff.C
//
  HUSTR_1 = 'AREA  1: sanctuary';
  HUSTR_2 = 'AREA  2: town';
  HUSTR_3 = 'AREA  3: front base';
  HUSTR_4 = 'AREA  4: power station';
  HUSTR_5 = 'AREA  5: prison';
  HUSTR_6 = 'AREA  6: sewers';
  HUSTR_7 = 'AREA  7: castle';
  HUSTR_8 = 'AREA  8: Audience Chamber';
  HUSTR_9 = 'AREA  9: Castle: Programmer''s Keep';

  HUSTR_10 = 'AREA 10: New Front Base';
  HUSTR_11 = 'AREA 11: Borderlands';
  HUSTR_12 = 'AREA 12: the temple of the oracle';
  HUSTR_13 = 'AREA 13: Catacombs';
  HUSTR_14 = 'AREA 14: mines';
  HUSTR_15 = 'AREA 15: Fortress: Administration';
  HUSTR_16 = 'AREA 16: Fortress: Bishop''s Tower';
  HUSTR_17 = 'AREA 17: Fortress: The Bailey';
  HUSTR_18 = 'AREA 18: Fortress: Stores';
  HUSTR_19 = 'AREA 19: Fortress: Security Complex';

  HUSTR_20 = 'AREA 20: Factory: Receiving';
  HUSTR_21 = 'AREA 21: Factory: Manufacturing';
  HUSTR_22 = 'AREA 22: Factory: Forge';
  HUSTR_23 = 'AREA 23: Order Commons';
  HUSTR_24 = 'AREA 24: Factory: Conversion Chapel';
  HUSTR_25 = 'AREA 25: Catacombs: Ruined Temple';
  HUSTR_26 = 'AREA 26: proving grounds';
  HUSTR_27 = 'AREA 27: The Lab';
  HUSTR_28 = 'AREA 28: Alien Ship';
  HUSTR_29 = 'AREA 29: Entity''s Lair';

  HUSTR_30 = 'AREA 30: Abandoned Front Base';
  HUSTR_31 = 'AREA 31: Training Facility';

  HUSTR_32 = 'AREA  1: Sanctuary';
  HUSTR_33 = 'AREA  2: Town';
  HUSTR_34 = 'AREA  3: Movement Base';

  HUSTR_CHATMACRO1 = 'Fucker!';
  HUSTR_CHATMACRO2 = '--SPLAT-- Instant wall art.';
  HUSTR_CHATMACRO3 = 'That had to hurt!';
  HUSTR_CHATMACRO4 = 'Smackings!';
  HUSTR_CHATMACRO5 = 'Gib-O-Matic baby.';
  HUSTR_CHATMACRO6 = 'Burn!  Yah! Yah!';
  HUSTR_CHATMACRO7 = 'Buh-Bye!';
  HUSTR_CHATMACRO8 = 'Sizzle chest!';
  HUSTR_CHATMACRO9 = 'That sucked!';
  HUSTR_CHATMACRO0 = 'Mommy?';

type
  /// <summary>
  ///   The texts of Strife that a DEHACKED/BEX patch can change by name (issue #278): the old variables of this unit,
  ///   with the same names and the same default values; the readers write TStrifeTexts.GOTARMOR
  /// </summary>
  /// <remarks>
  ///   The texts are typed constants made writable ({$WRITEABLECONST ON}) of the class, not class vars: a class var has
  ///   no initializer, so a class constructor should assign the values at the start; a writable typed constant keeps
  ///   the value in the initialized data with no code, as the old initialized variables did (same section, same order,
  ///   same pointer to the literal). They stay string as before: every default is ASCII and deh_main writes them
  ///   through a PString. The DEH name of a text is in a table (EntryCount, Entry) compiled with typed addresses, so
  ///   an entry that does not point to a string does not compile; TryCheckEntries checks the names at the start.
  ///   deh_main registers the entries with DEH_AddString as before, so the original text (deh_string_t.original) and
  ///   the hash that DEH_GetString searches are computed from the same values at the same moment.
  ///   HUSTR_KEYGREEN, HUSTR_KEYINDIGO, HUSTR_KEYBROWN, HUSTR_KEYRED and STSTR_WLEV are not in the table, as before.
  /// </remarks>
  TStrifeTexts = class sealed
  public
    type
{$SCOPEDENUMS ON}
      /// <summary>
      ///   Where the entries stand in the table of the strings of deh_main, between its other entries: the order of
      ///   that table decides which entry a [Text] replacement changes first and which entry DEH_GetString finds first
      /// </summary>
      TGroup = (
        // QUITMSG: after the chat macros, before ENDMSG
        QuitMessage,
        // HUSTR_TALKTOSELF1 .. HUSTR_PLAYER8: before key_multi_msgplayer of hu_stuff
        HudMessages,
        // AMSTR_FOLLOWON .. GGSAVED: before SAVEGAMENAME
        GameMessages);
{$SCOPEDENUMS OFF}

      /// <summary>A DEH name and the text it changes</summary>
      TEntry = record
        Name: string;
        Text: PString;
        Group: TGroup;
      end;

  public
{$WRITEABLECONST ON}
    const
      //
      // D_Main.C
      //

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
      //jff 02/05/98 Create messages specific to card and skull keys
      PD_ANY: string = 'Any key will open this door';
      PD_ALL6: string = 'You need all keys to open this door';

      //
      // G_game.C
      //
      GGSAVED: string = 'game saved.';

      HUSTR_PLAYER1: string = '1: ';
      HUSTR_PLAYER2: string = '2: ';
      HUSTR_PLAYER3: string = '3: ';
      HUSTR_PLAYER4: string = '4: ';
      HUSTR_PLAYER5: string = '5: ';
      HUSTR_PLAYER6: string = '6: ';
      HUSTR_PLAYER7: string = '7: ';
      HUSTR_PLAYER8: string = '8: ';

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
{$WRITEABLECONST OFF}

  public
    /// <summary>Number of the entries of the table of the DEH names</summary>
    class function EntryCount: Integer; static;
    /// <summary>
    ///   The entry AIndex (0 .. EntryCount - 1) of the table of the DEH names, in the order of deh_main
    /// </summary>
    class function Entry(AIndex: Integer): TEntry; static;
    /// <summary>
    ///   Checks the table of the DEH names: every name is not empty, fits in the 24 characters of deh_string_t, has
    ///   only upper case letters, digits and '_' (the keys of a patch are compared as they are) and is given once,
    ///   every entry points to a text. False with the reason in AMessage
    /// </summary>
    class function TryCheckEntries(out AMessage: string): Boolean; static;
  end;

implementation

const
  // the length of deh_string_t.name in deh_main
  CMaxNameLength = 24;

  SEmptyName = 'empty DEH name of a text';
  SLongName = 'DEH name of a text longer than 24 characters: ';
  SBadName = 'DEH name of a text with a character that is not A..Z, 0..9 or _: ';
  SDuplicateName = 'DEH name of a text given twice: ';
  SNoText = 'DEH name without a text: ';

// The DEH names of the texts in the order of the old DEH_AddString calls of deh_main (same names, same aliases):
// with typed addresses an entry that does not point to a string does not compile.
{$TYPEDADDRESS ON}
const
  CEntries: array[0..117] of TStrifeTexts.TEntry = (
    (Name: 'QUITMSG'; Text: @TStrifeTexts.QUITMSG; Group: TStrifeTexts.TGroup.QuitMessage),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @TStrifeTexts.HUSTR_TALKTOSELF1; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @TStrifeTexts.HUSTR_TALKTOSELF2; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @TStrifeTexts.HUSTR_TALKTOSELF3; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @TStrifeTexts.HUSTR_TALKTOSELF4; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @TStrifeTexts.HUSTR_TALKTOSELF5; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_MESSAGESENT'; Text: @TStrifeTexts.HUSTR_MESSAGESENT; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_MSGU'; Text: @TStrifeTexts.HUSTR_MSGU; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLAYER1'; Text: @TStrifeTexts.HUSTR_PLAYER1; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLAYER2'; Text: @TStrifeTexts.HUSTR_PLAYER2; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLAYER3'; Text: @TStrifeTexts.HUSTR_PLAYER3; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLAYER4'; Text: @TStrifeTexts.HUSTR_PLAYER4; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLAYER5'; Text: @TStrifeTexts.HUSTR_PLAYER5; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLAYER6'; Text: @TStrifeTexts.HUSTR_PLAYER6; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLAYER7'; Text: @TStrifeTexts.HUSTR_PLAYER7; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLAYER8'; Text: @TStrifeTexts.HUSTR_PLAYER8; Group: TStrifeTexts.TGroup.HudMessages),
    (Name: 'AMSTR_FOLLOWON'; Text: @TStrifeTexts.AMSTR_FOLLOWON; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @TStrifeTexts.AMSTR_FOLLOWOFF; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'AMSTR_GRIDON'; Text: @TStrifeTexts.AMSTR_GRIDON; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'AMSTR_GRIDOFF'; Text: @TStrifeTexts.AMSTR_GRIDOFF; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'AMSTR_ROTATEON'; Text: @TStrifeTexts.AMSTR_ROTATEON; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'AMSTR_ROTATEOFF'; Text: @TStrifeTexts.AMSTR_ROTATEOFF; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @TStrifeTexts.AMSTR_MARKEDSPOT; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @TStrifeTexts.AMSTR_MARKSCLEARED; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_MUS'; Text: @TStrifeTexts.STSTR_MUS; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_NOMUS'; Text: @TStrifeTexts.STSTR_NOMUS; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_DQDON'; Text: @TStrifeTexts.STSTR_DQDON; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_DQDOFF'; Text: @TStrifeTexts.STSTR_DQDOFF; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_KEYSADDED'; Text: @TStrifeTexts.STSTR_KEYSADDED; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_KFAADDED'; Text: @TStrifeTexts.STSTR_KFAADDED; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_FAADDED'; Text: @TStrifeTexts.STSTR_FAADDED; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_NCON'; Text: @TStrifeTexts.STSTR_NCON; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_NCOFF'; Text: @TStrifeTexts.STSTR_NCOFF; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_BEHOLD'; Text: @TStrifeTexts.STSTR_BEHOLD; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_BEHOLDX'; Text: @TStrifeTexts.STSTR_BEHOLDX; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_CHOPPERS'; Text: @TStrifeTexts.STSTR_CHOPPERS; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_CLEV'; Text: @TStrifeTexts.STSTR_CLEV; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_LGON'; Text: @TStrifeTexts.STSTR_LGON; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_LGOFF'; Text: @TStrifeTexts.STSTR_LGOFF; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'STSTR_MASSACRE'; Text: @TStrifeTexts.STSTR_MASSACRE; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'MSG_MODIFIEDGAME'; Text: @TStrifeTexts.MSG_MODIFIEDGAME; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'MSG_SHAREWARE'; Text: @TStrifeTexts.MSG_SHAREWARE; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'MSG_COMMERCIAL'; Text: @TStrifeTexts.MSG_COMMERCIAL; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'MSG_UNDETERMINED'; Text: @TStrifeTexts.MSG_UNDETERMINED; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTARMOR'; Text: @TStrifeTexts.GOTARMOR; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTMEGA'; Text: @TStrifeTexts.GOTMEGA; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTHTHBONUS'; Text: @TStrifeTexts.GOTHTHBONUS; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTARMBONUS'; Text: @TStrifeTexts.GOTARMBONUS; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTSTIM'; Text: @TStrifeTexts.GOTSTIM; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTMEDINEED'; Text: @TStrifeTexts.GOTMEDINEED; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTMEDIKIT'; Text: @TStrifeTexts.GOTMEDIKIT; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTSUPER'; Text: @TStrifeTexts.GOTSUPER; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTBLUECARD'; Text: @TStrifeTexts.GOTBLUECARD; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTYELWCARD'; Text: @TStrifeTexts.GOTYELWCARD; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTREDCARD'; Text: @TStrifeTexts.GOTREDCARD; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTBLUESKUL'; Text: @TStrifeTexts.GOTBLUESKUL; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTYELWSKUL'; Text: @TStrifeTexts.GOTYELWSKUL; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTREDSKULL'; Text: @TStrifeTexts.GOTREDSKULL; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTINVUL'; Text: @TStrifeTexts.GOTINVUL; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTBERSERK'; Text: @TStrifeTexts.GOTBERSERK; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTINVIS'; Text: @TStrifeTexts.GOTINVIS; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTSUIT'; Text: @TStrifeTexts.GOTSUIT; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTMAP'; Text: @TStrifeTexts.GOTMAP; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTVISOR'; Text: @TStrifeTexts.GOTVISOR; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTMSPHERE'; Text: @TStrifeTexts.GOTMSPHERE; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTCLIP'; Text: @TStrifeTexts.GOTCLIP; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTCLIPBOX'; Text: @TStrifeTexts.GOTCLIPBOX; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTROCKET'; Text: @TStrifeTexts.GOTROCKET; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTROCKBOX'; Text: @TStrifeTexts.GOTROCKBOX; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTCELL'; Text: @TStrifeTexts.GOTCELL; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTCELLBOX'; Text: @TStrifeTexts.GOTCELLBOX; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTSHELLS'; Text: @TStrifeTexts.GOTSHELLS; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTSHELLBOX'; Text: @TStrifeTexts.GOTSHELLBOX; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTBACKPACK'; Text: @TStrifeTexts.GOTBACKPACK; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTBFG9000'; Text: @TStrifeTexts.GOTBFG9000; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTCHAINGUN'; Text: @TStrifeTexts.GOTCHAINGUN; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTCHAINSAW'; Text: @TStrifeTexts.GOTCHAINSAW; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTLAUNCHER'; Text: @TStrifeTexts.GOTLAUNCHER; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTPLASMA'; Text: @TStrifeTexts.GOTPLASMA; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTSHOTGUN'; Text: @TStrifeTexts.GOTSHOTGUN; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GOTSHOTGUN2'; Text: @TStrifeTexts.GOTSHOTGUN2; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'MSGSECRETSECTOR'; Text: @TStrifeTexts.MSGSECRETSECTOR; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILULTRA'; Text: @TStrifeTexts.DETAILULTRA; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILHI'; Text: @TStrifeTexts.DETAILHI; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILHIGH'; Text: @TStrifeTexts.DETAILHI; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILNORM'; Text: @TStrifeTexts.DETAILNORM; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILNORMAL'; Text: @TStrifeTexts.DETAILNORM; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILMED'; Text: @TStrifeTexts.DETAILMED; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILMEDIUM'; Text: @TStrifeTexts.DETAILMED; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILLO'; Text: @TStrifeTexts.DETAILLOW; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILLOW'; Text: @TStrifeTexts.DETAILLOW; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DETAILLOWEST'; Text: @TStrifeTexts.DETAILLOWEST; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL0'; Text: @TStrifeTexts.GAMMALVL0; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL1'; Text: @TStrifeTexts.GAMMALVL1; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL2'; Text: @TStrifeTexts.GAMMALVL2; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL3'; Text: @TStrifeTexts.GAMMALVL3; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL4'; Text: @TStrifeTexts.GAMMALVL4; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'EMPTYSTRING'; Text: @TStrifeTexts.EMPTYSTRING; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'D_DEVSTR'; Text: @TStrifeTexts.D_DEVSTR; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'D_CDROM'; Text: @TStrifeTexts.D_CDROM; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'PRESSKEY'; Text: @TStrifeTexts.PRESSKEY; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'PRESSYN'; Text: @TStrifeTexts.PRESSYN; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'LOADNET'; Text: @TStrifeTexts.LOADNET; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'QLOADNET'; Text: @TStrifeTexts.QLOADNET; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'QSAVESPOT'; Text: @TStrifeTexts.QSAVESPOT; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'SAVEDEAD'; Text: @TStrifeTexts.SAVEDEAD; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'QSPROMPT'; Text: @TStrifeTexts.QSPROMPT; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'QLPROMPT'; Text: @TStrifeTexts.QLPROMPT; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'SNEWGAME'; Text: @TStrifeTexts.SNEWGAME; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'SNIGHTMARE'; Text: @TStrifeTexts.SNIGHTMARE; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'MSGOFF'; Text: @TStrifeTexts.MSGOFF; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'MSGON'; Text: @TStrifeTexts.MSGON; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'NETEND'; Text: @TStrifeTexts.NETEND; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'SENDGAME'; Text: @TStrifeTexts.SENDGAME; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'DOSY'; Text: @TStrifeTexts.DOSY; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'PD_ANY'; Text: @TStrifeTexts.PD_ANY; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'PD_ALL6'; Text: @TStrifeTexts.PD_ALL6; Group: TStrifeTexts.TGroup.GameMessages),
    (Name: 'GGSAVED'; Text: @TStrifeTexts.GGSAVED; Group: TStrifeTexts.TGroup.GameMessages));
{$TYPEDADDRESS OFF}

class function TStrifeTexts.EntryCount: Integer;
begin
  Result := Length(CEntries);
end;

class function TStrifeTexts.Entry(AIndex: Integer): TEntry;
begin
  Result := CEntries[AIndex];
end;

class function TStrifeTexts.TryCheckEntries(out AMessage: string): Boolean;
var
  LIndex: Integer;
  LOther: Integer;
  LPosition: Integer;
  LName: string;
begin
  AMessage := '';
  for LIndex := Low(CEntries) to High(CEntries) do
  begin
    LName := CEntries[LIndex].Name;
    if LName = '' then
    begin
      AMessage := SEmptyName;
      Exit(False);
    end;
    if Length(LName) > CMaxNameLength then
    begin
      AMessage := SLongName + LName;
      Exit(False);
    end;
    for LPosition := 1 to Length(LName) do
      // no SysUtils (CharInSet) here: the unit has no uses, so it does not change the order of initialization
      if not (((LName[LPosition] >= 'A') and (LName[LPosition] <= 'Z')) or
        ((LName[LPosition] >= '0') and (LName[LPosition] <= '9')) or (LName[LPosition] = '_')) then
      begin
        AMessage := SBadName + LName;
        Exit(False);
      end;
    if not Assigned(CEntries[LIndex].Text) then
    begin
      AMessage := SNoText + LName;
      Exit(False);
    end;
    for LOther := Low(CEntries) to LIndex - 1 do
      if CEntries[LOther].Name = LName then
      begin
        AMessage := SDuplicateName + LName;
        Exit(False);
      end;
  end;
  Result := True;
end;

end.
