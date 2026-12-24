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
//  Sky rendering.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_sky;

{$I Doom32.inc}

interface

{$IFDEF HEXEN}
uses
  m_fixed;

{$ENDIF}
// SKY, store the number for name.
const
{$IF DEFINED(HEXEN)}
  SKYFLATNAME = 'F_SKY';
{$ELSEIF DEFINED(STRIFE)}
  SKYFLATNAME = 'F_SKY001';
{$ELSE}
  SKYFLATNAME = 'F_SKY1';
{$ENDIF}

  ANGLETOSKYUNIT = 1 shl 22;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSky = class sealed
  public
    class var
      skyflatnum: integer;
{$IFNDEF HEXEN}
      skytexture: integer;
      skytexture1: integer;
      skytexture2: integer;
{$ENDIF}
      skytexturemid: integer;
{$IFDEF HEXEN}
      SkyTexture: integer;
      Sky2Texture: integer;
      Sky1ColumnOffset: fixed_t;
      Sky2ColumnOffset: fixed_t;
      Sky1ScrollDelta: fixed_t;
      Sky2ScrollDelta: fixed_t;
      DoubleSky: boolean;
{$ENDIF}
  public
    //==============================================================================
    //
    // R_InitSkyMap
    //
    //==============================================================================
    /// <summary>
    ///   Sets skytexturemid from the value given by R_ConfigureSky. Stops the game with an error if R_ConfigureSky
    ///   was not called first. Called during renderer initialization.
    /// </summary>
    class procedure R_InitSkyMap; static;
    //==============================================================================
    //
    // R_ConfigureSky
    //
    //==============================================================================
    /// <summary>
    ///   Stores ATextureMid, the vertical texture middle of the sky for the profile of the game, so R_InitSkyMap can
    ///   use it. Called by the composition root with the value from the game profile.
    /// </summary>
    class procedure R_ConfigureSky(const ATextureMid: integer); static;
{$IFDEF HEXEN}
    //==============================================================================
    //
    // R_InitSky
    //
    //==============================================================================
    /// <summary>
    ///   Hexen only: loads the sky settings of map from the map info (the two sky textures, their scroll speeds, the
    ///   double sky flag) and resets both sky column offsets to zero.
    /// </summary>
    class procedure R_InitSky(AMap: integer); static;
{$ENDIF}
  end;

implementation

uses
{$IFDEF HEXEN}
  p_mapinfo,
{$ENDIF}
  i_system;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererSkyData = class sealed
  public
    class var
      sky_texturemid: integer;
      sky_configured: boolean;
  end;

//==============================================================================
//
// R_InitSkyMap
// Called whenever the view size changes.
//
//==============================================================================
class procedure TRendererSky.R_InitSkyMap;
begin
  if not TRendererSkyData.sky_configured then
    I_Error('R_InitSkyMap(): R_ConfigureSky() was not called');
  skytexturemid := TRendererSkyData.sky_texturemid;
end;

{$IFDEF HEXEN}

//==============================================================================
//
// R_InitSky
//
// Called at level load.
//
//==============================================================================
class procedure TRendererSky.R_InitSky(AMap: integer);
begin
  SkyTexture := TMapInfoRoutines.P_GetMapSky1Texture(AMap);
  Sky2Texture := TMapInfoRoutines.P_GetMapSky2Texture(AMap);
  Sky1ScrollDelta := TMapInfoRoutines.P_GetMapSky1ScrollDelta(AMap);
  Sky2ScrollDelta := TMapInfoRoutines.P_GetMapSky2ScrollDelta(AMap);
  Sky1ColumnOffset := 0;
  Sky2ColumnOffset := 0;
  DoubleSky := TMapInfoRoutines.P_GetMapDoubleSky(AMap);
end;
{$ENDIF}

//==============================================================================
//
// R_ConfigureSky
// The height of the middle of the sky texture of the game, given by the composition root
//
//==============================================================================
class procedure TRendererSky.R_ConfigureSky(const ATextureMid: integer);
begin
  TRendererSkyData.sky_texturemid := ATextureMid;
  TRendererSkyData.sky_configured := True;
end;

end.
