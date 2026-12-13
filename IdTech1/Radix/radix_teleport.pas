{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the sparks of a teleport                           }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of RX_SpawnTeleportForceField of radix_teleport.pas of Rad-X.          }
{  RX_DoomFogPresent (the teleports of the lines of Doom) is not ported        }
{                                                                              }
{******************************************************************************}

unit radix_teleport;

{$I Doom32.inc}

interface

uses
  p_mobj_h;

//==============================================================================
//
// RX_SpawnTeleportForceField
// The cloud of sparks around a craft that an action of the level teleports.
// Nothing without the actor MT_TELEPORTFORCEFIELD
//
//==============================================================================
procedure RX_SpawnTeleportForceField(const AMo: Pmobj_t);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixTeleportRoutines = class sealed
  public
    /// <summary>
    ///   The cloud of sparks around a craft that an action of the level teleports.
    ///   Nothing without the actor MT_TELEPORTFORCEFIELD
    /// </summary>
    class procedure RX_SpawnTeleportForceField(const AMo: Pmobj_t); static;
  end;

implementation

uses
  d_delphi,
  m_fixed,
  m_rnd,
  tables,
  info_common,
  p_mobj,
  radix_codepointers;

const
  TELEPORTDENSITY = 1000;

var
  radixteleportforcefield_id: integer = -1;

procedure RX_SpawnTeleportForceField(const AMo: Pmobj_t);
begin
  TRadixTeleportRoutines.RX_SpawnTeleportForceField(AMo);
end;

//==============================================================================
//
// RX_SpawnTeleportForceField
//
//==============================================================================
class procedure TRadixTeleportRoutines.RX_SpawnTeleportForceField(const AMo: Pmobj_t);
var
  LIndex: integer;
  LTt: Pmobj_t;
  LAn: angle_t;
  LDist: integer;
  LRnd: integer;
begin
  if radixteleportforcefield_id < 0 then
    radixteleportforcefield_id := Info_GetMobjNumForName('MT_TELEPORTFORCEFIELD');

  if radixteleportforcefield_id >= 0 then
    for LIndex := 0 to TELEPORTDENSITY - 1 do
    begin
      // one random number for each statement: the order must not depend on the compiler
      LAn := TEngineRandomRoutines.Sys_Random * (FINEANGLES div 256);
      LDist := 32 + TEngineRandomRoutines.P_Random and 63;
      LRnd := TEngineRandomRoutines.P_Random;
      LTt := TMobjBaseRoutines.P_SpawnMobj(AMo.x + LDist * finecosine[LAn],
                        AMo.y + LDist * finesine[LAn],
                        AMo.z + (LRnd - 128) * FRACUNIT, radixteleportforcefield_id);
      LRnd := TEngineRandomRoutines.Sys_Random;
      LTt.momx := finecosine[LAn] * (256 + LRnd) div 256;
      LRnd := TEngineRandomRoutines.Sys_Random;
      LTt.momy := finesine[LAn] * (256 + LRnd) div 256;
      LRnd := TEngineRandomRoutines.P_Random;
      if LRnd < 128 then
        LTt.momz := AMo.momz - TEngineRandomRoutines.Sys_Random * 1024
      else
        LTt.momz := AMo.momz + TEngineRandomRoutines.Sys_Random * 1024;
    end;

  RX_AmbientSound(AMo.x, AMo.y, 'radix/SndTelePort');
end;

end.
