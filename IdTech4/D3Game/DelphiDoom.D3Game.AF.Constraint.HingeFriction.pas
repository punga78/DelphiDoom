{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the friction of a hinge                   }
{                                                                              }
{  Port of idAFConstraint_HingeFriction of Doom 3 (id Software):               }
{  game\physics\Physics_AF.cpp. The hinge gives Add the friction it computes   }
{  and its axes (the two units would use each other).                         }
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
unit DelphiDoom.D3Game.AF.Constraint.HingeFriction;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.Host.Intf;

type
  /// <summary>idAFConstraint_HingeFriction: the friction about the axis of a hinge</summary>
  TD3AFConstraintHingeFriction = class(TD3AFConstraint)
  public
    /// <summary>idAFConstraint_HingeFriction::idAFConstraint_HingeFriction</summary>
    constructor Create;
    /// <summary>idAFConstraint_HingeFriction::Setup: the bodies of the hinge</summary>
    procedure Setup(const AHinge: TD3AFConstraint);
    /// <summary>
    ///   idAFConstraint_HingeFriction::Add with the friction of the hinge (times the length of its multiplier) and
    ///   its axes in the space of the two bodies
    /// </summary>
    function Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep, AFriction: Single;
      const AAxis1, AAxis2: TIdVec3): Boolean;
  end;

implementation

uses
  DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintHingeFriction.Create;
begin
  inherited Create(afcFriction, 'hingeFriction', nil, nil);
  InitSize(1);
  AllowPrimary := False;
  FrameConstraint := True;
end;

procedure TD3AFConstraintHingeFriction.Setup(const AHinge: TD3AFConstraint);
begin
  FBody1 := AHinge.Body1;
  FBody2 := AHinge.Body2;
end;

function TD3AFConstraintHingeFriction.Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep, AFriction: Single;
  const AAxis1, AAxis2: TIdVec3): Boolean;
var
  LZero: TIdVec3;
begin
  FPhysics := APhysics;

  if AFriction = 0.0 then
    Exit(False);

  Lo[0] := -AFriction;
  Hi[0] := AFriction;
  LZero.Zero;

  J1.SetSize(1, 6);
  SetRowVec3(J1, 0, 0, LZero);
  SetRowVec3(J1, 0, 1, AAxis1 * FBody1.WorldAxis);

  if Assigned(FBody2) then
  begin
    J2.SetSize(1, 6);
    SetRowVec3(J2, 0, 0, LZero);
    SetRowVec3(J2, 0, 1, -(AAxis2 * FBody2.WorldAxis));
  end;

  FPhysics.AddFrameConstraint(Self);

  Result := True;
end;

end.
