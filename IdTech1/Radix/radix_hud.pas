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
//  Radix: status bar, cockpit and small HUD of the craft (radix_hud of Rad-X).
//  The numbers of the instruments are TRadixHudGauges (IdTech1\Radix); here there
//  is only the drawing. ST_ConfigureReplacement (st_stuff) puts RX_HudDrawer in
//  the place of the status bar of Doom.
//
//------------------------------------------------------------------------------

unit radix_hud;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  r_defs;

type
  speedindicatorcolumn_t = packed array[0..6] of byte;
  Pspeedindicatorcolumn_t = ^speedindicatorcolumn_t;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixHudRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      radix_drawcrosshair: boolean = true;
      radix_drawkeybar: boolean = true;
  strict private
    class function RX_HudPatch(const AName: string): Ppatch_t; static;
    class procedure RX_HudPutPixel(const AX, AY: integer; const AColor: byte); static;
    class procedure RX_HudDrawPatchStencil(AX, AY: integer; const APatch: Ppatch_t); static;
    class procedure RX_HudDrawTime(const AX, AY: integer); static;
    class procedure RX_HudDrawSpeedIndicator(const AX, AY: integer; const AColumn: Pspeedindicatorcolumn_t; const AUp: boolean); static;
    class function PIT_AddRadarThing(AThing: Pmobj_t): boolean; static;
    class procedure RX_HudReplaceColor(const AX1, AY1, AX2, AY2: integer; const AOldcolor, ANewcolor: byte); static;
    class procedure RX_DrawRadar(const AX, AY: integer; const ARange: integer); static;
    class procedure RX_HudDrawBar(const AX, AY: integer; const ABar: Ppatch_t; const APct: integer); static;
    class procedure RX_HudDrawPowerUpIcons; static;
    class procedure RX_HudDrawPlasmaBall; static;
    class procedure RX_HudDrawRestartMessage; static;
    class procedure RX_HudDrawCrossHair(const AWithstatusbar: boolean); static;
    class procedure RX_HudDrawKeys(const AX, AY: integer; const AKbar: Ppatch_t); static;
    class function RX_HudReadyWeapon: integer; static;
    class procedure RX_HudDrawKills(const AX1, AX2, AY: integer); static;
    class procedure RX_HudDrawWeaponLevel(const AX, AY: integer); static;
    class procedure RX_HudDrawerStatusbar; static;
    class procedure RX_HudDrawerCockpit(const AFull: boolean); static;
    class procedure RX_HudDrawerSmall; static;

  public
    /// <summary>Loads the pictures. Idempotent: the first drawing calls it</summary>
    class procedure RX_InitRadixHud; static;

    /// <summary>Draws the display of the craft of the console player over the view</summary>
    class procedure RX_HudDrawer; static;
  end;

implementation

uses
  d_delphi,
  doomdef,
  am_map,
  d_net,
  d_player,
  d_items,
  g_game,
  mn_font,
  m_fixed,
  tables,
  p_local,
  p_maputl,
  p_setup,
  p_tick,
  r_main,
  v_data,
  v_video,
  w_wad,
  z_zone,
  radix_playerstate,
  DelphiDoom.Radix.Hud.Gauges;

const
  STATUSBAR_HEIGHT = 41;
  SCN_HUD = SCN_TMP; // 320x200, drawn again at every frame
  HUD_WIDTH = 320;
  HUD_HEIGHT = 200;
  COCKPIT_UP_PART = 120;
  MAXRADARTHINGS = 256;
  S_PRESS_SPACE_RESTART = 'PRESS SPACE'#13#10'TO RESTART LEVEL';

type
  radarlist_t = record  // stile-ok: S06 historic name of the record
    count: integer;
    things: array[0..MAXRADARTHINGS - 1] of Pmobj_t;
  end;

const
  statusbarspeed: speedindicatorcolumn_t = (244, 241, 236, 239, 242, 244, 247);

  weaponxlatpos: array[0..8] of integer = (0, 1, 2, 3, 4, 5, 6, 1, 1);

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TRadixHudData = class sealed
  public
    class var
      hud_initialized: boolean;
      radar_list: radarlist_t;
      radar_friendlist: radarlist_t;
      cockpitspeed: speedindicatorcolumn_t;
      cockpit: Ppatch_t;
      statusbarimage: Ppatch_t;
      weaponimages: array[0..8] of Ppatch_t;
      WeaponNumOn: array[0..8] of Ppatch_t;
      WeaponNumOff: array[0..8] of Ppatch_t;
      WeaponNumUse: array[0..8] of Ppatch_t;
      treatimages: array[boolean] of Ppatch_t;
      ArmourBar: Ppatch_t;
      ShieldBar: Ppatch_t;
      EnergyBar: Ppatch_t;
      hud_player: Pplayer_t;
      hud_radix: Pradixplayer_t;
      statammo: array[0..3] of Ppatch_t;
      PowerUpIcons: array[0..4] of Ppatch_t;
      PlasmaIcon: Ppatch_t;
      crosshairs: array[0..6] of Ppatch_t;
      ckeybar: Ppatch_t;
      skeybar: Ppatch_t;
      stkeys: array[0..Ord(NUMCARDS) - 1] of Ppatch_t;
      hud_black: byte;
      hud_blue: byte;
      hud_yellow: byte;
      hud_lightblue: byte;
  end;

