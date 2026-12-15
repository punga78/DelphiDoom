{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a universal joint                                          }
{                                                                              }
{  Shape of idAFConstraint_UniversalJoint (game\physics\Physics_AF.h of Doom 3);  }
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
unit DelphiDoom.D3Game.AF.Constraint.Universal;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.D3Game.AF.Constraint;

type
  /// <summary>
  ///   idAFConstraint_UniversalJoint: the anchors coincide and the rotation about the shafts is the same for both
  ///   bodies (a shaft of each body, given in the world): two degrees of freedom are left
  /// </summary>
  TD3AFConstraintUniversal = class(TD3AFConstraint)
  strict private
    FShaft1: TIdVec3;
    FShaft2: TIdVec3;
  public
    /// <summary>idAFConstraint_UniversalJoint::SetShafts: world vectors, kept in the space of the bodies</summary>
    procedure SetShafts(const AShaft1, AShaft2: TIdVec3);
    /// <inheritdoc/>
    procedure Solve(const AInvTimeStep: Single); override;
    /// <inheritdoc/>
    procedure Rotate(const ARotation: TIdRotation); override;
  end;

implementation

uses
  DelphiDoom.MathCore.Float.Mat3;

procedure TD3AFConstraintUniversal.SetShafts(const AShaft1, AShaft2: TIdVec3);
var
  LFirst: TIdVec3;
  LSecond: TIdVec3;
begin
  LFirst := AShaft1;
  LSecond := AShaft2;
  LFirst.Normalize;
  LSecond.Normalize;
  FShaft1 := ToBody1(LFirst);
  FShaft2 := ToBody2(LSecond);
end;

procedure TD3AFConstraintUniversal.Solve(const AInvTimeStep: Single);
begin
  SolvePoint(AInvTimeStep);
  // the joint is homokinetic: the rotation about the shaft is the same for both bodies (the shafts of the
  // declaration point opposite ways, so the sum is a difference); the drift of the twist is not corrected
  SolveAngularPair(FromBody1(FShaft1), FromBody2(FShaft2), 0.0);
end;

procedure TD3AFConstraintUniversal.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
begin
  inherited Rotate(ARotation);
  LRotation := ARotation;
  if not Assigned(Body2) then
    FShaft2 := FShaft2 * LRotation.ToMat3;
end;

end.
