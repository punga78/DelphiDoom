{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a ball and socket joint                   }
{                                                                              }
{  Port of idAFConstraint_BallAndSocketJoint of Doom 3 (id Software):          }
{  game\physics\Physics_AF.cpp (anchors, cone and pyramid limit, friction,     }
{  Evaluate, ApplyFriction, Translate, Rotate). Not ported: GetForce,          }
{  GetCenter, DebugDraw, Save, Restore.                                        }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt). The repository as a whole is    }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.Constraint.BallAndSocket;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.D3Game.AF.Body,
  DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.ConeLimit,
  DelphiDoom.D3Game.AF.Constraint.PyramidLimit, DelphiDoom.D3Game.AF.Constraint.BallAndSocketFriction,
  DelphiDoom.D3Game.AF.Constraint.Host.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFConstraint_BallAndSocketJoint: three degrees of freedom, the anchors of the two bodies coincide; a cone or
  ///   pyramid limit and a friction about the joint are optional. It owns its limit and its friction.
  /// </summary>
  TD3AFConstraintBallAndSocket = class(TD3AFConstraint)
  strict private
    // anchor in body1 space
    FAnchor1: TIdVec3;
    // anchor in body2 space
    FAnchor2: TIdVec3;
    FFriction: Single;
    FConeLimit: TD3AFConstraintConeLimit;
    FPyramidLimit: TD3AFConstraintPyramidLimit;
    FFrictionConstraint: TD3AFConstraintBallAndSocketFriction;
  public
    /// <summary>idAFConstraint_BallAndSocketJoint::idAFConstraint_BallAndSocketJoint</summary>
    constructor Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure SetPhysics(const APhysics: ID3AFConstraintHost); override;
    /// <summary>idAFConstraint_BallAndSocketJoint::SetAnchor: a point of the world, kept in the space of the bodies</summary>
    procedure SetAnchor(const AWorldPosition: TIdVec3);
    /// <summary>idAFConstraint_BallAndSocketJoint::GetAnchor: the anchor in the world</summary>
    function GetAnchor: TIdVec3;
    /// <summary>idAFConstraint_BallAndSocketJoint::SetNoLimit</summary>
    procedure SetNoLimit;
    /// <summary>idAFConstraint_BallAndSocketJoint::SetConeLimit (world vectors)</summary>
    procedure SetConeLimit(const AConeAxis: TIdVec3; const AConeAngle: Single; const ABody1Axis: TIdVec3);
    /// <summary>idAFConstraint_BallAndSocketJoint::SetPyramidLimit (world vectors)</summary>
    procedure SetPyramidLimit(const APyramidAxis, ABaseAxis: TIdVec3; const AAngle1, AAngle2: Single;
      const ABody1Axis: TIdVec3);
    /// <summary>idAFConstraint_BallAndSocketJoint::SetLimitEpsilon</summary>
    procedure SetLimitEpsilon(const AEpsilon: Single);
    /// <summary>idAFConstraint_BallAndSocketJoint::SetFriction</summary>
    procedure SetFriction(const AFriction: Single);
    /// <summary>idAFConstraint_BallAndSocketJoint::GetFriction: af_forceFriction or the friction times the scale</summary>
    function GetFriction: Single;
    /// <inheritdoc/>
    procedure Evaluate(const AInvTimeStep: Single); override;
    /// <inheritdoc/>
    procedure ApplyFriction(const AInvTimeStep: Single); override;
    /// <inheritdoc/>
    procedure Translate(const ATranslation: TIdVec3); override;
    /// <inheritdoc/>
    procedure Rotate(const ARotation: TIdRotation); override;
    /// <inheritdoc/>
    procedure SaveTo(const ASave: ID3SaveGame); override;
    /// <inheritdoc/>
    procedure RestoreFrom(const ARestore: ID3RestoreGame); override;
    /// <summary>The cone limit, nil without one</summary>
    property ConeLimit: TD3AFConstraintConeLimit read FConeLimit;
    /// <summary>The pyramid limit, nil without one</summary>
    property PyramidLimit: TD3AFConstraintPyramidLimit read FPyramidLimit;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintBallAndSocket.Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
begin
  inherited Create(afcBallAndSocketJoint, AName, ABody1, ABody2);
  InitSize(3);
  FFriction := 0.0;
  AllowPrimary := True;
  NoCollision := True;
end;