//==============================================================================
//
// RX_HudPatch
// A picture of RADIX.DAT by its long name (the aliases of RADIXINF find the lump)
//
//==============================================================================
class function TRadixHudRoutines.RX_HudPatch(const AName: string): Ppatch_t;
begin
  result := TWadRoutines.W_CacheLumpName(AName, PU_STATIC);
end;

//==============================================================================
//
// RX_InitRadixHud
//
//==============================================================================
class procedure TRadixHudRoutines.RX_InitRadixHud;
var
  LIndex: integer;
  LPlaypal: PByteArray;
  LCpal: array[0..255] of Cardinal;
begin
  if TRadixHudData.hud_initialized then
    exit;
  TRadixHudData.hud_initialized := true;

  LPlaypal := TWadRoutines.W_CacheLumpName('PLAYPAL', PU_STATIC);
  for LIndex := 0 to 255 do
    LCpal[LIndex] := (Cardinal(LPlaypal[LIndex * 3]) shl 16) or (Cardinal(LPlaypal[LIndex * 3 + 1]) shl 8) or LPlaypal[LIndex * 3 + 2];
  TZoneRoutines.Z_ChangeTag(LPlaypal, PU_CACHE);
  TRadixHudData.hud_black := TVideoRoutines.V_FindAproxColorIndex(@LCpal, $0, 1, 255);
  TRadixHudData.hud_blue := TVideoRoutines.V_FindAproxColorIndex(@LCpal, $80, 1, 255);
  TRadixHudData.hud_yellow := TVideoRoutines.V_FindAproxColorIndex(@LCpal, $FFFF00, 1, 255);
  TRadixHudData.hud_lightblue := TVideoRoutines.V_FindAproxColorIndex(@LCpal, $FF, 1, 255);
  for LIndex := 0 to 6 do
    TRadixHudData.cockpitspeed[LIndex] := TRadixHudData.hud_black;

  TRadixHudData.cockpit := RX_HudPatch('COCKPIT');
  TRadixHudData.statusbarimage := RX_HudPatch('StatusBarImage');
  for LIndex := 0 to 6 do
  begin
    TRadixHudData.weaponimages[LIndex] := RX_HudPatch('Weapon' + TDelphiRoutines.itoa(LIndex + 1) + 'Image');
    TRadixHudData.WeaponNumOn[LIndex] := RX_HudPatch('WeaponNumOn' + TDelphiRoutines.itoa(LIndex + 1));
    TRadixHudData.WeaponNumOff[LIndex] := RX_HudPatch('WeaponNumOff' + TDelphiRoutines.itoa(LIndex + 1));
    TRadixHudData.WeaponNumUse[LIndex] := RX_HudPatch('WeaponNumUse' + TDelphiRoutines.itoa(LIndex + 1));
  end;
  TRadixHudData.weaponimages[7] := RX_HudPatch('EnhancedEPCWeaponPicture');
  TRadixHudData.weaponimages[8] := RX_HudPatch('SuperEPCWeaponPicture');
  for LIndex := 7 to 8 do
  begin
    TRadixHudData.WeaponNumOn[LIndex] := TRadixHudData.WeaponNumOn[1];
    TRadixHudData.WeaponNumOff[LIndex] := TRadixHudData.WeaponNumOff[1];
    TRadixHudData.WeaponNumUse[LIndex] := TRadixHudData.WeaponNumUse[1];
  end;
  TRadixHudData.treatimages[true] := RX_HudPatch('ThreatOnMap');
  TRadixHudData.treatimages[false] := RX_HudPatch('ThreatOffMap');
  TRadixHudData.ArmourBar := RX_HudPatch('ArmourBar');
  TRadixHudData.ShieldBar := RX_HudPatch('ShieldBar');
  TRadixHudData.EnergyBar := RX_HudPatch('EnergyBar');
  TRadixHudData.statammo[0] := RX_HudPatch('StatAmmo1');
  TRadixHudData.statammo[1] := RX_HudPatch('StatAmmo4');
  TRadixHudData.statammo[2] := RX_HudPatch('StatAmmo2');
  TRadixHudData.statammo[3] := RX_HudPatch('StatAmmo3');
  for LIndex := 0 to 4 do
    TRadixHudData.PowerUpIcons[LIndex] := RX_HudPatch('PowerUpIcon[' + TDelphiRoutines.itoa(LIndex + 1) + ']');
  TRadixHudData.PlasmaIcon := RX_HudPatch('PlasmaIcon');
  TRadixHudData.crosshairs[0] := RX_HudPatch('CrossHair');
  for LIndex := 1 to 6 do
    TRadixHudData.crosshairs[LIndex] := RX_HudPatch('CrossLock' + TDelphiRoutines.itoa(LIndex));
  TRadixHudData.ckeybar := RX_HudPatch('CKEYBAR');
  TRadixHudData.skeybar := RX_HudPatch('SKEYBAR');
  for LIndex := 0 to Ord(NUMCARDS) - 1 do
    TRadixHudData.stkeys[LIndex] := RX_HudPatch('STKEYS' + TDelphiRoutines.itoa(LIndex));
