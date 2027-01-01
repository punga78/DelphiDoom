{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a constraint of an articulated figure     }
{                                                                              }
{  Port of idAFConstraint of Doom 3 (id Software): game\physics\Physics_AF.h   }
{  and Physics_AF.cpp (the constructor, SetBody1, SetBody2, GetMultiplier,     }
{  InitSize and the variables the solver fills: J1, J2, c1, c2, lo, hi, e,     }
{  boxConstraint, boxIndex, invI, J, s, lm, firstIndex and the flags). Not     }
{  ported: GetForce, GetCenter, DebugDraw, Save and Restore.                   }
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
unit DelphiDoom.D3Game.AF.Constraint;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.MathCore.Float.Vec6,
  DelphiDoom.MathCore.Float.VecX, DelphiDoom.MathCore.Float.MatX, DelphiDoom.D3Game.AF.Types,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint.Host.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFConstraint: ties body 1 to body 2 (nil: the world). <c>Evaluate</c> writes the rows of the constraint
  ///   (J1 and J2 times the velocities of the bodies equal c1 and c2, with the force in lo..hi); the public fields are
  ///   the variables of the solver, that idPhysics_AF and idAFTree (friends of the class in the original) read and
  ///   write.
  /// </summary>
  TD3AFConstraint = class
  strict private
    FKind: TD3AFConstraintKind;
    FName: AnsiString;
  protected
    FBody1: TD3AFBody;
    FBody2: TD3AFBody;
    // not counted: the physics owns the constraints
    [unsafe] FPhysics: ID3AFConstraintHost;
    /// <summary>idAFConstraint::InitSize: the rows and the solution of that size, all zero</summary>
    procedure InitSize(const ASize: Integer);
    /// <summary>The settings of the physics (the defaults without a physics)</summary>
    function Settings: TD3AFSettings;
    /// <summary>The master body of the physics, nil without one</summary>
    function MasterBody: TD3AFBody;
    /// <summary>Writes a vector in the row of a matrix, at the column AIndex * 3</summary>
    class procedure SetRowVec3(const AMatrix: TIdMatX; const ARow, AIndex: Integer; const AValue: TIdVec3); static;
    /// <summary>A single row of six values: the matrix becomes 1 x 6</summary>
    class procedure SetSingleRow(const AMatrix: TIdMatX; const ARow: TIdVec6); static;
  public
    { the variables of the solver (idPhysics_AF, idAFTree) }
    /// <summary>The left hand side of the equations for the body 1</summary>
    J1: TIdMatX;
    /// <summary>The left hand side of the equations for the body 2</summary>
    J2: TIdMatX;
    /// <summary>The right hand side for the body 1</summary>
    C1: TIdVecX;
    /// <summary>The right hand side for the body 2</summary>
    C2: TIdVecX;
    /// <summary>The low bounds of the forces</summary>
    Lo: TIdVecX;
    /// <summary>The high bounds of the forces</summary>
    Hi: TIdVecX;
    /// <summary>e: the epsilon of the LCP</summary>
    Epsilon: TIdVecX;
    /// <summary>The constraint the box index refers to (not owned)</summary>
    BoxConstraint: TD3AFConstraint;
    /// <summary>The indexes of the box constrained variables</summary>
    BoxIndex: array[0..5] of Integer;
    /// <summary>invI: the transformed inertia</summary>
    InverseInertia: TIdMatX;
    /// <summary>J: the transformed constraint matrix</summary>
    J: TIdMatX;
    /// <summary>s: the temporary solution</summary>
    Solution: TIdVecX;
    /// <summary>lm: the lagrange multipliers</summary>
    Multipliers: TIdVecX;
    /// <summary>The index of the first row in the LCP matrix</summary>
    FirstIndex: Integer;
    /// <summary>The constraint can be a primary constraint</summary>
    AllowPrimary: Boolean;
    /// <summary>The constraint lives for one step</summary>
    FrameConstraint: Boolean;
    /// <summary>Body 1 and body 2 never collide with each other</summary>
    NoCollision: Boolean;
    /// <summary>The constraint is a primary constraint</summary>
    IsPrimary: Boolean;
    /// <summary>Solution is zero</summary>
    IsZero: Boolean;

    /// <summary>idAFConstraint::idAFConstraint: the bounds are infinite, the LCP epsilon LCP_EPSILON</summary>
    constructor Create(const AKind: TD3AFConstraintKind; const AName: AnsiString; const ABody1, ABody2: TD3AFBody);
    destructor Destroy; override;
    /// <summary>idAFConstraint::SetPhysics</summary>
    procedure SetPhysics(const APhysics: ID3AFConstraintHost); virtual;
    /// <summary>idAFConstraint::SetBody1</summary>
    procedure SetBody1(const ABody: TD3AFBody); virtual;
    /// <summary>idAFConstraint::SetBody2</summary>
    procedure SetBody2(const ABody: TD3AFBody); virtual;
    /// <summary>idAFConstraint::Evaluate: the rows for the bodies where they are now</summary>
    procedure Evaluate(const AInvTimeStep: Single); virtual;
    /// <summary>idAFConstraint::ApplyFriction</summary>
    procedure ApplyFriction(const AInvTimeStep: Single); virtual;
    /// <summary>idAFConstraint::Translate: only what is fixed to the world moves</summary>
    procedure Translate(const ATranslation: TIdVec3); virtual;
    /// <summary>idAFConstraint::Rotate: only what is fixed to the world turns</summary>
    procedure Rotate(const ARotation: TIdRotation); virtual;
    /// <summary>idAFConstraint::GetMultiplier: the force of the last step</summary>
    function GetMultiplier: TIdVecX;
    /// <summary>
    ///   The part of idAFConstraint::Save that the figure loaded again does not know: what Translate, Rotate and the
    ///   steering change. What is fixed to the world is written only without a body 2; the base has nothing.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame); virtual;
    /// <summary>Reads what <c>SaveTo</c> wrote, over the constraint of the same declaration</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame); virtual;
    /// <summary>The kind of the constraint</summary>
    property Kind: TD3AFConstraintKind read FKind;
    /// <summary>The name given by the declaration</summary>
    property Name: AnsiString read FName write FName;
    /// <summary>The first body</summary>
    property Body1: TD3AFBody read FBody1;
    /// <summary>The second body; nil when the first is held to the world</summary>
    property Body2: TD3AFBody read FBody2;
    /// <summary>The physics (not counted)</summary>
    property Physics: ID3AFConstraintHost read FPhysics;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math;

