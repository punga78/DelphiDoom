{******************************************************************************}
{                                                                              }
{  DelphiDoom: Radix game - the move in steps of P_TryMove                     }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of the steps at the head of P_TryMove (p_map.pas of Rad-X) and of      }
{  P_PtInAir (p_3dfloors.pas of Rad-X)                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.RadixSteps;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

type
  /// <summary>
  ///   The move in steps of Rad-X in the engine: a missile, or a thing without a top speed
  ///   (MF3_EX_NOMAXMOVE), is checked with P_CheckPosition at every step of its way instead of
  ///   at the end only, so that it does not jump over a thin wall or a thing; a missile is also
  ///   stopped when a step leaves the air of the sector (P_PtInAir). The numbers are in
  ///   TRadixMovementRules
  /// </summary>
  /// <remarks>Class of static methods: P_TryMove asks it for every move of Radix</remarks>
  TRadixStepEngine = class sealed
  strict private
    class var FFailedInAir: Boolean;
    /// <summary>P_PtInAir of Rad-X: the point is in the air of its sector and out of its 3D floor</summary>
    class function PointInAir(const AX, AY, AZ, ARadius: fixed_t): Boolean; static;
  public
    /// <summary>
    ///   The start of P_TryMove: true when the way of the thing is checked in steps. Forgets
    ///   FailedInAir, as P_TryMove of Rad-X did at the start of every move
    /// </summary>
    class function MovesInSteps(AThing: Pmobj_t): Boolean; static;
    /// <summary>
    ///   The steps of P_TryMove of Rad-X: P_CheckPosition at every step from the thing to (AX, AY);
    ///   false at the first step that is blocked. The last step is at (AX div n) * n, as in the
    ///   fork: TMapCheck keeps what that step found
    /// </summary>
    class function CheckPosition(AThing: Pmobj_t; AX, AY: fixed_t): Boolean; static;
    /// <summary>
    ///   The last CheckPosition failed because a missile left the air of the sector, not for a
    ///   wall or a thing (tmfailfromptinair of Rad-X: a missile that bounces on walls does not
    ///   bounce then)
    /// </summary>
    class property FailedInAir: Boolean read FFailedInAir;
  end;

implementation

uses
  p_map,
  p_maputl,
  p_setup,
  p_slopes,
  r_defs,
  r_main,
  DelphiDoom.Radix.Physics.Movement;

class function TRadixStepEngine.PointInAir(const AX, AY, AZ, ARadius: fixed_t): Boolean;
var
  LSector: Psector_t;
  LMiddleFloor: fixed_t;
  LMiddleCeiling: fixed_t;
begin
  LSector := TRendererMain.R_PointInSubsector(AX, AY).sector;
  LMiddleFloor := 0;
  LMiddleCeiling := 0;
  if LSector.midsec >= 0 then
  begin
    LMiddleFloor := TSetupBaseRoutines.sectors[LSector.midsec].floorheight;
    LMiddleCeiling := TSetupBaseRoutines.sectors[LSector.midsec].ceilingheight;
  end;
  Result := TRadixMovementRules.PointInAir(AZ, TSlopeRoutines.P_FloorHeight(LSector, AX, AY),
    TSlopeRoutines.P_CeilingHeight(LSector, AX, AY), LSector.midsec >= 0, LMiddleFloor, LMiddleCeiling, ARadius);
end;

class function TRadixStepEngine.MovesInSteps(AThing: Pmobj_t): Boolean;
begin
  FFailedInAir := False;
  Result := TRadixMovementRules.MovesInSteps(AThing.flags and MF_MISSILE <> 0,
    AThing.flags3_ex and MF3_EX_NOMAXMOVE <> 0);
end;

class function TRadixStepEngine.CheckPosition(AThing: Pmobj_t; AX, AY: fixed_t): Boolean;
var
  LSteps: Integer;
  LStep: Integer;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LStepZ: fixed_t;
  LMissile: Boolean;
begin
  LSteps := TRadixMovementRules.StepCount(TMapUtilRoutines.P_AproxDistance(AThing.x - AX, AThing.y - AY),
    AThing.radius);
  LMissile := AThing.flags and MF_MISSILE <> 0;
  LStepZ := AThing.momz div LSteps;
  LZ := AThing.z;
  for LStep := 1 to LSteps do
  begin
    LX := TRadixMovementRules.StepPosition(AThing.x, AX, LSteps, LStep);
    LY := TRadixMovementRules.StepPosition(AThing.y, AY, LSteps, LStep);
    if not TMapBaseRoutines.P_CheckPosition(AThing, LX, LY) then
      Exit(False);  // solid wall or thing
    if LMissile then
    begin
      LZ := LZ + LStepZ;
      if not PointInAir(LX, LY, LZ, AThing.radius) then
      begin
        FFailedInAir := True;
        Exit(False);  // under the floor, over the ceiling or in a 3D floor
      end;
    end;
  end;
  Result := True;
end;

end.
