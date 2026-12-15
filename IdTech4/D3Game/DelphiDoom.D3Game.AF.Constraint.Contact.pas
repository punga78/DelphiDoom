{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a contact of an articulated figure        }
{                                                                              }
{  Port of idAFConstraint_Contact of Doom 3 (id Software):                     }
{  game\physics\Physics_AF.cpp (Setup, ApplyFriction). Not ported: GetCenter,  }
{  DebugDraw.                                                                  }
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
unit DelphiDoom.D3Game.AF.Constraint.Contact;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.ContactFriction;

type
  /// <summary>
  ///   idAFConstraint_Contact: the body 1 is in contact with the body 2 (nil: another entity or the world) or moves
  ///   away from it; a frame constraint, reused for a different contact every step. It owns its friction.
  /// </summary>
  TD3AFConstraintContact = class(TD3AFConstraint)
  strict private
    FContact: TContactInfo;
    FPoint: TIdVec3;
    FNormal: TIdVec3;
    FFrictionConstraint: TD3AFConstraintContactFriction;
  public
    /// <summary>idAFConstraint_Contact::idAFConstraint_Contact</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>idAFConstraint_Contact::Setup: the row of the contact and the bounce velocity</summary>
    procedure Setup(const ABody1, ABody2: TD3AFBody; const AContact: TContactInfo);
    /// <inheritdoc/>
    procedure ApplyFriction(const AInvTimeStep: Single); override;
    /// <summary>The contact</summary>
    property Contact: TContactInfo read FContact;
    /// <summary>The point of the contact</summary>
    property Point: TIdVec3 read FPoint;
    /// <summary>The normal of the contact</summary>
    property Normal: TIdVec3 read FNormal;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Types, DelphiDoom.MathCore.Float.Vec6,
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.AF.Types, DelphiDoom.D3Game.ClipConvert;

const
  MIN_BOUNCE_VELOCITY: Single = 2.0;

constructor TD3AFConstraintContact.Create;
begin
  inherited Create(afcContact, 'contact', nil, nil);
  InitSize(1);
  AllowPrimary := False;
  FrameConstraint := True;
end;

destructor TD3AFConstraintContact.Destroy;
begin
  FreeAndNil(FFrictionConstraint);
  inherited Destroy;
end;

procedure TD3AFConstraintContact.Setup(const ABody1, ABody2: TD3AFBody; const AContact: TContactInfo);
var
  LArm: TIdVec3;
  LRow: TIdVec6;
  LVelocity: Single;
begin
  FBody1 := ABody1;
  FBody2 := ABody2;
  FContact := AContact;
  FPoint := TD3ClipConvert.ToId(AContact.Point);
  FNormal := TD3ClipConvert.ToId(AContact.Normal);

  LArm := FPoint - FBody1.WorldOrigin;
  LRow.SetSubVec3(0, FNormal);
  LRow.SetSubVec3(1, LArm.Cross(FNormal));
  SetSingleRow(J1, LRow);
  LVelocity := LRow.GetSubVec3(0) * FBody1.LinearVelocity + LRow.GetSubVec3(1) * FBody1.AngularVelocity;

  if Assigned(FBody2) then
  begin
    LArm := FPoint - FBody2.WorldOrigin;
    LRow.SetSubVec3(0, -FNormal);
    LRow.SetSubVec3(1, LArm.Cross(-FNormal));
    SetSingleRow(J2, LRow);
    LVelocity := LVelocity + LRow.GetSubVec3(0) * FBody2.LinearVelocity + LRow.GetSubVec3(1) * FBody2.AngularVelocity;
    C2[0] := 0.0;
  end;

  if (FBody1.Bouncyness > 0.0) and (-LVelocity > MIN_BOUNCE_VELOCITY) then
    C1[0] := FBody1.Bouncyness * LVelocity
  else
    C1[0] := 0.0;

  Epsilon[0] := D3_AF_CONTACT_LCP_EPSILON;
  Lo[0] := 0.0;
  Hi[0] := ID_INFINITY;
  BoxConstraint := nil;
  BoxIndex[0] := -1;
end;

procedure TD3AFConstraintContact.ApplyFriction(const AInvTimeStep: Single);
var
  LArm: TIdVec3;
  LVelocity: TIdVec3;
  LNormal: TIdVec3;
  LFriction: Single;
  LMagnitude: Single;
  LForceNumerator: Single;
  LForceDenominator: Single;
  LImpulse: TIdVec6;
  LDelta: TIdVec6;
begin
  LFriction := FBody1.ContactFriction;
  if Assigned(FBody2) and (FBody2.ContactFriction < LFriction) then
    LFriction := FBody2.ContactFriction;

  LFriction := LFriction * FPhysics.GetContactFrictionScale;

  if LFriction <= 0.0 then
    Exit;

  // seperate friction per contact is silly but it's fast and often looks close enough
  if FPhysics.GetSettings.UseImpulseFriction then
  begin
    // calculate velocity in the contact plane
    LArm := FPoint - FBody1.WorldOrigin;
    LVelocity := FBody1.LinearVelocity + FBody1.AngularVelocity.Cross(LArm);
    LVelocity := LVelocity - (FNormal * LVelocity) * FNormal;

    // get normalized direction of friction and magnitude of velocity
    LNormal := -LVelocity;
    LMagnitude := LNormal.Normalize;

    LForceNumerator := LFriction * LMagnitude;
    LForceDenominator := FBody1.InverseMass +
      ((FBody1.GetInverseWorldInertia * LArm.Cross(LNormal)).Cross(LArm) * LNormal);
    LImpulse.SetSubVec3(0, (LForceNumerator / LForceDenominator) * LNormal);
    LImpulse.SetSubVec3(1, LArm.Cross(LImpulse.GetSubVec3(0)));
    FBody1.InverseWorldSpatialInertiaMultiply(PIdSingleArray(@LDelta.P), PIdSingleArray(@LImpulse.P));

    // modify velocity with friction force
    FBody1.LinearVelocity := FBody1.LinearVelocity + LDelta.GetSubVec3(0);
    FBody1.AngularVelocity := FBody1.AngularVelocity + LDelta.GetSubVec3(1);
  end
  else
  begin
    if not Assigned(FFrictionConstraint) then
      FFrictionConstraint := TD3AFConstraintContactFriction.Create;
    // call setup each frame because contact constraints are re-used for different bodies
    FFrictionConstraint.Setup(Self);
    FFrictionConstraint.Add(FPhysics, AInvTimeStep, FPoint, FNormal);
  end;
end;

end.
