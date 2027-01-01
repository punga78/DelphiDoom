{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a hinge                                   }
{                                                                              }
{  Port of idAFConstraint_Hinge of Doom 3 (id Software):                       }
{  game\physics\Physics_AF.cpp (anchors, axis, cone limit, friction, GetAngle, }
{  Evaluate, ApplyFriction, Translate, Rotate, SetSteerAngle, SetSteerSpeed;   }
{  of Save and Restore what the declaration does not give again). Not ported:  }
{  GetForce, GetCenter, DebugDraw.                                             }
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
unit DelphiDoom.D3Game.AF.Constraint.Hinge;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.ConeLimit,
  DelphiDoom.D3Game.AF.Constraint.HingeFriction, DelphiDoom.D3Game.AF.Constraint.HingeSteering,
  DelphiDoom.D3Game.AF.Constraint.Host.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFConstraint_Hinge: one degree of freedom, the bodies turn only about the axis; a cone limit and a friction
  ///   are optional. It owns its limit and its friction.
  /// </summary>
  TD3AFConstraintHinge = class(TD3AFConstraint)
  strict private
    // anchor in body1 space
    FAnchor1: TIdVec3;
    // anchor in body2 space
    FAnchor2: TIdVec3;
    // axis in body1 space
    FAxis1: TIdVec3;
    // axis in body2 space
    FAxis2: TIdVec3;
    // initial axis of body1 relative to body2
    FInitialAxis: TIdMat3;
    FFriction: Single;
    FConeLimit: TD3AFConstraintConeLimit;
    FSteering: TD3AFConstraintHingeSteering;
    FFrictionConstraint: TD3AFConstraintHingeFriction;
    // the steering takes the place of the limit
    procedure NeedSteering;
  public
    /// <summary>idAFConstraint_Hinge::idAFConstraint_Hinge</summary>
    constructor Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure SetPhysics(const APhysics: ID3AFConstraintHost); override;
    /// <summary>idAFConstraint_Hinge::SetAnchor: a point of the world</summary>
    procedure SetAnchor(const AWorldPosition: TIdVec3);
    /// <summary>idAFConstraint_Hinge::GetAnchor</summary>
    function GetAnchor: TIdVec3;
    /// <summary>idAFConstraint_Hinge::SetAxis: a world vector, kept in the space of the bodies</summary>
    procedure SetAxis(const AAxis: TIdVec3);
    /// <summary>idAFConstraint_Hinge::GetAxis: the axis in the world</summary>
    function GetAxis: TIdVec3;
    /// <summary>idAFConstraint_Hinge::SetNoLimit</summary>
    procedure SetNoLimit;
    /// <summary>idAFConstraint_Hinge::SetLimit (world vectors)</summary>
    procedure SetLimit(const AAxis: TIdVec3; const AAngle: Single; const ABody1Axis: TIdVec3);
    /// <summary>idAFConstraint_Hinge::SetLimitEpsilon</summary>
    procedure SetLimitEpsilon(const AEpsilon: Single);
    /// <summary>idAFConstraint_Hinge::GetAngle: the angle turned since the constraint was made (needs a body 2)</summary>
    function GetAngle: Single;
    /// <summary>idAFConstraint_Hinge::SetFriction</summary>
    procedure SetFriction(const AFriction: Single);
    /// <summary>idAFConstraint_Hinge::GetFriction</summary>
    function GetFriction: Single;
    /// <summary>idAFConstraint_Hinge::SetSteerAngle: turns the hinge to an angle (degrees); the limit goes</summary>
    procedure SetSteerAngle(const ADegrees: Single);
    /// <summary>idAFConstraint_Hinge::SetSteerSpeed: degrees a step, only once the hinge has a steer angle</summary>
    procedure SetSteerSpeed(const ASpeed: Single);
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
    /// <summary>The steering, nil until <c>SetSteerAngle</c></summary>
    property Steering: TD3AFConstraintHingeSteering read FSteering;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintHinge.Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
begin
  inherited Create(afcHinge, AName, ABody1, ABody2);
  InitSize(5);
  FFriction := 0.0;
  AllowPrimary := True;
  NoCollision := True;
  FInitialAxis := ABody1.WorldAxis;
  if Assigned(ABody2) then
    FInitialAxis := FInitialAxis * ABody2.WorldAxis.Transpose;
end;

destructor TD3AFConstraintHinge.Destroy;
begin
  FreeAndNil(FFrictionConstraint);
  FreeAndNil(FSteering);
  FreeAndNil(FConeLimit);
  inherited Destroy;
end;

