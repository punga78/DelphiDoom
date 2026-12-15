{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the friction of a contact                 }
{                                                                              }
{  Port of idAFConstraint_ContactFriction of Doom 3 (id Software):             }
{  game\physics\Physics_AF.cpp. The contact gives Add its point and normal     }
{  (the two units would use each other). Not ported: DebugDraw.                }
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
unit DelphiDoom.D3Game.AF.Constraint.ContactFriction;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.Host.Intf;

type
  /// <summary>
  ///   idAFConstraint_ContactFriction: the friction in the plane of a contact, a box constraint on the force of the
  ///   contact (the friction is at most the friction coefficient times the normal force)
  /// </summary>
  TD3AFConstraintContactFriction = class(TD3AFConstraint)
  public
    /// <summary>idAFConstraint_ContactFriction::idAFConstraint_ContactFriction</summary>
    constructor Create;
    /// <summary>idAFConstraint_ContactFriction::Setup: the bodies of the contact, which is the box constraint</summary>
    procedure Setup(const AContact: TD3AFConstraint);
    /// <summary>idAFConstraint_ContactFriction::Add with the point and the normal of the contact; always true</summary>
    function Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep: Single;
      const APoint, ANormal: TIdVec3): Boolean;
  end;

implementation

uses
  DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintContactFriction.Create;
begin
  inherited Create(afcFriction, 'contactFriction', nil, nil);
  InitSize(2);
  AllowPrimary := False;
  FrameConstraint := True;
end;

procedure TD3AFConstraintContactFriction.Setup(const AContact: TD3AFConstraint);
begin
  BoxConstraint := AContact;
  FBody1 := AContact.Body1;
  FBody2 := AContact.Body2;
end;

function TD3AFConstraintContactFriction.Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep: Single;
  const APoint, ANormal: TIdVec3): Boolean;
var
  LArm: TIdVec3;
  LDirection1: TIdVec3;
  LDirection2: TIdVec3;
  LFriction: Single;
  LNewRow: Integer;
  LContact: TD3AFConstraint;
begin
  FPhysics := APhysics;
  LContact := BoxConstraint;

  LFriction := FBody1.ContactFriction * FPhysics.GetContactFrictionScale;

  // if the body only has friction in one direction
  if FBody1.GetFrictionDirection(LDirection1) then
  begin
    // project the friction direction into the contact plane (the original subtracts the projection on itself)
    LDirection1 := LDirection1 - (LDirection1 * ANormal) * LDirection1;
    LDirection1.Normalize;

    LArm := APoint - FBody1.WorldOrigin;

    J1.SetSize(1, 6);
    SetRowVec3(J1, 0, 0, LDirection1);
    SetRowVec3(J1, 0, 1, LArm.Cross(LDirection1));
    C1.SetSize(1);
    C1[0] := 0.0;

    if Assigned(FBody2) then
    begin
      LArm := APoint - FBody2.WorldOrigin;
      J2.SetSize(1, 6);
      SetRowVec3(J2, 0, 0, -LDirection1);
      SetRowVec3(J2, 0, 1, LArm.Cross(-LDirection1));
      C2.SetSize(1);
      C2[0] := 0.0;
    end;

    Lo[0] := -LFriction;
    Hi[0] := LFriction;
    BoxConstraint := LContact;
    BoxIndex[0] := 0;
  end
  else
  begin
    // get two friction directions orthogonal to contact normal
    ANormal.NormalVectors(LDirection1, LDirection2);

    LArm := APoint - FBody1.WorldOrigin;

    J1.SetSize(2, 6);
    SetRowVec3(J1, 0, 0, LDirection1);
    SetRowVec3(J1, 0, 1, LArm.Cross(LDirection1));
    SetRowVec3(J1, 1, 0, LDirection2);
    SetRowVec3(J1, 1, 1, LArm.Cross(LDirection2));
    C1.SetSize(2);
    C1[0] := 0.0;
    C1[1] := 0.0;

    if Assigned(FBody2) then
    begin
      LArm := APoint - FBody2.WorldOrigin;

      J2.SetSize(2, 6);
      SetRowVec3(J2, 0, 0, -LDirection1);
      SetRowVec3(J2, 0, 1, LArm.Cross(-LDirection1));
      SetRowVec3(J2, 1, 0, -LDirection2);
      SetRowVec3(J2, 1, 1, LArm.Cross(-LDirection2));
      C2.SetSize(2);
      C2[0] := 0.0;
      C2[1] := 0.0;

      if FBody2.ContactFriction < LFriction then
        LFriction := FBody2.ContactFriction;
    end;

    Lo[0] := -LFriction;
    Hi[0] := LFriction;
    BoxConstraint := LContact;
    BoxIndex[0] := 0;
    Lo[1] := -LFriction;
    Hi[1] := LFriction;
    BoxIndex[1] := 0;
  end;

  if FBody1.GetContactMotorDirection(LDirection1) and (FBody1.ContactMotorForce > 0.0) then
  begin
    // project the motor force direction into the contact plane
    LDirection1 := LDirection1 - (LDirection1 * ANormal) * LDirection1;
    LDirection1.Normalize;

    LArm := APoint - FBody1.WorldOrigin;

    LNewRow := J1.NumRows;
    J1.ChangeSize(LNewRow + 1, J1.NumColumns);
    SetRowVec3(J1, LNewRow, 0, -LDirection1);
    SetRowVec3(J1, LNewRow, 1, LArm.Cross(-LDirection1));
    C1.ChangeSize(LNewRow + 1);
    C1[LNewRow] := FBody1.ContactMotorVelocity;

    if Assigned(FBody2) then
    begin
      LArm := APoint - FBody2.WorldOrigin;

      J2.ChangeSize(LNewRow + 1, J2.NumColumns);
      SetRowVec3(J2, LNewRow, 0, -LDirection1);
      SetRowVec3(J2, LNewRow, 1, LArm.Cross(-LDirection1));
      C2.ChangeSize(LNewRow + 1);
      C2[LNewRow] := 0.0;
    end;

    Lo[LNewRow] := -FBody1.ContactMotorForce;
    Hi[LNewRow] := FBody1.ContactMotorForce;
    BoxIndex[LNewRow] := -1;
  end;

  FPhysics.AddFrameConstraint(Self);

  Result := True;
end;

end.
