{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the force fields of the transporters               }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of radix_forcefield.pas of Rad-X: the sparks in the cells of the grid  }
{  whose trigger starts a transporter (action 12), while the trigger is not    }
{  suspended. Not ported: the force fields of the sectors with the special     }
{  FORCEFIELD_MASK and RX_ForceFieldThrust (they are of the sector specials    }
{  and of the movement code of Rad-X, that the engine does not have)           }
{                                                                              }
{******************************************************************************}

unit radix_forcefield;

{$I Doom32.inc}

interface

//==============================================================================
//
// RX_InitForceFields
// To call when the level is loaded, after the grid and the triggers
//
//==============================================================================
procedure RX_InitForceFields;

//==============================================================================
//
// RX_RunForceFields
//
//==============================================================================
procedure RX_RunForceFields;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixForceFieldRoutines = class sealed
  strict private
    class procedure RX_SpawnForceFields(const AIdx: integer); static;

  public
    /// <summary>To call when the level is loaded, after the grid and the triggers</summary>
    class procedure RX_InitForceFields; static;

    /// <summary>Runs the force fields of the level for one tic</summary>
    class procedure RX_RunForceFields; static;
  end;

implementation

uses
  d_delphi,
  m_fixed,
  m_rnd,
  info_common,
  p_mobj_h,
  p_mobj,
  r_defs,
  r_main,
  radix_grid,
  radix_logic,
  DelphiDoom.Radix.Level.Types,
  DelphiDoom.Radix.LevelLogic.Types;

type
  forcefielditem_t = record  // stile-ok: S06 historic name of the record
    xpos: fixed_t;
    ypos: fixed_t;
    sector: Psector_t;
    trigger: integer;
  end;

var
  numforcefielditems: integer = 0;
  forcefield: array of forcefielditem_t;
  radixforcefield_id: integer = -1;

const
  FF_DENSITY = 1;  // How many to spawn in a 64x64x64 cube

procedure RX_InitForceFields;
begin
  TRadixForceFieldRoutines.RX_InitForceFields;
end;

procedure RX_RunForceFields;
begin
  TRadixForceFieldRoutines.RX_RunForceFields;
end;

//==============================================================================
//
// RX_InitForceFields
//
//==============================================================================
class procedure TRadixForceFieldRoutines.RX_InitForceFields;
var
  LIndex: integer;
  LX, LY: integer;
  LTrig_id: integer;
begin
  numforcefielditems := 0;
  SetLength(forcefield, 0);
  radixforcefield_id := Info_GetMobjNumForName('MT_FORCEFIELD');
  if (not Assigned(radixgrid)) or (not Assigned(radixlogic)) or not radixgrid.HasGrid then
    exit;

  LX := 0;
  LY := 0;
  for LIndex := 0 to RADIX_GRID_SIZE - 1 do
  begin
    LTrig_id := radixgrid.TriggerAt(LIndex);
    if LTrig_id < 0 then
      continue;
    if not radixlogic.TriggerHasActionOfKind(LTrig_id, RADIX_ACTION_PLANE_TRANSPO) then
      continue;
    if not RX_GridToMap(LIndex, LX, LY) then
      continue;
    if numforcefielditems >= Length(forcefield) then
      SetLength(forcefield, numforcefielditems + 16);
    forcefield[numforcefielditems].xpos := LX * FRACUNIT;
    forcefield[numforcefielditems].ypos := LY * FRACUNIT;
    forcefield[numforcefielditems].sector := TRendererMain.R_PointInSubSector(LX * FRACUNIT, LY * FRACUNIT).sector;
    forcefield[numforcefielditems].trigger := LTrig_id;
    inc(numforcefielditems);
  end;
end;

//==============================================================================
//
// RX_SpawnForceFields
//
//==============================================================================
class procedure TRadixForceFieldRoutines.RX_SpawnForceFields(const AIdx: integer);
var
  LItem: ^forcefielditem_t;
  LTh: Pmobj_t;
  LIndex: integer;
  LNumff: integer;
  LX, LY, LZ: fixed_t;
  LZstep: fixed_t;
  LRnd: integer;
begin
  LItem := @forcefield[AIdx];
  if radixlogic.IsTriggerSuspended(LItem.trigger) then
    exit;

  LZstep := (RADIX_GRID_CELL_SIZE * FRACUNIT) div FF_DENSITY;
  LNumff := (LItem.sector.ceilingheight - LItem.sector.floorheight) div LZstep;
  LZ := LItem.sector.floorheight + LZstep div 2;
  for LIndex := 0 to LNumff - 1 do
    if TEngineRandomRoutines.Sys_Random < 128 then
    begin
      // one random number for each statement: the order must not depend on the compiler
      LRnd := TEngineRandomRoutines.Sys_Random;
      LX := LItem.xpos + LRnd * 256 * RADIX_GRID_CELL_SIZE;
      LRnd := TEngineRandomRoutines.Sys_Random;
      LY := LItem.ypos - LRnd * 256 * RADIX_GRID_CELL_SIZE;
      LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, radixforcefield_id);
      LRnd := TEngineRandomRoutines.Sys_Random;
      if TEngineRandomRoutines.Sys_Random < 128 then
        LTh.momz := -LRnd * 1024
      else
        LTh.momz := LRnd * 1024;
      LZ := LZ + LZstep;
    end;
end;

//==============================================================================
//
// RX_RunForceFields
//
//==============================================================================
class procedure TRadixForceFieldRoutines.RX_RunForceFields;
var
  LIndex: integer;
begin
  // without the actors of Radix there is nothing to spawn
  if (radixforcefield_id < 0) or (not Assigned(radixlogic)) then
    exit;

  for LIndex := 0 to numforcefielditems - 1 do
    RX_SpawnForceFields(LIndex);
end;

end.