end;

//==============================================================================
//
// RX_HudPutPixel
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudPutPixel(const AX, AY: integer; const AColor: byte);
begin
  if (AX >= 0) and (AX < HUD_WIDTH) and (AY >= 0) and (AY < HUD_HEIGHT) then
    TVideoDataRoutines.screens[SCN_HUD][AY * HUD_WIDTH + AX] := AColor;
end;

//==============================================================================
//
// RX_HudDrawPatchStencil
// Draws a patch only over what has already been drawn (V_DrawPatchStencil of
// Rad-X with the stencil 0: the empty pixels of the HUD screen stay empty)
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawPatchStencil(AX, AY: integer; const APatch: Ppatch_t);
var
  LCol: integer;
  LColumn: Pcolumn_t;
  LSource: PByte;
  LCount: integer;
  LYy: integer;
  LDest: PByte;
begin
  AY := AY - APatch.topoffset;
  AX := AX - APatch.leftoffset;
  for LCol := 0 to APatch.width - 1 do
  begin
    if (AX + LCol < 0) or (AX + LCol >= HUD_WIDTH) then
      continue;
    LColumn := Pcolumn_t(NativeUInt(APatch) + NativeUInt(APatch.columnofs[LCol]));
    while LColumn.topdelta <> $ff do
    begin
      LSource := PByte(NativeUInt(LColumn) + 3);
      LYy := AY + LColumn.topdelta;
      LCount := LColumn.length;
      while LCount > 0 do
      begin
        if (LYy >= 0) and (LYy < HUD_HEIGHT) then
        begin
          LDest := @TVideoDataRoutines.screens[SCN_HUD][LYy * HUD_WIDTH + AX + LCol];
          if LDest^ <> 0 then
            LDest^ := LSource^;
        end;
        inc(LSource);
        inc(LYy);
        dec(LCount);
      end;
      LColumn := Pcolumn_t(NativeUInt(LColumn) + NativeUInt(LColumn.length) + 4);
    end;
  end;
end;

//==============================================================================
//
// RX_HudDrawTime
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawTime(const AX, AY: integer);
var
  LClock: TRadixHudClock;
begin
  LClock := TRadixHudGauges.Clock(TTickState.LevelTime);
  if LClock.Overflow then
    TRadixMenuFontRoutines.M_WriteSmallText(AX, AY, 'SUCKS', SCN_HUD) // JVAL 20200316 - SUCKS easter egg
  else
  begin
    TRadixMenuFontRoutines.M_WriteSmallText(AX, AY, TDelphiRoutines.IntToStrZfill(2, LClock.Minutes) + ':', SCN_HUD);
    TRadixMenuFontRoutines.M_WriteSmallText(AX + 14, AY, TDelphiRoutines.IntToStrZfill(2, LClock.Seconds), SCN_HUD);
  end;
end;

//==============================================================================
//
// RX_HudDrawSpeedIndicator
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawSpeedIndicator(const AX, AY: integer; const AColumn: Pspeedindicatorcolumn_t; const AUp: boolean);
var
  LBars: TRadixSpeedBars;
  LIndex, LSecondIndex: integer;
  LXpos: integer;
begin
  if not Assigned(TRadixHudData.hud_player.mo) then
    exit;
  LBars := TRadixHudGauges.SpeedBars(TRadixHudData.hud_player.mo.momx, TRadixHudData.hud_player.mo.momy, TRadixHudData.hud_player.mo.momz, AUp);
  LXpos := AX;
  for LIndex := 0 to LBars.Count - 1 do
  begin
    for LSecondIndex := 0 to 6 do
      RX_HudPutPixel(LXpos, AY + LSecondIndex, AColumn[LSecondIndex]);
    LXpos := LXpos + LBars.Step;
  end;
