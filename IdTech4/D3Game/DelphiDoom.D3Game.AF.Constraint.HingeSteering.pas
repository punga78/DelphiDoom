{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the steering of a hinge                   }
{                                                                              }
{  Port of idAFConstraint_HingeSteering of Doom 3 (id Software):               }
{  game\physics\Physics_AF.cpp. The hinge gives Add its angle and its axes     }
{  (the two units would use each other).                                       }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.Constraint.HingeSteering;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.AF.Constraint, DelphiDoom.D3Game.AF.Constraint.Host.Intf,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>idAFConstraint_HingeSteering: turns a hinge to an angle, at most <c>SteerSpeed</c> degrees a step</summary>
  TD3AFConstraintHingeSteering = class(TD3AFConstraint)
  strict private
    // degrees
    FSteerAngle: Single;
    // degrees a step, 0 for no limit
    FSteerSpeed: Single;
  public
    /// <summary>idAFConstraint_HingeSteering::idAFConstraint_HingeSteering</summary>
    constructor Create;
    /// <summary>idAFConstraint_HingeSteering::Setup: the bodies of the hinge</summary>
    procedure Setup(const AHinge: TD3AFConstraint);
    /// <summary>
    ///   idAFConstraint_HingeSteering::Add with the angle of the hinge (degrees) and its axes in the space of the two
    ///   bodies: the constraint of this step turns the hinge to the steer angle
    /// </summary>
    function Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep, AAngle: Single;
      const AAxis1, AAxis2: TIdVec3): Boolean;
    /// <summary>idAFConstraint_HingeSteering::Save (the epsilon is a constant of the port)</summary>
    procedure SaveTo(const ASave: ID3SaveGame); override;
    /// <summary>idAFConstraint_HingeSteering::Restore</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame); override;
    /// <summary>idAFConstraint_HingeSteering::SetSteerAngle: the angle the hinge turns to, in degrees</summary>
    property SteerAngle: Single read FSteerAngle write FSteerAngle;
    /// <summary>idAFConstraint_HingeSteering::SetSteerSpeed: the degrees of a step, 0 for no limit</summary>
    property SteerSpeed: Single read FSteerSpeed write FSteerSpeed;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.D3Game.AF.Types;

constructor TD3AFConstraintHingeSteering.Create;
begin
  // the original gives it the name of the friction
  inherited Create(afcHingeSteering, 'hingeFriction', nil, nil);
  InitSize(1);
  AllowPrimary := False;
  FrameConstraint := True;
end;

procedure TD3AFConstraintHingeSteering.Setup(const AHinge: TD3AFConstraint);
begin
  FBody1 := AHinge.Body1;
  FBody2 := AHinge.Body2;
end;

function TD3AFConstraintHingeSteering.Add(const APhysics: ID3AFConstraintHost; const AInvTimeStep, AAngle: Single;
  const AAxis1, AAxis2: TIdVec3): Boolean;
var
  LZero: TIdVec3;
  LSpeed: Single;
begin
  FPhysics := APhysics;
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

  LSpeed := FSteerAngle - AAngle;
  if FSteerSpeed <> 0.0 then
  begin
    if LSpeed > FSteerSpeed then
      LSpeed := FSteerSpeed
    else if LSpeed < -FSteerSpeed then
      LSpeed := -FSteerSpeed;
  end;

  C1[0] := ID_DEG2RAD * LSpeed * AInvTimeStep;

  FPhysics.AddFrameConstraint(Self);

  Result := True;
end;

procedure TD3AFConstraintHingeSteering.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(FSteerAngle);
  ASave.WriteFloat(FSteerSpeed);
end;

procedure TD3AFConstraintHingeSteering.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FSteerAngle := ARestore.ReadFloat;
  FSteerSpeed := ARestore.ReadFloat;
end;

end.
