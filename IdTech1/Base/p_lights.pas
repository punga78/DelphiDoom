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
//  Handle Sector base lighting effects.
//  Muzzle flash?
//  The thinkers stay records in the zone memory (the savegames copy them as
//  they are); what they compute is in IdTech1\Thinkers (DelphiDoom.Thinkers.Light.*).
//  One copy for Doom, Heretic and Strife: what differs (the sector special after
//  the light is spawned, the check of a sector already busy) is in
//  TSpecGameRules (DelphiDoom.Engine.World.SpecRules of each game).
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_lights;

{$I Doom32.inc}

interface

uses
  p_spec_h,
  DelphiDoom.Engine.World.SpecRules,
  p_spec,
  r_defs,
  z_zone;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TLightRoutines = class sealed
  public
    /// <summary>Makes the light of the sector flicker like fire</summary>
    class procedure P_SpawnFireFlicker(ASector: Psector_t); static;
    /// <summary>Makes the light of the sector flash at random</summary>
    class procedure P_SpawnLightFlash(ASector: Psector_t); static;
    /// <summary>The tic of a strobe light</summary>
    class procedure T_StrobeFlash(AFlash: Pstrobe_t); static;
    /// <summary>Makes the light of the sector strobe</summary>
    class procedure P_SpawnStrobeFlash(ASector: Psector_t; AFastOrSlow, AInSync: integer); static;
    /// <summary>Starts strobing the sectors tagged by the line</summary>
    class function EV_StartLightStrobing(ALine: Pline_t): integer; static;
    /// <summary>Turns off the lights of the sectors tagged by the line</summary>
    class function EV_TurnTagLightsOff(ALine: Pline_t): integer; static;
    /// <summary>Turns on the lights of the sectors tagged by the line</summary>
    class function EV_LightTurnOn(ALine: Pline_t; ABright: integer): integer; static;
    /// <summary>The tic of a glowing light</summary>
    class procedure T_Glow(AG: Pglow_t); static;
    /// <summary>Makes the light of the sector glow</summary>
    class procedure P_SpawnGlowingLight(ASector: Psector_t); static;
    /// <summary>The tic of a randomly flashing light</summary>
    class procedure T_LightFlash(AFlash: Plightflash_t); static;
    /// <summary>The tic of a fire flicker light</summary>
    class procedure T_FireFlicker(AFlick: Pfireflicker_t); static;
  end;

implementation

uses
  p_tick,
  p_setup,
  DelphiDoom.Thinkers.Light.Neighbors,
  DelphiDoom.Thinkers.Light.FireFlicker,
  DelphiDoom.Thinkers.Light.Flash,
  DelphiDoom.Thinkers.Light.Strobe,
  DelphiDoom.Thinkers.Light.Glow,
  DelphiDoom.Engine.Light.Sector,
  DelphiDoom.Engine.Light.Services;

//==============================================================================
//
// FIRELIGHT FLICKER
//
// T_FireFlicker
//
//==============================================================================
class procedure TLightRoutines.T_FireFlicker(AFlick: Pfireflicker_t);
begin
  TLightFireFlicker.Tick(AFlick.count, AFlick.sector.lightlevel, AFlick.minlight, AFlick.maxlight,
    LightFlickerRules, LightRandom);
end;

//==============================================================================
//
// P_SpawnFireFlicker
//
//==============================================================================
class procedure TLightRoutines.P_SpawnFireFlicker(ASector: Psector_t);
var
  LFlick: Pfireflicker_t;
  LMaxlight: integer;
  LMinlight: integer;
  LCount: integer;
