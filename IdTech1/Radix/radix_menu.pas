//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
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
//  Radix: the menus (what m_menu.pas of Rad-X has that the one of Doom has
//  not). The menu is the one of the engine (IdTech1\Doom\m_menu.pas); this unit is
//  its extension (M_ConfigureExtension, given by ComposeRadix):
//   - the look: head lines with the big fonts in place of the title patches,
//     items as words (orange under the cursor), sliders and frames drawn,
//     the pictures SelectSkill/SelectEpisode, the main menu centered, the
//     help pages HELP01..14;
//   - the name of the pilot, asked before a new game;
//   - the table of the ten best pilots (main menu, "Top Ten");
//   - the gameplay options of Radix (options menu, "Gameplay");
//   - the load and save screens on the picture SaveLoadScreen;
//   - the keys of Radix in the key bindings.
//
//------------------------------------------------------------------------------

unit radix_menu;

{$I Doom32.inc}

interface

uses
  mn_screenshot,
  d_delphi,
  m_menu;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixMenuRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // the gameplay options as the numbers of the configuration file (0 or 1)
      radix_cfg_vanillal1neutroncannon: integer = 0;
      radix_cfg_vanillal1plasmaspreader: integer = 0;
      radix_cfg_fastweaponrefire: integer = 0;
      radix_cfg_bigbarrelexplosion: integer = 0;
      radix_cfg_showbriefingscreen: integer = 1;
  strict private
    class procedure RX_MenuHorzLine(const AX1, AX2, AY: integer; const AColor: byte); static;
    class procedure RX_MenuVertLine(const AX, AY1, AY2: integer; const AColor: byte); static;
    class procedure RX_MenuFrame3d(const AX1, AY1, AX2, AY2: integer; const AColor1, AColor2, AColor3: byte); static;
    class procedure RX_MenuHeadBar(const AY: integer); static;
    class procedure RX_MenuDrawHeadLine(const AY: integer; const AStr: string); static;
    class procedure RX_MenuDrawSubHeadLine(const AY: integer; const AStr: string); static;
    class procedure RX_MenuDrawPicture(const AX, AY: integer; const AName: string); static;
    class function RX_MenuPatch(const AX, AY: integer; const AName: string): boolean; static;
    class function RX_MenuIsPictureMenu(const AMenu: Pmenu_t): boolean; static;
    class function RX_MenuItem(const AMenu: Pmenu_t; const AIdx, AX, AY: integer; const ASelected: boolean): boolean; static;
    class function RX_MenuCursor(const AMenu: Pmenu_t; const AIdx: integer): boolean; static;
    class function RX_MenuThermo(const AX, AY, AThermWidth, AThermDot, ANumdots: integer): boolean; static;
    class function RX_MenuSaveLoadBorder(const AX, AY: integer): boolean; static;
    class procedure RX_MenuDrawScreenShot(const AScreenshot: Pmenuscreenbuffer_t); static;
    class function RX_MenuLoadSave(const AInfo: menuloadsave_t): boolean; static;
    class procedure RX_MenuKeyboardMode(const AMode: integer); static;
    class function RX_MenuBindingText(const AText: string): string; static;
    class function RX_MenuPilotNameDone(AChoice: integer): pointer; static;
    class function RX_MenuNewGame(AChoice: integer): pointer; static;
    class procedure RX_MenuDrawPilotName; static;
    class function RX_MenuResponder(const ACh: integer): boolean; static;
    class function RX_MenuTopTen(AChoice: integer): pointer; static;
    class function RX_MenuTopTenExit(AChoice: integer): pointer; static;
    class procedure RX_MenuDrawTopTen; static;
    class function RX_MenuGameplay(AChoice: integer): pointer; static;
    class procedure RX_MenuDrawGameplay; static;
    class procedure RX_MenuApplyGameplay; static;
    class function RX_MenuToggleGameplay(AChoice: integer): pointer; static;
    class procedure RX_MenuSetItem(const APmi: Pmenuitem_t; const AName: string; const ARoutine: PmessageRoutine;
      const APb: System.PBoolean; const AKey: char); static;
    class procedure RX_MenuSetDef(const ADef: Pmenu_t; const ANumitems: integer; const APrev: Pmenu_t;
      const AItems: Pmenuitem_tArray; const ADrawproc: PProcedure; const AX, AY, AItemheight: integer;
      const ATexturebk: boolean); static;
    class procedure RX_MenuInit(const AMenus: menuset_t); static;

  public
    /// <summary>What ComposeRadix gives to M_ConfigureExtension</summary>
    class function RX_MenuExtension: menuextension_t; static;
  end;

implementation

uses
  doomdef,
  g_game,
  hu_stuff,
  mn_font,
  r_defs,
  v_data,
  v_video,
  w_wad,
  z_zone,
  radix_briefing,
  radix_codepointers,
  radix_controls,
  radix_score,
  radix_weapons,
  DelphiDoom.Engine.Configuration.Table,
  DelphiDoom.Imaging.SaveThumbnail,
  DelphiDoom.Radix.Score.Table;

const
  // LINEHEIGHT2 of m_menu: the menus of small text
  SMALLLINEHEIGHT = 8;
  MAINLINEHEIGHT = 14;
  SAVELOADLINEHEIGHT = 15;
  DEF_MENU_ITEMS_START_X = 32;
  DEF_MENU_ITEMS_START_Y = 65;
  OPTIONS_START_Y = 44;
  ARROWXOFFS = -8;
  ARROWYOFFS = -1;
  SAVESTRINGSIZE = 24;
  MAXMAINITEMS = 8;
  MAXOPTIONSITEMS = 10;

