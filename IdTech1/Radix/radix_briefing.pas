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
//  Radix: the mission briefing, the screen before a level (radix_briefing.pas
//  of Rad-X): the map of the level that scrolls, the text that is typed, the
//  animation window.
//  Rad-X had a game state of its own (GS_BRIEFING). Here the game states are
//  the ones of Doom: the briefing runs inside GS_INTERMISSION, whose ticker and
//  drawer are already the ones of Radix (WI_ConfigureReplacement): the level is
//  loaded, the state goes back to GS_INTERMISSION until the briefing ends, then
//  to GS_LEVEL. The script and its run are TRadixBriefingScript and
//  TRadixBriefingPlayer of IdTech1\Radix; this unit draws.
//  Differences from Rad-X: no key of its own ("ESC to play"): fire and use go
//  on and, at the end, start the level; the pictures of the animation window,
//  made for 640x400, are drawn at half size on the 320x200 screen.
//
//------------------------------------------------------------------------------

unit radix_briefing;

{$I Doom32.inc}

interface

uses
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixBriefingRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      showbriefingscreen: boolean = true;
  private
    class procedure RB_PointToRadix(const APl: Pline_t; const AX, AY: integer; var ARx, ARy: integer); static;
    class function RB_RadixYToMapX(const AX: integer): integer; static;
    class function RB_RadixXToMapY(const AY: integer): integer; static;
    class function RB_LineIsHidden(const APl: Pline_t; const ALineid: integer): boolean; static;
    class function RB_SectorIsHidden(const ASec: Psector_t): boolean; static;
    class procedure RB_FindBoundaries; static;
    class procedure RB_DrawLine(const APl: Pline_t; const ALineid: integer; const ATwosided: boolean); static;
    class procedure RB_CreateMap; static;
    class procedure RB_DrawMap; static;
    class function RB_Start(const AEpi, AMap: integer): boolean; static;
    class procedure RB_DrawFrame(const ABx, ABy, ABw, ABh: integer); static;
    class procedure RB_DrawPictureHalf(const AName: string); static;

  public
    /// <summary>
    ///   To call when a level has just been loaded: starts its briefing and takes the
    ///   game out of GS_LEVEL, unless the game is a demo or a net game, the briefings
    ///   are off, or the level has none
    /// </summary>
    class procedure RB_LevelLoaded(const AEpi, AMap: integer); static;

    /// <summary>True while the briefing is on the screen</summary>
    class function RB_Active: boolean; static;

    /// <summary>One tic of the briefing</summary>
    class procedure RB_Ticker; static;

    /// <summary>Draws the briefing</summary>
    class procedure RB_Drawer; static;

    /// <summary>
    ///   Ends the briefing (a saved game that is loaded over it, or the pilot): the
    ///   level starts
    /// </summary>
    class procedure RB_Exit; static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  doomdata,
  doomdef,
  d_event,
  d_main,
  d_player,
  g_game,
  i_system,
  m_argv,
  m_fixed,
  mn_font,
  p_setup,
  r_data,
  v_data,
  v_video,
  w_wad,
  z_zone,
  radix_map_extra,
  radix_score,
  DelphiDoom.Engine.Parity.Hooks,
  DelphiDoom.Radix.Types,
  DelphiDoom.Radix.Level.Types,
  DelphiDoom.Radix.LevelLogic.Types,
  DelphiDoom.Radix.Briefing.Types,
  DelphiDoom.Radix.Briefing.Script,
  DelphiDoom.Radix.Briefing.Player;

const
  MAPX = 100;
  MAPY = 4000;
  // the flag that the translator of RADIX.DAT gives to the lines that the maps do not show
  // (ML_AUTOMAPIGNOGE of Rad-X; the engine of today gives this bit another meaning)
  RADIX_ML_AUTOMAPIGNORE = 2048;
  // a script (-autoscript, -autodemo) flies the level as a demo does: no briefing, unless asked
  BRIEFING_OPTION = '-briefing';

