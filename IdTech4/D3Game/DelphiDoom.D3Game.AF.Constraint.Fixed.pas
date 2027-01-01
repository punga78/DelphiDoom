{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a fixed constraint                        }
{                                                                              }
{  Port of idAFConstraint_Fixed of Doom 3 (id Software):                       }
{  game\physics\Physics_AF.cpp. Not ported: GetCenter, DebugDraw, Save,        }
{  Restore.                                                                    }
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
unit DelphiDoom.D3Game.AF.Constraint.Fixed;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFConstraint_Fixed: zero degrees of freedom, the body 1 keeps the position and the orientation it has
  ///   relative to the body 2 (or to the world) when the constraint is made
  /// </summary>
  TD3AFConstraintFixed = class(TD3AFConstraint)
  strict private
    // offset of body1 relative to body2 in body2 space
    FOffset: TIdVec3;
    // rotation of body1 relative to body2
    FRelativeAxis: TIdMat3;
    procedure InitOffset;
  public
    /// <summary>idAFConstraint_Fixed::idAFConstraint_Fixed: remembers the placement of the bodies as it is now</summary>
    constructor Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
    /// <inheritdoc/>
    procedure SetBody1(const ABody: TD3AFBody); override;
    /// <inheritdoc/>
    procedure SetBody2(const ABody: TD3AFBody); override;
    /// <inheritdoc/>
    procedure Evaluate(const AInvTimeStep: Single); override;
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
  DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintFixed.Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
begin
  inherited Create(afcFixed, AName, ABody1, ABody2);
  InitSize(6);
  AllowPrimary := True;
  NoCollision := True;
  InitOffset;
end;

procedure TD3AFConstraintFixed.InitOffset;
begin
  if Assigned(FBody2) then
  begin
    FOffset := (FBody1.WorldOrigin - FBody2.WorldOrigin) * FBody2.WorldAxis.Transpose;
    FRelativeAxis := FBody1.WorldAxis * FBody2.WorldAxis.Transpose;
  end
  else
  begin
    FOffset := FBody1.WorldOrigin;
    FRelativeAxis := FBody1.WorldAxis;
  end;
end;

procedure TD3AFConstraintFixed.SetBody1(const ABody: TD3AFBody);
begin
  if FBody1 <> ABody then
  begin
    FBody1 := ABody;
    InitOffset;
    if Assigned(FPhysics) then
      FPhysics.SetChanged;
  end;
end;

procedure TD3AFConstraintFixed.SetBody2(const ABody: TD3AFBody);
begin
  if FBody2 <> ABody then
  begin
    FBody2 := ABody;
    InitOffset;
    if Assigned(FPhysics) then
      FPhysics.SetChanged;
  end;
end;

procedure TD3AFConstraintFixed.Evaluate(const AInvTimeStep: Single);
var
  LOffset: TIdVec3;
  LAnchor2: TIdVec3;
  LAxis: TIdMat3;
  LRotation: TIdRotation;
  LMaster: TD3AFBody;
  LScale: Single;
begin
  if Assigned(FBody2) then
    LMaster := FBody2
  else
    LMaster := MasterBody;

  if Assigned(LMaster) then
  begin
    LAnchor2 := FOffset * LMaster.WorldAxis;
    LOffset := LAnchor2 + LMaster.WorldOrigin;
    LAxis := FRelativeAxis * LMaster.WorldAxis;
  end
  else
  begin
    LAnchor2.Zero;
    LOffset := FOffset;
    LAxis := FRelativeAxis;
  end;

  J1.SetValues(TIdMat3.Identity, Default(TIdMat3), Default(TIdMat3), TIdMat3.Identity);

  if Assigned(FBody2) then
    J2.SetValues(-TIdMat3.Identity, TIdMat3.SkewSymmetric(LAnchor2), Default(TIdMat3), -TIdMat3.Identity)
  else
    J2.Zero(6, 6);

  LScale := AInvTimeStep * D3_AF_ERROR_REDUCTION;
  C1.SetSubVec3(0, -LScale * (LOffset - FBody1.WorldOrigin));
  LRotation := TIdRotationConversions.MatToRotation(FBody1.WorldAxis.Transpose * LAxis);
  C1.SetSubVec3(1, -LScale * (LRotation.Vector * -(ID_DEG2RAD * LRotation.Angle)));

  C1.Clamp(-D3_AF_ERROR_REDUCTION_MAX, D3_AF_ERROR_REDUCTION_MAX);
end;

procedure TD3AFConstraintFixed.Translate(const ATranslation: TIdVec3);
begin
  if not Assigned(FBody2) then
    FOffset := FOffset + ATranslation;
end;

procedure TD3AFConstraintFixed.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
begin
  if not Assigned(FBody2) then
  begin
    // the matrix is a cache of the rotation: it needs a variable
    LRotation := ARotation;
    FOffset := LRotation * FOffset;
    FRelativeAxis := FRelativeAxis * LRotation.ToMat3;
  end;
end;

procedure TD3AFConstraintFixed.SaveTo(const ASave: ID3SaveGame);
begin
  if Assigned(FBody2) then
    Exit;
  ASave.WriteVec3(FOffset);
  ASave.WriteMat3(FRelativeAxis);
end;

procedure TD3AFConstraintFixed.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  if Assigned(FBody2) then
    Exit;
  FOffset := ARestore.ReadVec3;
  FRelativeAxis := ARestore.ReadMat3;
end;

end.