type
  titlekind_t = (tk_head, tk_subhead);

  menutitle_t = record  // stile-ok: S06 historic name of the record
    patch: string;
    kind: titlekind_t;
    y: integer;
    text: string;
  end;

  menuword_t = record  // stile-ok: S06 historic name of the record
    patch: string;
    text: string;
  end;

const
  NUMMENUTITLES = 15;
  // the title patches of the menus of Doom and the head lines that Rad-X writes in their place
  menutitles: array[0..NUMMENUTITLES - 1] of menutitle_t = (
    (patch: 'M_OPTTTL'; kind: tk_head; y: 15; text: 'Options'),
    (patch: 'MENU_KEY'; kind: tk_head; y: 15; text: 'Key Bindings'),
    (patch: 'M_LOADG'; kind: tk_head; y: 4; text: 'Load Game'),
    (patch: 'M_SAVEG'; kind: tk_head; y: 4; text: 'Save Game'),
    (patch: 'M_SVOL'; kind: tk_head; y: 15; text: 'Sound Volume'),
    (patch: 'M_DISOPT'; kind: tk_head; y: 15; text: 'Display Options'),
    (patch: 'MENU_COM'; kind: tk_subhead; y: 40; text: 'Compatibility'),
    (patch: 'MENU_CON'; kind: tk_subhead; y: 40; text: 'Controls'),
    (patch: 'MENU_SOU'; kind: tk_subhead; y: 40; text: 'Sound'),
    (patch: 'MENU_SYS'; kind: tk_subhead; y: 40; text: 'System'),
    (patch: 'M_MSENS'; kind: tk_subhead; y: 40; text: 'Mouse Sensitivity'),
    (patch: 'MENU_ASP'; kind: tk_subhead; y: 40; text: 'Aspect Ratio'),
    (patch: 'MENU_CAM'; kind: tk_subhead; y: 40; text: 'Camera'),
    (patch: 'MENU_LIG'; kind: tk_subhead; y: 40; text: 'Lightmap'),
    (patch: 'MENU_UNC'; kind: tk_subhead; y: 40; text: 'Uncapped Framerate')
  );

  NUMMENUWORDS = 27;
  // the patches of the items of the menus of Doom and the words of Rad-X
  menuwords: array[0..NUMMENUWORDS - 1] of menuword_t = (
    (patch: 'M_NGAME'; text: 'New Game'),
    (patch: 'M_OPTION'; text: 'Options'),
    (patch: 'M_LOADG'; text: 'Load Game'),
    (patch: 'M_SAVEG'; text: 'Save Game'),
    (patch: 'M_RDTHIS'; text: 'Read This!'),
    (patch: 'M_QUITG'; text: 'Quit Radix'),
    (patch: 'M_EPI1'; text: 'Episode 1'),
    (patch: 'M_EPI2'; text: 'Episode 2'),
    (patch: 'M_EPI3'; text: 'Episode 3'),
    (patch: 'M_EPI4'; text: 'Episode 4'),
    (patch: 'MENU_GEN'; text: 'General'),
    (patch: 'MENU_DIS'; text: 'Display'),
    (patch: 'MENU_SOU'; text: 'Sound'),
    (patch: 'MENU_COM'; text: 'Compatibility'),
    (patch: 'MENU_CON'; text: 'Controls'),
    (patch: 'MENU_SYS'; text: 'System'),
    (patch: 'M_ENDGAM'; text: 'End Game'),
    (patch: 'M_MESSG'; text: 'Messages'),
    (patch: 'M_SCRNSZ'; text: 'Screen Size'),
    (patch: 'M_MSENS'; text: 'Mouse Sensitivity'),
    (patch: 'MENU_OPE'; text: 'OpenGL'),
    (patch: 'MENU_DET'; text: 'Detail'),
    (patch: 'MENU_MAP'; text: 'Automap'),
    (patch: 'MENU_APP'; text: 'Appearance'),
    (patch: 'MENU_ADV'; text: 'Advanced'),
    (patch: 'MENU_32B'; text: '32 bit Rendering'),
    (patch: 'M_SFXVOL'; text: 'Sfx Volume')
  );

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TRadixMenuData = class sealed
  public
    class var
      rxmenus: menuset_t;

      rxmainmenu: array[0..MAXMAINITEMS - 1] of menuitem_t;
      rxoptionsmenu: array[0..MAXOPTIONSITEMS - 1] of menuitem_t;

      PilotNameMenu: array[0..0] of menuitem_t;
      PilotNameDef: menu_t;
      TopTenMenu: array[0..0] of menuitem_t;
      TopTenDef: menu_t;
      GameplayMenu: array[0..4] of menuitem_t;
      GameplayDef: menu_t;

      // the name before the edit
      pilotOldString: AnsiString;
    class var
      // the routine of "New Game" of the engine: it runs after the name of the pilot
      rxnewgameroutine: PmessageRoutine;
      // the name of the pilot is being typed
      pilotStringEnter: boolean;
  end;

//==============================================================================
//
// RX_MenuHorzLine
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuHorzLine(const AX1, AX2, AY: integer; const AColor: byte);
var
  LIndex: integer;