end;

//==============================================================================
//
// PIT_AddRadarThing
//
//==============================================================================
class function TRadixHudRoutines.PIT_AddRadarThing(AThing: Pmobj_t): boolean;
begin
  if AThing.health > 0 then
  begin
    if AThing.flags2_ex and MF2_EX_FRIEND <> 0 then
    begin
      if TRadixHudData.radar_friendlist.count < MAXRADARTHINGS then
      begin
        TRadixHudData.radar_friendlist.things[TRadixHudData.radar_friendlist.count] := AThing;
        inc(TRadixHudData.radar_friendlist.count);
      end;
    end
    else if AThing.flags and MF_COUNTKILL <> 0 then
    begin
      if TRadixHudData.radar_list.count < MAXRADARTHINGS then
      begin
        TRadixHudData.radar_list.things[TRadixHudData.radar_list.count] := AThing;
        inc(TRadixHudData.radar_list.count);
      end;
    end;
  end;
  result := true;
end;

//==============================================================================
//
// RX_HudReplaceColor
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudReplaceColor(const AX1, AY1, AX2, AY2: integer; const AOldcolor, ANewcolor: byte);
var
  LIndex, LSecondIndex: integer;
  LPb: PByte;
begin
  for LSecondIndex := AY1 to AY2 do
    if (LSecondIndex >= 0) and (LSecondIndex < HUD_HEIGHT) then
      for LIndex := AX1 to AX2 do
        if (LIndex >= 0) and (LIndex < HUD_WIDTH) then
        begin
          LPb := @TVideoDataRoutines.screens[SCN_HUD][LSecondIndex * HUD_WIDTH + LIndex];
          if LPb^ = AOldcolor then
            LPb^ := ANewcolor;
        end;
end;

//==============================================================================
//
// RX_DrawRadar
//
//==============================================================================
class procedure TRadixHudRoutines.RX_DrawRadar(const AX, AY: integer; const ARange: integer);
var
  LR: int64;
  LXl, LXh, LYl, LYh: integer;
  LBx, LBy: integer;
  LNewcolor: byte;
  LAn: angle_t;
  LAsin, LAcos: fixed_t;
  LMo: Pmobj_t;

  procedure _draw_list(const ALst: radarlist_t; const AColor: byte);
  var
    LIndex: integer;
    LDx, LDy: integer;
  begin
    for LIndex := 0 to ALst.count - 1 do
      if TRadixHudGauges.RadarOffset(LMo.x, LMo.y, ALst.things[LIndex].x, ALst.things[LIndex].y, LAsin, LAcos, ARange, LDx, LDy) then
        RX_HudPutPixel(AX + LDx, AY + LDy, AColor);
  end;

begin
  LMo := TRadixHudData.hud_player.mo;
  if not Assigned(LMo) then
    exit;

  if TRadixHudGauges.RadarJammed(TRadixHudData.hud_player.playerstate = PST_DEAD, TRadixHudData.hud_radix.scannerjam, TTickState.LevelTime) then
  begin
    RX_HudReplaceColor(AX - ARange - 1, AY - ARange, AX + ARange + 1, AY + ARange,
      TRadixHudGauges.RADAR_BASE_COLOR, TRadixHudGauges.RADAR_JAMMED_COLOR);
    exit;
  end;

  // JVAL: 20200424 - Radar glow effect
  LNewcolor := TRadixHudGauges.RadarGlowColor(TTickState.LevelTime);
  if LNewcolor <> TRadixHudGauges.RADAR_BASE_COLOR then
    RX_HudReplaceColor(AX - ARange - 1, AY - ARange, AX + ARange + 1, AY + ARange,
      TRadixHudGauges.RADAR_BASE_COLOR, LNewcolor);

  LR := ARange * 128 * FRACUNIT;
  LXl := TEngineMapBlockRoutines.MapBlockIntX(int64(LMo.x) - LR - int64(TSetupBaseRoutines.bmaporgx));
  LXh := TEngineMapBlockRoutines.MapBlockIntX(int64(LMo.x) + LR - int64(TSetupBaseRoutines.bmaporgx));
  LYl := TEngineMapBlockRoutines.MapBlockIntY(int64(LMo.y) - LR - int64(TSetupBaseRoutines.bmaporgy));
  LYh := TEngineMapBlockRoutines.MapBlockIntY(int64(LMo.y) + LR - int64(TSetupBaseRoutines.bmaporgy));

  TRadixHudData.radar_list.count := 0;
  TRadixHudData.radar_friendlist.count := 0;
  for LBx := LXl to LXh do
    for LBy := LYl to LYh do
      TMapUtilRoutines.P_BlockThingsIterator(LBx, LBy, PIT_AddRadarThing);

  RX_HudPutPixel(AX, AY, TRadixHudData.hud_blue);

  LAn := (ANG90 - LMo.angle) div FRACUNIT;
  LAsin := TEngineTableRoutines.fixedsine[LAn];
  LAcos := TEngineTableRoutines.fixedcosine[LAn];
  _draw_list(TRadixHudData.radar_friendlist, TRadixHudData.hud_lightblue);
  _draw_list(TRadixHudData.radar_list, TRadixHudData.hud_yellow);