procedure TD3AFConstraintHinge.SetPhysics(const APhysics: ID3AFConstraintHost);
begin
  inherited SetPhysics(APhysics);
  if Assigned(FConeLimit) then
    FConeLimit.SetPhysics(APhysics);
end;

procedure TD3AFConstraintHinge.SetAnchor(const AWorldPosition: TIdVec3);
begin
  FAnchor1 := (AWorldPosition - FBody1.WorldOrigin) * FBody1.WorldAxis.Transpose;
  if Assigned(FBody2) then
    FAnchor2 := (AWorldPosition - FBody2.WorldOrigin) * FBody2.WorldAxis.Transpose
  else
    FAnchor2 := AWorldPosition;

  if Assigned(FConeLimit) then
    FConeLimit.SetAnchor(FAnchor2);
end;

function TD3AFConstraintHinge.GetAnchor: TIdVec3;
begin
  if Assigned(FBody2) then
    Result := FBody2.WorldOrigin + FBody2.WorldAxis * FAnchor2
  else
    Result := FAnchor2;
end;

procedure TD3AFConstraintHinge.SetAxis(const AAxis: TIdVec3);
var
  LAxis: TIdVec3;
begin
  LAxis := AAxis;
  LAxis.Normalize;
  // get axis relative to body1
  FAxis1 := LAxis * FBody1.WorldAxis.Transpose;
  if Assigned(FBody2) then
    // get axis relative to body2
    FAxis2 := LAxis * FBody2.WorldAxis.Transpose
  else
    FAxis2 := LAxis;
end;

function TD3AFConstraintHinge.GetAxis: TIdVec3;
begin
  if Assigned(FBody2) then
    Result := FAxis2 * FBody2.WorldAxis
  else
    Result := FAxis2;
end;

procedure TD3AFConstraintHinge.SetNoLimit;
begin
  FreeAndNil(FConeLimit);
end;

procedure TD3AFConstraintHinge.SetLimit(const AAxis: TIdVec3; const AAngle: Single; const ABody1Axis: TIdVec3);
begin
  if not Assigned(FConeLimit) then
  begin
    FConeLimit := TD3AFConstraintConeLimit.Create;
    FConeLimit.SetPhysics(FPhysics);
  end;
  if Assigned(FBody2) then
    FConeLimit.Setup(FBody1, FBody2, FAnchor2, AAxis * FBody2.WorldAxis.Transpose, AAngle,
      ABody1Axis * FBody1.WorldAxis.Transpose)
  else
    FConeLimit.Setup(FBody1, FBody2, FAnchor2, AAxis, AAngle, ABody1Axis * FBody1.WorldAxis.Transpose);
end;

procedure TD3AFConstraintHinge.SetLimitEpsilon(const AEpsilon: Single);
begin
  if Assigned(FConeLimit) then
    FConeLimit.SetEpsilon(AEpsilon);
end;

function TD3AFConstraintHinge.GetAngle: Single;
var
  LAxis: TIdMat3;
  LRotation: TIdRotation;
begin
  // the original dereferences body2: a hinge to the world has no angle
  if not Assigned(FBody2) then
    Exit(0.0);
  LAxis := FBody1.WorldAxis * FBody2.WorldAxis.Transpose * FInitialAxis.Transpose;
  LRotation := TIdRotationConversions.MatToRotation(LAxis);
  Result := LRotation.Angle;
  if LRotation.Vector * FAxis1 < 0.0 then
    Result := -Result;
end;

procedure TD3AFConstraintHinge.SetFriction(const AFriction: Single);
begin
  FFriction := AFriction;
end;

function TD3AFConstraintHinge.GetFriction: Single;
begin
  if Settings.ForceFriction > 0.0 then
    Exit(Settings.ForceFriction);
  if Assigned(FPhysics) then
    Result := FFriction * FPhysics.GetJointFrictionScale
  else
    Result := FFriction;
end;

procedure TD3AFConstraintHinge.Evaluate(const AInvTimeStep: Single);
var
  LAnchor1: TIdVec3;
  LAnchor2: TIdVec3;
  LAxis1: TIdVec3;
  LAxis2: TIdVec3;
  LCross: TIdVec3;
  LVectorX: TIdVec3;
  LVectorY: TIdVec3;
  LMaster: TD3AFBody;
  LScale: Single;
