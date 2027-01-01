{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the pyramid limit of a joint              }
{                                                                              }
{  Port of idAFConstraint_PyramidLimit of Doom 3 (id Software):                }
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
unit DelphiDoom.D3Game.AF.Constraint.PyramidLimit;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.Host.Intf,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFConstraint_PyramidLimit: an axis of the body 1 stays inside a pyramid of the body 2 (or of the world). A
  ///   frame constraint: <c>Add</c> puts it in the step when the axis is outside.
  /// </summary>
  TD3AFConstraintPyramidLimit = class(TD3AFConstraint)
  strict private
    // top of the pyramid in body2 space
    FPyramidAnchor: TIdVec3;
    // pyramid basis in body2 space with base[2] being the pyramid axis
    FPyramidBasis: TIdMat3;
    // axis in body1 space that should stay within the pyramid
    FBody1Axis: TIdVec3;
    FCosAngle: array[0..1] of Single;
    FSinHalfAngle: array[0..1] of Single;
    FCosHalfAngle: array[0..1] of Single;
    // lcp epsilon (kept: Add writes LIMIT_LCP_EPSILON, as the original)
    FLimitEpsilon: Single;
  public
    /// <summary>idAFConstraint_PyramidLimit::idAFConstraint_PyramidLimit</summary>
    constructor Create;
    /// <summary>idAFConstraint_PyramidLimit::Setup (vectors in the space of the body 2, the axis of body 1 in its own)</summary>
    procedure Setup(const ABody1, ABody2: TD3AFBody; const APyramidAnchor, APyramidAxis, ABaseAxis: TIdVec3;
      const APyramidAngle1, APyramidAngle2: Single; const ABody1Axis: TIdVec3);
    /// <summary>idAFConstraint_PyramidLimit::SetAnchor</summary>
    procedure SetAnchor(const APyramidAnchor: TIdVec3);
    /// <summary>idAFConstraint_PyramidLimit::SetBody1Axis</summary>
    procedure SetBody1Axis(const ABody1Axis: TIdVec3);
    /// <summary>idAFConstraint_PyramidLimit::SetEpsilon</summary>
    procedure SetEpsilon(const AEpsilon: Single);
    /// <summary>idAFConstraint_PyramidLimit::Add: true if the limit is a frame constraint of this step</summary>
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

constructor TD3AFConstraintPyramidLimit.Create;
begin
  inherited Create(afcPyramidLimit, 'pyramidLimit', nil, nil);
  InitSize(1);
  AllowPrimary := False;
  FrameConstraint := True;
end;

procedure TD3AFConstraintPyramidLimit.Setup(const ABody1, ABody2: TD3AFBody;
  const APyramidAnchor, APyramidAxis, ABaseAxis: TIdVec3; const APyramidAngle1, APyramidAngle2: Single;
  const ABody1Axis: TIdVec3);
begin
  FBody1 := ABody1;
  FBody2 := ABody2;
  // setup the base and make sure the basis is orthonormal
  FPyramidBasis.Rows[2] := APyramidAxis;
  FPyramidBasis.Rows[2].Normalize;
  FPyramidBasis.Rows[0] := ABaseAxis;
  FPyramidBasis.Rows[0] := FPyramidBasis.Rows[0] - (FPyramidBasis.Rows[2] * ABaseAxis) * FPyramidBasis.Rows[2];
  FPyramidBasis.Rows[0].Normalize;
  FPyramidBasis.Rows[1] := FPyramidBasis.Rows[0].Cross(FPyramidBasis.Rows[2]);
  // pyramid top
  FPyramidAnchor := APyramidAnchor;
  // angles
  FCosAngle[0] := Cos(ID_DEG2RAD * (APyramidAngle1 * 0.5));
  FCosAngle[1] := Cos(ID_DEG2RAD * (APyramidAngle2 * 0.5));
  FSinHalfAngle[0] := Sin(ID_DEG2RAD * (APyramidAngle1 * 0.25));
  FSinHalfAngle[1] := Sin(ID_DEG2RAD * (APyramidAngle2 * 0.25));
  FCosHalfAngle[0] := Cos(ID_DEG2RAD * (APyramidAngle1 * 0.25));
  FCosHalfAngle[1] := Cos(ID_DEG2RAD * (APyramidAngle2 * 0.25));

  FBody1Axis := ABody1Axis;
end;

procedure TD3AFConstraintPyramidLimit.SetAnchor(const APyramidAnchor: TIdVec3);
begin
  FPyramidAnchor := APyramidAnchor;
end;

procedure TD3AFConstraintPyramidLimit.SetBody1Axis(const ABody1Axis: TIdVec3);
begin
  FBody1Axis := ABody1Axis;
end;

procedure TD3AFConstraintPyramidLimit.SetEpsilon(const AEpsilon: Single);
begin
  FLimitEpsilon := AEpsilon;