type
  // The map of the briefing for the commands of the script
  TBriefingMap = class(TInterfacedObject, IRadixBriefingMap)
  public
    function IsReady: Boolean;
    procedure MarkPoint(AX, AY, ARed, AGreen, ABlue: Integer);
    procedure Print(AX, AY: Integer; const AText: string);
  end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TRadixBriefingData = class sealed
  public
    class var
      briefing: TRadixBriefingPlayer;
      briefingactive: boolean;
      briefingfiredown: boolean;
      mapcreated: boolean;
      mapscreen: array[0..MAPY - 1] of array[0..MAPX - 1] of byte;
      mapscale: int64;
      mapleft: integer;
      maptop: integer;
      // the color of the lines between two sectors (aprox_lightblue of Rad-X)
      maplightblue: byte;
  end;

//==============================================================================
//
// RB_PointToRadix
// --- Map drawing
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_PointToRadix(const APl: Pline_t; const AX, AY: integer; var ARx, ARy: integer);
var
  LSec: Psector_t;
  LSecid: integer;
begin
  LSec := APl.frontsector;
  if not Assigned(LSec) then
    LSec := APl.backsector;
  LSecid := TRadixMapExtraRoutines.RX_SectorIndex(LSec);
  if (LSecid < 0) or (LSecid >= Length(TRadixMapExtraRoutines.radixsectorinfo)) then
  begin
    ARx := AX div FRACUNIT;
    ARy := AY div FRACUNIT;
    exit;
  end;
  ARx := TRadixMapExtraRoutines.radixsectorinfo[LSecid].XMul * (AX div FRACUNIT - TRadixMapExtraRoutines.radixsectorinfo[LSecid].XAdd);
  ARy := TRadixMapExtraRoutines.radixsectorinfo[LSecid].YMul * (AY div FRACUNIT - TRadixMapExtraRoutines.radixsectorinfo[LSecid].YAdd);
end;

//==============================================================================
//
// RB_RadixYToMapX
//
//==============================================================================
class function TRadixBriefingRoutines.RB_RadixYToMapX(const AX: integer): integer;
begin
  result := MAPY - Trunc((AX - TRadixBriefingData.mapleft) / TRadixBriefingData.mapscale * FRACUNIT) - 1;
end;

//==============================================================================
//
// RB_RadixXToMapY
//
//==============================================================================
class function TRadixBriefingRoutines.RB_RadixXToMapY(const AY: integer): integer;
begin
  result := Trunc((AY - TRadixBriefingData.maptop) / TRadixBriefingData.mapscale * FRACUNIT);
end;

//==============================================================================
//
// RB_LineIsHidden
//
//==============================================================================
class function TRadixBriefingRoutines.RB_LineIsHidden(const APl: Pline_t; const ALineid: integer): boolean;
begin
  result := true;
  if APl.flags and RADIX_ML_AUTOMAPIGNORE <> 0 then
    exit;
  if ALineid < Length(TRadixMapExtraRoutines.radixwallinfo) then
    if TRadixMapExtraRoutines.radixwallinfo[ALineid].Flags and RWF_LINEBRIEFINGIGNORE <> 0 then
      exit;
  if (not Assigned(APl.frontsector)) and (not Assigned(APl.backsector)) then
    exit;
  result := false;
end;

//==============================================================================
//
// RB_SectorIsHidden
//
//==============================================================================
class function TRadixBriefingRoutines.RB_SectorIsHidden(const ASec: Psector_t): boolean;
var
  LSecid: integer;
begin
  result := false;
  if not Assigned(ASec) then
    exit;
  LSecid := TRadixMapExtraRoutines.RX_SectorIndex(ASec);
  if (LSecid >= 0) and (LSecid < Length(TRadixMapExtraRoutines.radixsectorinfo)) then
    result := TRadixMapExtraRoutines.radixsectorinfo[LSecid].Flags and RSF_HIDDEN <> 0;
end;

//==============================================================================
//
// RB_FindBoundaries
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_FindBoundaries;
var
  LIndex, LSecondIndex: integer;
  LRx, LRy: integer;
  LPl: Pline_t;
  LMin_x, LMin_y, LMax_x, LMax_y: integer;
  LI64: int64;