begin
  // Note that we are resetting sector attributes.
  // Nothing special about it during gameplay.
  ASector.special := TSpecGameRules.SectorSpecialAfterLight(ASector.special);

  LFlick := TZoneRoutines.Z_Malloc(SizeOf(fireflicker_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@LFlick.thinker);

  LFlick.thinker._function.acp1 := @T_FireFlicker;
  LFlick.sector := ASector;
  TLightFireFlicker.Initialize(TEngineLightSector.Wrap(ASector), LightFlickerRules,
    LMaxlight, LMinlight, LCount);
  LFlick.maxlight := LMaxlight;
  LFlick.minlight := LMinlight;
  LFlick.count := LCount;
end;

//==============================================================================
//
// BROKEN LIGHT FLASHING
//
// T_LightFlash
// Do flashing lights.
//
//==============================================================================
class procedure TLightRoutines.T_LightFlash(AFlash: Plightflash_t);
begin
  TLightFlash.Tick(AFlash.count, AFlash.sector.lightlevel, AFlash.maxlight, AFlash.minlight,
    AFlash.maxtime, AFlash.mintime, LightRandom);
end;

//==============================================================================
//
// P_SpawnLightFlash
// After the map has been loaded, scan each sector
// for specials that spawn thinkers
//
//==============================================================================
class procedure TLightRoutines.P_SpawnLightFlash(ASector: Psector_t);
var
  LFlash: Plightflash_t;
  LMaxlight: integer;
  LMinlight: integer;
  LMaxtime: integer;
  LMintime: integer;
  LCount: integer;
begin
  // nothing special about it during gameplay
  ASector.special := TSpecGameRules.SectorSpecialAfterLight(ASector.special);

  LFlash := TZoneRoutines.Z_Malloc(SizeOf(lightflash_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@LFlash.thinker);

  LFlash.thinker._function.acp1 := @T_LightFlash;
  LFlash.sector := ASector;
  TLightFlash.Initialize(TEngineLightSector.Wrap(ASector), LightRandom,
    LMaxlight, LMinlight, LMaxtime, LMintime, LCount);
  LFlash.maxlight := LMaxlight;
  LFlash.minlight := LMinlight;
  LFlash.maxtime := LMaxtime;
  LFlash.mintime := LMintime;
  LFlash.count := LCount;
end;

//==============================================================================
//
// STROBE LIGHT FLASHING
//
// T_StrobeFlash
//
//==============================================================================
class procedure TLightRoutines.T_StrobeFlash(AFlash: Pstrobe_t);
begin
  TLightStrobe.Tick(AFlash.count, AFlash.sector.lightlevel, AFlash.minlight, AFlash.maxlight,
    AFlash.darktime, AFlash.brighttime);
end;

//==============================================================================
//
// P_SpawnStrobeFlash
// After the map has been loaded, scan each sector
// for specials that spawn thinkers
//
//==============================================================================
class procedure TLightRoutines.P_SpawnStrobeFlash(ASector: Psector_t; AFastOrSlow, AInSync: integer);
var
  LFlash: Pstrobe_t;
  LMaxlight: integer;
  LMinlight: integer;
  LDarktime: integer;
  LBrighttime: integer;
  LCount: integer;
begin
  LFlash := TZoneRoutines.Z_Malloc(SizeOf(strobe_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@LFlash.thinker);

  LFlash.sector := ASector;
  TLightStrobe.Initialize(TEngineLightSector.Wrap(ASector), AFastOrSlow, AInSync <> 0, LightRandom,
    LMaxlight, LMinlight, LDarktime, LBrighttime, LCount);
  LFlash.darktime := LDarktime;
  LFlash.brighttime := LBrighttime;
  LFlash.thinker._function.acp1 := @T_StrobeFlash;
  LFlash.maxlight := LMaxlight;
  LFlash.minlight := LMinlight;

  // nothing special about it during gameplay
  ASector.special := TSpecGameRules.SectorSpecialAfterLight(ASector.special);

  LFlash.count := LCount;
end;

//==============================================================================
// EV_StartLightStrobing
//
// Start strobing lights (usually from a trigger)
//
//==============================================================================
class function TLightRoutines.EV_StartLightStrobing(ALine: Pline_t): integer;
var
  LSecnum: integer;
  LSec: Psector_t;
begin
  result := 0;
  LSecnum := -1;
  repeat
    LSecnum := TSpecBaseRoutines.P_FindSectorFromLineTag(ALine, LSecnum);

    if LSecnum >= 0 then
    begin
      result := 1;
      LSec := @TSetupBaseRoutines.sectors[LSecnum];
      if not TSpecGameRules.LightingBusy(LSec) then
        P_SpawnStrobeFlash(LSec, SLOWDARK, 0);
    end;
  until LSecnum < 0;
end;

//==============================================================================
// EV_TurnTagLightsOff
//
// TURN LINE'S TAG LIGHTS OFF
//
//==============================================================================
class function TLightRoutines.EV_TurnTagLightsOff(ALine: Pline_t): integer;
var
  LI: integer;
  LSector: Psector_t;
begin
  result := 0;
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LSector := @TSetupBaseRoutines.sectors[LI];
    if LSector.tag = ALine.tag then
    begin
      result := 1;
      // the lowest light level among the sector and its neighbors
      LSector.lightlevel := TLightNeighbors.Lowest(TEngineLightSector.Wrap(LSector), LSector.lightlevel);
    end;
  end;
end;

//==============================================================================
// EV_LightTurnOn
//
// TURN LINE'S TAG LIGHTS ON
//
//==============================================================================
class function TLightRoutines.EV_LightTurnOn(ALine: Pline_t; ABright: integer): integer;
var
  LI: integer;
  LSector: Psector_t;
begin
  result := 0;
  for LI := 0 to TSetupBaseRoutines.numsectors - 1 do
  begin
    LSector := @TSetupBaseRoutines.sectors[LI];
    if LSector.tag = ALine.tag then
    begin
      result := 1;
      // bright = 0 means to search
      // for highest light level
      // surrounding sector
      if ABright = 0 then
        ABright := TLightNeighbors.HighestAbove(TEngineLightSector.Wrap(LSector), ABright);
      LSector.lightlevel := ABright;
    end;
  end;
end;

//==============================================================================
// T_Glow
//
// Spawn glowing light
//
//==============================================================================
class procedure TLightRoutines.T_Glow(AG: Pglow_t);
begin
  TLightGlow.Tick(AG.sector.lightlevel, AG.minlight, AG.maxlight, AG.direction);
end;

//==============================================================================
//
// P_SpawnGlowingLight
//
//==============================================================================
class procedure TLightRoutines.P_SpawnGlowingLight(ASector: Psector_t);
var
  LG: Pglow_t;
  LMinlight: integer;
  LMaxlight: integer;
  LDirection: integer;
begin
  LG := TZoneRoutines.Z_Malloc(SizeOf(glow_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@LG.thinker);

  LG.sector := ASector;
  TLightGlow.Initialize(TEngineLightSector.Wrap(ASector), LMinlight, LMaxlight, LDirection);
  LG.minlight := LMinlight;
  LG.maxlight := LMaxlight;
  LG.thinker._function.acp1 := @T_Glow;
  LG.direction := LDirection;

  ASector.special := TSpecGameRules.SectorSpecialAfterLight(ASector.special);
end;

end.
