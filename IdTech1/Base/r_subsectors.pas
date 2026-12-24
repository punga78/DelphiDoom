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
//  DESCRIPTION:
//   Subsector precalc
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_subsectors;

interface

uses
  r_defs,
  m_fixed,
  DelphiDoom.Renderer.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #247,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TRendererSubsectors = class sealed
  public
    class var
      map_max_bound: integer;
  public
    //==============================================================================
    //
    // R_PrecalcPointInSubSector
    //
    //==============================================================================
    /// <summary>
    ///   Builds, at level load, a grid of 32 map unit cells covering the vertexes where each cell stores the
    ///   subsector at its center (zone memory, PU_LEVEL), using the configured grid builder and locator; sets
    ///   map_max_bound and prints the hit rate. Stops the game with I_Error if R_ConfigureSubsectorGrid was not
    ///   called or building fails.
    /// </summary>
    class procedure R_PrecalcPointInSubSector; static;
    //==============================================================================
    //
    // R_PointInSubsectorPrecalc
    //
    //==============================================================================
    /// <summary>
    ///   Looks up in the precalculated grid the subsector for the point x, y and returns it, or nil when the point
    ///   lies outside the grid; it is a fast approximation that can be nil or inexact where cells do not fall inside
    ///   a single subsector.
    /// </summary>
    class function R_PointInSubsectorPrecalc(const x: fixed_t; const y: fixed_t): Psubsector_t; static;
    //==============================================================================
    //
    // R_ConfigureSubsectorGrid
    //
    //==============================================================================
    /// <summary>
    ///   Receives from the composition root the grid builder and the point to subsector locator used later by
    ///   R_PrecalcPointInSubSector; must be called before the level is loaded.
    /// </summary>
    class procedure R_ConfigureSubsectorGrid(const ABuilder: IRendererSubsectorGridBuilder;
      const ALocator: IRendererSubsectorLocator); static;
  end;

implementation

uses
  d_delphi,
  i_system,
  DelphiDoom.Renderer.Types,
  p_setup,
  z_zone;

//
// R_PrecalcPointInSubSector
//
type
  pointinsubsector_t = array[0..$FFFF] of Psubsector_t;
  pointinsubsector_p = ^pointinsubsector_t;

const
  POINTINSUBSECTORACCURACY = 32 * FRACUNIT;

type
  /// <summary>Global state of the unit (issue #266, wave 8)</summary>
  TRendererSubsectorsData = class sealed
  public
    class var
      grid_builder: IRendererSubsectorGridBuilder;
      grid_locator: IRendererSubsectorLocator;
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      p_in_ss_size: integer = -1;
    class var
      pointinsubsector: pointinsubsector_p;
      // JVAL: 20200106 - Variables made int64, prevent overflow on big maps (eg Lost Civilization - MAP04)
      p_in_ss_width: int64;
      p_in_ss_height: int64;
      p_in_ss_minx, p_in_ss_miny: int64;
  end;

//==============================================================================
//
// R_PrecalcPointInSubSector
//
//==============================================================================
class procedure TRendererSubsectors.R_PrecalcPointInSubSector;
var
  i: integer;
  vertexx: TArray<Integer>;
  vertexy: TArray<Integer>;
  grid: TRendererSubsectorGrid;
begin
  if (not Assigned(TRendererSubsectorsData.grid_builder)) or (not Assigned(TRendererSubsectorsData.grid_locator)) then
    I_Error('R_PrecalcPointInSubSector(): R_ConfigureSubsectorGrid() was not called');

  TConsolePrinter.Printf('R_PrecalcPointInSubSector: Generating matrix.'#13#10);

  SetLength(vertexx, TSetupBaseRoutines.numvertexes);
  SetLength(vertexy, TSetupBaseRoutines.numvertexes);
  for i := 0 to TSetupBaseRoutines.numvertexes - 1 do
  begin
    vertexx[i] := TSetupBaseRoutines.vertexes[i].x;
    vertexy[i] := TSetupBaseRoutines.vertexes[i].y;
  end;

  try
    grid := TRendererSubsectorsData.grid_builder.Build(vertexx, vertexy, TRendererSubsectorsData.grid_locator);
  except
    on E: ERendererException do
      I_Error('%s', [E.Message]);
  end;

  map_max_bound := grid.MaxBound;
  TRendererSubsectorsData.p_in_ss_minx := grid.MinX;
  TRendererSubsectorsData.p_in_ss_miny := grid.MinY;
  TRendererSubsectorsData.p_in_ss_width := grid.Width;
  TRendererSubsectorsData.p_in_ss_height := grid.Height;

  TRendererSubsectorsData.p_in_ss_size := TRendererSubsectorsData.p_in_ss_width * TRendererSubsectorsData.p_in_ss_height;
  TRendererSubsectorsData.pointinsubsector := TZoneRoutines.Z_Malloc(TRendererSubsectorsData.p_in_ss_size * SizeOf(Psubsector_t), PU_LEVEL, nil);
  TDelphiRoutines.ZeroMemory(TRendererSubsectorsData.pointinsubsector, TRendererSubsectorsData.p_in_ss_size * SizeOf(Psubsector_t));

  // the lookup of the renderer keeps pointers: it is read for every object
  for i := 0 to TRendererSubsectorsData.p_in_ss_size - 1 do
    if grid.Cells[i] >= 0 then
      TRendererSubsectorsData.pointinsubsector[i] := @TSetupBaseRoutines.subsectors[grid.Cells[i]];

  TConsolePrinter.Printf('  Hit rate is %2.2f%s (%d/%d)'#13#10,
    [grid.HitCount / (TRendererSubsectorsData.p_in_ss_width * TRendererSubsectorsData.p_in_ss_height) * 100, '%', grid.HitCount, TRendererSubsectorsData.p_in_ss_width * TRendererSubsectorsData.p_in_ss_height]);
end;

//==============================================================================
//
// R_ConfigureSubsectorGrid
// The builder of the grid of IdTech1\Renderer and the finder of the subsector of a point,
// given by the composition root
//
//==============================================================================
class procedure TRendererSubsectors.R_ConfigureSubsectorGrid(const ABuilder: IRendererSubsectorGridBuilder;
  const ALocator: IRendererSubsectorLocator);
begin
  TRendererSubsectorsData.grid_builder := ABuilder;
  TRendererSubsectorsData.grid_locator := ALocator;
end;
//==============================================================================
//
// R_PointInSubsectorPrecalc
//
//==============================================================================
class function TRendererSubsectors.R_PointInSubsectorPrecalc(const x: fixed_t; const y: fixed_t): Psubsector_t;
var
  idx: integer;
begin
  idx := ((x - TRendererSubsectorsData.p_in_ss_minx) div POINTINSUBSECTORACCURACY) + TRendererSubsectorsData.p_in_ss_width * ((y - TRendererSubsectorsData.p_in_ss_miny) div POINTINSUBSECTORACCURACY);
  if (idx < 0) or (idx >= TRendererSubsectorsData.p_in_ss_size) then
  begin
    result := nil;
    exit;
  end;
  result := TRendererSubsectorsData.pointinsubsector[idx];
end;

end.