begin
  LMin_x := MAXINT;
  LMin_y := MAXINT;
  LMax_x := -MAXINT;
  LMax_y := -MAXINT;

  for LIndex := 0 to TSetupBaseRoutines.numlines - 1 do
  begin
    LPl := @TSetupBaseRoutines.lines[LIndex];
    if not RB_LineIsHidden(LPl, LIndex) then
      for LSecondIndex := 0 to 1 do
      begin
        if LSecondIndex = 0 then
          RB_PointToRadix(LPl, LPl.v1.x, LPl.v1.y, LRx, LRy)
        else
          RB_PointToRadix(LPl, LPl.v2.x, LPl.v2.y, LRx, LRy);
        // "else if" as in Rad-X: a point is never the smallest and the largest at once
        if LRx < LMin_x then
          LMin_x := LRx
        else if LRx > LMax_x then
          LMax_x := LRx;
        if LRy < LMin_y then
          LMin_y := LRy
        else if LRy > LMax_y then
          LMax_y := LRy;
      end;
  end;

  TRadixBriefingData.mapleft := LMin_x;
  TRadixBriefingData.maptop := LMin_y;
  LI64 := int64(LMax_x) - LMin_x + 1;
  TRadixBriefingData.mapscale := LI64 * FRACUNIT div MAPY;
  LI64 := int64(LMax_y) - LMin_y + 1;
  LI64 := LI64 * FRACUNIT div MAPX;
  if TRadixBriefingData.mapscale < LI64 then
    TRadixBriefingData.mapscale := LI64;
  // a level without lines to show
  if TRadixBriefingData.mapscale <= 0 then
    TRadixBriefingData.mapscale := FRACUNIT;
end;

//==============================================================================
//
// RB_DrawLine
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_DrawLine(const APl: Pline_t; const ALineid: integer; const ATwosided: boolean);
var
  LX1, LY1, LX2, LY2: integer;
  LRx, LRy: integer;
  LX, LY: integer;
  LDx, LDy: integer;
  LSx, LSy: integer;
  LAx, LAy: integer;
  LD: integer;
  LColor: byte;
  LSec: Psector_t;
begin
  if RB_LineIsHidden(APl, ALineid) then
    exit;

  LSec := APl.frontsector;
  if not Assigned(LSec) then
    LSec := APl.backsector;
  if RB_SectorIsHidden(LSec) then
    exit;

  if ATwosided and (APl.flags and ML_TWOSIDED <> 0) then
  begin
    LColor := TRadixBriefingData.maplightblue;
    if (Assigned(APl.frontsector)) and (Assigned(APl.backsector)) then
      if RB_SectorIsHidden(APl.frontsector) or RB_SectorIsHidden(APl.backsector) then
        LColor := TRendererData.aprox_red;
  end
  else if not ATwosided and (APl.flags and ML_TWOSIDED = 0) then
    LColor := TRendererData.aprox_red
  else
    exit;

  RB_PointToRadix(APl, APl.v1.x, APl.v1.y, LRx, LRy);
  LX1 := RB_RadixXToMapY(LRy);
  LY1 := RB_RadixYToMapX(LRx);
  RB_PointToRadix(APl, APl.v2.x, APl.v2.y, LRx, LRy);
  LX2 := RB_RadixXToMapY(LRy);
  LY2 := RB_RadixYToMapX(LRx);

  LDx := LX2 - LX1;
  LAx := 2 * abs(LDx);
  if LDx < 0 then
    LSx := -1
  else
    LSx := 1;

  LDy := LY2 - LY1;
  LAy := 2 * abs(LDy);
  if LDy < 0 then
    LSy := -1
  else
    LSy := 1;

  LX := LX1;
  LY := LY1;

  if LAx > LAy then
  begin
    LD := LAy - LAx div 2;
    while true do
    begin
      TRadixBriefingData.mapscreen[TDelphiRoutines.ibetween(LY, 0, MAPY - 1), TDelphiRoutines.ibetween(LX, 0, MAPX - 1)] := LColor;
      if LX = LX2 then
        exit;
      if LD >= 0 then
      begin
        LY := LY + LSy;
        LD := LD - LAx;
      end;
      LX := LX + LSx;
      LD := LD + LAy;
    end;
  end
  else
  begin
    LD := LAx - LAy div 2;
    while true do
    begin
      TRadixBriefingData.mapscreen[TDelphiRoutines.ibetween(LY, 0, MAPY - 1), TDelphiRoutines.ibetween(LX, 0, MAPX - 1)] := LColor;
      if LY = LY2 then
        exit;
      if LD >= 0 then
      begin
        LX := LX + LSx;
        LD := LD - LAy;
      end;
      LY := LY + LSy;
      LD := LD + LAx;
    end;
  end;