end;

//==============================================================================
//
// RX_HudDrawBar
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawBar(const AX, AY: integer; const ABar: Ppatch_t; const APct: integer);
var
  LIndex, LSecondIndex: integer;
  LFill: integer;
  LB: byte;
begin
  LFill := TRadixHudGauges.BarFill(ABar.width, APct);
  if LFill = 0 then
    exit;

  LB := TVideoDataRoutines.screens[SCN_HUD][HUD_WIDTH * AY + AX]; // JVAL: 20200316 - Keep background color
  TVideoRoutines.V_DrawPatch(AX, AY, SCN_HUD, ABar, false);

  // Fill with background color:
  for LSecondIndex := AY to AY + ABar.height - 1 do
    for LIndex := LFill to ABar.width - 1 do
      RX_HudPutPixel(AX + LIndex, LSecondIndex, LB);
end;

//==============================================================================
//
// RX_HudDrawPowerUpIcons
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawPowerUpIcons;
begin
  // Rapid shield icon
  if TRadixHudGauges.PowerUpVisible(TRadixHudData.hud_radix.radixpowers[Ord(rpu_rapidshield)]) then
    TVideoRoutines.V_DrawPatch(300, 22, SCN_HUD, TRadixHudData.PowerUpIcons[0], false);

  // Rapid energy icon
  if TRadixHudGauges.PowerUpVisible(TRadixHudData.hud_radix.radixpowers[Ord(rpu_rapidenergy)]) then
    TVideoRoutines.V_DrawPatch(300, 42, SCN_HUD, TRadixHudData.PowerUpIcons[1], false);

  // Maneuver jets icon
  if TRadixHudGauges.PowerUpVisible(TRadixHudData.hud_radix.radixpowers[Ord(rpu_maneuverjets)]) then
    TVideoRoutines.V_DrawPatch(300, 62, SCN_HUD, TRadixHudData.PowerUpIcons[2], false);

  // Ultra shields icon
  if TRadixHudData.hud_player.health > TRadixPlayerStateRoutines.PLAYERSPAWNSHIELD then
    TVideoRoutines.V_DrawPatch(300, 82, SCN_HUD, TRadixHudData.PowerUpIcons[3], false);

  // ALDS icon
  if TRadixHudGauges.PowerUpVisible(TRadixHudData.hud_radix.radixpowers[Ord(rpu_alds)]) then
    TVideoRoutines.V_DrawPatch(300, 102, SCN_HUD, TRadixHudData.PowerUpIcons[4], false);
end;

//==============================================================================
//
// RX_HudDrawPlasmaBall
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawPlasmaBall;
begin
  TVideoRoutines.V_DrawPatch(282, 0, SCN_HUD, TRadixHudData.PlasmaIcon, false);
  TRadixMenuFontRoutines.M_WriteSmallText(305, 4, TDelphiRoutines.IntToStrZfill(2, TRadixHudData.hud_radix.plasmabombs), SCN_HUD);
end;

//==============================================================================
//
// RX_HudDrawRestartMessage
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawRestartMessage;
begin
  if TRadixHudData.hud_player.playerstate = PST_DEAD then
    TRadixMenuFontRoutines.M_WriteSmallTextCenter(76, S_PRESS_SPACE_RESTART, SCN_HUD);
end;

//==============================================================================
//
// RX_HudDrawCrossHair
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawCrossHair(const AWithstatusbar: boolean);
var
  LP: Ppatch_t;
begin
  if not radix_drawcrosshair then
    exit;

  if TAutomapRoutines.amstate = am_only then
    exit;

  if TRadixHudData.hud_player.playerstate = PST_DEAD then
    exit;

  LP := TRadixHudData.crosshairs[TRadixHudGauges.CrossHairIndex(Assigned(TRadixHudData.hud_radix.plinetarget), TTickState.LevelTime, TRadixHudData.hud_radix.pcrosstic)];
  if AWithstatusbar then
    TVideoRoutines.V_DrawPatch(160 - LP.width div 2, 100 - (STATUSBAR_HEIGHT + LP.height) div 2, SCN_HUD, LP, false)
  else
    TVideoRoutines.V_DrawPatch(160 - LP.width div 2, 100 - LP.height div 2, SCN_HUD, LP, false);