destructor TD3AFConstraintBallAndSocket.Destroy;
begin
  FreeAndNil(FFrictionConstraint);
  FreeAndNil(FPyramidLimit);
  FreeAndNil(FConeLimit);
  inherited Destroy;
end;

procedure TD3AFConstraintBallAndSocket.SetPhysics(const APhysics: ID3AFConstraintHost);
begin
  inherited SetPhysics(APhysics);
  if Assigned(FConeLimit) then
    FConeLimit.SetPhysics(APhysics);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SetPhysics(APhysics);
end;

procedure TD3AFConstraintBallAndSocket.SetAnchor(const AWorldPosition: TIdVec3);
begin
  // get anchor relative to center of mass of body1
  FAnchor1 := (AWorldPosition - FBody1.WorldOrigin) * FBody1.WorldAxis.Transpose;
  if Assigned(FBody2) then
    // get anchor relative to center of mass of body2
    FAnchor2 := (AWorldPosition - FBody2.WorldOrigin) * FBody2.WorldAxis.Transpose
  else
    FAnchor2 := AWorldPosition;

  if Assigned(FConeLimit) then
    FConeLimit.SetAnchor(FAnchor2);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SetAnchor(FAnchor2);
end;

function TD3AFConstraintBallAndSocket.GetAnchor: TIdVec3;
begin
  if Assigned(FBody2) then
    Result := FBody2.WorldOrigin + FBody2.WorldAxis * FAnchor2
  else
    Result := FAnchor2;
end;

procedure TD3AFConstraintBallAndSocket.SetNoLimit;
begin
  FreeAndNil(FConeLimit);
  FreeAndNil(FPyramidLimit);
end;

procedure TD3AFConstraintBallAndSocket.SetConeLimit(const AConeAxis: TIdVec3; const AConeAngle: Single;
  const ABody1Axis: TIdVec3);
begin
  FreeAndNil(FPyramidLimit);
  if not Assigned(FConeLimit) then
  begin
    FConeLimit := TD3AFConstraintConeLimit.Create;
    FConeLimit.SetPhysics(FPhysics);
  end;
  if Assigned(FBody2) then
    FConeLimit.Setup(FBody1, FBody2, FAnchor2, AConeAxis * FBody2.WorldAxis.Transpose, AConeAngle,
      ABody1Axis * FBody1.WorldAxis.Transpose)
  else
    FConeLimit.Setup(FBody1, FBody2, FAnchor2, AConeAxis, AConeAngle, ABody1Axis * FBody1.WorldAxis.Transpose);
end;

procedure TD3AFConstraintBallAndSocket.SetPyramidLimit(const APyramidAxis, ABaseAxis: TIdVec3;
  const AAngle1, AAngle2: Single; const ABody1Axis: TIdVec3);
begin
  FreeAndNil(FConeLimit);
  if not Assigned(FPyramidLimit) then
  begin
    FPyramidLimit := TD3AFConstraintPyramidLimit.Create;
    FPyramidLimit.SetPhysics(FPhysics);
  end;
  if Assigned(FBody2) then
    FPyramidLimit.Setup(FBody1, FBody2, FAnchor2, APyramidAxis * FBody2.WorldAxis.Transpose,
      ABaseAxis * FBody2.WorldAxis.Transpose, AAngle1, AAngle2, ABody1Axis * FBody1.WorldAxis.Transpose)
  else
    FPyramidLimit.Setup(FBody1, FBody2, FAnchor2, APyramidAxis, ABaseAxis, AAngle1, AAngle2,
      ABody1Axis * FBody1.WorldAxis.Transpose);
end;

procedure TD3AFConstraintBallAndSocket.SetLimitEpsilon(const AEpsilon: Single);
begin
  if Assigned(FConeLimit) then
    FConeLimit.SetEpsilon(AEpsilon);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SetEpsilon(AEpsilon);
end;

procedure TD3AFConstraintBallAndSocket.SetFriction(const AFriction: Single);
begin
  FFriction := AFriction;
end;

function TD3AFConstraintBallAndSocket.GetFriction: Single;
begin
  if Settings.ForceFriction > 0.0 then
    Exit(Settings.ForceFriction);
  if Assigned(FPhysics) then
    Result := FFriction * FPhysics.GetJointFrictionScale
  else
    Result := FFriction;
end;