end;

//==============================================================================
//
// RB_CreateMap
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_CreateMap;
var
  LIndex: integer;
begin
  if TRadixBriefingData.mapcreated then
    exit;

  RB_FindBoundaries;
  TRadixBriefingData.maplightblue := TVideoRoutines.V_FindAproxColorIndex(@TVideoRoutines.curpal, $8080FF, 1, 255);

  TDelphiRoutines.ZeroMemory(@TRadixBriefingData.mapscreen, SizeOf(TRadixBriefingData.mapscreen));
  for LIndex := 0 to TSetupBaseRoutines.numlines - 1 do
    RB_DrawLine(@TSetupBaseRoutines.lines[LIndex], LIndex, true);   // Two-sided lines first
  for LIndex := 0 to TSetupBaseRoutines.numlines - 1 do
    RB_DrawLine(@TSetupBaseRoutines.lines[LIndex], LIndex, false);  // Single-sided lines

  TRadixBriefingData.mapcreated := true;
end;

//==============================================================================
//
// RB_DrawMap
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_DrawMap;
var
  LDest: PByteArray;
  LSrc: PByteArray;
  LIndex, LDrow, LSrow: integer;
begin
  if not TRadixBriefingData.mapcreated then
    exit;

  for LDrow := 6 to 179 do
  begin
    LSrow := RB_RadixYToMapX(TRadixBriefingData.briefing.MapPosition) + LDrow - 87;
    if TDelphiRoutines.IsIntegerInRange(LSrow, 0, MAPY - 1) then
    begin
      LSrc := @TRadixBriefingData.mapscreen[LSrow][0];
      LDest := @TVideoDataRoutines.screens[SCN_TMP][LDrow * 320 + 9];
      for LIndex := 0 to MAPX - 1 do
        if LSrc[LIndex] <> 0 then
          LDest[LIndex] := LSrc[LIndex];
    end;
  end;
end;

{ TBriefingMap }

function TBriefingMap.IsReady: Boolean;
begin
  Result := TRadixBriefingData.mapcreated;
end;

procedure TBriefingMap.MarkPoint(AX, AY, ARed, AGreen, ABlue: Integer);
var
  LX, LY, LIndex: integer;
  LR, LG, LB, LC: byte;
begin
  LY := TRadixBriefingRoutines.RB_RadixYToMapX(AX);
  LX := TRadixBriefingRoutines.RB_RadixXToMapY(AY);
  LR := (ARed * 4 + 2) and $FF;
  LG := (AGreen * 4 + 2) and $FF;
  LB := (ABlue * 4 + 2) and $FF;
  LC := TVideoRoutines.V_FindAproxColorIndex(@TVideoRoutines.curpal, LB + LG shl 8 + LR shl 16, 1, 255);
  for LIndex := -2 to 2 do
  begin
    TRadixBriefingData.mapscreen[TDelphiRoutines.ibetween(LY + LIndex, 0, MAPY - 1), TDelphiRoutines.ibetween(LX + LIndex, 0, MAPX - 1)] := LC;
    TRadixBriefingData.mapscreen[TDelphiRoutines.ibetween(LY + LIndex, 0, MAPY - 1), TDelphiRoutines.ibetween(LX - LIndex, 0, MAPX - 1)] := LC;
  end;
