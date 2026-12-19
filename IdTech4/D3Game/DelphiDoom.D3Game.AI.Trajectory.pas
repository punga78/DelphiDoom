{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the trajectories of the projectiles      }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_pathing.cpp (Ballistics,           }
{  HeightForTrajectory, idAI::TestTrajectory, idAI::PredictTrajectory). The    }
{  debug drawing (ai_debugTrajectory) is not ported.                           }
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
unit DelphiDoom.D3Game.AI.Trajectory;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.Missile.Intf;

type
  /// <summary>ballistics_t: the aim pitch in degrees in [-180, 180] and the time before the projectile gets there</summary>
  TD3Ballistics = record
    Angle: Single;
    Time: Single;
  end;

  /// <summary>The two solutions of Ballistics</summary>
  TD3BallisticsPair = array[0..1] of TD3Ballistics;

  /// <summary>
  ///   The trajectories of a projectile under gravity: the ideal pitch to hit a point, and whether the parabola is
  ///   free of obstacles (the translations of the world)
  /// </summary>
  // stile-ok: S05 il record della soluzione balistica serve solo a questa classe
  TD3AITrajectory = class sealed
  public
    /// <summary>Ballistics: the number of solutions (0, 1 or 2) of the aim pitch</summary>
    class function Ballistics(const AStart, AEnd: TIdVec3; const ASpeed, AGravity: Single;
      out ABallistics: TD3BallisticsPair): Integer; static;
    /// <summary>HeightForTrajectory: the highest point of a trajectory</summary>
    class function HeightForTrajectory(const AStart: TIdVec3; const AZVelocity, AGravity: Single): Single; static;
    /// <summary>
    ///   idAI::TestTrajectory: false if the parabola goes above <c>AMaxHeight</c> or hits something that is not the
    ///   target
    /// </summary>
    class function TestTrajectory(const AWorld: ID3ShotWorld; const AStart, AEnd: TIdVec3;
      const AZVelocity, AGravity, ATime, AMaxHeight: Single; const AModel: TObject; const AContentMask: Integer;
      const AIgnore, ATargetEntity: TObject): Boolean; static;
    /// <summary>
    ///   idAI::PredictTrajectory: true if there is a collision free trajectory for the model (of bounds
    ///   <c>AModelBounds</c>); <c>AAimDir</c> is the ideal aim direction in order to hit the target
    /// </summary>
    class function PredictTrajectory(const AWorld: ID3ShotWorld; const AFirePos, ATarget: TIdVec3;
      const AProjectileSpeed: Single; const AProjectileGravity: TIdVec3; const AModel: TObject;
      const AModelBounds: TGeoBounds; const AContentMask: Integer; const AMaxHeight: Single;
      const AIgnore: TObject; const ATargetBounds: TGeoBounds; const ATargetEntity: TObject;
      out AAimDir: TIdVec3): Boolean; static;
  end;

implementation

uses
  System.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Math,
  DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.D3Game.ClipConvert;

const
  HALF: Single = 0.5;
  FOUR: Single = 4.0;
  TWO: Single = 2.0;
  MAX_SEGMENTS = 4;

// atan2( float, float ) and cos( float ) of the C++ are the float overloads: their result is a float
function FloatATan2(const AY, AX: Single): Single;
begin
  Result := ArcTan2(Double(AY), Double(AX));
end;

function FloatCos(const AAngle: Single): Single;
begin
  Result := System.Cos(Double(AAngle));
end;

class function TD3AITrajectory.Ballistics(const AStart, AEnd: TIdVec3; const ASpeed, AGravity: Single;
  out ABallistics: TD3BallisticsPair): Integer;
var
  LIndex: Integer;
  LX, LY, LA, LB, LC, LD, LSqrtD, LInvA: Single;
  LP: array[0..1] of Single;