end;

//==============================================================================
//
// RX_HudDrawKeys
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawKeys(const AX, AY: integer; const AKbar: Ppatch_t);
var
  LIndex: integer;
begin
  if not radix_drawkeybar then
    exit;

  TVideoRoutines.V_DrawPatch(AX, AY, SCN_HUD, AKbar, false);
  for LIndex := 0 to Ord(NUMCARDS) - 1 do
    if TRadixHudData.hud_player.cards[LIndex] then
      TVideoRoutines.V_DrawPatch(AX + LIndex * 8 + 2, AY + 2, SCN_HUD, TRadixHudData.stkeys[LIndex], false);
end;

//==============================================================================
//
// RX_HudReadyWeapon
//
//==============================================================================
class function TRadixHudRoutines.RX_HudReadyWeapon: integer;
begin
  result := Ord(TRadixHudData.hud_player.readyweapon);
  if (result < 0) or (result > 8) then
    result := 0;
end;

//==============================================================================
//
// RX_HudDrawKills
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawKills(const AX1, AX2, AY: integer);
begin
  TRadixMenuFontRoutines.M_WriteSmallText(AX1, AY, TDelphiRoutines.IntToStrZfill(3, TDelphiRoutines.GetIntegerInRange(TRadixHudData.hud_player.killcount, 0, 999)), SCN_HUD);
  TRadixMenuFontRoutines.M_WriteSmallText(AX2, AY, TDelphiRoutines.IntToStrZfill(3, TDelphiRoutines.GetIntegerInRange(TTickRoutines.P_World.Totals.Kills, 0, 999)), SCN_HUD);
end;

//==============================================================================
//
// RX_HudDrawWeaponLevel
// The level of the neutron cannons or of the spreader beside the ready weapon
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawWeaponLevel(const AX, AY: integer);
var
  LLevel: integer;
begin
  if RX_HudReadyWeapon = Ord(rwp_neutroncannons) then
    LLevel := TRadixHudData.hud_radix.neutroncannonlevel
  else if RX_HudReadyWeapon = Ord(rwp_plasmaspreader) then
    LLevel := TRadixHudData.hud_radix.neutronspreaderlevel
  else
    exit;
  LLevel := TDelphiRoutines.GetIntegerInRange(LLevel, 0, MAXNEUTRONCANNONLEVEL - 1);
  TVideoRoutines.V_DrawPatch(AX, AY, SCN_HUD, TRadixHudData.WeaponNumUse[neutronfirelevel[LLevel]], false);
end;

//==============================================================================
//
// RX_HudDrawerStatusbar
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawerStatusbar;
const
  SB_Y = 200 - STATUSBAR_HEIGHT;
var
  LP: Ppatch_t;
  LIndex: integer;