end;

procedure TBriefingMap.Print(AX, AY: Integer; const AText: string);
var
  LX, LY, LIndex, LSecondIndex, LW, LH: integer;
  LSrc: PByteArray;
  LSwidth, LSheight: integer;
  LMx: integer;
begin
  // the text is written on the spare screen of the status bar and its pixels go on the map
  LSwidth := TVideoRoutines.V_GetScreenWidth(SCN_ST);
  LSheight := TVideoRoutines.V_ScreensSize(SCN_ST) div LSwidth;
  TDelphiRoutines.ZeroMemory(TVideoDataRoutines.screens[SCN_ST], TVideoRoutines.V_ScreensSize(SCN_ST));
  LY := TRadixBriefingRoutines.RB_RadixYToMapX(AX);
  LX := TDelphiRoutines.ibetween(TRadixBriefingRoutines.RB_RadixXToMapY(AY), 1, MAPX - 1);
  LW := TRadixMenuFontRoutines.M_SmallStringWidthNarrow(AText);
  LH := TRadixMenuFontRoutines.M_SmallStringHeight(AText);
  TRadixMenuFontRoutines.M_WriteSmallTextNarrow(LX, 1, AText, SCN_ST);
  for LIndex := 0 to LH + 1 do
  begin
    if LIndex >= LSheight then
      break;
    LSrc := @TVideoDataRoutines.screens[SCN_ST][LIndex * LSwidth + LX - 1];
    LMx := LX - 1;
    for LSecondIndex := 0 to LW + 1 do
    begin
      if (LMx >= MAPX) or (LX - 1 + LSecondIndex >= LSwidth) then
        break;
      TRadixBriefingData.mapscreen[TDelphiRoutines.ibetween(LY + LIndex, 0, MAPY - 1)][LMx] := LSrc[LSecondIndex];
      inc(LMx);
    end;
  end;
end;

//==============================================================================
//
// RB_Start
// False when the level has no briefing
//
//==============================================================================
class function TRadixBriefingRoutines.RB_Start(const AEpi, AMap: integer): boolean;
var
  LLumpname: string;
  LLump: integer;
  LCommands: TArray<TRadixBriefingCommand>;
begin
  result := false;
  FreeAndNil(TRadixBriefingData.briefing);
  TRadixBriefingData.mapcreated := false;
  TRadixBriefingData.briefingfiredown := true; // the key that chose the skill, or ended the debriefing, is still down

  TTextFormatter.Sprintf(LLumpname, 'MissionBrief[%d][%d]', [AEpi, AMap]);
  LLump := TWadRoutines.W_CheckNumForName(LLumpname);
  if LLump < 0 then
    exit;

  try
    LCommands := TRadixBriefingScript.Parse(TWadRoutines.W_TextLumpNum(LLump), string(TRadixScoreRoutines.pilotname));
  except
    on e: ERadixException do
    begin
      I_Warning('RB_Start(): %s: %s'#13#10, [LLumpname, e.Message]);
      exit;
    end;
  end;
  if Length(LCommands) = 0 then
    exit;

  TRadixBriefingData.briefing := TRadixBriefingPlayer.Create(LCommands, TBriefingMap.Create);
  result := true;
end;

//==============================================================================
//
// RB_LevelLoaded
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_LevelLoaded(const AEpi, AMap: integer);
begin
  TRadixBriefingData.briefingactive := false;
  if TGameSession.DemoPlayback or TGameSession.DemoRecording or TGameSession.NetGame or not showbriefingscreen then
    exit;
  if (Assigned(TEngineParityCalls.parity_hooks)) and (TArgvRoutines.M_CheckParm(BRIEFING_OPTION) <= 0) then
    exit;
  if not RB_Start(AEpi, AMap) then
    exit;

  TRadixBriefingData.briefingactive := true;
  // the ticker and the drawer of this state are the ones of Radix (radix_intermission)
  TGameSession.GameState := GS_INTERMISSION;
  TMainRoutines.wipegamestate := -1; // force a wipe
end;

//==============================================================================
//
// RB_Active
//
//==============================================================================
class function TRadixBriefingRoutines.RB_Active: boolean;
begin
  result := TRadixBriefingData.briefingactive;
end;

//==============================================================================
//
// RB_Exit
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_Exit;
begin
  if not TRadixBriefingData.briefingactive then
    exit;
  TRadixBriefingData.briefingactive := false;
  FreeAndNil(TRadixBriefingData.briefing);
  TMainRoutines.wipegamestate := -1;
  TGameSession.GameState := GS_LEVEL;
end;

//==============================================================================
//
// RB_Ticker
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_Ticker;
var
  LIndex: integer;
  LDown, LActs: boolean;
begin
  if not TRadixBriefingData.briefingactive then
    exit;

  RB_CreateMap;

  // fire or use: once for every press
  LDown := false;
  for LIndex := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LIndex] then
      if TGameSession.Players[LIndex].cmd.buttons and (BT_ATTACK or BT_USE) <> 0 then
        LDown := true;
  LActs := LDown and not TRadixBriefingData.briefingfiredown;
  TRadixBriefingData.briefingfiredown := LDown;

  if TRadixBriefingData.briefing.Finished then
  begin
    if LActs then
      RB_Exit;
    exit;
  end;

  TRadixBriefingData.briefing.Tick(LActs);
