{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a universal joint                         }
{                                                                              }
{  Port of idAFConstraint_UniversalJoint of Doom 3 (id Software):              }
{  game\physics\Physics_AF.cpp (anchors, shafts, cone and pyramid limit,       }
{  friction, Evaluate, ApplyFriction, Translate, Rotate). Not ported:          }
{  GetForce, GetCenter, DebugDraw, Save, Restore.                              }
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
unit DelphiDoom.D3Game.AF.Constraint.Universal;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.D3Game.AF.Body,
  DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.ConeLimit,
  DelphiDoom.D3Game.AF.Constraint.PyramidLimit, DelphiDoom.D3Game.AF.Constraint.UniversalFriction,
  DelphiDoom.D3Game.AF.Constraint.Host.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFConstraint_UniversalJoint (Cardan, Hooke): two degrees of freedom, a ball joint that also ties the rotation
  ///   about the shafts (homokinetic). It owns its limit and its friction.
  /// </summary>
  TD3AFConstraintUniversal = class(TD3AFConstraint)
  strict private
    // anchor in body1 space
    FAnchor1: TIdVec3;
    // anchor in body2 space
    FAnchor2: TIdVec3;
    // body1 cardan shaft in body1 space
    FShaft1: TIdVec3;
    // body2 cardan shaft in body2 space
    FShaft2: TIdVec3;
    // cardan axis in body1 space
    FAxis1: TIdVec3;
    // cardan axis in body2 space
    FAxis2: TIdVec3;
    FFriction: Single;
    FConeLimit: TD3AFConstraintConeLimit;
    FPyramidLimit: TD3AFConstraintPyramidLimit;
    FFrictionConstraint: TD3AFConstraintUniversalFriction;
  public
    /// <summary>idAFConstraint_UniversalJoint::idAFConstraint_UniversalJoint</summary>
    constructor Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure SetPhysics(const APhysics: ID3AFConstraintHost); override;
    /// <summary>idAFConstraint_UniversalJoint::SetAnchor: a point of the world</summary>
    procedure SetAnchor(const AWorldPosition: TIdVec3);
    /// <summary>idAFConstraint_UniversalJoint::GetAnchor</summary>
    function GetAnchor: TIdVec3;
    /// <summary>idAFConstraint_UniversalJoint::SetShafts: world vectors, kept in the space of the bodies</summary>
    procedure SetShafts(const ACardanShaft1, ACardanShaft2: TIdVec3);
    /// <summary>idAFConstraint_UniversalJoint::GetShafts: in the space of the bodies</summary>
    procedure GetShafts(out ACardanShaft1, ACardanShaft2: TIdVec3);
    /// <summary>idAFConstraint_UniversalJoint::SetNoLimit</summary>
    procedure SetNoLimit;
    /// <summary>idAFConstraint_UniversalJoint::SetConeLimit (world axis; the axis of body 1 is its shaft)</summary>
    procedure SetConeLimit(const AConeAxis: TIdVec3; const AConeAngle: Single);
    /// <summary>idAFConstraint_UniversalJoint::SetPyramidLimit (world vectors)</summary>
    procedure SetPyramidLimit(const APyramidAxis, ABaseAxis: TIdVec3; const AAngle1, AAngle2: Single);
    /// <summary>idAFConstraint_UniversalJoint::SetLimitEpsilon</summary>
    procedure SetLimitEpsilon(const AEpsilon: Single);
    /// <summary>idAFConstraint_UniversalJoint::SetFriction</summary>
    procedure SetFriction(const AFriction: Single);
    /// <summary>idAFConstraint_UniversalJoint::GetFriction</summary>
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
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintUniversal.Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
begin
  inherited Create(afcUniversalJoint, AName, ABody1, ABody2);
  InitSize(4);
  FFriction := 0.0;
  AllowPrimary := True;
  NoCollision := True;
end;

destructor TD3AFConstraintUniversal.Destroy;
begin
  FreeAndNil(FFrictionConstraint);
  FreeAndNil(FPyramidLimit);
  FreeAndNil(FConeLimit);
  inherited Destroy;
end;

procedure TD3AFConstraintUniversal.SetPhysics(const APhysics: ID3AFConstraintHost);
begin
  inherited SetPhysics(APhysics);
  if Assigned(FConeLimit) then
    FConeLimit.SetPhysics(APhysics);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SetPhysics(APhysics);
end;

procedure TD3AFConstraintUniversal.SetAnchor(const AWorldPosition: TIdVec3);
begin
  FAnchor1 := (AWorldPosition - FBody1.WorldOrigin) * FBody1.WorldAxis.Transpose;
  if Assigned(FBody2) then
    FAnchor2 := (AWorldPosition - FBody2.WorldOrigin) * FBody2.WorldAxis.Transpose
  else
    FAnchor2 := AWorldPosition;

  if Assigned(FConeLimit) then
    FConeLimit.SetAnchor(FAnchor2);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SetAnchor(FAnchor2);
