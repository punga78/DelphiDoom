{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cone limit of a joint                 }
{                                                                              }
{  Port of idAFConstraint_ConeLimit of Doom 3 (id Software):                   }
{  game\physics\Physics_AF.cpp. Not ported: DebugDraw, Save, Restore.          }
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
unit DelphiDoom.D3Game.AF.Constraint.ConeLimit;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.D3Game.AF.Body,
  DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.Host.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFConstraint_ConeLimit: an axis of the body 1 stays inside a cone of the body 2 (or of the world). A frame
  ///   constraint: <c>Add</c> puts it in the step when the axis is outside.
  /// </summary>
  TD3AFConstraintConeLimit = class(TD3AFConstraint)
  strict private
    // top of the cone in body2 space
    FConeAnchor: TIdVec3;
    // cone axis in body2 space
    FConeAxis: TIdVec3;
    // axis in body1 space that should stay within the cone
    FBody1Axis: TIdVec3;
    // cos( coneAngle / 2 )
    FCosAngle: Single;
    // sin( coneAngle / 4 )
    FSinHalfAngle: Single;
    // cos( coneAngle / 4 )
    FCosHalfAngle: Single;
    // lcp epsilon (kept: Add writes LIMIT_LCP_EPSILON, as the original)
    FLimitEpsilon: Single;
  public
    /// <summary>idAFConstraint_ConeLimit::idAFConstraint_ConeLimit</summary>
    constructor Create;
    /// <summary>
    ///   idAFConstraint_ConeLimit::Setup: the anchor and the axis of the cone in the space of the body 2, the angle the
    ///   hull makes at the top, the axis of the body 1 in its space
    /// </summary>
    procedure Setup(const ABody1, ABody2: TD3AFBody; const AConeAnchor, AConeAxis: TIdVec3; const AConeAngle: Single;
      const ABody1Axis: TIdVec3);
    /// <summary>idAFConstraint_ConeLimit::SetAnchor</summary>
    procedure SetAnchor(const AConeAnchor: TIdVec3);
    /// <summary>idAFConstraint_ConeLimit::SetBody1Axis</summary>
    procedure SetBody1Axis(const ABody1Axis: TIdVec3);
    /// <summary>idAFConstraint_ConeLimit::SetEpsilon</summary>
    procedure SetEpsilon(const AEpsilon: Single);
    /// <summary>idAFConstraint_ConeLimit::Add: true if the limit is a frame constraint of this step</summary>
    function Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep: Single): Boolean;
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
  DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Quat, DelphiDoom.MathCore.Float.Vec6,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintConeLimit.Create;
begin
  inherited Create(afcConeLimit, 'coneLimit', nil, nil);
  InitSize(1);
  AllowPrimary := False;
  FrameConstraint := True;
end;

procedure TD3AFConstraintConeLimit.Setup(const ABody1, ABody2: TD3AFBody; const AConeAnchor, AConeAxis: TIdVec3;
  const AConeAngle: Single; const ABody1Axis: TIdVec3);
begin
  FBody1 := ABody1;
  FBody2 := ABody2;
  FConeAxis := AConeAxis;
  FConeAxis.Normalize;
  FConeAnchor := AConeAnchor;
  FBody1Axis := ABody1Axis;
  FBody1Axis.Normalize;
  FCosAngle := Cos(ID_DEG2RAD * (AConeAngle * 0.5));
  FSinHalfAngle := Sin(ID_DEG2RAD * (AConeAngle * 0.25));
  FCosHalfAngle := Cos(ID_DEG2RAD * (AConeAngle * 0.25));
end;

procedure TD3AFConstraintConeLimit.SetAnchor(const AConeAnchor: TIdVec3);
begin
  FConeAnchor := AConeAnchor;
end;

procedure TD3AFConstraintConeLimit.SetBody1Axis(const ABody1Axis: TIdVec3);
begin
  FBody1Axis := ABody1Axis;
end;

procedure TD3AFConstraintConeLimit.SetEpsilon(const AEpsilon: Single);
begin
  FLimitEpsilon := AEpsilon;