begin
  ABallistics[0] := Default(TD3Ballistics);
  ABallistics[1] := Default(TD3Ballistics);
  LX := (AEnd.ToVec2 - AStart.ToVec2).Length;
  LY := AEnd.Z - AStart.Z;

  LA := FOUR * LY * LY + FOUR * LX * LX;
  LB := -FOUR * ASpeed * ASpeed - FOUR * LY * AGravity;
  LC := AGravity * AGravity;

  LD := LB * LB - FOUR * LA * LC;
  if (LD <= 0) or (LA = 0) then
    Exit(0);
  LSqrtD := TIdMath.Sqrt(LD);
  LInvA := HALF / LA;
  LP[0] := (-LB + LSqrtD) * LInvA;
  LP[1] := (-LB - LSqrtD) * LInvA;
  Result := 0;
  for LIndex := 0 to 1 do
  begin
    if LP[LIndex] <= 0 then
      Continue;
    LD := TIdMath.Sqrt(LP[LIndex]);
    ABallistics[Result].Angle := FloatATan2(HALF * (TWO * LY * LP[LIndex] - AGravity) / LD, LD * LX);
    ABallistics[Result].Time := LX / (FloatCos(ABallistics[Result].Angle) * ASpeed);
    ABallistics[Result].Angle := TIdMath.AngleNormalize180(ABallistics[Result].Angle * ID_RAD2DEG);
    Inc(Result);
  end;
end;

class function TD3AITrajectory.HeightForTrajectory(const AStart: TIdVec3; const AZVelocity, AGravity: Single): Single;
var
  LTime: Single;
begin
  LTime := AZVelocity / AGravity;
  // maximum height of projectile
  Result := AStart.Z - HALF * AGravity * (LTime * LTime);
end;

class function TD3AITrajectory.TestTrajectory(const AWorld: ID3ShotWorld; const AStart, AEnd: TIdVec3;
  const AZVelocity, AGravity, ATime, AMaxHeight: Single; const AModel: TObject; const AContentMask: Integer;
  const AIgnore, ATargetEntity: TObject): Boolean;
var
  LIndex, LNumSegments: Integer;
  LMaxHeight, LTime, LTime2: Single;
  LPoints: array[0..MAX_SEGMENTS] of TIdVec3;
  LTrace: TD3ShotTrace;
  LFlat: TIdVec2;

  procedure SetPoint(const APoint: Integer; const AFraction, AAt: Single);
  begin
    LFlat := AStart.ToVec2 + (AEnd.ToVec2 - AStart.ToVec2) * AFraction;
    LPoints[APoint].X := LFlat.X;
    LPoints[APoint].Y := LFlat.Y;
    LPoints[APoint].Z := AStart.Z + AAt * AZVelocity + HALF * AGravity * AAt * AAt;
  end;

begin
  LTime := AZVelocity / AGravity;
  // maximum height of projectile
  LMaxHeight := AStart.Z - HALF * AGravity * (LTime * LTime);
  // time it takes to fall from the top to the end height
  LTime := TIdMath.Sqrt((LMaxHeight - AEnd.Z) / (HALF * -AGravity));

  // start of parabolic
  LPoints[0] := AStart;

  if LTime < ATime then
  begin
    LNumSegments := 4;
    // point in the middle between top and start
    LTime2 := (ATime - LTime) * HALF;
    SetPoint(1, LTime2 / ATime, LTime2);
    // top of parabolic
    LTime2 := ATime - LTime;
    SetPoint(2, LTime2 / ATime, LTime2);
    // point in the middel between top and end
    LTime2 := ATime - LTime * HALF;
    SetPoint(3, LTime2 / ATime, LTime2);
  end
  else
  begin
    LNumSegments := 2;
    // point halfway through
    LTime2 := ATime * HALF;
    SetPoint(1, HALF, LTime2);
  end;

  // end of parabolic
  LPoints[LNumSegments] := AEnd;

  // make sure projectile doesn't go higher than we want it to go
  for LIndex := 0 to LNumSegments - 1 do
    if LPoints[LIndex].Z > AMaxHeight then
      // goes higher than we want to allow
      Exit(False);

  Result := True;
  for LIndex := 0 to LNumSegments - 1 do
  begin
    LTrace := AWorld.Translation(LPoints[LIndex], LPoints[LIndex + 1], AModel, TIdMat3.Identity, AContentMask,
      AIgnore);
    if LTrace.Fraction < 1 then
    begin
      Result := LTrace.Entity = ATargetEntity;
      Break;
    end;
  end;