end;

function TD3AFConstraintUniversal.GetAnchor: TIdVec3;
begin
  if Assigned(FBody2) then
    Result := FBody2.WorldOrigin + FBody2.WorldAxis * FAnchor2
  else
    Result := FAnchor2;
end;

procedure TD3AFConstraintUniversal.SetShafts(const ACardanShaft1, ACardanShaft2: TIdVec3);
var
  LCardanAxis: TIdVec3;
  LVectorY: TIdVec3;
begin
  FShaft1 := ACardanShaft1;
  FShaft1.Normalize;
  FShaft2 := ACardanShaft2;
  FShaft2.Normalize;

  // the cardan axis is a vector orthogonal to both cardan shafts
  LCardanAxis := FShaft1.Cross(FShaft2);
  if LCardanAxis.Normalize = 0.0 then
  begin
    FShaft1.OrthogonalBasis(LCardanAxis, LVectorY);
    LCardanAxis.Normalize;
  end;

  FShaft1 := FShaft1 * FBody1.WorldAxis.Transpose;
  FAxis1 := LCardanAxis * FBody1.WorldAxis.Transpose;
  if Assigned(FBody2) then
  begin
    FShaft2 := FShaft2 * FBody2.WorldAxis.Transpose;
    FAxis2 := LCardanAxis * FBody2.WorldAxis.Transpose;
  end
  else
    FAxis2 := LCardanAxis;

  if Assigned(FConeLimit) then
    FConeLimit.SetBody1Axis(FShaft1);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SetBody1Axis(FShaft1);
end;

procedure TD3AFConstraintUniversal.GetShafts(out ACardanShaft1, ACardanShaft2: TIdVec3);
begin
  ACardanShaft1 := FShaft1;
  ACardanShaft2 := FShaft2;
end;

procedure TD3AFConstraintUniversal.SetNoLimit;
begin
  FreeAndNil(FConeLimit);
  FreeAndNil(FPyramidLimit);
end;

procedure TD3AFConstraintUniversal.SetConeLimit(const AConeAxis: TIdVec3; const AConeAngle: Single);
begin
  FreeAndNil(FPyramidLimit);
  if not Assigned(FConeLimit) then
  begin
    FConeLimit := TD3AFConstraintConeLimit.Create;
    FConeLimit.SetPhysics(FPhysics);
  end;
  if Assigned(FBody2) then
    FConeLimit.Setup(FBody1, FBody2, FAnchor2, AConeAxis * FBody2.WorldAxis.Transpose, AConeAngle, FShaft1)
  else
    FConeLimit.Setup(FBody1, FBody2, FAnchor2, AConeAxis, AConeAngle, FShaft1);
end;

procedure TD3AFConstraintUniversal.SetPyramidLimit(const APyramidAxis, ABaseAxis: TIdVec3;
  const AAngle1, AAngle2: Single);
begin
  FreeAndNil(FConeLimit);
  if not Assigned(FPyramidLimit) then
  begin
    FPyramidLimit := TD3AFConstraintPyramidLimit.Create;
    FPyramidLimit.SetPhysics(FPhysics);
  end;
  if Assigned(FBody2) then
    FPyramidLimit.Setup(FBody1, FBody2, FAnchor2, APyramidAxis * FBody2.WorldAxis.Transpose,
      ABaseAxis * FBody2.WorldAxis.Transpose, AAngle1, AAngle2, FShaft1)
  else
    FPyramidLimit.Setup(FBody1, FBody2, FAnchor2, APyramidAxis, ABaseAxis, AAngle1, AAngle2, FShaft1);
end;

procedure TD3AFConstraintUniversal.SetLimitEpsilon(const AEpsilon: Single);
begin
  if Assigned(FConeLimit) then
    FConeLimit.SetEpsilon(AEpsilon);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SetEpsilon(AEpsilon);
end;

procedure TD3AFConstraintUniversal.SetFriction(const AFriction: Single);
begin
  FFriction := AFriction;
end;

function TD3AFConstraintUniversal.GetFriction: Single;
begin
  if Settings.ForceFriction > 0.0 then
    Exit(Settings.ForceFriction);
  if Assigned(FPhysics) then
    Result := FFriction * FPhysics.GetJointFrictionScale
  else
    Result := FFriction;
end;

procedure TD3AFConstraintUniversal.Evaluate(const AInvTimeStep: Single);
var
  LAnchor1: TIdVec3;
  LAnchor2: TIdVec3;
  LShaft1: TIdVec3;
  LShaft2: TIdVec3;
  LDirection1: TIdVec3;
  LDirection2: TIdVec3;
  LVector: TIdVec3;
  LMatrix1: TIdMat3;
  LMatrix2: TIdMat3;
  LMaster: TD3AFBody;
  LScale: Single;
