{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - missiles aimed at a target (P_SpawnMissile, XYZ)       }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.MissileSpawner;

{$I Doom32.inc}

interface

uses
  m_fixed,
  p_mobj_h;

type
  /// <summary>
  ///   P_SpawnMissile and P_SpawnMissileXYZ for Doom, Heretic and Strife (issue #185, step 2c-3):
  ///   the three copies were the same routines with other rules, which are in TMobjGameRules of
  ///   the game (MissileOrigin, FuzzyAim, MissileSeeSound, SaveRandom, RestoreRandom) and in
  ///   TMapGameRules (SlopesVersion). Hexen aims its missiles in another way and keeps its own:
  ///   its project does not compile this unit
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface. The random
  ///   numbers are drawn in the order of the old routines
  /// </remarks>
  TMobjMissileSpawner = class sealed
  public
    /// <summary>Spawns a missile of this type at the source and throws it at the destination</summary>
    class function SpawnMissile(ASource: Pmobj_t; ADest: Pmobj_t; AType: integer): Pmobj_t; static;
    /// <summary>Spawns a missile at x, y, z, with the velocity that reaches the destination in a straight line</summary>
    class function SpawnMissileXYZ(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t; AType: integer): Pmobj_t; static;
  end;

implementation

uses
  d_delphi,
  tables,
  g_game,
  m_rnd,
  DelphiDoom.MathCore.Types,
  DelphiDoom.MathCore.VectorMath,
  p_local,
  p_maputl,
  r_main,
  info,
  p_mobj,
  DelphiDoom.Engine.World.MapRules,
  DelphiDoom.Engine.World.MobjRules;

class function TMobjMissileSpawner.SpawnMissile(ASource: Pmobj_t; ADest: Pmobj_t; AType: integer): Pmobj_t;
var
  LTh: Pmobj_t;
  LAn: angle_t;
  LDist: integer;
begin
  // JVAL: Prevent savegame bug
  if not Assigned(ADest) then
  begin
    result := nil;
    exit;
  end;

  LTh := TMobjGameRules.MissileOrigin(ASource, AType);

  TMobjGameRules.MissileSeeSound(LTh);

  LTh.target := ASource;  // where it came from
  LAn := TRendererMain.R_PointToAngle2(ASource.x, ASource.y, ADest.x, ADest.y);

  // fuzzy player
  LAn := TMobjGameRules.FuzzyAim(ASource, ADest, LAn);

  LTh.angle := LAn;
{$IFDEF FPC}
  LAn := TDelphiRoutines._SHRW(LAn, ANGLETOFINESHIFT);
{$ELSE}
  LAn := LAn shr ANGLETOFINESHIFT;
{$ENDIF}
  LTh.momx := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[LAn]);
  LTh.momy := TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[LAn]);

  LDist := TMapUtilRoutines.P_AproxDistance(ADest.x - ASource.x, ADest.y - ASource.y);
  // JVAL: If forgot to set custom missile speed we use default (12 * FRACUNIT)
  if LTh.info.speed = 0 then
    LDist := LDist div (12 * FRACUNIT)
  else
    LDist := LDist div LTh.info.speed;

  if LDist < 1 then
    LDist := 1;

  LTh.momz := (ADest.z - ASource.z) div LDist;
  TMobjBaseRoutines.P_CheckMissileSpawn(LTh);

  result := LTh;
end;

class function TMobjMissileSpawner.SpawnMissileXYZ(AX, AY, AZ: fixed_t; ASource: Pmobj_t; ADest: Pmobj_t; AType: integer): Pmobj_t;
var
  LFlags_ex: integer;
  LTh: Pmobj_t;
  LVelocity: TVec3;
  LSpeed: float;
  LAn: angle_t;
begin
  // JVAL: Prevent savegame bug
  if not Assigned(ADest) then
  begin
    result := nil;
    exit;
  end;

  TMobjGameRules.SaveRandom;

  LFlags_ex := TInfoRoutines.mobjinfo[Ord(AType)].flags_ex;

  if LFlags_ex and MF_EX_FLOORHUGGER <> 0 then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= TMapGameRules.SlopesVersion then
      AZ := ASource.floorz
    else
      AZ := ONFLOORZ;
  end
  else if LFlags_ex and MF_EX_CEILINGHUGGER <> 0 then
  begin
    if TGameRoutines.G_PlayingEngineVersion >= TMapGameRules.SlopesVersion then
      AZ := ASource.ceilingz
    else
      AZ := ONCEILINGZ;
  end
  else if AZ <> ONFLOORZ then
    AZ := AZ - ASource.floorz;

  LTh := TMobjBaseRoutines.P_SpawnMobj(AX, AY, AZ, AType);

  TMobjGameRules.MissileSeeSound(LTh);

  LTh.target := ASource;  // record missile's originator

  LSpeed := LTh.info.speed;

  LVelocity[0] := ADest.x - ASource.x;
  LVelocity[1] := ADest.y - ASource.y;
  // Floor and ceiling huggers should never have a vertical component to their velocity
  if LFlags_ex and (MF_EX_FLOORHUGGER or MF_EX_CEILINGHUGGER) <> 0 then
    LVelocity[2] := 0.0
  else
  begin
    LVelocity[2] := ADest.z - ASource.z;
    if ADest.height <= AZ - ASource.z then
      LVelocity[2] := LVelocity[2] + ADest.height - AZ + ASource.z;
  end;

  TVectorMath.Normalize3(LVelocity);
  LTh.momx := round(LVelocity[0] * LSpeed);
  LTh.momy := round(LVelocity[1] * LSpeed);
  LTh.momz := round(LVelocity[2] * LSpeed);

  // fuzzy player
  if ADest.flags and MF_SHADOW <> 0 then
    if ASource.flags2_ex and MF2_EX_SEEINVISIBLE = 0 then
    begin
      LAn := TDelphiRoutines._SHLW(TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random, 20);
      LAn := LAn shr ANGLETOFINESHIFT;
      LTh.momx := LTh.momx + TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finecosine[LAn]);
      LTh.momy := LTh.momy + TEngineFixedRoutines.FixedMul(LTh.info.speed, TEngineTableRoutines.finesine[LAn]);
    end;

  LTh.angle := TRendererMain.R_PointToAngle2(0, 0, LTh.momx, LTh.momy);

  if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
    result := LTh
  else
    result := nil;

  TMobjGameRules.RestoreRandom;
end;

end.
