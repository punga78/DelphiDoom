{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a constraint of an articulated figure     }
{                                                                              }
{  The shape of idAFConstraint, idAFConstraint_BallAndSocketJoint, _Universal- }
{  Joint, _Hinge and _Fixed (game\physics\Physics_AF.h of Doom 3: name, two   }
{  bodies, the body 2 may be the world, anchors and directions given in the    }
{  world and kept in the space of the bodies, Translate and Rotate for what is }
{  fixed to the world). The SOLVER IS NOT A PORT: the original builds the      }
{  constraint equations (Evaluate: J1, J2, c1, c2, lo, hi) and solves them     }
{  with a factorized primary tree and an LCP (idLCP, idMatX) that this         }
{  repository does not have. This unit solves the same rows with sequential    }
{  impulses (Gauss-Seidel on the velocities, Baumgarte for the position        }
{  error), written from scratch for this repository: no parity with the C++.   }
{  Not simulated: limits (cone, pyramid, hinge), the joint friction, the       }
{  slider and the spring constraints, the contact constraints.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or (at your       }
{  option) any later version, as the unit of the bodies (it follows the        }
{  structure of Physics_AF.h, Doom 3 GPL source code of id Software).          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AF.Constraint;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.D3Game.AF.Body;

type
  /// <summary>
  ///   idAFConstraint: ties body 1 to body 2 (nil: the world). It has a point of both bodies that must coincide; the
  ///   subclasses add the rows about the orientation.
  /// </summary>
  TD3AFConstraint = class abstract
  strict private
    FName: AnsiString;
    FBody1: TD3AFBody;
    FBody2: TD3AFBody;
    FFriction: Single;
    // the anchor in the space of the body 1, and in the one of the body 2 (the world when there is no body 2)
    FAnchor1: TIdVec3;
    FAnchor2: TIdVec3;
    function PointOfBody2: TIdVec3;
  protected
    /// <summary>The ratio of the position error that is removed per step</summary>
    class function ErrorReduction: Single; static;
    /// <summary>The vector of the world given in the space of the body 1</summary>
    function ToBody1(const AWorldVector: TIdVec3): TIdVec3;
    /// <summary>The vector of the world given in the space of the body 2 (itself if there is none)</summary>
    function ToBody2(const AWorldVector: TIdVec3): TIdVec3;
    /// <summary>A vector kept in the space of the body 1, in the world</summary>
    function FromBody1(const ALocalVector: TIdVec3): TIdVec3;
    /// <summary>A vector kept in the space of the body 2 (the world if there is none), in the world</summary>
    function FromBody2(const ALocalVector: TIdVec3): TIdVec3;
    /// <summary>The three rows that make the anchors coincide</summary>
    procedure SolvePoint(const AInvTimeStep: Single);
    /// <summary>
    ///   One row about the orientation: the velocity of the body 1 minus the one of the body 2 along the direction
    ///   must be <c>ATarget</c>.
    /// </summary>
    procedure SolveAngular(const ADirection: TIdVec3; const ATarget: Single);
    /// <summary>
    ///   A row about the orientation with a direction for each body: the angular velocity of the body 1 along
    ///   <c>ADirection1</c> plus the one of the body 2 along <c>ADirection2</c> must be <c>ATarget</c>.
    /// </summary>
    procedure SolveAngularPair(const ADirection1, ADirection2: TIdVec3; const ATarget: Single);
    /// <summary>The anchor of the body 1 in the world</summary>
    function GetAnchor1World: TIdVec3;
    /// <summary>The anchor of the body 2 (or the point of the world) in the world</summary>
    function GetAnchor2World: TIdVec3;
  public
    /// <summary>A constraint between two bodies; the second is nil for the world</summary>
    constructor Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
    /// <summary>idAFConstraint::SetBody1 and SetBody2 after a reload of the figure</summary>
    procedure SetBodies(const ABody1, ABody2: TD3AFBody);
    /// <summary>The anchor given as a point of the world (the bodies are where they are now)</summary>
    procedure SetAnchor(const AWorldPoint: TIdVec3);
    /// <summary>idAFConstraint::Evaluate and the solution of its rows, applied to the velocities of the bodies</summary>
    procedure Solve(const AInvTimeStep: Single); virtual; abstract;
    /// <summary>idAFConstraint::Translate: only what is fixed to the world moves</summary>
    procedure Translate(const ATranslation: TIdVec3); virtual;
    /// <summary>idAFConstraint::Rotate: only what is fixed to the world turns</summary>
    procedure Rotate(const ARotation: TIdRotation); virtual;
    /// <summary>The name given by the declaration</summary>
    property Name: AnsiString read FName;
    /// <summary>The first body</summary>
    property Body1: TD3AFBody read FBody1;
    /// <summary>The second body; nil when the first is held to the world</summary>
    property Body2: TD3AFBody read FBody2;
    /// <summary>The friction of the declaration (kept, not simulated)</summary>
    property Friction: Single read FFriction write FFriction;
  end;

implementation

const
  BAUMGARTE: Single = 0.2;

constructor TD3AFConstraint.Create(const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
begin
  inherited Create;
  FName := AName;
  FBody1 := ABody1;
  FBody2 := ABody2;
  FAnchor1.Zero;
  FAnchor2.Zero;
  if Assigned(ABody1) and (not Assigned(ABody2)) then
    ABody1.AttachedToWorld := True;
end;

procedure TD3AFConstraint.SetBodies(const ABody1, ABody2: TD3AFBody);
begin
  FBody1 := ABody1;
  FBody2 := ABody2;
  if Assigned(ABody1) and (not Assigned(ABody2)) then
    ABody1.AttachedToWorld := True;
end;

class function TD3AFConstraint.ErrorReduction: Single;
begin
  Result := BAUMGARTE;
end;

function TD3AFConstraint.ToBody1(const AWorldVector: TIdVec3): TIdVec3;
begin
  Result := AWorldVector * FBody1.WorldAxis.Transpose;
end;

function TD3AFConstraint.ToBody2(const AWorldVector: TIdVec3): TIdVec3;
begin
  if Assigned(FBody2) then
    Result := AWorldVector * FBody2.WorldAxis.Transpose
  else
    Result := AWorldVector;
end;

function TD3AFConstraint.FromBody1(const ALocalVector: TIdVec3): TIdVec3;
begin
  Result := ALocalVector * FBody1.WorldAxis;
end;

function TD3AFConstraint.FromBody2(const ALocalVector: TIdVec3): TIdVec3;
begin
  if Assigned(FBody2) then
    Result := ALocalVector * FBody2.WorldAxis
  else
    Result := ALocalVector;
end;

procedure TD3AFConstraint.SetAnchor(const AWorldPoint: TIdVec3);
begin
  FAnchor1 := ToBody1(AWorldPoint - FBody1.WorldOrigin);
  if Assigned(FBody2) then
    FAnchor2 := ToBody2(AWorldPoint - FBody2.WorldOrigin)
  else
    FAnchor2 := AWorldPoint;
end;

function TD3AFConstraint.GetAnchor1World: TIdVec3;
begin
  Result := FBody1.WorldOrigin + FromBody1(FAnchor1);
end;

function TD3AFConstraint.PointOfBody2: TIdVec3;
begin
  if Assigned(FBody2) then
    Result := FBody2.WorldOrigin + FAnchor2 * FBody2.WorldAxis
  else
    Result := FAnchor2;
end;

function TD3AFConstraint.GetAnchor2World: TIdVec3;
begin
  Result := PointOfBody2;
end;

procedure TD3AFConstraint.SolvePoint(const AInvTimeStep: Single);
var
  LPoint1: TIdVec3;
  LPoint2: TIdVec3;
  LArm1: TIdVec3;
  LArm2: TIdVec3;
  LInertia1: TIdMat3;
  LInertia2: TIdMat3;
  LInverseMass2: Single;
  LRelative: TIdVec3;
  LRight: TIdVec3;
  LMatrix: TIdMat3;
  LColumns: array[0..2] of TIdVec3;
  LUnit: TIdVec3;
  LIndex: Integer;
  LImpulse: TIdVec3;

  function Response(const AImpulse: TIdVec3): TIdVec3;
  begin
    Result := FBody1.InverseMass * AImpulse + (LInertia1 * LArm1.Cross(AImpulse)).Cross(LArm1);
    if Assigned(FBody2) then
      Result := Result + LInverseMass2 * AImpulse + (LInertia2 * LArm2.Cross(AImpulse)).Cross(LArm2);
  end;

begin
  LPoint1 := GetAnchor1World;
  LPoint2 := PointOfBody2;
  LArm1 := LPoint1 - FBody1.WorldOrigin;
  LInertia1 := FBody1.GetInverseWorldInertia;
  LArm2.Zero;
  LInverseMass2 := 0.0;
  LInertia2 := TIdMat3.Identity;
  LRelative := -FBody1.GetPointVelocity(LPoint1);
  if Assigned(FBody2) then
  begin
    LArm2 := LPoint2 - FBody2.WorldOrigin;
    LInertia2 := FBody2.GetInverseWorldInertia;
    LInverseMass2 := FBody2.InverseMass;
    LRelative := LRelative + FBody2.GetPointVelocity(LPoint2);
  end;
  LRight := -(LRelative + (BAUMGARTE * AInvTimeStep) * (LPoint2 - LPoint1));

  // the matrix of the response to a unit impulse along each axis
  for LIndex := 0 to 2 do
  begin
    LUnit.Zero;
    LUnit[LIndex] := 1.0;
    LColumns[LIndex] := Response(LUnit);
  end;
  LMatrix := TIdMat3.Create(
    LColumns[0].X, LColumns[1].X, LColumns[2].X,
    LColumns[0].Y, LColumns[1].Y, LColumns[2].Y,
    LColumns[0].Z, LColumns[1].Z, LColumns[2].Z);
  if not LMatrix.InverseSelf then
    Exit;
  LImpulse := LMatrix * LRight;

  FBody1.LinearVelocity := FBody1.LinearVelocity - FBody1.InverseMass * LImpulse;
  FBody1.AngularVelocity := FBody1.AngularVelocity - LInertia1 * LArm1.Cross(LImpulse);
  if Assigned(FBody2) then
  begin
    FBody2.LinearVelocity := FBody2.LinearVelocity + LInverseMass2 * LImpulse;
    FBody2.AngularVelocity := FBody2.AngularVelocity + LInertia2 * LArm2.Cross(LImpulse);
  end;
end;

procedure TD3AFConstraint.SolveAngular(const ADirection: TIdVec3; const ATarget: Single);
var
  LInertia1: TIdMat3;
  LInertia2: TIdMat3;
  LRelative: Single;
  LMass: Single;
  LLambda: Single;
begin
  LInertia1 := FBody1.GetInverseWorldInertia;
  LRelative := FBody1.AngularVelocity * ADirection;
  LMass := ADirection * (LInertia1 * ADirection);
  if Assigned(FBody2) then
  begin
    LInertia2 := FBody2.GetInverseWorldInertia;
    LRelative := LRelative - FBody2.AngularVelocity * ADirection;
    LMass := LMass + ADirection * (LInertia2 * ADirection);
  end;
  if LMass < 1e-12 then
    Exit;
  LLambda := (ATarget - LRelative) / LMass;
  FBody1.AngularVelocity := FBody1.AngularVelocity + (LLambda * (LInertia1 * ADirection));
  if Assigned(FBody2) then
    FBody2.AngularVelocity := FBody2.AngularVelocity - (LLambda * (LInertia2 * ADirection));
end;

procedure TD3AFConstraint.SolveAngularPair(const ADirection1, ADirection2: TIdVec3; const ATarget: Single);
var
  LInertia1: TIdMat3;
  LInertia2: TIdMat3;
  LVelocity: Single;
  LMass: Single;
  LLambda: Single;
begin
  LInertia1 := FBody1.GetInverseWorldInertia;
  LVelocity := FBody1.AngularVelocity * ADirection1;
  LMass := ADirection1 * (LInertia1 * ADirection1);
  if Assigned(FBody2) then
  begin
    LInertia2 := FBody2.GetInverseWorldInertia;
    LVelocity := LVelocity + FBody2.AngularVelocity * ADirection2;
    LMass := LMass + ADirection2 * (LInertia2 * ADirection2);
  end;
  if LMass < 1e-12 then
    Exit;
  LLambda := (ATarget - LVelocity) / LMass;
  FBody1.AngularVelocity := FBody1.AngularVelocity + (LLambda * (LInertia1 * ADirection1));
  if Assigned(FBody2) then
    FBody2.AngularVelocity := FBody2.AngularVelocity + (LLambda * (LInertia2 * ADirection2));
end;

procedure TD3AFConstraint.Translate(const ATranslation: TIdVec3);
begin
  if not Assigned(FBody2) then
    FAnchor2 := FAnchor2 + ATranslation;
end;

procedure TD3AFConstraint.Rotate(const ARotation: TIdRotation);
begin
  if not Assigned(FBody2) then
    FAnchor2 := ARotation * FAnchor2;
end;

end.