begin
  if (AY < 0) or (AY > 199) then
    exit;
  for LIndex := AY * 320 + AX1 to AY * 320 + AX2 do
    TVideoDataRoutines.screens[SCN_TMP][LIndex] := AColor;
end;

//==============================================================================
//
// RX_MenuVertLine
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuVertLine(const AX, AY1, AY2: integer; const AColor: byte);
var
  LIndex: integer;
begin
  for LIndex := AY1 to AY2 do
    if (LIndex >= 0) and (LIndex <= 199) then
      TVideoDataRoutines.screens[SCN_TMP][LIndex * 320 + AX] := AColor;
end;

//==============================================================================
//
// RX_MenuFrame3d
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuFrame3d(const AX1, AY1, AX2, AY2: integer; const AColor1, AColor2, AColor3: byte);
var
  LIndex: integer;
begin
  RX_MenuHorzLine(AX1, AX2, AY1, AColor1);
  RX_MenuHorzLine(AX1, AX2, AY2, AColor2);
  RX_MenuVertLine(AX1, AY1, AY2, AColor2);
  RX_MenuVertLine(AX2, AY1, AY2, AColor1);
  for LIndex := AY1 + 1 to AY2 - 1 do
    RX_MenuHorzLine(AX1 + 1, AX2 - 1, LIndex, AColor3);
end;

//==============================================================================
//
// RX_MenuHeadBar
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuHeadBar(const AY: integer);
var
  LIndex: integer;
begin
  RX_MenuHorzLine(0, 319, AY, 64);
  RX_MenuHorzLine(0, 319, AY + 15, 80);
  for LIndex := AY + 1 to AY + 14 do
    RX_MenuHorzLine(0, 319, LIndex, 63);
end;

//==============================================================================
//
// RX_MenuDrawHeadLine
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuDrawHeadLine(const AY: integer; const AStr: string);
begin
  RX_MenuHeadBar(AY);
  TRadixMenuFontRoutines.M_WriteBigTextRedCenter(AY, AStr, SCN_TMP);
end;

//==============================================================================
//
// RX_MenuDrawSubHeadLine
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuDrawSubHeadLine(const AY: integer; const AStr: string);
begin
  RX_MenuHeadBar(AY);
  TRadixMenuFontRoutines.M_WriteBigTextGray(25, AY, AStr, SCN_TMP);
end;

//==============================================================================
//
// RX_MenuDrawPicture
// A picture of RADIX.DAT, if the data have it (the 1.0 has not all of them)
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuDrawPicture(const AX, AY: integer; const AName: string);
var
  LLump: integer;
begin
  LLump := TWadRoutines.W_CheckNumForName(AName);
  if LLump >= 0 then
    TVideoRoutines.V_DrawPatch(AX, AY, SCN_TMP, LLump, false);
end;

//==============================================================================
//
// RX_MenuPatch
// menuextension_t.patch
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuPatch(const AX, AY: integer; const AName: string): boolean;
var
  LIndex: integer;
  LP: Ppatch_t;
begin
  result := true;

  for LIndex := 0 to NUMMENUTITLES - 1 do
    if menutitles[LIndex].patch = AName then
    begin
      if menutitles[LIndex].kind = tk_head then
        RX_MenuDrawHeadLine(menutitles[LIndex].y, menutitles[LIndex].text)
      else
        RX_MenuDrawSubHeadLine(menutitles[LIndex].y, menutitles[LIndex].text);
      exit;
    end;

  if AName = 'M_DOOM' then
  begin
    LP := TWadRoutines.W_CacheLumpName('M_RADIX', PU_STATIC);
    TVideoRoutines.V_DrawPatch((320 - LP.width) div 2, 6, SCN_TMP, LP, false);
    TZoneRoutines.Z_ChangeTag(LP, PU_CACHE);
  end
  else if AName = 'M_NEWG' then
  begin
    RX_MenuDrawPicture(0, 0, 'SelectSkill');
    case TMenuRoutines.M_ItemOn of
      0: RX_MenuDrawPicture(51, 16, 'SkillButton1');
      1: RX_MenuDrawPicture(50, 62, 'SkillButton2');
      2: RX_MenuDrawPicture(52, 106, 'SkillButton3');
      3: RX_MenuDrawPicture(52, 150, 'SkillButton4');
    end;
  end
  else if AName = 'M_SKILL' then
    // the picture of the skills has its own title
  else if AName = 'M_EPISOD' then
  begin
    RX_MenuDrawPicture(0, 0, 'SelectEpisode');
    case TMenuRoutines.M_ItemOn of
      0: RX_MenuDrawPicture(36, 22, 'EpisodeButton1');
      1: RX_MenuDrawPicture(36, 81, 'EpisodeButton2');
      2: RX_MenuDrawPicture(37, 142, 'EpisodeButton3');
    end;
  end
  else if AName = 'M_MSGOFF' then
    TRadixMenuFontRoutines.M_WriteBigTextRed(AX + 30, AY, 'Off', SCN_TMP)
  else if AName = 'M_MSGON' then
    TRadixMenuFontRoutines.M_WriteBigTextRed(AX + 30, AY, 'On', SCN_TMP)
  else
    result := false;
end;