procedure TD3AFConstraintBallAndSocket.Evaluate(const AInvTimeStep: Single);
var
  LAnchor1: TIdVec3;
  LAnchor2: TIdVec3;
  LMaster: TD3AFBody;
  LScale: Single;
begin
  if Assigned(FBody2) then
    LMaster := FBody2
  else
    LMaster := MasterBody;

  LAnchor1 := FAnchor1 * FBody1.WorldAxis;
  LScale := AInvTimeStep * D3_AF_ERROR_REDUCTION;

  if Assigned(LMaster) then
  begin
    LAnchor2 := FAnchor2 * LMaster.WorldAxis;
    C1.SetSubVec3(0, -LScale * (LAnchor2 + LMaster.WorldOrigin - (LAnchor1 + FBody1.WorldOrigin)));
  end
  else
  begin
    LAnchor2.Zero;
    C1.SetSubVec3(0, -LScale * (FAnchor2 - (LAnchor1 + FBody1.WorldOrigin)));
  end;

  C1.Clamp(-D3_AF_ERROR_REDUCTION_MAX, D3_AF_ERROR_REDUCTION_MAX);

  J1.SetValues(TIdMat3.Identity, -TIdMat3.SkewSymmetric(LAnchor1));

  if Assigned(FBody2) then
    J2.SetValues(-TIdMat3.Identity, TIdMat3.SkewSymmetric(LAnchor2))
  else
    J2.Zero(3, 6);

  if Assigned(FConeLimit) then
    FConeLimit.Add(FPhysics, AInvTimeStep)
  else if Assigned(FPyramidLimit) then
    FPyramidLimit.Add(FPhysics, AInvTimeStep);
end;

procedure TD3AFConstraintBallAndSocket.ApplyFriction(const AInvTimeStep: Single);
var
  LAngular: TIdVec3;
  LInverseMass: Single;
  LFriction: Single;
begin
  LFriction := GetFriction;

  if LFriction <= 0.0 then
    Exit;

  if Settings.UseImpulseFriction or Settings.UseJointImpulseFriction then
  begin
    LAngular := FBody1.AngularVelocity;
    LInverseMass := FBody1.InverseMass;
    if Assigned(FBody2) then
    begin
      LAngular := LAngular - FBody2.AngularVelocity;
      LInverseMass := LInverseMass + FBody2.InverseMass;
    end;

    LAngular := LAngular * (LFriction / LInverseMass);

    FBody1.AngularVelocity := FBody1.AngularVelocity - LAngular * FBody1.InverseMass;
    if Assigned(FBody2) then
      FBody2.AngularVelocity := FBody2.AngularVelocity + LAngular * FBody2.InverseMass;
  end
  else
  begin
    if not Assigned(FFrictionConstraint) then
    begin
      FFrictionConstraint := TD3AFConstraintBallAndSocketFriction.Create;
      FFrictionConstraint.Setup(Self);
    end;

    FFrictionConstraint.Add(FPhysics, AInvTimeStep, GetFriction * Multipliers.Length);
  end;
end;

procedure TD3AFConstraintBallAndSocket.Translate(const ATranslation: TIdVec3);
begin
  if not Assigned(FBody2) then
    FAnchor2 := FAnchor2 + ATranslation;
  if Assigned(FConeLimit) then
    FConeLimit.Translate(ATranslation)
  else if Assigned(FPyramidLimit) then
    FPyramidLimit.Translate(ATranslation);
end;

procedure TD3AFConstraintBallAndSocket.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
begin
  if not Assigned(FBody2) then
  begin
    LRotation := ARotation;
    FAnchor2 := LRotation * FAnchor2;
  end;
  if Assigned(FConeLimit) then
    FConeLimit.Rotate(ARotation)
  else if Assigned(FPyramidLimit) then
    FPyramidLimit.Rotate(ARotation);
end;

procedure TD3AFConstraintBallAndSocket.SaveTo(const ASave: ID3SaveGame);
begin
  if Assigned(FBody2) then
    Exit;
  ASave.WriteVec3(FAnchor2);
  if Assigned(FConeLimit) then
    FConeLimit.SaveTo(ASave);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SaveTo(ASave);
end;

procedure TD3AFConstraintBallAndSocket.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  if Assigned(FBody2) then
    Exit;
  FAnchor2 := ARestore.ReadVec3;
  if Assigned(FConeLimit) then
    FConeLimit.RestoreFrom(ARestore);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.RestoreFrom(ARestore);
end;

end.