end;

function TD3AFConstraintConeLimit.Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep: Single): Boolean;
var
  LDot: Single;
  LRow1: TIdVec6;
  LRow2: TIdVec6;
  LAxis: TIdVec3;
  LAnchor: TIdVec3;
  LBody1Axis: TIdVec3;
  LNormal: TIdVec3;
  LConeVector: TIdVec3;
  LArm1: TIdVec3;
  LArm2: TIdVec3;
  LQuat: TIdQuat;
  LMaster: TD3AFBody;
begin
  if Assigned(APhysics) and APhysics.GetSettings.SkipLimits then
  begin
    // constraint exerts no force
    Multipliers.Zero;
    Exit(False);
  end;

  FPhysics := APhysics;

  if Assigned(FBody2) then
    LMaster := FBody2
  else
    LMaster := MasterBody;

  if Assigned(LMaster) then
  begin
    LAxis := FConeAxis * LMaster.WorldAxis;
    LAnchor := LMaster.WorldOrigin + FConeAnchor * LMaster.WorldAxis;
  end
  else
  begin
    LAxis := FConeAxis;
    LAnchor := FConeAnchor;
  end;

  LBody1Axis := FBody1Axis * FBody1.WorldAxis;

  LDot := LAxis * LBody1Axis;

  // if the body1 axis is inside the cone
  if LDot > FCosAngle then
  begin
    // constraint exerts no force
    Multipliers.Zero;
    Exit(False);
  end;

  // calculate the inward cone normal for the position the body1 axis went outside the cone
  LNormal := LBody1Axis.Cross(LAxis);
  LNormal.Normalize;
  LQuat.X := LNormal.X * FSinHalfAngle;
  LQuat.Y := LNormal.Y * FSinHalfAngle;
  LQuat.Z := LNormal.Z * FSinHalfAngle;
  LQuat.W := FCosHalfAngle;
  LConeVector := LAxis * TIdRotationConversions.QuatToMat(LQuat);
  LNormal := LConeVector.Cross(LAxis).Cross(LConeVector);
  LNormal.Normalize;

  LArm1 := LAnchor + 32.0 * LConeVector - FBody1.WorldOrigin;

  LRow1.SetSubVec3(0, LNormal);
  LRow1.SetSubVec3(1, LArm1.Cross(LNormal));
  SetSingleRow(J1, LRow1);

  C1[0] := (AInvTimeStep * D3_AF_LIMIT_ERROR_REDUCTION) * (LNormal * (32.0 * LBody1Axis));

  if Assigned(FBody2) then
  begin
    LArm2 := LAnchor + 32.0 * LConeVector - LMaster.WorldOrigin;
    LRow2.SetSubVec3(0, -LNormal);
    LRow2.SetSubVec3(1, LArm2.Cross(-LNormal));
    SetSingleRow(J2, LRow2);
    C2[0] := 0.0;
  end;

  Lo[0] := 0.0;
  Epsilon[0] := D3_AF_LIMIT_LCP_EPSILON;

  FPhysics.AddFrameConstraint(Self);

  Result := True;
end;

procedure TD3AFConstraintConeLimit.Translate(const ATranslation: TIdVec3);
begin
  if not Assigned(FBody2) then
    FConeAnchor := FConeAnchor + ATranslation;
end;

procedure TD3AFConstraintConeLimit.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
begin
  if not Assigned(FBody2) then
  begin
    LRotation := ARotation;
    FConeAnchor := LRotation * FConeAnchor;
    FConeAxis := FConeAxis * LRotation.ToMat3;
  end;
end;

procedure TD3AFConstraintConeLimit.SaveTo(const ASave: ID3SaveGame);
begin
  if Assigned(FBody2) then
    Exit;
  ASave.WriteVec3(FConeAnchor);
  ASave.WriteVec3(FConeAxis);
end;

procedure TD3AFConstraintConeLimit.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  if Assigned(FBody2) then
    Exit;
  FConeAnchor := ARestore.ReadVec3;
  FConeAxis := ARestore.ReadVec3;
end;

end.
