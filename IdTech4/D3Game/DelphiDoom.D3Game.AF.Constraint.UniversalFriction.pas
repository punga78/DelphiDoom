{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the friction of a universal joint         }
{                                                                              }
{  Port of idAFConstraint_UniversalJointFriction of Doom 3 (id Software):      }
{  game\physics\Physics_AF.cpp. The joint gives Add the friction it computes   }
{  and its first shaft (the two units would use each other).                  }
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
unit DelphiDoom.D3Game.AF.Constraint.UniversalFriction;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.Host.Intf;

type
  /// <summary>idAFConstraint_UniversalJointFriction: the friction about the two directions across the shaft</summary>
  TD3AFConstraintUniversalFriction = class(TD3AFConstraint)
  public
    /// <summary>idAFConstraint_UniversalJointFriction::idAFConstraint_UniversalJointFriction</summary>
    constructor Create;
    /// <summary>idAFConstraint_UniversalJointFriction::Setup: the bodies of the joint</summary>
    procedure Setup(const AJoint: TD3AFConstraint);
    /// <summary>
    ///   idAFConstraint_UniversalJointFriction::Add with the friction of the joint (times the length of its
    ///   multiplier) and its first shaft in the space of the body 1
    /// </summary>
    function Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep, AFriction: Single;
      const AShaft1: TIdVec3): Boolean;
  end;

implementation

uses
  DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintUniversalFriction.Create;
begin
  inherited Create(afcFriction, 'universalJointFriction', nil, nil);
  InitSize(2);
  AllowPrimary := False;
  FrameConstraint := True;
end;

procedure TD3AFConstraintUniversalFriction.Setup(const AJoint: TD3AFConstraint);
begin
  FBody1 := AJoint.Body1;
  FBody2 := AJoint.Body2;
end;

function TD3AFConstraintUniversalFriction.Add(const APhysics: ID3AFConstraintHost;
  const AInvTimeStep, AFriction: Single; const AShaft1: TIdVec3): Boolean;
var
  LShaft: TIdVec3;
  LDirection1: TIdVec3;
  LDirection2: TIdVec3;
  LZero: TIdVec3;
begin
  FPhysics := APhysics;

  if AFriction = 0.0 then
    Exit(False);

  Lo[0] := -AFriction;
  Lo[1] := -AFriction;
  Hi[0] := AFriction;
  Hi[1] := AFriction;

  LShaft := AShaft1 * FBody1.WorldAxis;
  LShaft.NormalVectors(LDirection1, LDirection2);
  LZero.Zero;

  J1.SetSize(2, 6);
  SetRowVec3(J1, 0, 0, LZero);
  SetRowVec3(J1, 0, 1, LDirection1);
  SetRowVec3(J1, 1, 0, LZero);
  SetRowVec3(J1, 1, 1, LDirection2);

  if Assigned(FBody2) then
  begin
    J2.SetSize(2, 6);
    SetRowVec3(J2, 0, 0, LZero);
    SetRowVec3(J2, 0, 1, -LDirection1);
    SetRowVec3(J2, 1, 0, LZero);
    SetRowVec3(J2, 1, 1, -LDirection2);
  end;

  FPhysics.AddFrameConstraint(Self);

  Result := True;
end;

end.
