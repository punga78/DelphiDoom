{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - a player fires a missile (P_SpawnPlayerMissile)        }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.PlayerMissileSpawner;

{$I Doom32.inc}

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   P_SpawnPlayerMissile for Doom and Strife (issue #185, step 2c-4): the two copies were one
  ///   routine; what a game does differently is in TMobjGameRules of the game
  ///   (AimWithoutTarget, AfterAim, AdjustMissileZ and the MissileSeeSound of P_SpawnMissile).
  ///   Heretic and Hexen aim and spawn the missile in another way (their own sounds, the first
  ///   step of the missile, the foot clip) and keep their methods: their projects do not
  ///   compile this unit
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TMobjPlayerMissileSpawner = class sealed
  public
    /// <summary>
    ///   Spawns a missile of this type in front of the player, aimed at the target the player
    ///   can see (up, down or in front of him). Gives nil when the missile explodes at once
    /// </summary>
    class function Spawn(ASource: Pmobj_t; AType: integer): Pmobj_t; static;
  end;

implementation

uses
  d_delphi,
  doomstat,
  doomdef,
  tables,
  m_fixed,
  info_h,
  d_player,
  g_game,
  p_local,
  p_map,
  p_mobj,
  DelphiDoom.Engine.World.MobjRules;

class function TMobjPlayerMissileSpawner.Spawn(ASource: Pmobj_t; AType: integer): Pmobj_t;
var
  LTh: Pmobj_t;
  LAn: angle_t;
  LX: fixed_t;
  LY: fixed_t;
  LZ: fixed_t;
  LSlope: fixed_t;
  LSpeed: fixed_t;
begin
  // see which target is to be aimed at
  LAn := ASource.angle;
  LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

  if not Assigned(TMapAim.LineTarget) then
  begin
    LAn := LAn + $4000000;
    LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

    if not Assigned(TMapAim.LineTarget) then
    begin
      LAn := LAn - $8000000;
      LSlope := TMapBaseRoutines.P_AimLineAttack(ASource, LAn, 16 * 64 * FRACUNIT);

      TMobjGameRules.AimWithoutTarget(ASource, LAn, LSlope);

    end;
  end;

  TMobjGameRules.AfterAim(ASource);

  LX := ASource.x;
  LY := ASource.y;
  // Also z axis shift calculation
  if TGameDefState.zaxisshift then
    LZ := ASource.z + 4 * 8 * FRACUNIT + (Pplayer_t(ASource.player).lookdir * FRACUNIT) div 173
  else
    LZ := ASource.z + 4 * 8 * FRACUNIT;

  TMobjGameRules.AdjustMissileZ(ASource, LZ);

  LTh := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, AType);

  TMobjGameRules.MissileSeeSound(LTh);

  LTh.target := ASource;
  LTh.angle := LAn;
  LAn := LAn shr ANGLETOFINESHIFT;
  LSpeed := LTh.info.speed;
  LTh.momx := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finecosine[LAn]);
  LTh.momy := TEngineFixedRoutines.FixedMul(LSpeed, TEngineTableRoutines.finesine[LAn]);
  LTh.momz := TEngineFixedRoutines.FixedMul(LSpeed, LSlope);

  if TMobjBaseRoutines.P_CheckMissileSpawn(LTh) then
    result := LTh
  else
    result := nil;
end;

end.