begin
  // Draw statusbar
  TVideoRoutines.V_DrawPatch(0, SB_Y, SCN_HUD, TRadixHudData.statusbarimage, false);

  // Draw ready weapon
  TVideoRoutines.V_DrawPatch(5, SB_Y + 4, SCN_HUD, TRadixHudData.weaponimages[RX_HudReadyWeapon], false);
  RX_HudDrawWeaponLevel(60, SB_Y + 4);

  // Draw weapon indicators
  for LIndex := 0 to 8 do
  begin
    if Ord(TRadixHudData.hud_player.readyweapon) = LIndex then
      LP := TRadixHudData.WeaponNumUse[LIndex]
    else if LIndex > 6 then
      continue
    else if TRadixHudData.hud_player.weaponowned[LIndex] <> 0 then
      LP := TRadixHudData.WeaponNumOn[LIndex]
    else
      LP := TRadixHudData.WeaponNumOff[LIndex];
    TVideoRoutines.V_DrawPatch(6 + weaponxlatpos[LIndex] * 8, SB_Y + 31, SCN_HUD, LP, false);
  end;

  // Draw kills
  RX_HudDrawKills(204, 227, SB_Y + 30);

  // Draw threat indicator
  TVideoRoutines.V_DrawPatch(290, SB_Y + 16, SCN_HUD, TRadixHudData.treatimages[TRadixHudGauges.ThreatLit(TRadixHudData.hud_radix.threat, TTickState.LevelTime)], false);

  // Draw armor, shield and energy bars
  RX_HudDrawBar(189, SB_Y + 7, TRadixHudData.ArmourBar, TRadixHudData.hud_player.armorpoints);
  RX_HudDrawBar(189, SB_Y + 14, TRadixHudData.ShieldBar, TRadixHudData.hud_player.health);
  RX_HudDrawBar(189, SB_Y + 21, TRadixHudData.EnergyBar, TRadixHudData.hud_radix.energy);

  // Draw time
  RX_HudDrawTime(93, SB_Y + 30);

  // Draw speed indicator
  RX_HudDrawSpeedIndicator(128, SB_Y + 30, @statusbarspeed, true);

  // Draw radar
  RX_DrawRadar(269, SB_Y + 19, 12);

  // Draw ammo
  TRadixMenuFontRoutines.M_WriteSmallText(96, SB_Y + 8, TDelphiRoutines.itoa(TRadixHudData.hud_player.ammo[0]), SCN_HUD);
  TRadixMenuFontRoutines.M_WriteSmallText(145, SB_Y + 8, TDelphiRoutines.itoa(TRadixHudData.hud_player.ammo[1]), SCN_HUD);
  TRadixMenuFontRoutines.M_WriteSmallText(96, SB_Y + 19, TDelphiRoutines.itoa(TRadixHudData.hud_player.ammo[2]), SCN_HUD);
  TRadixMenuFontRoutines.M_WriteSmallText(145, SB_Y + 19, TDelphiRoutines.itoa(TRadixHudData.hud_player.ammo[3]), SCN_HUD);
  case Ord(TItemsState.weaponinfo[RX_HudReadyWeapon].ammo) of
    0: TVideoRoutines.V_DrawPatch(75, SB_Y + 8, SCN_HUD, TRadixHudData.statammo[0], false);
    1: TVideoRoutines.V_DrawPatch(124, SB_Y + 8, SCN_HUD, TRadixHudData.statammo[1], false);
    2: TVideoRoutines.V_DrawPatch(75, SB_Y + 19, SCN_HUD, TRadixHudData.statammo[2], false);
    3: TVideoRoutines.V_DrawPatch(124, SB_Y + 19, SCN_HUD, TRadixHudData.statammo[3], false);
  end;

  // Draw power up icons
  RX_HudDrawPowerUpIcons;

  // Draw plasma balls
  RX_HudDrawPlasmaBall;

  // Gravity wave shots left
  if RX_HudReadyWeapon = Ord(rwp_gravitywave) then
    TRadixMenuFontRoutines.M_WriteSmallText(55, SB_Y + 16, TDelphiRoutines.IntToStrZfill(2, TRadixHudData.hud_radix.gravitywave), SCN_HUD);

  // Draw restart message if the player is dead
  RX_HudDrawRestartMessage;

  // Draw crosshair
  RX_HudDrawCrossHair(true);

  // Draw keycards
  RX_HudDrawKeys(11, 151, TRadixHudData.skeybar);
end;

//==============================================================================
//
// RX_HudDrawerCockpit
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawerCockpit(const AFull: boolean);
var
  LP: Ppatch_t;
  LIndex: integer;