end;

class function TD3AITrajectory.PredictTrajectory(const AWorld: ID3ShotWorld; const AFirePos, ATarget: TIdVec3;
  const AProjectileSpeed: Single; const AProjectileGravity: TIdVec3; const AModel: TObject;
  const AModelBounds: TGeoBounds; const AContentMask: Integer; const AMaxHeight: Single;
  const AIgnore: TObject; const ATargetBounds: TGeoBounds; const ATargetEntity: TObject;
  out AAimDir: TIdVec3): Boolean;
var
  LCount, LIndex: Integer;
  LZVelocity, LSwap, LPitch, LSin, LCos: Single;
  LTrace: TD3ShotTrace;
  LBallistics: TD3BallisticsPair;
  LDir: array[0..1] of TIdVec3;
begin
  // check if the projectile starts inside the target
  if ATargetBounds.IntersectsBounds(AModelBounds.Translate(TD3ClipConvert.ToGeo(AFirePos))) then
  begin
    AAimDir := ATarget - AFirePos;
    AAimDir.Normalize;
    Exit(True);
  end;

  // if no velocity or the projectile is not affected by gravity
  if (AProjectileSpeed <= 0) or ((AProjectileGravity.X = 0) and (AProjectileGravity.Y = 0) and
    (AProjectileGravity.Z = 0)) then
  begin
    AAimDir := ATarget - AFirePos;
    AAimDir.Normalize;
    LTrace := AWorld.Translation(AFirePos, ATarget, AModel, TIdMat3.Identity, AContentMask, AIgnore);
    Exit((LTrace.Fraction >= 1) or (LTrace.Entity = ATargetEntity));
  end;

  LCount := Ballistics(AFirePos, ATarget, AProjectileSpeed, AProjectileGravity.Z, LBallistics);
  if LCount = 0 then
  begin
    // there is no valid trajectory
    AAimDir := ATarget - AFirePos;
    AAimDir.Normalize;
    Exit(False);
  end;

  // make sure the first angle is the smallest
  if (LCount = 2) and (LBallistics[1].Angle < LBallistics[0].Angle) then
  begin
    LSwap := LBallistics[0].Angle;
    LBallistics[0].Angle := LBallistics[1].Angle;
    LBallistics[1].Angle := LSwap;
    LSwap := LBallistics[0].Time;
    LBallistics[0].Time := LBallistics[1].Time;
    LBallistics[1].Time := LSwap;
  end;

  // test if there is a collision free trajectory
  for LIndex := 0 to LCount - 1 do
  begin
    LPitch := LBallistics[LIndex].Angle * ID_DEG2RAD;
    TIdMath.SinCos(LPitch, LSin, LCos);
    LDir[LIndex] := ATarget - AFirePos;
    LDir[LIndex].Z := 0;
    LDir[LIndex] := LDir[LIndex] * (LCos * TIdMath.InvSqrt(LDir[LIndex].LengthSqr));
    LDir[LIndex].Z := LSin;

    LZVelocity := AProjectileSpeed * LDir[LIndex].Z;

    if TestTrajectory(AWorld, AFirePos, ATarget, LZVelocity, AProjectileGravity.Z, LBallistics[LIndex].Time,
      AFirePos.Z + AMaxHeight, AModel, AContentMask, AIgnore, ATargetEntity) then
    begin
      AAimDir := LDir[LIndex];
      Exit(True);
    end;
  end;

  AAimDir := LDir[0];

  // there is no collision free trajectory
  Result := False;
end;

end.
