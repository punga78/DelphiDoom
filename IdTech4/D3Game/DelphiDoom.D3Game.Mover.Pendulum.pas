{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idPendulum                                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idPendulum).         }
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
unit DelphiDoom.D3Game.Mover.Pendulum;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Mover.Periodic,
  DelphiDoom.D3Game.GravityCVar.Intf;

type
  /// <summary>
  ///   idPendulum: swings without end by <c>speed</c> degrees of roll on each side, at <c>freq</c> swings a second or
  ///   at the frequency of a pendulum as long as the entity reaches below its origin (at least 8) in
  ///   <c>g_gravity</c>, shifted by <c>phase</c> seconds
  /// </summary>
  TD3Pendulum = class(TD3MoverPeriodic)
  strict private
    FGravity: ID3GravityCVar;
    function Frequency: Single;
    function LowestPoint: Single;
    procedure SpawnPendulum;
  public
    /// <summary>A pendulum of the world; with no gravity cvar the default of the original (1066) is used</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AGravity: ID3GravityCVar);
    /// <summary>idPendulum::Spawn (the spawns of idEntity and idMover_Periodic run first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.MathCore.Float.Extrapolate;

const
  // DEFAULT_GRAVITY of Game_local.h
  D3_PENDULUM_GRAVITY = 1066;
  D3_PENDULUM_MIN_LENGTH = 8;
  SInvalidFrequency = 'Invalid frequency on entity ''%s''';

constructor TD3Pendulum.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AGravity: ID3GravityCVar);
begin
  inherited Create(AWorld, AEventCanceller);
  FGravity := AGravity;
end;

class procedure TD3Pendulum.SpawnClass(const AInstance: TD3Class);
begin
  TD3Pendulum(AInstance).SpawnPendulum;
end;

function TD3Pendulum.LowestPoint: Single;
begin
  // GetPhysics()->GetBounds()[0][2]: that of the clip model, without the epsilon of the absolute bounds
  if GetPhysics.GetNumClipModels > 0 then
    Result := GetPhysics.GetClipModel.Bounds.Mins[2]
  else
    Result := GetPhysics.GetAbsBoundsMin.Z - GetPhysics.GetOrigin.Z;
end;

function TD3Pendulum.Frequency: Single;
var
  LLength: Single;
  LGravity: Single;
  LRatio: Single;
  LInverse: Single;
begin
  if SpawnArgs.GetFloat('freq', '', Result) then
  begin
    if Result <= 0 then
      World.Error(AnsiString(Format(SInvalidFrequency, [string(GetName)])));
    Exit;
  end;

  // find pendulum length
  LLength := Abs(LowestPoint);
  if LLength < D3_PENDULUM_MIN_LENGTH then
    LLength := D3_PENDULUM_MIN_LENGTH;

  if Assigned(FGravity) then
    LGravity := FGravity.GetGravity
  else
    LGravity := D3_PENDULUM_GRAVITY;
  LRatio := LGravity / (3 * LLength);
  LInverse := 1 / ID_TWO_PI;
  Result := LInverse * TIdMath.Sqrt(LRatio);
end;

procedure TD3Pendulum.SpawnPendulum;
var
  LSpeed: Single;
  LPhase: Single;
  LStart: Single;
  LDuration: Single;
  LZero: TIdVec3;
  LZeroAngles: TIdAngles;
  LFrequency: Single;
begin
  SpawnArgs.GetFloat('speed', '30', LSpeed);
  SpawnArgs.GetFloat('phase', '0', LPhase);
  LFrequency := Frequency;

  CreatePeriodicPhysics;
  LZero.Zero;
  LZeroAngles.Zero;
  LStart := LPhase * 1000;
  LDuration := 500 / LFrequency;
  PhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, GetPhysics.GetOrigin, LZero, LZero);
  PhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_DECELSINE or ID_EXTRAPOLATION_NOSTOP, Trunc(LStart),
    Trunc(LDuration), TIdRotationConversions.MatToAngles(GetPhysics.GetAxis),
    TIdAngles.Create(0, 0, LSpeed * 2), LZeroAngles);
  SetPhysics(PhysicsObj);
end;

end.