begin
  // Draw cockpit
  TVideoRoutines.V_DrawPatch(0, 0, SCN_HUD, TRadixHudData.cockpit, false);
  if not AFull then
    TDelphiRoutines.ZeroMemory(TVideoDataRoutines.screens[SCN_HUD], HUD_WIDTH * COCKPIT_UP_PART);

  // Draw ready weapon
  TVideoRoutines.V_DrawPatch(23, 142, SCN_HUD, TRadixHudData.weaponimages[RX_HudReadyWeapon], false);
  RX_HudDrawWeaponLevel(78, 142);

  // Draw weapon indicators
  for LIndex := 0 to 8 do
  begin
    if Ord(TRadixHudData.hud_player.readyweapon) = LIndex then
      LP := TRadixHudData.WeaponNumUse[LIndex]
    else if (LIndex <= 6) and (TRadixHudData.hud_player.weaponowned[LIndex] <> 0) then
      LP := TRadixHudData.WeaponNumOn[LIndex]
    else
      continue; // Already in cockpit patch
    RX_HudDrawPatchStencil(26 + weaponxlatpos[LIndex] * 8, 162, LP);
  end;

  // Draw kills
  RX_HudDrawKills(145, 168, 141);

  // Draw threat indicator
  if AFull then
    TVideoRoutines.V_DrawPatch(147, 23, SCN_HUD, TRadixHudData.treatimages[TRadixHudGauges.ThreatLit(TRadixHudData.hud_radix.threat, TTickState.LevelTime)], false);

  // Draw armor, shield and energy bars
  RX_HudDrawBar(202, 156, TRadixHudData.ArmourBar, TRadixHudData.hud_player.armorpoints);
  RX_HudDrawBar(202, 171, TRadixHudData.ShieldBar, TRadixHudData.hud_player.health);
  RX_HudDrawBar(233, 186, TRadixHudData.EnergyBar, TRadixHudData.hud_radix.energy);

  // Draw time
  RX_HudDrawTime(107, 183);

  // Draw speed indicator
  RX_HudDrawSpeedIndicator(136, 148, @TRadixHudData.cockpitspeed, false);

  // Draw radar
  RX_DrawRadar(163, 171, 15);

  // Draw ammo
  TRadixMenuFontRoutines.M_WriteSmallText(31, 174, TDelphiRoutines.itoa(TRadixHudData.hud_player.ammo[0]), SCN_HUD);
  TRadixMenuFontRoutines.M_WriteSmallText(74, 174, TDelphiRoutines.itoa(TRadixHudData.hud_player.ammo[1]), SCN_HUD);
  TRadixMenuFontRoutines.M_WriteSmallText(31, 185, TDelphiRoutines.itoa(TRadixHudData.hud_player.ammo[2]), SCN_HUD);
  TRadixMenuFontRoutines.M_WriteSmallText(74, 185, TDelphiRoutines.itoa(TRadixHudData.hud_player.ammo[3]), SCN_HUD);
  case Ord(TItemsState.weaponinfo[RX_HudReadyWeapon].ammo) of
    0: RX_HudDrawPatchStencil(10, 174, TRadixHudData.statammo[0]);
    1: RX_HudDrawPatchStencil(53, 174, TRadixHudData.statammo[1]);
    2: RX_HudDrawPatchStencil(10, 185, TRadixHudData.statammo[2]);
    3: RX_HudDrawPatchStencil(54, 185, TRadixHudData.statammo[3]);
  end;

  // Draw power up icons
  RX_HudDrawPowerUpIcons;

  // Draw plasma balls
  RX_HudDrawPlasmaBall;

  // Gravity wave shots left
  if RX_HudReadyWeapon = Ord(rwp_gravitywave) then
    TRadixMenuFontRoutines.M_WriteSmallText(73, 154, TDelphiRoutines.IntToStrZfill(2, TRadixHudData.hud_radix.gravitywave), SCN_HUD);

  // Draw restart message if the player is dead
  RX_HudDrawRestartMessage;

  // Draw crosshair
  RX_HudDrawCrossHair(false);

  // Draw keycards
  RX_HudDrawKeys(204, 134, TRadixHudData.ckeybar);
end;

//==============================================================================
//
// RX_HudDrawerSmall
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawerSmall;
begin
  // Draw armor, shield and energy bars
  RX_HudDrawBar(2, 200 - 21, TRadixHudData.ArmourBar, TRadixHudData.hud_player.armorpoints);
  RX_HudDrawBar(2, 200 - 14, TRadixHudData.ShieldBar, TRadixHudData.hud_player.health);
  RX_HudDrawBar(2, 200 - 7, TRadixHudData.EnergyBar, TRadixHudData.hud_radix.energy);

  // Draw power up icons
  RX_HudDrawPowerUpIcons;

  // Draw plasma balls
  RX_HudDrawPlasmaBall;

  // Draw restart message if the player is dead
  RX_HudDrawRestartMessage;

  // Draw crosshair
  RX_HudDrawCrossHair(false);
end;

//==============================================================================
//
// RX_HudDrawer
//
//==============================================================================
class procedure TRadixHudRoutines.RX_HudDrawer;
var
  LMode: TRadixHudMode;
begin
  TRadixHudData.hud_player := @TGameSession.Players[TGameSession.ConsolePlayer];
  TRadixHudData.hud_radix := TRadixPlayerStateRoutines.RX_PlayerState(TRadixHudData.hud_player);

  LMode := TRadixHudGauges.Mode(TRendererMain.screenblocks, TAutomapRoutines.amstate = am_only, TRadixHudData.hud_player.playerstate = PST_DEAD);
  if LMode = rhmNone then
    exit;

  RX_InitRadixHud;

  // SCN_HUD is the temporary screen of the engine (others draw on it between two frames): the
  // display is drawn again at every frame, not only at the first one of an interpolation
  TDelphiRoutines.ZeroMemory(TVideoDataRoutines.screens[SCN_HUD], HUD_WIDTH * HUD_HEIGHT);
  case LMode of
    rhmRestartOnly: RX_HudDrawRestartMessage;
    rhmCockpit: RX_HudDrawerCockpit(true);
    rhmHalfCockpit: RX_HudDrawerCockpit(false);
    rhmSmall: RX_HudDrawerSmall;
  else
    RX_HudDrawerStatusbar;
  end;

  TVideoRoutines.V_CopyRectTransparent(0, 0, SCN_HUD, HUD_WIDTH, HUD_HEIGHT, 0, 0, SCN_FG, true);
end;

end.
