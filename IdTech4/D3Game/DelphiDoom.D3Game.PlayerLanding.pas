{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the landing of the player                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (idPlayer::CrashLand: the     }
{  exact speed at the landing from the fall of the frame, the soft and hard    }
{  landings, the change of the view and the damage of a fall).                 }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerLanding;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Physics.Player;

type
  /// <summary>What idPlayer::CrashLand decided</summary>
  TD3PlayerLanding = record
    /// <summary>AI_SOFTLANDING, AI_HARDLANDING</summary>
    SoftLanding, HardLanding: Boolean;
    /// <summary>landChange and landTime are written (a landing of more than a walk on)</summary>
    Landed: Boolean;
    /// <summary>landChange</summary>
    LandChange: Integer;
    /// <summary>The damage of the fall (<c>damage_fatalfall</c>...), empty if none</summary>
    DamageDefName: AnsiString;
    /// <summary>snd_land_hard of a surface that gives no damage</summary>
    NoDamageSound: Boolean;
    /// <summary>delta: the square of the speed at the landing over 10000; 0 if the computation stopped before</summary>
    Delta: Single;
  end;

  /// <summary>idPlayer::CrashLand</summary>
  // stile-ok: S05 il record e' il risultato della classe
  TD3PlayerCrashLand = class sealed
  public
    /// <summary>
    ///   The landing of a player whose physics ended the frame at its origin after starting it at
    ///   <c>AOldOrigin</c> with <c>AOldVelocity</c>
    /// </summary>
    class function Evaluate(const APhysics: TD3PhysicsPlayer; const AOldOrigin, AOldVelocity: TIdVec3;
      const AMultiplayer: Boolean): TD3PlayerLanding; static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.PlayerPhysics.Types;

const
  SFatalFall = 'damage_fatalfall';
  SHardFall = 'damage_hardfall';
  SSoftFall = 'damage_softfall';
  // a double literal of the original
  D3_FALL_SCALE: Double = 0.0001;
  D3_WAIST_SCALE: Single = 0.25;
  D3_FEET_SCALE: Single = 0.5;

class function TD3PlayerCrashLand.Evaluate(const APhysics: TD3PhysicsPlayer; const AOldOrigin,
  AOldVelocity: TIdVec3; const AMultiplayer: Boolean): TD3PlayerLanding;
var
  LIndex: Integer;
  LOrigin, LGravityVector, LGravityNormal, LUp: TIdVec3;
  LDelta, LHardDelta, LFatalDelta, LDistance, LVelocity, LAcceleration, LTime: Single;
  LA, LB, LC, LDen: Single;
  LWaterLevel: Integer;
  LNoDamage: Boolean;
  LMaterialFlags: Integer;
begin
  Result := Default(TD3PlayerLanding);

  // if the player is not on the ground
  if not APhysics.HasGroundContacts then
    Exit;

  LGravityNormal := APhysics.GetGravityNormal;
  LUp := -LGravityNormal;

  // if the player wasn't going down
  if (AOldVelocity * LUp) >= 0.0 then
    Exit;

  LWaterLevel := APhysics.GetWaterLevel;

  // never take falling damage if completely underwater
  if LWaterLevel = D3_WATERLEVEL_HEAD then
    Exit;

  // no falling damage if touching a nodamage surface (the original reads the material of every contact: a
  // contact without one is skipped here)
  LNoDamage := False;
  for LIndex := 0 to APhysics.GetNumContacts - 1 do
  begin
    LMaterialFlags := 0;
    if Assigned(APhysics.GetContact(LIndex).Material) then
      LMaterialFlags := APhysics.GetContact(LIndex).Material.SurfaceFlags;
    if (LMaterialFlags and SURF_NODAMAGE) <> 0 then
    begin
      LNoDamage := True;
      Result.NoDamageSound := True;
      Break;
    end;
  end;

  LOrigin := APhysics.GetOrigin;
  LGravityVector := APhysics.GetGravity;

  // calculate the exact velocity on landing
  LDistance := (LOrigin - AOldOrigin) * LUp;
  LVelocity := AOldVelocity * LUp;
  LAcceleration := -LGravityVector.Length;

  LA := LAcceleration / 2.0;
  LB := LVelocity;
  LC := -LDistance;

  LDen := LB * LB - 4.0 * LA * LC;
  if LDen < 0 then
    Exit;
  LTime := (-LB - TIdMath.Sqrt(LDen)) / (2.0 * LA);

  LDelta := LVelocity + LTime * LAcceleration;
  LDelta := LDelta * LDelta * D3_FALL_SCALE;

  // reduce falling damage if there is standing water
  if LWaterLevel = D3_WATERLEVEL_WAIST then
    LDelta := LDelta * D3_WAIST_SCALE;
  if LWaterLevel = D3_WATERLEVEL_FEET then
    LDelta := LDelta * D3_FEET_SCALE;
  Result.Delta := LDelta;

  if LDelta < 1.0 then
    Exit;

  // allow falling a bit further for multiplayer
  if AMultiplayer then
  begin
    LFatalDelta := 75.0;
    LHardDelta := 50.0;
  end
  else
  begin
    LFatalDelta := 65.0;
    LHardDelta := 45.0;
  end;

  if LDelta > LFatalDelta then
  begin
    Result.HardLanding := True;
    Result.Landed := True;
    Result.LandChange := -32;
    if not LNoDamage then
      Result.DamageDefName := SFatalFall;
  end
  else if LDelta > LHardDelta then
  begin
    Result.HardLanding := True;
    Result.Landed := True;
    Result.LandChange := -24;
    if not LNoDamage then
      Result.DamageDefName := SHardFall;
  end
  else if LDelta > 30 then
  begin
    Result.HardLanding := True;
    Result.Landed := True;
    Result.LandChange := -16;
    if not LNoDamage then
      Result.DamageDefName := SSoftFall;
  end
  else if LDelta > 7 then
  begin
    Result.SoftLanding := True;
    Result.Landed := True;
    Result.LandChange := -8;
  end;
  // else if delta > 3: just walk on
end;

end.