//==============================================================================
//
// RX_MenuIsPictureMenu
// The menus that are a picture of RADIX.DAT: the engine draws neither their
// items nor a cursor
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuIsPictureMenu(const AMenu: Pmenu_t): boolean;
begin
  result := (AMenu = TRadixMenuData.rxmenus.newgame) or (AMenu = TRadixMenuData.rxmenus.episode) or (AMenu = @TRadixMenuData.PilotNameDef) or
    (AMenu = @TRadixMenuData.TopTenDef) or (AMenu = TRadixMenuData.rxmenus.load) or (AMenu = TRadixMenuData.rxmenus.save);
end;

//==============================================================================
//
// RX_MenuItem
// menuextension_t.item: an item is a word in the big font, orange under the
// cursor; a custom episode (UMAPINFO) gives its text
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuItem(const AMenu: Pmenu_t; const AIdx, AX, AY: integer; const ASelected: boolean): boolean;
var
  LIndex: integer;
  LStr: string;
begin
  result := true;
  if RX_MenuIsPictureMenu(AMenu) then
    exit;

  LStr := AMenu.menuitems[AIdx].name;
  for LIndex := 0 to NUMMENUWORDS - 1 do
    if menuwords[LIndex].patch = LStr then
    begin
      LStr := menuwords[LIndex].text;
      break;
    end;
  if LStr = 'M_MUSVOL' then
    LStr := 'Music Volume';
  if AMenu.menuitems[AIdx].alttext <> '' then
    LStr := string(AMenu.menuitems[AIdx].alttext);

  if AMenu = TRadixMenuData.rxmenus.main then
  begin
    // the main menu of Rad-X: the items in the middle of the screen
    if ASelected then
      TRadixMenuFontRoutines.M_WriteBigTextOrangeCenter(AY, LStr, SCN_TMP)
    else
      TRadixMenuFontRoutines.M_WriteBigTextGrayCenter(AY, LStr, SCN_TMP);
  end
  else if AMenu.itemheight <= SMALLLINEHEIGHT then
    TMenuRoutines.M_WriteWhiteText(AX, AY, LStr)
  else if ASelected then
    TRadixMenuFontRoutines.M_WriteBigTextOrange(AX, AY, LStr, SCN_TMP)
  else
    TRadixMenuFontRoutines.M_WriteBigTextGray(AX, AY, LStr, SCN_TMP);
end;

//==============================================================================
//
// RX_MenuCursor
// menuextension_t.cursor: Radix has no skull, the big item under the cursor is
// orange; the small menus keep the arrow of the engine
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuCursor(const AMenu: Pmenu_t; const AIdx: integer): boolean;
begin
  result := (AMenu.itemheight > SMALLLINEHEIGHT) or RX_MenuIsPictureMenu(AMenu);
end;

//==============================================================================
//
// RX_MenuThermo
// menuextension_t.thermo
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuThermo(const AX, AY, AThermWidth, AThermDot, ANumdots: integer): boolean;
var
  LIndex: integer;
  LP: integer;
  LDots: integer;
begin
  RX_MenuFrame3d(AX, AY, AX + AThermWidth * 8 + 2, AY + 10, 64, 80, 72);

  LDots := ANumdots;
  if LDots <= 1 then
    LDots := AThermWidth;
  if LDots < 2 then
    LDots := 2;
  LP := Round(AThermDot / (LDots - 1) * AThermWidth * 8 + 1);
  for LIndex := 1 to AThermWidth * 8 do
    if not odd(LIndex) then
    begin
      if LIndex < LP then
        RX_MenuVertLine(AX + LIndex, AY + 2, AY + 8, 136)
      else
        RX_MenuVertLine(AX + LIndex, AY + 2, AY + 8, 251);
    end;
  result := true;
end;

//==============================================================================
//
// RX_MenuSaveLoadBorder
// menuextension_t.saveloadborder
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuSaveLoadBorder(const AX, AY: integer): boolean;
begin
  RX_MenuFrame3d(AX - 6, AY - 3, AX + 24 * 8 + 6, AY + 10, 64, 80, 72);
  result := true;
end;

//==============================================================================
//
// RX_MenuDrawScreenShot
// The picture of a saved game inside the frame of SaveLoadScreen. The frame
// is the one of the 94x72 picture of Rad-X; the engine keeps 80x50 in its
// saved games: it goes in the middle
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuDrawScreenShot(const AScreenshot: Pmenuscreenbuffer_t);
const
  SHOT_X = 196 + (94 - MN_SCREENSHOTWIDTH) div 2;
  SHOT_Y = 14 + (72 - MN_SCREENSHOTHEIGHT) div 2;
var
  LX, LY, LSpos: integer;
  LB: byte;
begin
  if not Assigned(AScreenshot) then
    exit;
  if not TImagingSaveThumbnailFormat.IsValid(AScreenshot^) then
    exit;

  for LY := 0 to MN_SCREENSHOTHEIGHT - 1 do
  begin
    LSpos := (LY + SHOT_Y) * 320 + SHOT_X;
    for LX := 0 to MN_SCREENSHOTWIDTH - 1 do
    begin
      LB := AScreenshot.Data[LY * MN_SCREENSHOTWIDTH + LX];
      if LB <> 0 then
        TVideoDataRoutines.screens[SCN_TMP][LSpos] := LB;
      inc(LSpos);
    end;
  end;
end;

//==============================================================================
//
// RX_MenuLoadSave
// menuextension_t.loadsave: the screens of Rad-X on the picture SaveLoadScreen
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuLoadSave(const AInfo: menuloadsave_t): boolean;
var
  LIndex: integer;
  LMenu: Pmenu_t;
  LDesc: string;