end;

function TD3AFConstraintPyramidLimit.Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep: Single): Boolean;
var
  LIndex: Integer;
  LOther: Integer;
  LDots: array[0..1] of Single;
  LRow1: TIdVec6;
  LRow2: TIdVec6;
  LWorldBase: TIdMat3;
  LAnchor: TIdVec3;
  LBody1Axis: TIdVec3;
  LAxes: array[0..1] of TIdVec3;
  LVector: TIdVec3;
  LNormal: TIdVec3;
  LPyramidVector: TIdVec3;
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
    LWorldBase.Rows[0] := FPyramidBasis.Rows[0] * LMaster.WorldAxis;
    LWorldBase.Rows[1] := FPyramidBasis.Rows[1] * LMaster.WorldAxis;
    LWorldBase.Rows[2] := FPyramidBasis.Rows[2] * LMaster.WorldAxis;
    LAnchor := LMaster.WorldOrigin + FPyramidAnchor * LMaster.WorldAxis;
  end
  else
  begin
    LWorldBase := FPyramidBasis;
    LAnchor := FPyramidAnchor;
  end;

  LBody1Axis := FBody1Axis * FBody1.WorldAxis;

  for LIndex := 0 to 1 do
  begin
    LOther := 1 - LIndex;
    LAxes[LIndex] := LBody1Axis - (LWorldBase.Rows[LOther] * LBody1Axis) * LWorldBase.Rows[LOther];
    LAxes[LIndex].Normalize;
    LDots[LIndex] := LWorldBase.Rows[2] * LAxes[LIndex];
  end;

  // if the body1 axis is inside the pyramid
  if (LDots[0] > FCosAngle[0]) and (LDots[1] > FCosAngle[1]) then
  begin
    // constraint exerts no force
    Multipliers.Zero;
    Exit(False);
  end;

  // calculate the inward pyramid normal for the position the body1 axis went outside the pyramid
  LPyramidVector := LWorldBase.Rows[2];
  for LIndex := 0 to 1 do
  begin
    if LDots[LIndex] <= FCosAngle[LIndex] then
    begin
      LVector := LAxes[LIndex].Cross(LWorldBase.Rows[2]);
      LVector.Normalize;
      LQuat.X := LVector.X * FSinHalfAngle[LIndex];
      LQuat.Y := LVector.Y * FSinHalfAngle[LIndex];
      LQuat.Z := LVector.Z * FSinHalfAngle[LIndex];
      LQuat.W := FCosHalfAngle[LIndex];
      LPyramidVector := LPyramidVector * TIdRotationConversions.QuatToMat(LQuat);
    end;
  end;
  LNormal := LPyramidVector.Cross(LWorldBase.Rows[2]).Cross(LPyramidVector);
  LNormal.Normalize;

  LArm1 := LAnchor + 32.0 * LPyramidVector - FBody1.WorldOrigin;

  LRow1.SetSubVec3(0, LNormal);
  LRow1.SetSubVec3(1, LArm1.Cross(LNormal));
  SetSingleRow(J1, LRow1);

  C1[0] := (AInvTimeStep * D3_AF_LIMIT_ERROR_REDUCTION) * (LNormal * (32.0 * LBody1Axis));

  if Assigned(FBody2) then
  begin
    LArm2 := LAnchor + 32.0 * LPyramidVector - LMaster.WorldOrigin;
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

procedure TD3AFConstraintPyramidLimit.Translate(const ATranslation: TIdVec3);
begin
  if not Assigned(FBody2) then
    FPyramidAnchor := FPyramidAnchor + ATranslation;
end;

procedure TD3AFConstraintPyramidLimit.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
  LMatrix: TIdMat3;
begin
  if not Assigned(FBody2) then
  begin
    LRotation := ARotation;
    LMatrix := LRotation.ToMat3;
    FPyramidAnchor := LRotation * FPyramidAnchor;
    FPyramidBasis.Rows[0] := FPyramidBasis.Rows[0] * LMatrix;
    FPyramidBasis.Rows[1] := FPyramidBasis.Rows[1] * LMatrix;
    FPyramidBasis.Rows[2] := FPyramidBasis.Rows[2] * LMatrix;
  end;
end;

procedure TD3AFConstraintPyramidLimit.SaveTo(const ASave: ID3SaveGame);
begin
  if Assigned(FBody2) then
    Exit;
  ASave.WriteVec3(FPyramidAnchor);
  ASave.WriteMat3(FPyramidBasis);
end;

procedure TD3AFConstraintPyramidLimit.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  if Assigned(FBody2) then
    Exit;
  FPyramidAnchor := ARestore.ReadVec3;
  FPyramidBasis := ARestore.ReadMat3;
end;

end.
