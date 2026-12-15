{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the friction of a ball and socket joint   }
{                                                                              }
{  Port of idAFConstraint_BallAndSocketJointFriction of Doom 3 (id Software):  }
{  game\physics\Physics_AF.cpp. The joint gives Add the friction it computes   }
{  (GetFriction times the length of its multiplier) instead of being read     }
{  back by the friction (the two units would use each other).                  }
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
unit DelphiDoom.D3Game.AF.Constraint.BallAndSocketFriction;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.Host.Intf;

type
  /// <summary>idAFConstraint_BallAndSocketJointFriction: the friction about the three axes of a ball joint</summary>
  TD3AFConstraintBallAndSocketFriction = class(TD3AFConstraint)
  public
    /// <summary>idAFConstraint_BallAndSocketJointFriction::idAFConstraint_BallAndSocketJointFriction</summary>
    constructor Create;
    /// <summary>idAFConstraint_BallAndSocketJointFriction::Setup: the bodies of the joint</summary>
    procedure Setup(const AJoint: TD3AFConstraint);
    /// <summary>
    ///   idAFConstraint_BallAndSocketJointFriction::Add with <c>AFriction</c> = joint friction times the length of the
    ///   multiplier of the joint: false (nothing added) when it is zero
    /// </summary>
    function Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep, AFriction: Single): Boolean;
  end;

implementation

uses
  DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintBallAndSocketFriction.Create;
begin
  inherited Create(afcFriction, 'ballAndSocketJointFriction', nil, nil);
  InitSize(3);
  AllowPrimary := False;
  FrameConstraint := True;
end;

procedure TD3AFConstraintBallAndSocketFriction.Setup(const AJoint: TD3AFConstraint);
begin
  FBody1 := AJoint.Body1;
  FBody2 := AJoint.Body2;
end;

function TD3AFConstraintBallAndSocketFriction.Add(const APhysics: ID3AFConstraintHost;
  const AInvTimeStep, AFriction: Single): Boolean;
var
  LIndex: Integer;
begin
  FPhysics := APhysics;

  if AFriction = 0.0 then
    Exit(False);

  for LIndex := 0 to 2 do
  begin
    Lo[LIndex] := -AFriction;
    Hi[LIndex] := AFriction;
  end;

  J1.Zero(3, 6);
  J1[0, 3] := 1.0;
  J1[1, 4] := 1.0;
  J1[2, 5] := 1.0;

  if Assigned(FBody2) then
  begin
    J2.Zero(3, 6);
    J2[0, 3] := 1.0;
    J2[1, 4] := 1.0;
    J2[2, 5] := 1.0;
  end;

  FPhysics.AddFrameConstraint(Self);

  Result := True;
end;

end.