constructor TD3AFConstraint.Create(const AKind: TD3AFConstraintKind; const AName: AnsiString;
  const ABody1, ABody2: TD3AFBody);
var
  LIndex: Integer;
begin
  inherited Create;
  FKind := AKind;
  FName := AName;
  FBody1 := ABody1;
  FBody2 := ABody2;
  J1 := TIdMatX.Create;
  J2 := TIdMatX.Create;
  C1 := TIdVecX.Create;
  C2 := TIdVecX.Create;
  Lo := TIdVecX.Create;
  Hi := TIdVecX.Create;
  Epsilon := TIdVecX.Create;
  InverseInertia := TIdMatX.Create;
  J := TIdMatX.Create;
  Solution := TIdVecX.Create;
  Multipliers := TIdVecX.Create;
  Lo.Zero(6);
  Hi.Zero(6);
  Epsilon.SetSize(6);
  for LIndex := 0 to 5 do
  begin
    Lo[LIndex] := -ID_INFINITY;
    Hi[LIndex] := ID_INFINITY;
    Epsilon[LIndex] := D3_AF_LCP_EPSILON;
    BoxIndex[LIndex] := -1;
  end;
end;

destructor TD3AFConstraint.Destroy;
begin
  Multipliers.Free;
  Solution.Free;
  J.Free;
  InverseInertia.Free;
  Epsilon.Free;
  Hi.Free;
  Lo.Free;
  C2.Free;
  C1.Free;
  J2.Free;
  J1.Free;
  inherited Destroy;
end;

procedure TD3AFConstraint.InitSize(const ASize: Integer);
begin
  J1.Zero(ASize, 6);
  J2.Zero(ASize, 6);
  C1.Zero(ASize);
  C2.Zero(ASize);
  Solution.Zero(ASize);
  Multipliers.Zero(ASize);
end;

function TD3AFConstraint.Settings: TD3AFSettings;
begin
  if Assigned(FPhysics) then
    Result := FPhysics.GetSettings
  else
    Result := TD3AFSettings.Defaults;
end;

function TD3AFConstraint.MasterBody: TD3AFBody;
begin
  if Assigned(FPhysics) then
    Result := FPhysics.GetMasterBody
  else
    Result := nil;
end;

class procedure TD3AFConstraint.SetRowVec3(const AMatrix: TIdMatX; const ARow, AIndex: Integer;
  const AValue: TIdVec3);
begin
  AMatrix[ARow, AIndex * 3] := AValue.X;
  AMatrix[ARow, AIndex * 3 + 1] := AValue.Y;
  AMatrix[ARow, AIndex * 3 + 2] := AValue.Z;
end;

class procedure TD3AFConstraint.SetSingleRow(const AMatrix: TIdMatX; const ARow: TIdVec6);
var
  LIndex: Integer;
begin
  AMatrix.SetSize(1, 6);
  for LIndex := 0 to 5 do
    AMatrix[0, LIndex] := ARow.P[LIndex];
end;

procedure TD3AFConstraint.SetPhysics(const APhysics: ID3AFConstraintHost);
begin
  FPhysics := APhysics;
end;

procedure TD3AFConstraint.SetBody1(const ABody: TD3AFBody);
begin
  if FBody1 <> ABody then
  begin
    FBody1 := ABody;
    if Assigned(FPhysics) then
      FPhysics.SetChanged;
  end;
end;

procedure TD3AFConstraint.SetBody2(const ABody: TD3AFBody);
begin
  if FBody2 <> ABody then
  begin
    FBody2 := ABody;
    if Assigned(FPhysics) then
      FPhysics.SetChanged;
  end;
end;

procedure TD3AFConstraint.Evaluate(const AInvTimeStep: Single);
begin
  // the original asserts: every constraint that is evaluated has its own rows
end;

procedure TD3AFConstraint.ApplyFriction(const AInvTimeStep: Single);
begin
end;

procedure TD3AFConstraint.Translate(const ATranslation: TIdVec3);
begin
end;

procedure TD3AFConstraint.Rotate(const ARotation: TIdRotation);
begin
end;

function TD3AFConstraint.GetMultiplier: TIdVecX;
begin
  Result := Multipliers;
end;

procedure TD3AFConstraint.SaveTo(const ASave: ID3SaveGame);
begin
end;

procedure TD3AFConstraint.RestoreFrom(const ARestore: ID3RestoreGame);
begin
end;

end.