begin
  if AInfo.saving then
    LMenu := TRadixMenuData.rxmenus.save
  else
    LMenu := TRadixMenuData.rxmenus.load;

  RX_MenuDrawPicture(0, 0, 'SaveLoadScreen');
  if AInfo.saving then
    TRadixMenuFontRoutines.M_WriteSmallText(270, 96, 'SAVE', SCN_TMP)
  else
    TRadixMenuFontRoutines.M_WriteSmallText(270, 96, 'LOAD', SCN_TMP);

  for LIndex := 0 to AInfo.numslots - 1 do
  begin
    LDesc := AInfo.descriptions[LIndex];
    if AInfo.itemon = LIndex then
    begin
      RX_MenuDrawPicture(LMenu.x + ARROWXOFFS, LMenu.y + LIndex * LMenu.itemheight + ARROWYOFFS, 'RightArrow');
      RX_MenuDrawPicture(LMenu.x + (1 + SAVESTRINGSIZE) * 5 + ARROWXOFFS, LMenu.y + LIndex * LMenu.itemheight + ARROWYOFFS,
        'LeftArrow');
    end;
    TRadixMenuFontRoutines.M_WriteSmallText(LMenu.x, LMenu.y + LMenu.itemheight * LIndex, LDesc, SCN_TMP);
  end;

  if AInfo.entering then
    if (AInfo.slot >= 0) and (AInfo.slot < AInfo.numslots) then
      if (TGameSession.GameTic div 18) mod 2 = 0 then
        TRadixMenuFontRoutines.M_WriteSmallText(LMenu.x + TRadixMenuFontRoutines.M_SmallStringWidth(AInfo.descriptions[AInfo.slot]),
          LMenu.y + LMenu.itemheight * AInfo.slot, '_', SCN_TMP);

  RX_MenuDrawScreenShot(AInfo.screenshot);
  result := true;
end;

//==============================================================================
//
// RX_MenuKeyboardMode
// menuextension_t.keyboardmode: the three presets give the same keys of Radix
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuKeyboardMode(const AMode: integer);
begin
  if AMode in [0, 1, 2] then
  begin
    TRadixControlsRoutines.key_afterburner := 47;
    TRadixControlsRoutines.key_plasmabomb := Ord('b');
  end;
end;

//==============================================================================
//
// RX_MenuBindingText
// menuextension_t.bindingtext
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuBindingText(const AText: string): string;
begin
  if AText = 'Jump' then
    result := 'Fly up'
  else if AText = 'Crouch' then
    result := 'Fly down'
  else
    result := '';
end;

//==============================================================================
//
// RX_MenuPilotNameDone
// The name is typed: the menu goes on as "New Game" of the engine does
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuPilotNameDone(AChoice: integer): pointer;
begin
  result := nil;
  TRadixMenuData.pilotStringEnter := false;
  TRadixScoreRoutines.RX_SavePilotName;
  // a new pilot has flown no level yet
  TRadixScoreRoutines.RX_ClearLevelScores;
  if Assigned(TRadixMenuData.rxnewgameroutine) then
    TRadixMenuData.rxnewgameroutine(0);
end;

//==============================================================================
//
// RX_MenuNewGame
// "New Game": first the name of the pilot
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuNewGame(AChoice: integer): pointer;
begin
  result := nil;
  if TGameSession.NetGame and not TGameSession.DemoPlayback then
  begin
    // the engine tells why a new game cannot start
    if Assigned(TRadixMenuData.rxnewgameroutine) then
      TRadixMenuData.rxnewgameroutine(AChoice);
    exit;
  end;

  TRadixMenuData.pilotStringEnter := true;
  TRadixMenuData.pilotOldString := TRadixScoreRoutines.pilotname;
  TMenuRoutines.M_SetupNextMenu(@TRadixMenuData.PilotNameDef);
end;

//==============================================================================
//
// RX_MenuDrawPilotName
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuDrawPilotName;
const
  XPILOT = 12;
  YPILOT = 22;
var
  LName: string;
begin
  RX_MenuDrawPicture(0, 0, 'SelectEpisode');
  RX_MenuDrawPicture(TRadixMenuData.PilotNameDef.x, TRadixMenuData.PilotNameDef.y, 'PlayerNameBox');

  LName := string(TRadixScoreRoutines.pilotname);
  TRadixMenuFontRoutines.M_WriteSmallText(TRadixMenuData.PilotNameDef.x + XPILOT, TRadixMenuData.PilotNameDef.y + YPILOT, LName, SCN_TMP);

  if TRadixMenuData.pilotStringEnter then
    if Length(LName) < PILOTNAMESIZE then
      if (TGameSession.GameTic div 18) mod 2 = 0 then
        TRadixMenuFontRoutines.M_WriteSmallText(TRadixMenuData.PilotNameDef.x + XPILOT + TRadixMenuFontRoutines.M_SmallStringWidth(LName), TRadixMenuData.PilotNameDef.y + YPILOT, '_', SCN_TMP);
end;

//==============================================================================
//
// RX_MenuResponder
// menuextension_t.responder: the keys while the name of the pilot is typed
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuResponder(const ACh: integer): boolean;
var
  LC: integer;
