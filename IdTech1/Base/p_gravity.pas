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
//  Custom gravity
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_gravity;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_local,
  p_mobj_h,
  r_defs;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TGravityRoutines = class sealed
  public
    /// <summary>The gravity that pulls the mobj, by the engine version of the game being played</summary>
    class function P_GetMobjGravity(const AMo: Pmobj_t): fixed_t; static;
    /// <summary>The gravity of the sector, by the engine version of the game being played</summary>
    class function P_GetSectorGravity(const ASec: Psector_t): fixed_t; static;
  end;

implementation

uses
  doomdef,
  g_game;

//==============================================================================
//
// P_GetMobjGravity
//
//==============================================================================
class function TGravityRoutines.P_GetMobjGravity(const AMo: Pmobj_t): fixed_t;
begin
  if TGameRoutines.G_PlayingEngineVersion > VERSION204 then
    result := TEngineFixedRoutines.FixedMul(Psubsector_t(AMo.subsector).sector.gravity, AMo.gravity)
  else if TGameRoutines.G_PlayingEngineVersion = VERSION204 then
    result := Psubsector_t(AMo.subsector).sector.gravity
  else
    result := GRAVITY;
end;

//==============================================================================
//
// P_GetSectorGravity
//
//==============================================================================
class function TGravityRoutines.P_GetSectorGravity(const ASec: Psector_t): fixed_t;
begin
  if TGameRoutines.G_PlayingEngineVersion < VERSION204 then
    result := GRAVITY
  else
    result := ASec.gravity;
end;

end.
