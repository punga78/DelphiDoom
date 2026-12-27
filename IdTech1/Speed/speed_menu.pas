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
//  Speed Haste: the menu of the new race (the choice of the course, of the car,
//  of the laps, of the transmission, of the kind of game and of the skill of the
//  computer drivers). The menus of Doom are not copied: M_ConfigureExtension
//  (m_menu) lets the game change its items and draw them, and the menu of the
//  skills of Doom becomes the menu of the race: "New Game" opens it at once (the
//  episodes are not chosen: there is one, the courses are its maps). Beside the
//  items the chosen car turns, drawn from its 3D model (M_DrawCarModel of
//  mn_drawmodel in the fork, which had a screen of its own for the car).
//
//------------------------------------------------------------------------------

unit speed_menu;

{$I Doom32.inc}

interface

uses
  m_menu,
  DelphiDoom.Speed.CarPreview.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods (issue #266): same unit, no virtual call and no interface.
  ///   The old names stay in the interface as one line delegates
  /// </summary>
  TSpeedMenuRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // the course that the menu has chosen (the map of the episode 1)
      speed_course: integer = 1;
  strict private
    class function SH_MenuStep(const AValue, AChoice, AMinimum, AMaximum: integer): integer; static;
    class procedure SH_MenuCourse(AChoice: integer); static;
    class procedure SH_MenuCar(AChoice: integer); static;
    class procedure SH_MenuLaps(AChoice: integer); static;
    class procedure SH_MenuTransmission(AChoice: integer); static;
    class procedure SH_MenuGameType(AChoice: integer); static;
    class procedure SH_MenuSkill(AChoice: integer); static;
    class procedure SH_MenuStart(AChoice: integer); static;
    class function SH_MenuValue(const AItem: integer): string; static;
    class function SH_MenuWord(const AName: string): string; static;
    class function SH_MenuItem(const AMenu: Pmenu_t; const AItem, AX, AY: integer;
      const ASelected: boolean): boolean; static;
    class function SH_MenuCursor(const AMenu: Pmenu_t; const AItem: integer): boolean; static;
    class function SH_MenuPatch(const AX, AY: integer; const AName: string): boolean; static;
    class procedure SH_MenuInit(const ASet: menuset_t); static;
    class procedure SH_MenuCarPreview; static;
  public
    /// <summary>What the game gives to M_ConfigureExtension</summary>
    class function SH_MenuExtension: menuextension_t; static;
    /// <summary>
    ///   The pictures of the turning car of the menu of the race; without it (nil) the menu has no car, as before
    /// </summary>
    class procedure SH_ConfigureCarPreview(const APreview: ISpeedCarPreview); static;
    /// <summary>How many courses the data have</summary>
    class function SH_MenuCourseCount: integer; static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  doomdef,
  d_main,
  g_game,
  i_system,
  r_data,
  v_data,
  w_wad,
  speed_controls,
  speed_text,
  DelphiDoom.Racing.CarData,
  DelphiDoom.Racing.Types,
  DelphiDoom.Speed.CarPictures.Types;

const
  ITEM_COURSE = 0;
  ITEM_CAR = 1;
  ITEM_LAPS = 2;
  ITEM_TRANSMISSION = 3;
  ITEM_GAMETYPE = 4;
  ITEM_SKILL = 5;
  ITEM_START = 6;
  NUM_ITEMS = 7;
  ITEM_HEIGHT = 15;
  MENU_X = 40;
  MENU_Y = 50;
  MAX_COURSES = 8;
  // the point of the ground under the turning car: the corner on the right of the menu, under the values
  // (seen in a picture of the menu: the whole car stays inside the screen and right of the values)
  PREVIEW_X = 262;
  PREVIEW_Y = 162;
  // the fork turned the car one radian every 100 tics: a side of the 64 of a turn is about 10 tics
  PREVIEW_TICS_PER_STEP = 10;
  MENU_SCREEN_WIDTH = 320;
  MENU_SCREEN_HEIGHT = 200;
  SKILL_NAMES: array[0..4] of string = ('Baby', 'Easy', 'Medium', 'Hard', 'Nightmare');
  GAME_NAMES: array[0..2] of string = ('Championship', 'Single race', 'Practice');
  LABELS: array[0..NUM_ITEMS - 1] of string = ('Course', 'Car', 'Laps', 'Gearbox', 'Game', 'Skill', 'Start the race');

type
  TSpeedMenuWord = record
    patch: string;
    text: string;
  end;

const
  NUMMENUWORDS = 24;
  // the patches of the menus of Doom (the IWAD has them, Speed Haste has not) and their words
  menuwords: array[0..NUMMENUWORDS - 1] of TSpeedMenuWord = (
    (patch: 'M_DOOM'; text: 'SPEED HASTE'),
    (patch: 'M_NGAME'; text: 'New Game'),
    (patch: 'M_OPTION'; text: 'Options'),
    (patch: 'M_LOADG'; text: 'Load Game'),
    (patch: 'M_SAVEG'; text: 'Save Game'),
    (patch: 'M_RDTHIS'; text: 'Help'),
    (patch: 'M_QUITG'; text: 'Quit'),
    (patch: 'M_OPTTTL'; text: 'OPTIONS'),
    (patch: 'M_ENDGAM'; text: 'End Game'),
    (patch: 'M_MESSG'; text: 'Messages'),
    (patch: 'M_DETAIL'; text: 'Detail'),
    (patch: 'M_SCRNSZ'; text: 'Screen Size'),
    (patch: 'M_MSENS'; text: 'Mouse Sensitivity'),
    (patch: 'M_SVOL'; text: 'SOUND VOLUME'),
    (patch: 'M_SFXVOL'; text: 'Sfx Volume'),
    (patch: 'M_MUSVOL'; text: 'Music Volume'),
    (patch: 'MENU_GEN'; text: 'General'),
    (patch: 'MENU_DIS'; text: 'Display'),
    (patch: 'MENU_SOU'; text: 'Sound'),
    (patch: 'MENU_COM'; text: 'Compatibility'),
    (patch: 'MENU_CON'; text: 'Controls'),
    (patch: 'MENU_SYS'; text: 'System'),
    (patch: 'MENU_32B'; text: '32 bit Rendering'),
    (patch: 'MENU_ADV'; text: 'Advanced')
  );

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TSpeedMenuData = class sealed
  public
    class var
      speedmenu: array[0..NUM_ITEMS - 1] of menuitem_t;
      menus: menuset_t;
      carpreview: ISpeedCarPreview;
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      speedskill: integer = Ord(sk_medium);
  end;

//==============================================================================
//
// SH_MenuCourseCount
//
//==============================================================================
class function TSpeedMenuRoutines.SH_MenuCourseCount: integer;
var
  LMap: integer;
begin
  Result := 0;
  for LMap := 1 to MAX_COURSES do
    if TWadRoutines.W_CheckNumForName(Format('E1M%d', [LMap])) >= 0 then
      Result := LMap;
end;

//==============================================================================
//
// SH_MenuStep
// The value of a setting moved one step left (0) or right (1) inside its range
//
//==============================================================================
class function TSpeedMenuRoutines.SH_MenuStep(const AValue, AChoice, AMinimum, AMaximum: integer): integer;
begin
  Result := AValue;
  if AChoice = 0 then
    dec(Result)
  else
    inc(Result);
  if Result < AMinimum then
    Result := AMaximum
  else if Result > AMaximum then
    Result := AMinimum;
end;

//==============================================================================
//
// SH_MenuCourse, SH_MenuCar, SH_MenuLaps, SH_MenuTransmission,
// SH_MenuGameType, SH_MenuSkill, SH_MenuStart
// menuitem_t.routine of the items of the menu of the race
//
//==============================================================================
class procedure TSpeedMenuRoutines.SH_MenuCourse(AChoice: integer);
var
  LCount: integer;
begin
  LCount := SH_MenuCourseCount;
  if LCount > 0 then
    speed_course := SH_MenuStep(speed_course, AChoice, 1, LCount);
end;

class procedure TSpeedMenuRoutines.SH_MenuCar(AChoice: integer);
begin
  TSpeedControlsRoutines.speed_car := SH_MenuStep(TSpeedControlsRoutines.speed_car, AChoice, 0, RACING_CAR_COUNT - 1);
end;

class procedure TSpeedMenuRoutines.SH_MenuLaps(AChoice: integer);
begin
  TSpeedControlsRoutines.speed_laps := SH_MenuStep(TSpeedControlsRoutines.speed_laps, AChoice, RACING_MIN_LAPS, RACING_MAX_LAPS);
end;

class procedure TSpeedMenuRoutines.SH_MenuTransmission(AChoice: integer);
begin
  TSpeedControlsRoutines.speed_transmission := 1 - TSpeedControlsRoutines.speed_transmission;
end;

class procedure TSpeedMenuRoutines.SH_MenuGameType(AChoice: integer);
begin
  TSpeedControlsRoutines.speed_gametype := SH_MenuStep(TSpeedControlsRoutines.speed_gametype, AChoice, SH_GAME_CHAMPIONSHIP, SH_GAME_PRACTICE);
end;

class procedure TSpeedMenuRoutines.SH_MenuSkill(AChoice: integer);
begin
  TSpeedMenuData.speedskill := SH_MenuStep(TSpeedMenuData.speedskill, AChoice, Ord(sk_baby), Ord(sk_nightmare));
end;

class procedure TSpeedMenuRoutines.SH_MenuStart(AChoice: integer);
var
  LCourse: integer;
begin
  TMainRoutines.defaultskill := TSpeedMenuData.speedskill;
  LCourse := speed_course;
  // a championship begins with the first course
  if TSpeedControlsRoutines.speed_gametype = SH_GAME_CHAMPIONSHIP then
    LCourse := 1;
  TGameRoutines.G_DeferedInitNew(skill_t(TSpeedMenuData.speedskill), 1, LCourse);
  TMenuRoutines.menuactive := false;
end;

//==============================================================================
//
// SH_MenuValue
// The text on the right of a setting
//
//==============================================================================
class function TSpeedMenuRoutines.SH_MenuValue(const AItem: integer): string;
begin
  case AItem of
    ITEM_COURSE:
      if TSpeedControlsRoutines.speed_gametype = SH_GAME_CHAMPIONSHIP then
        Result := 'all'
      else
        Result := Format('E1M%d', [speed_course]);
    ITEM_CAR: Result := RACING_CAR_DATA[TSpeedControlsRoutines.speed_car].Name;
    ITEM_LAPS: Result := IntToStr(TSpeedControlsRoutines.speed_laps);
    ITEM_TRANSMISSION:
      if TSpeedControlsRoutines.speed_transmission = 1 then
        Result := 'manual'
      else
        Result := 'automatic';
    ITEM_GAMETYPE: Result := GAME_NAMES[TSpeedControlsRoutines.speed_gametype];
    ITEM_SKILL: Result := SKILL_NAMES[TSpeedMenuData.speedskill];
  else
    Result := '';
  end;
end;

//==============================================================================
//
// SH_MenuWord
// The words of a patch of the menus of Doom, its name when there are none
//
//==============================================================================
class function TSpeedMenuRoutines.SH_MenuWord(const AName: string): string;
var
  LIndex: integer;
begin
  Result := AName;
  for LIndex := 0 to NUMMENUWORDS - 1 do
    if menuwords[LIndex].patch = AName then
    begin
      Result := menuwords[LIndex].text;
      exit;
    end;
end;

//==============================================================================
//
// SH_MenuItem
// menuextension_t.item: the items of the menu of the race
//
//==============================================================================
class function TSpeedMenuRoutines.SH_MenuItem(const AMenu: Pmenu_t; const AItem, AX, AY: integer;
  const ASelected: boolean): boolean;
var
  LFont: integer;
begin
  if ASelected then
    LFont := SPEED_FONT_A
  else
    LFont := SPEED_FONT_B;
  Result := AMenu = TSpeedMenuData.menus.newgame;
  if not Result then
  begin
    // an item of the menus of Doom whose picture is not in the data: its words
    Result := TWadRoutines.W_CheckNumForName(AMenu.menuitems[AItem].name) < 0;
    if Result then
      TSpeedTextRoutines.SH_DrawText(AX, AY, SH_MenuWord(AMenu.menuitems[AItem].name), LFont, SCN_TMP);
    exit;
  end;
  if AItem = ITEM_START then
    TSpeedTextRoutines.SH_DrawText(AX, AY, LABELS[AItem], LFont, SCN_TMP)
  else
  begin
    TSpeedTextRoutines.SH_DrawText(AX, AY, LABELS[AItem], LFont, SCN_TMP);
    TSpeedTextRoutines.SH_DrawText(AX + 100, AY, SH_MenuValue(AItem), LFont, SCN_TMP);
  end;
  if AItem = ITEM_CAR then
    SH_MenuCarPreview;
end;

//==============================================================================
//
// SH_MenuCarPreview
// The chosen car, turning, in the corner of the menu of the race (M_DrawCarModel
// of the fork). The time is the one of the engine (I_GetTime): the menu reads
// it and does not change the state of the game
//
//==============================================================================
class procedure TSpeedMenuRoutines.SH_MenuCarPreview;
var
  LImage: TSpeedCarSpriteImage;
  LTransparent: byte;
  LColor: byte;
  LLeft, LTop: integer;
  LX, LY: integer;
  LScreenX, LScreenY: integer;
begin
  if not Assigned(TSpeedMenuData.carpreview) then
    exit;
  // minus: the car turns as in the fork, where the angle was (select_car_tic - gametic) / 100
  if not TSpeedMenuData.carpreview.TryPicture(TSpeedControlsRoutines.speed_car,
    -(TSystemRoutines.I_GetTime div PREVIEW_TICS_PER_STEP), LImage) then
    exit;
  LTransparent := TSpeedMenuData.carpreview.TransparentIndex;
  LLeft := PREVIEW_X - LImage.LeftOffset;
  LTop := PREVIEW_Y - LImage.TopOffset;
  for LY := 0 to LImage.Height - 1 do
  begin
    LScreenY := LTop + LY;
    if (LScreenY < 0) or (LScreenY >= MENU_SCREEN_HEIGHT) then
      continue;
    for LX := 0 to LImage.Width - 1 do
    begin
      LScreenX := LLeft + LX;
      if (LScreenX < 0) or (LScreenX >= MENU_SCREEN_WIDTH) then
        continue;
      LColor := LImage.Pixels[LY * LImage.Width + LX];
      if LColor = LTransparent then
        continue;
      // 0 is "no pixel" when SCN_TMP is copied on the screen (V_CopyRectTransparent)
      if LColor = 0 then
        LColor := TRendererData.aprox_black;
      TVideoDataRoutines.screens[SCN_TMP][LScreenY * MENU_SCREEN_WIDTH + LScreenX] := LColor;
    end;
  end;
end;

//==============================================================================
//
// SH_ConfigureCarPreview
//
//==============================================================================
class procedure TSpeedMenuRoutines.SH_ConfigureCarPreview(const APreview: ISpeedCarPreview);
begin
  TSpeedMenuData.carpreview := APreview;
end;

//==============================================================================
//
// SH_MenuCursor
// menuextension_t.cursor: no skull in the menu of the race (the item under the cursor is yellow)
//
//==============================================================================
class function TSpeedMenuRoutines.SH_MenuCursor(const AMenu: Pmenu_t; const AItem: integer): boolean;
begin
  Result := (AMenu = TSpeedMenuData.menus.newgame) or (TWadRoutines.W_CheckNumForName('M_SKULL1') < 0);
  if Result and (AMenu <> TSpeedMenuData.menus.newgame) then
    TSpeedTextRoutines.SH_DrawText(AMenu.x - 14, AMenu.y + AItem * AMenu.itemheight, '>', SPEED_FONT_A, SCN_TMP);
end;

//==============================================================================
//
// SH_MenuPatch
// menuextension_t.patch: the title of the menu of the skills becomes the one of the race
//
//==============================================================================
class function TSpeedMenuRoutines.SH_MenuPatch(const AX, AY: integer; const AName: string): boolean;
begin
  Result := (AName = 'M_NEWG') or (AName = 'M_SKILL');
  if Result then
  begin
    TSpeedTextRoutines.SH_DrawTextCenter(160, 28, 'NEW RACE', SPEED_FONT_A, SCN_TMP);
    exit;
  end;
  // a title or a picture of the menus of Doom that the data do not have: its words, centered
  Result := (Length(AName) > 2) and (Copy(AName, 1, 2) = 'M_') and (TWadRoutines.W_CheckNumForName(AName) < 0);
  if Result and (SH_MenuWord(AName) <> AName) then
    TSpeedTextRoutines.SH_DrawTextCenter(160, AY + 8, SH_MenuWord(AName), SPEED_FONT_A, SCN_TMP);
end;

//==============================================================================
//
// SH_MenuInit
// menuextension_t.init: the menu of the skills is the menu of the race, and the
// menu of the episodes is skipped
//
//==============================================================================
class procedure TSpeedMenuRoutines.SH_MenuInit(const ASet: menuset_t);
var
  LIndex: integer;
  LRoutines: array[0..NUM_ITEMS - 1] of PmessageRoutine;
begin
  TSpeedMenuData.menus := ASet;
  LRoutines[ITEM_COURSE] := @SH_MenuCourse;
  LRoutines[ITEM_CAR] := @SH_MenuCar;
  LRoutines[ITEM_LAPS] := @SH_MenuLaps;
  LRoutines[ITEM_TRANSMISSION] := @SH_MenuTransmission;
  LRoutines[ITEM_GAMETYPE] := @SH_MenuGameType;
  LRoutines[ITEM_SKILL] := @SH_MenuSkill;
  LRoutines[ITEM_START] := @SH_MenuStart;
  for LIndex := 0 to NUM_ITEMS - 1 do
  begin
    if LIndex = ITEM_START then
      TSpeedMenuData.speedmenu[LIndex].status := 1
    else
      TSpeedMenuData.speedmenu[LIndex].status := 2;
    TSpeedMenuData.speedmenu[LIndex].name := LABELS[LIndex];
    TSpeedMenuData.speedmenu[LIndex].cmd := '';
    TSpeedMenuData.speedmenu[LIndex].routine := LRoutines[LIndex];
    TSpeedMenuData.speedmenu[LIndex].pBoolVal := nil;
    TSpeedMenuData.speedmenu[LIndex].alphaKey := #0;
    TSpeedMenuData.speedmenu[LIndex].alttext := '';
  end;
  TSpeedMenuData.menus.newgame.menuitems := Pmenuitem_tArray(@TSpeedMenuData.speedmenu);
  TSpeedMenuData.menus.newgame.numitems := NUM_ITEMS;
  TSpeedMenuData.menus.newgame.x := MENU_X;
  TSpeedMenuData.menus.newgame.y := MENU_Y;
  TSpeedMenuData.menus.newgame.itemheight := ITEM_HEIGHT;
  TSpeedMenuData.menus.newgame.lastOn := ITEM_START;
  TSpeedMenuData.menus.episode.numitems := 0;
  TSpeedMenuData.speedskill := Ord(sk_medium);
  if speed_course < 1 then
    speed_course := 1;
end;

//==============================================================================
//
// SH_MenuExtension
//
//==============================================================================
class function TSpeedMenuRoutines.SH_MenuExtension: menuextension_t;
begin
  TDelphiRoutines.ZeroMemory(@Result, SizeOf(Result));
  Result.item := @SH_MenuItem;
  Result.cursor := @SH_MenuCursor;
  Result.patch := @SH_MenuPatch;
  Result.init := @SH_MenuInit;
end;

end.