begin
  result := false;
  if not TRadixMenuData.pilotStringEnter then
    exit;
  if TMenuRoutines.currentMenu <> @TRadixMenuData.PilotNameDef then
  begin
    // the menu was left another way (a console command): the edit is over
    TRadixMenuData.pilotStringEnter := false;
    exit;
  end;

  result := true;
  case ACh of
    KEY_BACKSPACE:
      if Length(TRadixScoreRoutines.pilotname) > 0 then
        SetLength(TRadixScoreRoutines.pilotname, Length(TRadixScoreRoutines.pilotname) - 1);
    KEY_ESCAPE:
      begin
        TRadixScoreRoutines.pilotname := TRadixMenuData.pilotOldString;
        RX_MenuPilotNameDone(0);
      end;
    KEY_ENTER:
      RX_MenuPilotNameDone(0);
  else
    begin
      LC := Ord(TDelphiRoutines.toupper(Chr(ACh and $FF)));
      if (LC = 32) or ((LC - Ord(HU_FONTSTART) >= 0) and (LC - Ord(HU_FONTSTART) < HU_FONTSIZE)) then
        if (LC >= 32) and (LC <= 127) and (Length(TRadixScoreRoutines.pilotname) < PILOTNAMESIZE - 1) then
          TRadixScoreRoutines.pilotname := TRadixScoreRoutines.pilotname + AnsiChar(LC and $FF);
    end;
  end;
end;

//==============================================================================
//
// RX_MenuTopTen
// "Top Ten" of the main menu
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuTopTen(AChoice: integer): pointer;
begin
  result := nil;
  TMenuRoutines.M_SetupNextMenu(@TRadixMenuData.TopTenDef);
end;

//==============================================================================
//
// RX_MenuTopTenExit
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuTopTenExit(AChoice: integer): pointer;
begin
  result := nil;
  TMenuRoutines.M_SetupNextMenu(TRadixMenuData.rxmenus.main);
end;

//==============================================================================
//
// RX_MenuDrawTopTen
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuDrawTopTen;
const
  AA_START = 18;
  NAME_START = 26;
  EPIDODE_START = 112;
  MAP_START = 174;
  SKILL_START = 204;
  SCORE_START = 250;
  Y_TITLE = 30;
  Y_START = 50;
  Y_SPACING = 12;
var
  LIndex, LY: integer;
  LScore: TRadixScoreEntry;
  LS: string;
begin
  RX_MenuDrawPicture(0, 0, 'TopTenScreen');

  TRadixMenuFontRoutines.M_WriteSmallWhiteText(NAME_START, Y_TITLE, 'Name', SCN_TMP);
  TRadixMenuFontRoutines.M_WriteSmallWhiteText(EPIDODE_START, Y_TITLE, 'Episode', SCN_TMP);
  TRadixMenuFontRoutines.M_WriteSmallWhiteText(MAP_START, Y_TITLE, 'Map', SCN_TMP);
  TRadixMenuFontRoutines.M_WriteSmallWhiteText(SKILL_START, Y_TITLE, 'Skill', SCN_TMP);
  TRadixMenuFontRoutines.M_WriteSmallWhiteText(SCORE_START, Y_TITLE, 'Score', SCN_TMP);

  for LIndex := 0 to RADIX_SCORE_COUNT - 1 do
    if TRadixScoreRoutines.RX_ScoreTable.IsUsed(LIndex) then
    begin
      LScore := TRadixScoreRoutines.RX_ScoreTable[LIndex];
      LY := Y_START + LIndex * Y_SPACING;

      LS := TDelphiRoutines.itoa(LIndex + 1);
      TRadixMenuFontRoutines.M_WriteSmallWhiteText(AA_START - TRadixMenuFontRoutines.M_SmallStringWidth(LS), LY, LS, SCN_TMP);

      TRadixMenuFontRoutines.M_WriteSmallText(NAME_START, LY, string(LScore.Name), SCN_TMP);

      case LScore.Episode of
        1: LS := 'THETA 2';
        2: LS := 'VEGEANCE';
        3: LS := 'THE VOID';
      else
        LS := TDelphiRoutines.itoa(LScore.Episode);
      end;
      TRadixMenuFontRoutines.M_WriteSmallText(EPIDODE_START, LY, LS, SCN_TMP);

      TRadixMenuFontRoutines.M_WriteSmallText(MAP_START, LY, TDelphiRoutines.itoa(LScore.Map), SCN_TMP);

      case LScore.Skill of
        0: LS := 'Easiest';
        1: LS := 'Easy';
        2: LS := 'Normal';
        3: LS := 'Hard';
      else
        LS := TDelphiRoutines.itoa(LScore.Skill);
      end;
      TRadixMenuFontRoutines.M_WriteSmallText(SKILL_START, LY, LS, SCN_TMP);

      TRadixMenuFontRoutines.M_WriteSmallText(SCORE_START, LY, TDelphiRoutines.itoa(LScore.Rating), SCN_TMP);
    end;
end;

//==============================================================================
//
// RX_MenuGameplay
// "Gameplay" of the options menu
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuGameplay(AChoice: integer): pointer;
begin
  result := nil;
  TMenuRoutines.M_SetupNextMenu(@TRadixMenuData.GameplayDef);
end;

//==============================================================================
//
// RX_MenuDrawGameplay
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuDrawGameplay;
begin
  RX_MenuDrawHeadLine(15, 'Options');
  RX_MenuDrawSubHeadLine(40, 'Gameplay');
end;

