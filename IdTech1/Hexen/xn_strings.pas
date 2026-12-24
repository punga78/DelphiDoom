//------------------------------------------------------------------------------
//
//  DelphiHexen is a source port of the game Hexen and it is
//  based on original Linux Doom as published by "id Software", on
//  Hexen source as published by "Raven" software and DelphiDoom
//  as published by Jim Valavanis.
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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  HEXEN strings, by language.
//
// DESCRIPTION:
// Globally defined strings.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit xn_strings;

{$I Doom32.inc}

interface

uses
  doomdef;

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

type
  /// <summary>
  ///   The texts of Hexen that a DEHACKED/BEX patch can change by name (issue #278): the old variables and writable
  ///   typed constants of this unit, with the same names and the same default values; the readers write
  ///   THexenTexts.TXT_CHEATGODON
  /// </summary>
  /// <remarks>
  ///   The texts are typed constants made writable ({$WRITEABLECONST ON}) of the class, not class vars: a class var has
  ///   no initializer, so a class constructor should assign the values at the start; a writable typed constant keeps
  ///   the value in the initialized data with no code, as the old initialized variables and typed constants did (same
  ///   section, same order, same pointer to the literal), and the initialization of this unit copies them into the
  ///   arrays below as before. They stay string as before: every default is ASCII and deh_main writes them through a
  ///   PString. The DEH name of a text is in a table (EntryCount, Entry) compiled with typed addresses, so an entry
  ///   that does not point to a string does not compile; TryCheckEntries checks the names at the start.
  ///   Not in the table, as before: TXT_KEY_* and the artifacts but TXT_ARTIALL and TXT_ARTIALLPUZZLE (their DEH
  ///   names TXT_GOTKEY_n and TXT_ARTI* point to the copies in TGameDefState.TextKeyMessages and artifactMessages,
  ///   registered by deh_main), TXT_MANA_*, TXT_ARMOR*, TXT_USEPUZZLEFAILED, HUSTR_KEY* (their DEH
  ///   names change destination_keys of hu_stuff) and STSTR_WLEV. TXT_WEAPON_F4/C4/M4 and the three pieces are in
  ///   the table with their own names,
  ///   and their copies have the names FOURTHWEAPONTEXT_n and WEAPONPIECETEXT_n: the game reads only the copies, so
  ///   a [STRINGS] replacement of TXT_WEAPON_F4 changes a text nobody reads after the start, and a [Text]
  ///   replacement changes the copy, registered first (old behaviour, kept).
  /// </remarks>
  THexenTexts = class sealed
  public
    type
{$SCOPEDENUMS ON}
      /// <summary>
      ///   Where the entries stand in the table of the strings of deh_main, between its other entries: the order of
      ///   that table decides which entry a [Text] replacement changes first
      /// </summary>
      TGroup = (
        // QUITMSG: after the chat macros, before STARTUP<n> (startmsg)
        QuitMessage,
        // HUSTR_TALKTOSELF1 .. HUSTR_PLRRED: before HUSTR_KEYGREEN (destination_keys of hu_stuff)
        HudMessages,
        // AMSTR_FOLLOWON .. STSTR_LGOFF: before TXT_GOTKEY_<n> (TextKeyMessages)
        AutomapMessages,
        // TXT_ARTIALL .. GACCESSDENIEDDEMO: after the artifacts (artifactMessages), before SAVEGAMENAME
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
      SENDGAME: string =
        'are you sure you want to end the game?' + #13#10;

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
      GGSAVED: string = 'game saved.';
      GACCESSDENIEDDEMO: string = 'access denied -- demo';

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

      /// <summary>The start-up messages: empty, DEH gives them by the names STARTUP&lt;n&gt;</summary>
      startmsg: array[0..NUM_STARTUPMESSAGES - 1] of string = ('', '', '', '', '');
{$WRITEABLECONST OFF}

  public
    // The copies of the texts that the game reads and DEH changes by the names TXT_ARTI*, FOURTHWEAPONTEXT_<n> and
    // WEAPONPIECETEXT_<n> (deh_main points to these elements, not to the texts above): they are filled by the
    // initialization of this unit, as before issue #278. The copies of the keys are
    // TGameDefState.TextKeyMessages of doomdef
    class var
      fourthWeaponText: array[0..2] of string;
      weaponPieceText: array[0..2] of string;
      artifactMessages: array[0..Ord(NUMARTIFACTS) - 1] of string;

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
  CEntries: array[0..115] of THexenTexts.TEntry = (
    (Name: 'QUITMSG'; Text: @THexenTexts.QUITMSG; Group: THexenTexts.TGroup.QuitMessage),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @THexenTexts.HUSTR_TALKTOSELF1; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @THexenTexts.HUSTR_TALKTOSELF2; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @THexenTexts.HUSTR_TALKTOSELF3; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @THexenTexts.HUSTR_TALKTOSELF4; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @THexenTexts.HUSTR_TALKTOSELF5; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_MESSAGESENT'; Text: @THexenTexts.HUSTR_MESSAGESENT; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_MSGU'; Text: @THexenTexts.HUSTR_MSGU; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLRGREEN'; Text: @THexenTexts.HUSTR_PLRGREEN; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLRINDIGO'; Text: @THexenTexts.HUSTR_PLRINDIGO; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLRBROWN'; Text: @THexenTexts.HUSTR_PLRBROWN; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'HUSTR_PLRRED'; Text: @THexenTexts.HUSTR_PLRRED; Group: THexenTexts.TGroup.HudMessages),
    (Name: 'AMSTR_FOLLOWON'; Text: @THexenTexts.AMSTR_FOLLOWON; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @THexenTexts.AMSTR_FOLLOWOFF; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'AMSTR_GRIDON'; Text: @THexenTexts.AMSTR_GRIDON; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'AMSTR_GRIDOFF'; Text: @THexenTexts.AMSTR_GRIDOFF; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'AMSTR_ROTATEON'; Text: @THexenTexts.AMSTR_ROTATEON; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'AMSTR_ROTATEOFF'; Text: @THexenTexts.AMSTR_ROTATEOFF; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @THexenTexts.AMSTR_MARKEDSPOT; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @THexenTexts.AMSTR_MARKSCLEARED; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_MUS'; Text: @THexenTexts.STSTR_MUS; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_NOMUS'; Text: @THexenTexts.STSTR_NOMUS; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_KFAADDED'; Text: @THexenTexts.STSTR_KFAADDED; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_NCON'; Text: @THexenTexts.STSTR_NCON; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_NCOFF'; Text: @THexenTexts.STSTR_NCOFF; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_CHOPPERS'; Text: @THexenTexts.STSTR_CHOPPERS; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_CLEV'; Text: @THexenTexts.STSTR_CLEV; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_LGON'; Text: @THexenTexts.STSTR_LGON; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'STSTR_LGOFF'; Text: @THexenTexts.STSTR_LGOFF; Group: THexenTexts.TGroup.AutomapMessages),
    (Name: 'TXT_ARTIALL'; Text: @THexenTexts.TXT_ARTIALL; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_ARTIALLPUZZLE'; Text: @THexenTexts.TXT_ARTIALLPUZZLE; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_ITEMHEALTH'; Text: @THexenTexts.TXT_ITEMHEALTH; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_ITEMBAGOFHOLDING'; Text: @THexenTexts.TXT_ITEMBAGOFHOLDING; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_ITEMSHIELD1'; Text: @THexenTexts.TXT_ITEMSHIELD1; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_ITEMSHIELD2'; Text: @THexenTexts.TXT_ITEMSHIELD2; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_ITEMSUPERMAP'; Text: @THexenTexts.TXT_ITEMSUPERMAP; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_F2'; Text: @THexenTexts.TXT_WEAPON_F2; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_F3'; Text: @THexenTexts.TXT_WEAPON_F3; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_F4'; Text: @THexenTexts.TXT_WEAPON_F4; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_C2'; Text: @THexenTexts.TXT_WEAPON_C2; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_C3'; Text: @THexenTexts.TXT_WEAPON_C3; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_C4'; Text: @THexenTexts.TXT_WEAPON_C4; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_M2'; Text: @THexenTexts.TXT_WEAPON_M2; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_M3'; Text: @THexenTexts.TXT_WEAPON_M3; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WEAPON_M4'; Text: @THexenTexts.TXT_WEAPON_M4; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_QUIETUS_PIECE'; Text: @THexenTexts.TXT_QUIETUS_PIECE; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_WRAITHVERGE_PIECE'; Text: @THexenTexts.TXT_WRAITHVERGE_PIECE; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_BLOODSCOURGE_PIECE'; Text: @THexenTexts.TXT_BLOODSCOURGE_PIECE; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATGODON'; Text: @THexenTexts.TXT_CHEATGODON; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATGODOFF'; Text: @THexenTexts.TXT_CHEATGODOFF; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATNOCLIPON'; Text: @THexenTexts.TXT_CHEATNOCLIPON; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATNOCLIPOFF'; Text: @THexenTexts.TXT_CHEATNOCLIPOFF; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATWEAPONS'; Text: @THexenTexts.TXT_CHEATWEAPONS; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATFLIGHTON'; Text: @THexenTexts.TXT_CHEATFLIGHTON; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATFLIGHTOFF'; Text: @THexenTexts.TXT_CHEATFLIGHTOFF; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATPOWERON'; Text: @THexenTexts.TXT_CHEATPOWERON; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATPOWEROFF'; Text: @THexenTexts.TXT_CHEATPOWEROFF; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATHEALTH'; Text: @THexenTexts.TXT_CHEATHEALTH; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATKEYS'; Text: @THexenTexts.TXT_CHEATKEYS; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATSOUNDON'; Text: @THexenTexts.TXT_CHEATSOUNDON; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATSOUNDOFF'; Text: @THexenTexts.TXT_CHEATSOUNDOFF; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATTICKERON'; Text: @THexenTexts.TXT_CHEATTICKERON; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATTICKEROFF'; Text: @THexenTexts.TXT_CHEATTICKEROFF; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATARTIFACTS1'; Text: @THexenTexts.TXT_CHEATARTIFACTS1; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATARTIFACTS2'; Text: @THexenTexts.TXT_CHEATARTIFACTS2; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATARTIFACTS3'; Text: @THexenTexts.TXT_CHEATARTIFACTS3; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATARTIFACTSFAIL'; Text: @THexenTexts.TXT_CHEATARTIFACTSFAIL; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATWARP'; Text: @THexenTexts.TXT_CHEATWARP; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATSCREENSHOT'; Text: @THexenTexts.TXT_CHEATSCREENSHOT; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATCHICKENON'; Text: @THexenTexts.TXT_CHEATCHICKENON; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATCHICKENOFF'; Text: @THexenTexts.TXT_CHEATCHICKENOFF; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATMASSACRE'; Text: @THexenTexts.TXT_CHEATMASSACRE; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATIDDQD'; Text: @THexenTexts.TXT_CHEATIDDQD; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATIDKFA'; Text: @THexenTexts.TXT_CHEATIDKFA; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'TXT_CHEATPIG'; Text: @THexenTexts.TXT_CHEATPIG; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'MSG_MODIFIEDGAME'; Text: @THexenTexts.MSG_MODIFIEDGAME; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'MSG_HEXDD'; Text: @THexenTexts.MSG_HEXDD; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'MSG_SHAREWARE'; Text: @THexenTexts.MSG_SHAREWARE; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'MSG_COMMERCIAL'; Text: @THexenTexts.MSG_COMMERCIAL; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'MSG_UNDETERMINED'; Text: @THexenTexts.MSG_UNDETERMINED; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'MSGSECRETSECTOR'; Text: @THexenTexts.MSGSECRETSECTOR; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILULTRA'; Text: @THexenTexts.DETAILULTRA; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILHI'; Text: @THexenTexts.DETAILHI; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILHIGH'; Text: @THexenTexts.DETAILHI; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILNORM'; Text: @THexenTexts.DETAILNORM; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILNORMAL'; Text: @THexenTexts.DETAILNORM; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILMED'; Text: @THexenTexts.DETAILMED; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILMEDIUM'; Text: @THexenTexts.DETAILMED; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILLO'; Text: @THexenTexts.DETAILLOW; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILLOW'; Text: @THexenTexts.DETAILLOW; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DETAILLOWEST'; Text: @THexenTexts.DETAILLOWEST; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL0'; Text: @THexenTexts.GAMMALVL0; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL1'; Text: @THexenTexts.GAMMALVL1; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL2'; Text: @THexenTexts.GAMMALVL2; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL3'; Text: @THexenTexts.GAMMALVL3; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'GAMMALVL4'; Text: @THexenTexts.GAMMALVL4; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'EMPTYSTRING'; Text: @THexenTexts.EMPTYSTRING; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'D_DEVSTR'; Text: @THexenTexts.D_DEVSTR; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'D_CDROM'; Text: @THexenTexts.D_CDROM; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'PRESSKEY'; Text: @THexenTexts.PRESSKEY; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'PRESSYN'; Text: @THexenTexts.PRESSYN; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'LOADNET'; Text: @THexenTexts.LOADNET; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'QLOADNET'; Text: @THexenTexts.QLOADNET; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'QSAVESPOT'; Text: @THexenTexts.QSAVESPOT; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'SAVEDEAD'; Text: @THexenTexts.SAVEDEAD; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'QSPROMPT'; Text: @THexenTexts.QSPROMPT; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'QLPROMPT'; Text: @THexenTexts.QLPROMPT; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'SNEWGAME'; Text: @THexenTexts.SNEWGAME; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'SNIGHTMARE'; Text: @THexenTexts.SNIGHTMARE; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'MSGOFF'; Text: @THexenTexts.MSGOFF; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'MSGON'; Text: @THexenTexts.MSGON; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'NETEND'; Text: @THexenTexts.NETEND; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'SENDGAME'; Text: @THexenTexts.SENDGAME; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'DOSY'; Text: @THexenTexts.DOSY; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'GGSAVED'; Text: @THexenTexts.GGSAVED; Group: THexenTexts.TGroup.GameMessages),
    (Name: 'GACCESSDENIEDDEMO'; Text: @THexenTexts.GACCESSDENIEDDEMO; Group: THexenTexts.TGroup.GameMessages));
{$TYPEDADDRESS OFF}

class function THexenTexts.EntryCount: Integer;
begin
  Result := Length(CEntries);
end;

class function THexenTexts.Entry(AIndex: Integer): TEntry;
begin
  Result := CEntries[AIndex];
end;

class function THexenTexts.TryCheckEntries(out AMessage: string): Boolean;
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
      // no SysUtils (CharInSet) here: a new unit in the uses would change the order of initialization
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

initialization

  TGameDefState.TextKeyMessages[0] := THexenTexts.TXT_KEY_STEEL;
  TGameDefState.TextKeyMessages[1] := THexenTexts.TXT_KEY_CAVE;
  TGameDefState.TextKeyMessages[2] := THexenTexts.TXT_KEY_AXE;
  TGameDefState.TextKeyMessages[3] := THexenTexts.TXT_KEY_FIRE;
  TGameDefState.TextKeyMessages[4] := THexenTexts.TXT_KEY_EMERALD;
  TGameDefState.TextKeyMessages[5] := THexenTexts.TXT_KEY_DUNGEON;
  TGameDefState.TextKeyMessages[6] := THexenTexts.TXT_KEY_SILVER;
  TGameDefState.TextKeyMessages[7] := THexenTexts.TXT_KEY_RUSTED;
  TGameDefState.TextKeyMessages[8] := THexenTexts.TXT_KEY_HORN;
  TGameDefState.TextKeyMessages[9] := THexenTexts.TXT_KEY_SWAMP;
  TGameDefState.TextKeyMessages[10] := THexenTexts.TXT_KEY_CASTLE;

  THexenTexts.fourthWeaponText[0] := THexenTexts.TXT_WEAPON_F4;
  THexenTexts.fourthWeaponText[1] := THexenTexts.TXT_WEAPON_C4;
  THexenTexts.fourthWeaponText[2] := THexenTexts.TXT_WEAPON_M4;

  THexenTexts.weaponPieceText[0] := THexenTexts.TXT_QUIETUS_PIECE;
  THexenTexts.weaponPieceText[1] := THexenTexts.TXT_WRAITHVERGE_PIECE;
  THexenTexts.weaponPieceText[2] := THexenTexts.TXT_BLOODSCOURGE_PIECE;

  THexenTexts.artifactMessages[0] := '';
  THexenTexts.artifactMessages[1] := THexenTexts.TXT_ARTIINVULNERABILITY;
  THexenTexts.artifactMessages[2] := THexenTexts.TXT_ARTIHEALTH;
  THexenTexts.artifactMessages[3] := THexenTexts.TXT_ARTISUPERHEALTH;
  THexenTexts.artifactMessages[4] := THexenTexts.TXT_ARTIHEALINGRADIUS;
  THexenTexts.artifactMessages[5] := THexenTexts.TXT_ARTISUMMON;
  THexenTexts.artifactMessages[6] := THexenTexts.TXT_ARTITORCH;
  THexenTexts.artifactMessages[7] := THexenTexts.TXT_ARTIEGG;
  THexenTexts.artifactMessages[8] := THexenTexts.TXT_ARTIFLY;
  THexenTexts.artifactMessages[9] := THexenTexts.TXT_ARTIBLASTRADIUS;
  THexenTexts.artifactMessages[10] := THexenTexts.TXT_ARTIPOISONBAG;
  THexenTexts.artifactMessages[11] := THexenTexts.TXT_ARTITELEPORTOTHER;
  THexenTexts.artifactMessages[12] := THexenTexts.TXT_ARTISPEED;
  THexenTexts.artifactMessages[13] := THexenTexts.TXT_ARTIBOOSTMANA;
  THexenTexts.artifactMessages[14] := THexenTexts.TXT_ARTIBOOSTARMOR;
  THexenTexts.artifactMessages[15] := THexenTexts.TXT_ARTITELEPORT;
  THexenTexts.artifactMessages[16] := THexenTexts.TXT_ARTIPUZZSKULL;
  THexenTexts.artifactMessages[17] := THexenTexts.TXT_ARTIPUZZGEMBIG;
  THexenTexts.artifactMessages[18] := THexenTexts.TXT_ARTIPUZZGEMRED;
  THexenTexts.artifactMessages[19] := THexenTexts.TXT_ARTIPUZZGEMGREEN1;
  THexenTexts.artifactMessages[20] := THexenTexts.TXT_ARTIPUZZGEMGREEN2;
  THexenTexts.artifactMessages[21] := THexenTexts.TXT_ARTIPUZZGEMBLUE1;
  THexenTexts.artifactMessages[22] := THexenTexts.TXT_ARTIPUZZGEMBLUE2;
  THexenTexts.artifactMessages[23] := THexenTexts.TXT_ARTIPUZZBOOK1;
  THexenTexts.artifactMessages[24] := THexenTexts.TXT_ARTIPUZZBOOK2;
  THexenTexts.artifactMessages[25] := THexenTexts.TXT_ARTIPUZZSKULL2;
  THexenTexts.artifactMessages[26] := THexenTexts.TXT_ARTIPUZZFWEAPON;
  THexenTexts.artifactMessages[27] := THexenTexts.TXT_ARTIPUZZCWEAPON;
  THexenTexts.artifactMessages[28] := THexenTexts.TXT_ARTIPUZZMWEAPON;
  THexenTexts.artifactMessages[29] := THexenTexts.TXT_ARTIPUZZGEAR;  // All gear pickups use the same text
  THexenTexts.artifactMessages[30] := THexenTexts.TXT_ARTIPUZZGEAR;
  THexenTexts.artifactMessages[31] := THexenTexts.TXT_ARTIPUZZGEAR;
  THexenTexts.artifactMessages[32] := THexenTexts.TXT_ARTIPUZZGEAR;

end.
