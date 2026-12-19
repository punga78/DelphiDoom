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

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TRadixTeleportData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      radixteleportforcefield_id: integer = -1;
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
  if TRadixTeleportData.radixteleportforcefield_id < 0 then
    TRadixTeleportData.radixteleportforcefield_id := TInfoCommonRoutines.Info_GetMobjNumForName('MT_TELEPORTFORCEFIELD');

  if TRadixTeleportData.radixteleportforcefield_id >= 0 then
    for LIndex := 0 to TELEPORTDENSITY - 1 do
    begin
      // one random number for each statement: the order must not depend on the compiler
      LAn := TEngineRandomRoutines.Sys_Random * (FINEANGLES div 256);
      LDist := 32 + TEngineRandomRoutines.P_Random and 63;
      LRnd := TEngineRandomRoutines.P_Random;
      LTt := TMobjBaseRoutines.P_SpawnMobj(AMo.x + LDist * TEngineTableRoutines.finecosine[LAn],
                        AMo.y + LDist * TEngineTableRoutines.finesine[LAn],
                        AMo.z + (LRnd - 128) * FRACUNIT, TRadixTeleportData.radixteleportforcefield_id);
      LRnd := TEngineRandomRoutines.Sys_Random;
      LTt.momx := TEngineTableRoutines.finecosine[LAn] * (256 + LRnd) div 256;
      LRnd := TEngineRandomRoutines.Sys_Random;
      LTt.momy := TEngineTableRoutines.finesine[LAn] * (256 + LRnd) div 256;
      LRnd := TEngineRandomRoutines.P_Random;
      if LRnd < 128 then
        LTt.momz := AMo.momz - TEngineRandomRoutines.Sys_Random * 1024
      else
        LTt.momz := AMo.momz + TEngineRandomRoutines.Sys_Random * 1024;
    end;

  TRadixCodePointersRoutines.RX_AmbientSound(AMo.x, AMo.y, 'radix/SndTelePort');
end;

end.