//==============================================================================
//
// RX_MenuApplyGameplay
// The numbers of the configuration file to the switches of the game
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuApplyGameplay;
begin
  TRadixWeaponsRoutines.g_vanillalevel1neutroncannon := radix_cfg_vanillal1neutroncannon <> 0;
  TRadixWeaponsRoutines.g_vanillalevel1plasmaspreader := radix_cfg_vanillal1plasmaspreader <> 0;
  TRadixWeaponsRoutines.g_fastweaponrefire := radix_cfg_fastweaponrefire <> 0;
  TRadixCodePointersRoutines.g_bigbarrelexplosion := radix_cfg_bigbarrelexplosion <> 0;
  TRadixBriefingRoutines.showbriefingscreen := radix_cfg_showbriefingscreen <> 0;
end;

//==============================================================================
//
// RX_MenuToggleGameplay
// One routine for the items of the gameplay menu: each one has its switch
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuToggleGameplay(AChoice: integer): pointer;
var
  LPb: System.PBoolean;
begin
  result := nil;
  if (AChoice < 0) or (AChoice >= TRadixMenuData.GameplayDef.numitems) then
    exit;
  LPb := TRadixMenuData.GameplayMenu[AChoice].pBoolVal;
  if not Assigned(LPb) then
    exit;
  LPb^ := not LPb^;
  radix_cfg_vanillal1neutroncannon := Ord(TRadixWeaponsRoutines.g_vanillalevel1neutroncannon);
  radix_cfg_vanillal1plasmaspreader := Ord(TRadixWeaponsRoutines.g_vanillalevel1plasmaspreader);
  radix_cfg_fastweaponrefire := Ord(TRadixWeaponsRoutines.g_fastweaponrefire);
  radix_cfg_bigbarrelexplosion := Ord(TRadixCodePointersRoutines.g_bigbarrelexplosion);
  radix_cfg_showbriefingscreen := Ord(TRadixBriefingRoutines.showbriefingscreen);
end;

//==============================================================================
//
// RX_MenuSetItem
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuSetItem(const APmi: Pmenuitem_t; const AName: string; const ARoutine: PmessageRoutine;
  const APb: System.PBoolean; const AKey: char);
begin
  APmi.status := 1;
  APmi.name := AName;
  APmi.cmd := '';
  APmi.routine := ARoutine;
  APmi.pBoolVal := APb;
  APmi.alphaKey := AKey;
  APmi.alttext := '';
end;

//==============================================================================
//
// RX_MenuSetDef
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuSetDef(const ADef: Pmenu_t; const ANumitems: integer; const APrev: Pmenu_t;
  const AItems: Pmenuitem_tArray; const ADrawproc: PProcedure; const AX, AY, AItemheight: integer;
  const ATexturebk: boolean);
begin
  ADef.numitems := ANumitems;
  ADef.prevMenu := APrev;
  ADef.leftMenu := nil;
  ADef.rightMenu := nil;
  ADef.menuitems := AItems;
  ADef.drawproc := ADrawproc;
  ADef.x := AX;
  ADef.y := AY;
  ADef.lastOn := 0;
  ADef.itemheight := AItemheight;
  ADef.texturebk := ATexturebk;
  ADef.runonselect := false;
end;

//==============================================================================
//
// RX_MenuInit
// menuextension_t.init: the menus of the engine are made, Radix changes them
//
//==============================================================================
class procedure TRadixMenuRoutines.RX_MenuInit(const AMenus: menuset_t);
var
  LIndex, LN: integer;
