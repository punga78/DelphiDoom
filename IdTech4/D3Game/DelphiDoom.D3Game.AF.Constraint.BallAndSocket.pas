{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a ball and socket joint                                 }
{                                                                              }
{  Shape of idAFConstraint_BallAndSocketJoint (game\physics\Physics_AF.h of Doom 3);  }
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
unit DelphiDoom.D3Game.AF.Constraint.BallAndSocket;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.AF.Constraint;

type
  /// <summary>idAFConstraint_BallAndSocketJoint: the anchors coincide, the bodies turn freely (no limit here)</summary>
  TD3AFConstraintBallAndSocket = class(TD3AFConstraint)
  public
    /// <inheritdoc/>
    procedure Solve(const AInvTimeStep: Single); override;
  end;

implementation

procedure TD3AFConstraintBallAndSocket.Solve(const AInvTimeStep: Single);
begin
  SolvePoint(AInvTimeStep);
end;

end.
