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

{$I Doom32.inc}

unit p_lights;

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
    //==============================================================================
    //
    // P_SpawnFireFlicker
    //
    //==============================================================================
    class procedure P_SpawnFireFlicker(sector: Psector_t); static;
    //==============================================================================
    //
    // P_SpawnLightFlash
    //
    //==============================================================================
    class procedure P_SpawnLightFlash(sector: Psector_t); static;
    //==============================================================================
    //
    // T_StrobeFlash
    //
    //==============================================================================
    class procedure T_StrobeFlash(flash: Pstrobe_t); static;
    //==============================================================================
    //
    // P_SpawnStrobeFlash
    //
    //==============================================================================
    class procedure P_SpawnStrobeFlash(sector: Psector_t; fastOrSlow, inSync: integer); static;
    //==============================================================================
    //
    // EV_StartLightStrobing
    //
    //==============================================================================
    class function EV_StartLightStrobing(line: Pline_t): integer; static;
    //==============================================================================
    //
    // EV_TurnTagLightsOff
    //
    //==============================================================================
    class function EV_TurnTagLightsOff(line: Pline_t): integer; static;
    //==============================================================================
    //
    // EV_LightTurnOn
    //
    //==============================================================================
    class function EV_LightTurnOn(line: Pline_t; bright: integer): integer; static;
    //==============================================================================
    //
    // T_Glow
    //
    //==============================================================================
    class procedure T_Glow(g: Pglow_t); static;
    //==============================================================================
    //
    // P_SpawnGlowingLight
    //
    //==============================================================================
    class procedure P_SpawnGlowingLight(sector: Psector_t); static;
    //==============================================================================
    //
    // T_LightFlash
    //
    //==============================================================================
    class procedure T_LightFlash(flash: Plightflash_t); static;
    //==============================================================================
    //
    // T_FireFlicker
    //
    //==============================================================================
    class procedure T_FireFlicker(flick: Pfireflicker_t); static;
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
class procedure TLightRoutines.T_FireFlicker(flick: Pfireflicker_t);
begin
  TLightFireFlicker.Tick(flick.count, flick.sector.lightlevel, flick.minlight, flick.maxlight,
    LightFlickerRules, LightRandom);
end;

//==============================================================================
//
// P_SpawnFireFlicker
//
//==============================================================================
class procedure TLightRoutines.P_SpawnFireFlicker(sector: Psector_t);
var
  flick: Pfireflicker_t;
  maxlight: integer;
  minlight: integer;
  count: integer;
