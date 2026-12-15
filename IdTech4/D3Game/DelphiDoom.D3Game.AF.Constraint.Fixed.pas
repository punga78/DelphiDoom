{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a fixed constraint                                         }
{                                                                              }
{  Shape of idAFConstraint_Fixed (game\physics\Physics_AF.h of Doom 3);  }
{  the solver is the one of DelphiDoom.D3Game.AF.Constraint (sequential        }
{  impulses, not a port of the LCP of the original).                           }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt). The repository as a whole is    }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.Constraint.Fixed;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.D3Game.AF.Body,
  DelphiDoom.D3Game.AF.Constraint;

type
  /// <summary>
  ///   idAFConstraint_Fixed: the position and the orientation of the second body relative to the first stay what
  ///   they were when the constraint was made
  /// </summary>
  TD3AFConstraintFixed = class(TD3AFConstraint)
  strict private
    FRelative: TIdMat3;
  public
    /// <summary>Remembers the placement of the bodies as it is now</summary>
    constructor Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
    /// <inheritdoc/>
    procedure Solve(const AInvTimeStep: Single); override;
    /// <inheritdoc/>
    procedure Rotate(const ARotation: TIdRotation); override;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3;

constructor TD3AFConstraintFixed.Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
begin
  inherited Create(AName, ABody1, ABody2);
  if Assigned(ABody2) then
  begin
    // the anchor is the origin of the second body
    SetAnchor(ABody2.WorldOrigin);
    FRelative := ABody2.WorldAxis * ABody1.WorldAxis.Transpose;
  end
  else
  begin
    SetAnchor(ABody1.WorldOrigin);
    FRelative := ABody1.WorldAxis;
  end;
end;

procedure TD3AFConstraintFixed.Solve(const AInvTimeStep: Single);
var
  LDesired: TIdMat3;
  LCurrent: TIdMat3;
  LError: TIdVec3;
  LIndex: Integer;
  LUnit: TIdVec3;
  LSign: Single;
begin
  SolvePoint(AInvTimeStep);
  if Assigned(Body2) then
  begin
    // the second body must take the orientation it has relative to the first
    LDesired := FRelative * Body1.WorldAxis;
    LCurrent := Body2.WorldAxis;
    LSign := -1.0;
  end
  else
  begin
    // held to the world: the first body goes back to the orientation it had
    LDesired := FRelative;
    LCurrent := Body1.WorldAxis;
    LSign := 1.0;
  end;
  // the rotation vector that takes the current frame to the desired one (small angles)
  LError.Zero;
  for LIndex := 0 to 2 do
    LError := LError + LCurrent.Rows[LIndex].Cross(LDesired.Rows[LIndex]);
  LError := 0.5 * LError;
  for LIndex := 0 to 2 do
  begin
    LUnit.Zero;
    LUnit[LIndex] := 1.0;
    SolveAngular(LUnit, LSign * ErrorReduction * AInvTimeStep * (LError * LUnit));
  end;
end;

procedure TD3AFConstraintFixed.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
begin
  inherited Rotate(ARotation);
  LRotation := ARotation;
  if not Assigned(Body2) then
    FRelative := FRelative * LRotation.ToMat3;
end;

end.