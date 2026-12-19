{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the muzzle rise of idWeapon               }
{                                                                              }
{  Port of Doom 3 (id Software): game\Weapon.cpp (the keys muzzle_kick_*      }
{  of GetWeaponDef that MuzzleRise reads, MuzzleRise).                         }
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
unit DelphiDoom.D3Game.Weapon.MuzzleRise;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Scanner.IdDict;

type
  /// <summary>
  ///   The kick of a repeat firing weapon on the view model: until <c>kick_endtime</c> (of TD3WeaponFire) the gun
  ///   is moved back by <c>muzzle_kick_offset</c> and turned by <c>muzzle_kick_angles</c>, both scaled by what is
  ///   left of the kick
  /// </summary>
  TD3WeaponMuzzleRise = class
  strict private
    FMaxTime: Integer;
    FAngles: TIdAngles;
    FOffset: TIdVec3;
    FApplied: Integer;
  public
    /// <summary>
    ///   The keys of idWeapon::GetWeaponDef: <c>muzzle_kick_maxtime</c> (SEC2MS), <c>muzzle_kick_angles</c>,
    ///   <c>muzzle_kick_offset</c>
    /// </summary>
    procedure ReadWeaponDef(const AWeaponDef: TIdDict);
    /// <summary>The values of idWeapon::Clear: no kick</summary>
    procedure Clear;
    /// <summary>
    ///   Sets the kick directly (the parity harness): the maximum time in milliseconds, the angles and the offset
    /// </summary>
    procedure SetKick(const AMaxTime: Integer; const AAngles: TIdAngles; const AOffset: TIdVec3);
    /// <summary>idWeapon::MuzzleRise: <c>AKickEndTime</c> is kick_endtime, <c>ATime</c> gameLocal.time</summary>
    procedure Apply(const AKickEndTime, ATime: Integer; var AOrigin: TIdVec3; var AAxis: TIdMat3);
    /// <summary>The frames the kick moved the gun (a count for the summaries, not in the original)</summary>
    property Applied: Integer read FApplied;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Conversions;

const
  // SEC2MS
  SEC_TO_MS: Single = 1000.0;

procedure TD3WeaponMuzzleRise.ReadWeaponDef(const AWeaponDef: TIdDict);
begin
  FMaxTime := TIdMath.FtoiFast(AWeaponDef.GetFloat('muzzle_kick_maxtime') * SEC_TO_MS);
  FAngles := AWeaponDef.GetAngles('muzzle_kick_angles');
  FOffset := AWeaponDef.GetVector('muzzle_kick_offset');
end;

procedure TD3WeaponMuzzleRise.Clear;
begin
  FMaxTime := 0;
  FAngles.Zero;
  FOffset.Zero;
end;

procedure TD3WeaponMuzzleRise.SetKick(const AMaxTime: Integer; const AAngles: TIdAngles; const AOffset: TIdVec3);
begin
  FMaxTime := AMaxTime;
  FAngles := AAngles;
  FOffset := AOffset;
end;

procedure TD3WeaponMuzzleRise.Apply(const AKickEndTime, ATime: Integer; var AOrigin: TIdVec3; var AAxis: TIdMat3);
var
  LTime: Integer;
  LAmount: Single;
  LAngles: TIdAngles;
  LOffset: TIdVec3;
begin
  LTime := AKickEndTime - ATime;
  if LTime <= 0 then
    Exit;

  if FMaxTime <= 0 then
    Exit;

  if LTime > FMaxTime then
    LTime := FMaxTime;

  LAmount := LTime / FMaxTime;
  LAngles := FAngles * LAmount;
  LOffset := FOffset * LAmount;

  Inc(FApplied);
  AOrigin := AOrigin - AAxis * LOffset;
  AAxis := TIdRotationConversions.AnglesToMat(LAngles) * AAxis;
end;

end.