begin
  TRadixMenuData.rxmenus := AMenus;

  TRadixScoreRoutines.RX_LoadScoreTable;
  RX_MenuApplyGameplay;

  // the picture of the skills has four buttons
  if AMenus.newgame.numitems > 4 then
    AMenus.newgame.numitems := 4;
  if AMenus.newgame.lastOn > 3 then
    AMenus.newgame.lastOn := 3;

  // the main menu: the items of the engine and "Top Ten" before the last one (quit); "New Game"
  // asks the name of the pilot first
  LN := AMenus.main.numitems;
  if LN > MAXMAINITEMS - 1 then
    LN := MAXMAINITEMS - 1;
  for LIndex := 0 to LN - 2 do
    TRadixMenuData.rxmainmenu[LIndex] := AMenus.main.menuitems[LIndex];
  RX_MenuSetItem(@TRadixMenuData.rxmainmenu[LN - 1], 'Top Ten', @RX_MenuTopTen, nil, 't');
  TRadixMenuData.rxmainmenu[LN] := AMenus.main.menuitems[LN - 1];
  TRadixMenuData.rxnewgameroutine := TRadixMenuData.rxmainmenu[0].routine;
  TRadixMenuData.rxmainmenu[0].routine := @RX_MenuNewGame;
  AMenus.main.menuitems := Pmenuitem_tArray(@TRadixMenuData.rxmainmenu);
  AMenus.main.numitems := LN + 1;
  AMenus.main.y := DEF_MENU_ITEMS_START_Y;
  AMenus.main.itemheight := MAINLINEHEIGHT;

  // the options menu: one more item, "Gameplay"
  LN := AMenus.options.numitems;
  if LN > MAXOPTIONSITEMS - 1 then
    LN := MAXOPTIONSITEMS - 1;
  for LIndex := 0 to LN - 1 do
    TRadixMenuData.rxoptionsmenu[LIndex] := AMenus.options.menuitems[LIndex];
  RX_MenuSetItem(@TRadixMenuData.rxoptionsmenu[LN], 'Gameplay', @RX_MenuGameplay, nil, 'p');
  AMenus.options.menuitems := Pmenuitem_tArray(@TRadixMenuData.rxoptionsmenu);
  AMenus.options.numitems := LN + 1;
  // seven items of 16 lines: higher, clear of the cockpit
  AMenus.options.y := OPTIONS_START_Y;

  // the load and save screens of Rad-X
  AMenus.load.x := 26;
  AMenus.load.y := 10;
  AMenus.load.itemheight := SAVELOADLINEHEIGHT;
  AMenus.save.x := 26;
  AMenus.save.y := 10;
  AMenus.save.itemheight := SAVELOADLINEHEIGHT;

  RX_MenuSetItem(@TRadixMenuData.PilotNameMenu[0], 'Pilot name', @RX_MenuPilotNameDone, nil, 'p');
  RX_MenuSetDef(@TRadixMenuData.PilotNameDef, 1, AMenus.main, Pmenuitem_tArray(@TRadixMenuData.PilotNameMenu), @RX_MenuDrawPilotName,
    108, 80, 16, false);

  RX_MenuSetItem(@TRadixMenuData.TopTenMenu[0], 'Top Ten', @RX_MenuTopTenExit, nil, 't');
  RX_MenuSetDef(@TRadixMenuData.TopTenDef, 1, AMenus.main, Pmenuitem_tArray(@TRadixMenuData.TopTenMenu), @RX_MenuDrawTopTen,
    DEF_MENU_ITEMS_START_X, DEF_MENU_ITEMS_START_Y, 16, true);

  RX_MenuSetItem(@TRadixMenuData.GameplayMenu[0], '!Neutron cannon L1 vanilla fire', @RX_MenuToggleGameplay,
    @TRadixWeaponsRoutines.g_vanillalevel1neutroncannon, 'n');
  RX_MenuSetItem(@TRadixMenuData.GameplayMenu[1], '!Plasma spreader L1 vanilla fire', @RX_MenuToggleGameplay,
    @TRadixWeaponsRoutines.g_vanillalevel1plasmaspreader, 'p');
  RX_MenuSetItem(@TRadixMenuData.GameplayMenu[2], '!Fast weapon refire', @RX_MenuToggleGameplay, @TRadixWeaponsRoutines.g_fastweaponrefire, 'f');
  RX_MenuSetItem(@TRadixMenuData.GameplayMenu[3], '!Big barrel death explosion', @RX_MenuToggleGameplay,
    @TRadixCodePointersRoutines.g_bigbarrelexplosion, 'b');
  RX_MenuSetItem(@TRadixMenuData.GameplayMenu[4], '!Show briefing screen', @RX_MenuToggleGameplay, @TRadixBriefingRoutines.showbriefingscreen, 's');
  RX_MenuSetDef(@TRadixMenuData.GameplayDef, 5, AMenus.options, Pmenuitem_tArray(@TRadixMenuData.GameplayMenu), @RX_MenuDrawGameplay,
    DEF_MENU_ITEMS_START_X, 68, SMALLLINEHEIGHT, true);
end;

//==============================================================================
//
// RX_MenuExtension
//
//==============================================================================
class function TRadixMenuRoutines.RX_MenuExtension: menuextension_t;
begin
  TDelphiRoutines.ZeroMemory(@result, SizeOf(menuextension_t));
  result.patch := @RX_MenuPatch;
  result.item := @RX_MenuItem;
  result.cursor := @RX_MenuCursor;
  result.thermo := @RX_MenuThermo;
  result.saveloadborder := @RX_MenuSaveLoadBorder;
  result.loadsave := @RX_MenuLoadSave;
  result.responder := @RX_MenuResponder;
  result.keyboardmode := @RX_MenuKeyboardMode;
  result.bindingtext := @RX_MenuBindingText;
  result.init := @RX_MenuInit;
  // HELP01 and HELP02 are the two help pages of the menu, the others follow as extended help screens
  result.helppages := 2;
  result.numbindings := 2;
  result.bindings[0].text := 'Afterburner';
  result.bindings[0].pkey := @TRadixControlsRoutines.key_afterburner;
  result.bindings[1].text := 'Plasma Bomb';
  result.bindings[1].pkey := @TRadixControlsRoutines.key_plasmabomb;
end;

initialization
  // the names of m_defs of Rad-X (its rows were booleans: 0 or 1 here)
  // typed addresses (issue #273): RegisterExtraKey takes the address of an integer
{$TYPEDADDRESS ON}
  TEngineConfigurationTable.RegisterExtraKey('g_vanillalevel1neutroncannon', @TRadixMenuRoutines.radix_cfg_vanillal1neutroncannon, 0);
  TEngineConfigurationTable.RegisterExtraKey('g_vanillalevel1plasmaspreader', @TRadixMenuRoutines.radix_cfg_vanillal1plasmaspreader, 0);
  TEngineConfigurationTable.RegisterExtraKey('g_fastweaponrefire', @TRadixMenuRoutines.radix_cfg_fastweaponrefire, 0);
  TEngineConfigurationTable.RegisterExtraKey('g_bigbarrelexplosion', @TRadixMenuRoutines.radix_cfg_bigbarrelexplosion, 0);
  TEngineConfigurationTable.RegisterExtraKey('showbriefingscreen', @TRadixMenuRoutines.radix_cfg_showbriefingscreen, 1);
{$TYPEDADDRESS OFF}

end.
