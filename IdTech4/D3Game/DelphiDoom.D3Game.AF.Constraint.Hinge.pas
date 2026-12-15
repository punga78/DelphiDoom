{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a hinge                                                    }
{                                                                              }
{  Shape of idAFConstraint_Hinge (game\physics\Physics_AF.h of Doom 3);  }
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
unit DelphiDoom.D3Game.AF.Constraint.Hinge;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.D3Game.AF.Constraint;

type
  /// <summary>idAFConstraint_Hinge: the anchors coincide and the bodies turn only about the axis (no limit here)</summary>
  TD3AFConstraintHinge = class(TD3AFConstraint)
  strict private
    FAxis1: TIdVec3;
    FAxis2: TIdVec3;
  public
    /// <summary>idAFConstraint_Hinge::SetAxis: a world vector, kept in the space of the bodies</summary>
    procedure SetAxis(const AAxis: TIdVec3);
    /// <inheritdoc/>
    procedure Solve(const AInvTimeStep: Single); override;
    /// <inheritdoc/>
    procedure Rotate(const ARotation: TIdRotation); override;
  end;

implementation

uses
  DelphiDoom.MathCore.Float.Mat3;

procedure TD3AFConstraintHinge.SetAxis(const AAxis: TIdVec3);
var
  LAxis: TIdVec3;
begin
  LAxis := AAxis;
  LAxis.Normalize;
  FAxis1 := ToBody1(LAxis);
  FAxis2 := ToBody2(LAxis);
end;

procedure TD3AFConstraintHinge.Solve(const AInvTimeStep: Single);
var
  LAxis1: TIdVec3;
  LAxis2: TIdVec3;
  LError: TIdVec3;
  LFirst: TIdVec3;
  LSecond: TIdVec3;
begin
  SolvePoint(AInvTimeStep);
  LAxis1 := FromBody1(FAxis1);
  LAxis2 := FromBody2(FAxis2);
  LError := LAxis1.Cross(LAxis2);
  LAxis2.NormalVectors(LFirst, LSecond);
  // the relative angular velocity about the two directions perpendicular to the axis must vanish
  SolveAngular(LFirst, ErrorReduction * AInvTimeStep * (LError * LFirst));
  SolveAngular(LSecond, ErrorReduction * AInvTimeStep * (LError * LSecond));
end;

procedure TD3AFConstraintHinge.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
begin
  inherited Rotate(ARotation);
  LRotation := ARotation;
  if not Assigned(Body2) then
    FAxis2 := FAxis2 * LRotation.ToMat3;
end;

end.