end;

//==============================================================================
//
// RB_DrawFrame
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_DrawFrame(const ABx, ABy, ABw, ABh: integer);
var
  LP: Ppatch_t;
  LX, LY, LPix: integer;
  LCmap: PByteArray;

  function Border(const AName: string): Ppatch_t;
  var
    LLump: integer;
  begin
    LLump := TWadRoutines.W_CheckNumForName(AName);
    if LLump < 0 then
      result := nil
    else
      result := TWadRoutines.W_CacheLumpNum(LLump, PU_CACHE);
  end;

begin
  LCmap := @TRendererData.def_colormaps[(NUMCOLORMAPS div 2) * 256];
  for LY := ABy to ABy + ABh do
    for LX := ABx to ABx + ABw do
    begin
      LPix := LY * 320 + LX;
      TVideoDataRoutines.screens[SCN_TMP][LPix] := LCmap[TVideoDataRoutines.screens[SCN_TMP][LPix]];
    end;

  LP := Border('brdr_t');
  if Assigned(LP) then
  begin
    LX := ABx;
    while LX < ABx + ABw do
    begin
      if LX + LP.width > ABx + ABw then
        LX := ABx + ABw - LP.width;
      TVideoRoutines.V_DrawPatch(LX, ABy, SCN_TMP, LP, false);
      LX := LX + 8;
    end;
  end;

  LP := Border('brdr_b');
  if Assigned(LP) then
  begin
    LX := ABx;
    while LX < ABx + ABw do
    begin
      if LX + LP.width > ABx + ABw then
        LX := ABx + ABw - LP.width;
      TVideoRoutines.V_DrawPatch(LX, ABy + ABh, SCN_TMP, LP, false);
      LX := LX + 8;
    end;
  end;

  LP := Border('brdr_l');
  if Assigned(LP) then
  begin
    LY := ABy;
    while LY < ABy + ABh do
    begin
      if LY + LP.height > ABy + ABh then
        LY := ABy + ABh - LP.height;
      TVideoRoutines.V_DrawPatch(ABx, LY, SCN_TMP, LP, false);
      LY := LY + 8;
    end;
  end;

  LP := Border('brdr_r');
  if Assigned(LP) then
  begin
    LY := ABy;
    while LY < ABy + ABh do
    begin
      if LY + LP.height > ABy + ABh then
        LY := ABy + ABh - LP.height;
      TVideoRoutines.V_DrawPatch(ABx + ABw, LY, SCN_TMP, LP, false);
      LY := LY + 8;
    end;
  end;

  // Draw beveled edge.
  LP := Border('brdr_tl');
  if Assigned(LP) then
    TVideoRoutines.V_DrawPatch(ABx, ABy, SCN_TMP, LP, false);
  LP := Border('brdr_tr');
  if Assigned(LP) then
    TVideoRoutines.V_DrawPatch(ABx + ABw, ABy, SCN_TMP, LP, false);
  LP := Border('brdr_bl');
  if Assigned(LP) then
    TVideoRoutines.V_DrawPatch(ABx, ABy + ABh, SCN_TMP, LP, false);
  LP := Border('brdr_br');
  if Assigned(LP) then
    TVideoRoutines.V_DrawPatch(ABx + ABw, ABy + ABh, SCN_TMP, LP, false);