begin
  // Note that we are resetting sector attributes.
  // Nothing special about it during gameplay.
  sector.special := TSpecGameRules.SectorSpecialAfterLight(sector.special);

  flick := Z_Malloc(SizeOf(fireflicker_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@flick.thinker);

  flick.thinker._function.acp1 := @T_FireFlicker;
  flick.sector := sector;
  TLightFireFlicker.Initialize(TEngineLightSector.Wrap(sector), LightFlickerRules,
    maxlight, minlight, count);
  flick.maxlight := maxlight;
  flick.minlight := minlight;
  flick.count := count;
end;

//==============================================================================
//
// BROKEN LIGHT FLASHING
//
// T_LightFlash
// Do flashing lights.
//
//==============================================================================
class procedure TLightRoutines.T_LightFlash(flash: Plightflash_t);
begin
  TLightFlash.Tick(flash.count, flash.sector.lightlevel, flash.maxlight, flash.minlight,
    flash.maxtime, flash.mintime, LightRandom);
end;

//==============================================================================
//
// P_SpawnLightFlash
// After the map has been loaded, scan each sector
// for specials that spawn thinkers
//
//==============================================================================
class procedure TLightRoutines.P_SpawnLightFlash(sector: Psector_t);
var
  flash: Plightflash_t;
  maxlight: integer;
  minlight: integer;
  maxtime: integer;
  mintime: integer;
  count: integer;
begin
  // nothing special about it during gameplay
  sector.special := TSpecGameRules.SectorSpecialAfterLight(sector.special);

  flash := Z_Malloc(SizeOf(lightflash_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@flash.thinker);

  flash.thinker._function.acp1 := @T_LightFlash;
  flash.sector := sector;
  TLightFlash.Initialize(TEngineLightSector.Wrap(sector), LightRandom,
    maxlight, minlight, maxtime, mintime, count);
  flash.maxlight := maxlight;
  flash.minlight := minlight;
  flash.maxtime := maxtime;
  flash.mintime := mintime;
  flash.count := count;
end;

//==============================================================================
//
// STROBE LIGHT FLASHING
//
// T_StrobeFlash
//
//==============================================================================
class procedure TLightRoutines.T_StrobeFlash(flash: Pstrobe_t);
begin
  TLightStrobe.Tick(flash.count, flash.sector.lightlevel, flash.minlight, flash.maxlight,
    flash.darktime, flash.brighttime);
end;

//==============================================================================
//
// P_SpawnStrobeFlash
// After the map has been loaded, scan each sector
// for specials that spawn thinkers
//
//==============================================================================
class procedure TLightRoutines.P_SpawnStrobeFlash(sector: Psector_t; fastOrSlow, inSync: integer);
var
  flash: Pstrobe_t;
  maxlight: integer;
  minlight: integer;
  darktime: integer;
  brighttime: integer;
  count: integer;
begin
  flash := Z_Malloc(SizeOf(strobe_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@flash.thinker);

  flash.sector := sector;
  TLightStrobe.Initialize(TEngineLightSector.Wrap(sector), fastOrSlow, inSync <> 0, LightRandom,
    maxlight, minlight, darktime, brighttime, count);
  flash.darktime := darktime;
  flash.brighttime := brighttime;
  flash.thinker._function.acp1 := @T_StrobeFlash;
  flash.maxlight := maxlight;
  flash.minlight := minlight;

  // nothing special about it during gameplay
  sector.special := TSpecGameRules.SectorSpecialAfterLight(sector.special);

  flash.count := count;
end;

//==============================================================================
// EV_StartLightStrobing
//
// Start strobing lights (usually from a trigger)
//
//==============================================================================
class function TLightRoutines.EV_StartLightStrobing(line: Pline_t): integer;
var
  secnum: integer;
  sec: Psector_t;
begin
  result := 0;
  secnum := -1;
  repeat
    secnum := TSpecBaseRoutines.P_FindSectorFromLineTag(line, secnum);

    if secnum >= 0 then
    begin
      result := 1;
      sec := @sectors[secnum];
      if not TSpecGameRules.LightingBusy(sec) then
        P_SpawnStrobeFlash(sec, SLOWDARK, 0);
    end;
  until secnum < 0;
end;

//==============================================================================
// EV_TurnTagLightsOff
//
// TURN LINE'S TAG LIGHTS OFF
//
//==============================================================================
class function TLightRoutines.EV_TurnTagLightsOff(line: Pline_t): integer;
var
  i: integer;
  sector: Psector_t;
begin
  result := 0;
  for i := 0 to numsectors - 1 do
  begin
    sector := @sectors[i];
    if sector.tag = line.tag then
    begin
      result := 1;
      // the lowest light level among the sector and its neighbors
      sector.lightlevel := TLightNeighbors.Lowest(TEngineLightSector.Wrap(sector), sector.lightlevel);
    end;
  end;
end;

//==============================================================================
// EV_LightTurnOn
//
// TURN LINE'S TAG LIGHTS ON
//
//==============================================================================
class function TLightRoutines.EV_LightTurnOn(line: Pline_t; bright: integer): integer;
var
  i: integer;
  sector: Psector_t;
begin
  result := 0;
  for i := 0 to numsectors - 1 do
  begin
    sector := @sectors[i];
    if sector.tag = line.tag then
    begin
      result := 1;
      // bright = 0 means to search
      // for highest light level
      // surrounding sector
      if bright = 0 then
        bright := TLightNeighbors.HighestAbove(TEngineLightSector.Wrap(sector), bright);
      sector.lightlevel := bright;
    end;
  end;
end;

//==============================================================================
// T_Glow
//
// Spawn glowing light
//
//==============================================================================
class procedure TLightRoutines.T_Glow(g: Pglow_t);
begin
  TLightGlow.Tick(g.sector.lightlevel, g.minlight, g.maxlight, g.direction);
end;

//==============================================================================
//
// P_SpawnGlowingLight
//
//==============================================================================
class procedure TLightRoutines.P_SpawnGlowingLight(sector: Psector_t);
var
  g: Pglow_t;
  minlight: integer;
  maxlight: integer;
  direction: integer;
begin
  g := Z_Malloc(SizeOf(glow_t), PU_LEVSPEC, nil);

  TTickRoutines.P_AddThinker(@g.thinker);

  g.sector := sector;
  TLightGlow.Initialize(TEngineLightSector.Wrap(sector), minlight, maxlight, direction);
  g.minlight := minlight;
  g.maxlight := maxlight;
  g.thinker._function.acp1 := @T_Glow;
  g.direction := direction;

  sector.special := TSpecGameRules.SectorSpecialAfterLight(sector.special);
end;

end.