begin
  if Assigned(FBody2) then
    LMaster := FBody2
  else
    LMaster := MasterBody;

  LScale := AInvTimeStep * D3_AF_ERROR_REDUCTION;
  LAnchor1 := FAnchor1 * FBody1.WorldAxis;
  LShaft1 := FShaft1 * FBody1.WorldAxis;
  LDirection1 := LShaft1.Cross(FAxis1 * FBody1.WorldAxis);

  if Assigned(LMaster) then
  begin
    LAnchor2 := FAnchor2 * LMaster.WorldAxis;
    LShaft2 := FShaft2 * LMaster.WorldAxis;
    LDirection2 := FAxis2 * LMaster.WorldAxis;
    C1.SetSubVec3(0, -LScale * (LAnchor2 + LMaster.WorldOrigin - (LAnchor1 + FBody1.WorldOrigin)));
  end
  else
  begin
    LAnchor2 := FAnchor2;
    LShaft2 := FShaft2;
    LDirection2 := FAxis2;
    C1.SetSubVec3(0, -LScale * (LAnchor2 - (LAnchor1 + FBody1.WorldOrigin)));
  end;

  J1.SetValues(TIdMat3.Identity, -TIdMat3.SkewSymmetric(LAnchor1), Default(TIdMat3),
    TIdMat3.Create(LShaft1.X, LShaft1.Y, LShaft1.Z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0));
  J1.SetSize(4, 6);

  if Assigned(FBody2) then
  begin
    J2.SetValues(-TIdMat3.Identity, TIdMat3.SkewSymmetric(LAnchor2), Default(TIdMat3),
      TIdMat3.Create(LShaft2.X, LShaft2.Y, LShaft2.Z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0));
    J2.SetSize(4, 6);
  end
  else
    J2.Zero(4, 6);

  LVector := LShaft1.Cross(LShaft2);
  if LVector.Normalize <> 0.0 then
  begin
    LMatrix1.Rows[0] := LShaft1;
    LMatrix1.Rows[1] := LVector;
    LMatrix1.Rows[2] := LVector.Cross(LMatrix1.Rows[0]);

    LMatrix2.Rows[0] := -LShaft2;
    LMatrix2.Rows[1] := LVector;
    LMatrix2.Rows[2] := LVector.Cross(LMatrix2.Rows[0]);

    LDirection2 := LDirection2 * (LMatrix2.Transpose * LMatrix1);
  end;

  C1[3] := -LScale * (LDirection1 * LDirection2);

  C1.Clamp(-D3_AF_ERROR_REDUCTION_MAX, D3_AF_ERROR_REDUCTION_MAX);

  if Assigned(FConeLimit) then
    FConeLimit.Add(FPhysics, AInvTimeStep)
  else if Assigned(FPyramidLimit) then
    FPyramidLimit.Add(FPhysics, AInvTimeStep);
end;

procedure TD3AFConstraintUniversal.ApplyFriction(const AInvTimeStep: Single);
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
      FFrictionConstraint := TD3AFConstraintUniversalFriction.Create;
      FFrictionConstraint.Setup(Self);
    end;

    FFrictionConstraint.Add(FPhysics, AInvTimeStep, GetFriction * Multipliers.Length, FShaft1);
  end;
end;

procedure TD3AFConstraintUniversal.Translate(const ATranslation: TIdVec3);
begin
  if not Assigned(FBody2) then
    FAnchor2 := FAnchor2 + ATranslation;
  if Assigned(FConeLimit) then
    FConeLimit.Translate(ATranslation)
  else if Assigned(FPyramidLimit) then
    FPyramidLimit.Translate(ATranslation);
end;

procedure TD3AFConstraintUniversal.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
  LMatrix: TIdMat3;
begin
  if not Assigned(FBody2) then
  begin
    LRotation := ARotation;
    LMatrix := LRotation.ToMat3;
    FAnchor2 := LRotation * FAnchor2;
    FShaft2 := FShaft2 * LMatrix;
    FAxis2 := FAxis2 * LMatrix;
  end;
  if Assigned(FConeLimit) then
    FConeLimit.Rotate(ARotation)
  else if Assigned(FPyramidLimit) then
    FPyramidLimit.Rotate(ARotation);
end;

procedure TD3AFConstraintUniversal.SaveTo(const ASave: ID3SaveGame);
begin
  if Assigned(FBody2) then
    Exit;
  ASave.WriteVec3(FAnchor2);
  ASave.WriteVec3(FShaft2);
  ASave.WriteVec3(FAxis2);
  if Assigned(FConeLimit) then
    FConeLimit.SaveTo(ASave);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.SaveTo(ASave);
end;

procedure TD3AFConstraintUniversal.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  if Assigned(FBody2) then
    Exit;
  FAnchor2 := ARestore.ReadVec3;
  FShaft2 := ARestore.ReadVec3;
  FAxis2 := ARestore.ReadVec3;
  if Assigned(FConeLimit) then
    FConeLimit.RestoreFrom(ARestore);
  if Assigned(FPyramidLimit) then
    FPyramidLimit.RestoreFrom(ARestore);
end;

end.