end;

//==============================================================================
//
// RB_DrawPictureHalf
// A picture of the animation window. Rad-X drew it on a 640x400 screen with its
// middle at (448, 84); the screens here are 320x200: one pixel out of four
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_DrawPictureHalf(const AName: string);
const
  CENTER_X = 448;
  CENTER_Y = 84;
var
  LLump: integer;
  LP: Ppatch_t;
  LCol, LX, LY, LTop, LLasttop: integer;
  LPost: PByteArray;
  LIndex, LLen: integer;
begin
  LLump := TWadRoutines.W_CheckNumForName(AName);
  if LLump < 0 then
    exit;
  LP := TWadRoutines.W_CacheLumpNum(LLump, PU_CACHE);

  LCol := 0;
  while LCol < LP.width do
  begin
    LX := (CENTER_X - LP.leftoffset + LCol) div 2;
    if (LX >= 0) and (LX < 320) then
    begin
      LPost := PByteArray(NativeInt(LP) + LP.columnofs[LCol]);
      LLasttop := -1;
      while LPost[0] <> $FF do
      begin
        // a tall patch gives the top of a post from the one before
        LTop := LPost[0];
        if LTop <= LLasttop then
          LTop := LLasttop + LTop;
        LLasttop := LTop;
        LLen := LPost[1];
        for LIndex := 0 to LLen - 1 do
          if not odd(LTop + LIndex) then
          begin
            LY := (CENTER_Y - LP.height div 2 + LTop + LIndex) div 2;
            if (LY >= 0) and (LY < 200) then
              TVideoDataRoutines.screens[SCN_TMP][LY * 320 + LX] := LPost[3 + LIndex];
          end;
        LPost := @LPost[LLen + 4];
      end;
    end;
    inc(LCol, 2);
  end;
end;

//==============================================================================
//
// RB_Drawer
//
//==============================================================================
class procedure TRadixBriefingRoutines.RB_Drawer;
begin
  if not TRadixBriefingData.briefingactive then
    exit;

  if TWadRoutines.W_CheckNumForName('BACKIMG') >= 0 then
    TVideoRoutines.V_DrawPatchFullScreenTMP320x200('BACKIMG')
  else
    TDelphiRoutines.ZeroMemory(TVideoDataRoutines.screens[SCN_TMP], 320 * 200);

  RB_DrawFrame(2, 2, 110, 178);
  RB_DrawMap;
  RB_DrawFrame(136, 2, 170, 80);
  RB_DrawFrame(136, 94, 170, 86);
  if TRadixBriefingData.briefing.Picture <> '' then
    RB_DrawPictureHalf(TRadixBriefingData.briefing.Picture);
  TRadixMenuFontRoutines.M_WriteSmallTextNarrow(140, 100, TRadixBriefingData.briefing.Message, SCN_TMP);
  if TRadixBriefingData.briefing.Finished then
    TRadixMenuFontRoutines.M_WriteSmallWhiteTextCenter(189, 'PRESS "CTRL" OR "SPACE" TO PLAY', SCN_TMP)
  else
    TRadixMenuFontRoutines.M_WriteSmallWhiteTextCenter(189, 'PRESS "CTRL" OR "SPACE" TO CONTINUE', SCN_TMP);

  TVideoRoutines.V_CopyRect(0, 0, SCN_TMP, 320, 200, 0, 0, SCN_FG, true);

  TVideoRoutines.V_FullScreenStretch;
end;

initialization

finalization
  TRadixBriefingData.briefing.Free;

end.
