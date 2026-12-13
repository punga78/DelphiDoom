{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the trigger grid of a level                        }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of radix_grid.pas of Rad-X. The grid is TRadixTriggerGrid of           }
{  IdTech1\Radix; here the sector of a point is asked to the engine. The position }
{  of a sector (radixmapXmult... of the sector_t of Rad-X) is the one of RMAP  }
{  in radixsectorinfo                                                          }
{                                                                              }
{******************************************************************************}

unit radix_grid;

{$I Doom32.inc}

interface

uses
  r_defs,
  p_mobj_h,
  DelphiDoom.Radix.Level.Types,
  DelphiDoom.Radix.LevelLogic.Types,
  DelphiDoom.Radix.TriggerGrid;

var
  // The grid of the level; nil before the first level is loaded
  radixgrid: TRadixTriggerGrid = nil;

//==============================================================================
//
// RX_InitRadixGrid
// The grid of the level that is being loaded (RGRID and RMAPGRID read)
//
//==============================================================================
procedure RX_InitRadixGrid(const AGrid: TRadixTriggerGridData; const AMappoints: TArray<TRadixLevelMapPoint>);

//==============================================================================
//
// RX_PosInGrid
// The cells of the grid that a craft is in during this tic
//
//==============================================================================
function RX_PosInGrid(const AMo: Pmobj_t): TRadixGridPositions;

//==============================================================================
//
// RX_GridToMap
// Returns the upper-left corner of the grid rect in map coordinates
//
//==============================================================================
function RX_GridToMap(const AGrid_id: integer; var AX, AY: integer): boolean;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixGridRoutines = class sealed
  strict private
    class function RX_SectorPosition(const ASec: Psector_t): TRadixSectorPosition; static;

  public
    /// <summary>The grid of the level that is being loaded (RGRID and RMAPGRID read)</summary>
    class procedure RX_InitRadixGrid(const AGrid: TRadixTriggerGridData; const AMappoints: TArray<TRadixLevelMapPoint>); static;

    /// <summary>The cells of the grid that a craft is in during this tic</summary>
    class function RX_PosInGrid(const AMo: Pmobj_t): TRadixGridPositions; static;

    /// <summary>Returns the upper-left corner of the grid rect in map coordinates</summary>
    class function RX_GridToMap(const AGrid_id: integer; var AX, AY: integer): boolean; static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  m_fixed,
  r_main,
  radix_map_extra;

procedure RX_InitRadixGrid(const AGrid: TRadixTriggerGridData; const AMappoints: TArray<TRadixLevelMapPoint>);
begin
  TRadixGridRoutines.RX_InitRadixGrid(AGrid, AMappoints);
end;

function RX_PosInGrid(const AMo: Pmobj_t): TRadixGridPositions;
begin
  Result := TRadixGridRoutines.RX_PosInGrid(AMo);
end;

function RX_GridToMap(const AGrid_id: integer; var AX, AY: integer): boolean;
begin
  Result := TRadixGridRoutines.RX_GridToMap(AGrid_id, AX, AY);
end;

//==============================================================================
//
// RX_InitRadixGrid
//
//==============================================================================
class procedure TRadixGridRoutines.RX_InitRadixGrid(const AGrid: TRadixTriggerGridData; const AMappoints: TArray<TRadixLevelMapPoint>);
begin
  FreeAndNil(radixgrid);
  radixgrid := TRadixTriggerGrid.Create(AGrid, AMappoints);
end;

//==============================================================================
//
// RX_SectorPosition
// How the coordinates of RADIX.DAT became the ones of the sector
//
//==============================================================================
class function TRadixGridRoutines.RX_SectorPosition(const ASec: Psector_t): TRadixSectorPosition;
var
  LId: integer;
begin
  LId := RX_SectorIndex(ASec);
  if (LId >= 0) and (LId < Length(radixsectorinfo)) then
  begin
    result.XMul := radixsectorinfo[LId].XMul;
    result.XAdd := radixsectorinfo[LId].XAdd;
    result.YMul := radixsectorinfo[LId].YMul;
    result.YAdd := radixsectorinfo[LId].YAdd;
  end
  else
  begin
    result.XMul := 1;
    result.XAdd := 0;
    result.YMul := 1;
    result.YAdd := 0;
  end;
end;

//==============================================================================
//
// RX_PosInGrid
//
//==============================================================================
class function TRadixGridRoutines.RX_PosInGrid(const AMo: Pmobj_t): TRadixGridPositions;
var
  LSamples: TRadixMovementSamples;
  LSec: Psector_t;
  LIndex: integer;
begin
  result := TRadixGridPositions.Empty;
  if (not Assigned(radixgrid)) or not radixgrid.HasGrid or (not Assigned(AMo)) then
    exit;

  if not TRadixTriggerGrid.IsMoving(AMo.momx, AMo.momy) then
  begin
    LSec := TRendererMain.R_PointInSubSector(AMo.x, AMo.y).sector;
    result.Add(radixgrid.CellAt(RX_SectorPosition(LSec), AMo.x div FRACUNIT, AMo.y div FRACUNIT));
    exit;
  end;

  // 3 steps between the mo movement
  LSamples := TRadixTriggerGrid.MovementSamples(AMo.x, AMo.y, AMo.momx, AMo.momy);
  for LIndex := 0 to RADIX_MAX_GRID_POSITIONS - 1 do
  begin
    if LIndex = RADIX_MAX_GRID_POSITIONS - 1 then
      LSec := Psubsector_t(AMo.subsector).sector // Current mo Position
    else
      LSec := TRendererMain.R_PointInSubSector(LSamples[LIndex].X * FRACUNIT, LSamples[LIndex].Y * FRACUNIT).sector;
    result.Add(radixgrid.CellAt(RX_SectorPosition(LSec), LSamples[LIndex].X, LSamples[LIndex].Y));
  end;
end;

//==============================================================================
//
// RX_GridToMap
//
//==============================================================================
class function TRadixGridRoutines.RX_GridToMap(const AGrid_id: integer; var AX, AY: integer): boolean;
begin
  if not Assigned(radixgrid) then
  begin
    result := false;
    exit;
  end;
  result := radixgrid.TryCellToMap(AGrid_id, AX, AY);
end;

initialization

finalization
  FreeAndNil(radixgrid);

end.