begin
  if Assigned(FBody2) then
    LMaster := FBody2
  else
    LMaster := MasterBody;

  LScale := AInvTimeStep * D3_AF_ERROR_REDUCTION;
  // axis in body1 space
  LAxis1 := FAxis1 * FBody1.WorldAxis;
  // basis for axis in body1 space
  LAxis1.OrthogonalBasis(LVectorX, LVectorY);
  // anchor in body1 space
  LAnchor1 := FAnchor1 * FBody1.WorldAxis;

  if Assigned(LMaster) then
  begin
    // anchor in master space
    LAnchor2 := FAnchor2 * LMaster.WorldAxis;
    LAxis2 := FAxis2 * LMaster.WorldAxis;
    C1.SetSubVec3(0, -LScale * (LAnchor2 + LMaster.WorldOrigin - (LAnchor1 + FBody1.WorldOrigin)));
  end
  else
  begin
    LAnchor2 := FAnchor2;
    LAxis2 := FAxis2;
    C1.SetSubVec3(0, -LScale * (LAnchor2 - (LAnchor1 + FBody1.WorldOrigin)));
  end;

  J1.SetValues(TIdMat3.Identity, -TIdMat3.SkewSymmetric(LAnchor1), Default(TIdMat3),
    TIdMat3.Create(LVectorX.X, LVectorX.Y, LVectorX.Z, LVectorY.X, LVectorY.Y, LVectorY.Z, 0.0, 0.0, 0.0));
  J1.SetSize(5, 6);

  if Assigned(FBody2) then
  begin
    J2.SetValues(-TIdMat3.Identity, TIdMat3.SkewSymmetric(LAnchor2), Default(TIdMat3),
      TIdMat3.Create(-LVectorX.X, -LVectorX.Y, -LVectorX.Z, -LVectorY.X, -LVectorY.Y, -LVectorY.Z, 0.0, 0.0, 0.0));
    J2.SetSize(5, 6);
  end
  else
    J2.Zero(5, 6);

  LCross := LAxis1.Cross(LAxis2);

  C1[3] := -LScale * (LCross * LVectorX);
  C1[4] := -LScale * (LCross * LVectorY);

  C1.Clamp(-D3_AF_ERROR_REDUCTION_MAX, D3_AF_ERROR_REDUCTION_MAX);

  if Assigned(FSteering) then
    FSteering.Add(FPhysics, AInvTimeStep, GetAngle, FAxis1, FAxis2)
  else if Assigned(FConeLimit) then
    FConeLimit.Add(FPhysics, AInvTimeStep);
end;

procedure TD3AFConstraintHinge.NeedSteering;
begin
  FreeAndNil(FConeLimit);
  if not Assigned(FSteering) then
  begin
    FSteering := TD3AFConstraintHingeSteering.Create;
    FSteering.Setup(Self);
  end;
end;

procedure TD3AFConstraintHinge.SetSteerAngle(const ADegrees: Single);
begin
  NeedSteering;
  FSteering.SteerAngle := ADegrees;
end;

procedure TD3AFConstraintHinge.SetSteerSpeed(const ASpeed: Single);
begin
  if Assigned(FSteering) then
    FSteering.SteerSpeed := ASpeed;
end;

procedure TD3AFConstraintHinge.ApplyFriction(const AInvTimeStep: Single);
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
      FFrictionConstraint := TD3AFConstraintHingeFriction.Create;
      FFrictionConstraint.Setup(Self);
    end;

    FFrictionConstraint.Add(FPhysics, AInvTimeStep, GetFriction * Multipliers.Length, FAxis1, FAxis2);
  end;
end;

procedure TD3AFConstraintHinge.Translate(const ATranslation: TIdVec3);
begin
  if not Assigned(FBody2) then
    FAnchor2 := FAnchor2 + ATranslation;
  if Assigned(FConeLimit) then
    FConeLimit.Translate(ATranslation);
end;

procedure TD3AFConstraintHinge.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
begin
  if not Assigned(FBody2) then
  begin
    LRotation := ARotation;
    FAnchor2 := LRotation * FAnchor2;
    FAxis2 := FAxis2 * LRotation.ToMat3;
  end;
  if Assigned(FConeLimit) then
    FConeLimit.Rotate(ARotation);
end;

procedure TD3AFConstraintHinge.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteBool(Assigned(FSteering));
  if Assigned(FSteering) then
    FSteering.SaveTo(ASave);
  if Assigned(FBody2) then
    Exit;
  ASave.WriteVec3(FAnchor2);
  ASave.WriteVec3(FAxis2);
  if Assigned(FConeLimit) then
    FConeLimit.SaveTo(ASave);
end;

procedure TD3AFConstraintHinge.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  if ARestore.ReadBool then
  begin
    NeedSteering;
    FSteering.RestoreFrom(ARestore);
  end
  else
    FreeAndNil(FSteering);
  if Assigned(FBody2) then
    Exit;
  FAnchor2 := ARestore.ReadVec3;
  FAxis2 := ARestore.ReadVec3;
  if Assigned(FConeLimit) then
    FConeLimit.RestoreFrom(ARestore);
end;

end.
