{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a tree of primary constraints             }
{                                                                              }
{  Port of idAFTree of Doom 3 (id Software): game\physics\Physics_AF.cpp       }
{  (Factor, Solve, Response, CalculateForces, SetMaxSubTreeAuxiliaryIndex,     }
{  SortBodies). The bodies of a tree are joined by primary constraints: the    }
{  forces of these constraints are solved in linear time from the leaves to    }
{  the root and back. Not ported: DebugDraw.                                   }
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
unit DelphiDoom.D3Game.AF.Tree;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.MathCore.Float.VecX, DelphiDoom.MathCore.Float.MatX,
  DelphiDoom.D3Game.AF.Body, DelphiDoom.D3Game.AF.Constraint;

type
  /// <summary>A procedure that gives a warning of the game (gameLocal.Warning)</summary>
  TD3AFWarningProc = reference to procedure(const AText: AnsiString);

  /// <summary>
  ///   idAFTree: the bodies joined by primary constraints, parents before children. It does not own the bodies.
  /// </summary>
  TD3AFTree = class
  strict private
    FSortedBodies: TList<TD3AFBody>;
    FWarning: TD3AFWarningProc;
    FUseSymmetry: Boolean;
    // work space: a 6 x 6 matrix, a vector of 6, a view on the response of a body
    FChildInertia: TIdMatX;
    FVector: TIdVecX;
    FForce: TIdVecX;
    procedure SortBodiesRecursive(const ABody: TD3AFBody);
    class function PrimaryOf(const ABody: TD3AFBody): TD3AFConstraint; static;
    class procedure MultiplyInto(const AMatrix: TIdMatX; const AVector: TIdVecX); static;
    class procedure ReplaceWithProduct(const ATarget, ALeft: TIdMatX); static;
  public
    /// <summary>A tree; the warnings go to AWarning (may be nil)</summary>
    constructor Create(const AWarning: TD3AFWarningProc);
    destructor Destroy; override;
    /// <summary>idAFTree::Factor: factor the matrix of the primary constraints</summary>
    procedure Factor;
    /// <summary>idAFTree::Solve: solve for the primary constraints</summary>
    procedure Solve(const AAuxiliaryIndex: Integer = 0);
    /// <summary>idAFTree::Response: the forces on the bodies in response to a row of an auxiliary constraint</summary>
    procedure Response(const AConstraint: TD3AFConstraint; const ARow, AAuxiliaryIndex: Integer);
    /// <summary>idAFTree::CalculateForces: the forces on the bodies after the primary constraints</summary>
    procedure CalculateForces(const ATimeStep: Single);
    /// <summary>idAFTree::SetMaxSubTreeAuxiliaryIndex</summary>
    procedure SetMaxSubTreeAuxiliaryIndex;
    /// <summary>idAFTree::SortBodies: parents come first; false (and nothing changes) if the tree has no root</summary>
    function SortBodies: Boolean;
    /// <summary>The bodies (not owned)</summary>
    property SortedBodies: TList<TD3AFBody> read FSortedBodies;
    /// <summary>af_useSymmetry</summary>
    property UseSymmetry: Boolean read FUseSymmetry write FUseSymmetry;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Types;

const
  SCannotInvertConstraint = 'idAFTree::Factor: couldn''t invert %dx%d matrix for constraint ''%s''';
  SCannotInvertBody = 'idAFTree::Factor: couldn''t invert %dx%d matrix for body %s';
  RESPONSE_STRIDE = 8;

constructor TD3AFTree.Create(const AWarning: TD3AFWarningProc);
begin
  inherited Create;
  FWarning := AWarning;
  FUseSymmetry := True;
  FSortedBodies := TList<TD3AFBody>.Create;
  FChildInertia := TIdMatX.Create;
  FVector := TIdVecX.Create;
  FVector.Zero(6);
  FForce := TIdVecX.Create;
end;

destructor TD3AFTree.Destroy;
begin
  FForce.Free;
  FVector.Free;
  FChildInertia.Free;
  FSortedBodies.Free;
  inherited Destroy;
end;

class function TD3AFTree.PrimaryOf(const ABody: TD3AFBody): TD3AFConstraint;
begin
  Result := TD3AFConstraint(ABody.PrimaryConstraint);
end;

class procedure TD3AFTree.MultiplyInto(const AMatrix: TIdMatX; const AVector: TIdVecX);
var
  LProduct: TIdVecX;
begin
  // v = M * v
  LProduct := AMatrix.Multiply(AVector);
  try
    AVector.Assign(LProduct);
  finally
    LProduct.Free;
  end;
end;

class procedure TD3AFTree.ReplaceWithProduct(const ATarget, ALeft: TIdMatX);
var
  LProduct: TIdMatX;
begin
  // T = L * T
  LProduct := ALeft.Multiply(ATarget);
  try
    ATarget.Assign(LProduct);
  finally
    LProduct.Free;
  end;
end;

procedure TD3AFTree.Factor;
var
  LIndex: Integer;
  LChildIndex: Integer;
  LBody: TD3AFBody;
  LChild: TD3AFConstraint;
  LTemp: TIdMatX;
  LTemp2: TIdMatX;
begin
  // from the leaves up towards the root
  for LIndex := FSortedBodies.Count - 1 downto 0 do
  begin
    LBody := FSortedBodies[LIndex];

    if LBody.Children.Count > 0 then
    begin
      LChild := nil;
      for LChildIndex := 0 to LBody.Children.Count - 1 do
      begin
        LChild := PrimaryOf(LBody.Children[LChildIndex]);

        // child->I = - child->body1->J.Transpose() * child->body1->I * child->body1->J;
        FChildInertia.SetSize(LChild.J1.NumRows, LChild.J1.NumRows);
        LTemp := LChild.Body1.J.TransposeMultiply(LChild.Body1.SpatialInertia);
        try
          LTemp.Multiply(FChildInertia, LChild.Body1.J);
        finally
          LTemp.Free;
        end;
        FChildInertia.Negate;

        LChild.InverseInertia.Assign(FChildInertia);
        if (not LChild.InverseInertia.InverseFastSelf) and Assigned(FWarning) then
          FWarning(AnsiString(Format(SCannotInvertConstraint, [LChild.InverseInertia.NumRows,
            LChild.InverseInertia.NumColumns, string(LChild.Name)])));
        ReplaceWithProduct(LChild.J, LChild.InverseInertia);

        LTemp := LChild.J.TransposeMultiply(FChildInertia);
        try
          LTemp2 := LTemp.Multiply(LChild.J);
          try
            LBody.SpatialInertia.SubtractAssign(LTemp2);
          finally
            LTemp2.Free;
          end;
        finally
          LTemp.Free;
        end;
      end;

      LBody.InverseSpatialInertia.Assign(LBody.SpatialInertia);
      // the original prints the size of the matrix of the last child
      if (not LBody.InverseSpatialInertia.InverseFastSelf) and Assigned(FWarning) then
        FWarning(AnsiString(Format(SCannotInvertBody, [LChild.InverseInertia.NumRows,
          LChild.InverseInertia.NumColumns, string(LBody.Name)])));
      if Assigned(LBody.PrimaryConstraint) then
        ReplaceWithProduct(LBody.J, LBody.InverseSpatialInertia);
    end
    else if Assigned(LBody.PrimaryConstraint) then
      ReplaceWithProduct(LBody.J, LBody.InverseWorldSpatialInertia);
  end;
end;

procedure TD3AFTree.Solve(const AAuxiliaryIndex: Integer);
var
  LIndex: Integer;
  LChildIndex: Integer;
  LBody: TD3AFBody;
  LChild: TD3AFBody;
  LPrimary: TD3AFConstraint;
begin
  // from the leaves up towards the root
  for LIndex := FSortedBodies.Count - 1 downto 0 do
  begin
    LBody := FSortedBodies[LIndex];

    for LChildIndex := 0 to LBody.Children.Count - 1 do
    begin
      LChild := LBody.Children[LChildIndex];
      LPrimary := PrimaryOf(LChild);

      if not LChild.IsZero then
      begin
        LChild.J.TransposeMultiplySub(LPrimary.Solution, LChild.Solution);
        LPrimary.IsZero := False;
      end;
      if not LPrimary.IsZero then
      begin
        LPrimary.J.TransposeMultiplySub(LBody.Solution, LPrimary.Solution);
        LBody.IsZero := False;
      end;
    end;
  end;

  // from the root down towards the leaves
  for LIndex := 0 to FSortedBodies.Count - 1 do
  begin
    LBody := FSortedBodies[LIndex];
    LPrimary := PrimaryOf(LBody);

    if Assigned(LPrimary) then
    begin
      if FUseSymmetry and (LBody.Parent.MaxSubTreeAuxiliaryIndex < AAuxiliaryIndex) then
        Continue;

      if not LPrimary.IsZero then
        MultiplyInto(LPrimary.InverseInertia, LPrimary.Solution);
      LPrimary.J.MultiplySub(LPrimary.Solution, LPrimary.Body2.Solution);

      LPrimary.Multipliers.Assign(LPrimary.Solution);

      if FUseSymmetry and (LBody.MaxSubTreeAuxiliaryIndex < AAuxiliaryIndex) then
        Continue;

      if LBody.Children.Count > 0 then
      begin
        if not LBody.IsZero then
          MultiplyInto(LBody.InverseSpatialInertia, LBody.Solution);
        LBody.J.MultiplySub(LBody.Solution, LPrimary.Solution);
      end;
    end
    else if LBody.Children.Count > 0 then
      MultiplyInto(LBody.InverseSpatialInertia, LBody.Solution);
  end;
end;

procedure TD3AFTree.Response(const AConstraint: TD3AFConstraint; const ARow, AAuxiliaryIndex: Integer);
var
  LIndex: Integer;
  LChildIndex: Integer;
  LColumn: Integer;
  LBody: TD3AFBody;
  LChild: TD3AFConstraint;
  LPrimary: TD3AFConstraint;

  procedure SetResponse(const ATarget: TD3AFBody; const AMatrix: TIdMatX);
  var
    LValue: Integer;
  begin
    for LValue := 0 to 5 do
      ATarget.Response[ATarget.NumResponses * RESPONSE_STRIDE + LValue] := AMatrix[ARow, LValue];
  end;

begin
  // if a single body don't waste time because there aren't any primary constraints
  if FSortedBodies.Count = 1 then
  begin
    LBody := AConstraint.Body1;
    if LBody.Tree = Self then
      SetResponse(LBody, AConstraint.J1)
    else
    begin
      LBody := AConstraint.Body2;
      SetResponse(LBody, AConstraint.J2);
    end;
    LBody.ResponseIndex[LBody.NumResponses] := AAuxiliaryIndex;
    LBody.NumResponses := LBody.NumResponses + 1;
    Exit;
  end;

  // initialize right hand side to zero
  for LIndex := 0 to FSortedBodies.Count - 1 do
  begin
    LBody := FSortedBodies[LIndex];
    LPrimary := PrimaryOf(LBody);
    if Assigned(LPrimary) then
    begin
      LPrimary.Solution.Zero;
      LPrimary.IsZero := True;
    end;
    LBody.Solution.Zero;
    LBody.IsZero := True;
    for LColumn := 0 to 5 do
      LBody.Response[LBody.NumResponses * RESPONSE_STRIDE + LColumn] := 0.0;
  end;

  // set right hand side for first constrained body
  LBody := AConstraint.Body1;
  if LBody.Tree = Self then
  begin
    LBody.InverseWorldSpatialInertiaMultiply(FVector.Data, AConstraint.J1.Row(ARow));
    LPrimary := PrimaryOf(LBody);
    if Assigned(LPrimary) then
    begin
      LPrimary.J1.Multiply(LPrimary.Solution, FVector);
      LPrimary.IsZero := False;
    end;
    for LChildIndex := 0 to LBody.Children.Count - 1 do
    begin
      LChild := PrimaryOf(LBody.Children[LChildIndex]);
      LChild.J2.Multiply(LChild.Solution, FVector);
      LChild.IsZero := False;
    end;
    SetResponse(LBody, AConstraint.J1);
  end;

  // set right hand side for second constrained body
  LBody := AConstraint.Body2;
  if Assigned(LBody) and (LBody.Tree = Self) then
  begin
    LBody.InverseWorldSpatialInertiaMultiply(FVector.Data, AConstraint.J2.Row(ARow));
    LPrimary := PrimaryOf(LBody);
    if Assigned(LPrimary) then
    begin
      LPrimary.J1.MultiplyAdd(LPrimary.Solution, FVector);
      LPrimary.IsZero := False;
    end;
    for LChildIndex := 0 to LBody.Children.Count - 1 do
    begin
      LChild := PrimaryOf(LBody.Children[LChildIndex]);
      LChild.J2.MultiplyAdd(LChild.Solution, FVector);
      LChild.IsZero := False;
    end;
    SetResponse(LBody, AConstraint.J2);
  end;

  // solve for primary constraints
  Solve(AAuxiliaryIndex);

  // store body forces in response to the constraint force
  for LIndex := 0 to FSortedBodies.Count - 1 do
  begin
    LBody := FSortedBodies[LIndex];

    if FUseSymmetry and (LBody.MaxAuxiliaryIndex < AAuxiliaryIndex) then
      Continue;

    FForce.SetData(6, PIdSingleArray(@LBody.Response[LBody.NumResponses * RESPONSE_STRIDE]));

    // add forces of all primary constraints acting on this body
    LPrimary := PrimaryOf(LBody);
    if Assigned(LPrimary) then
      LPrimary.J1.TransposeMultiplyAdd(FForce, LPrimary.Multipliers);
    for LChildIndex := 0 to LBody.Children.Count - 1 do
    begin
      LChild := PrimaryOf(LBody.Children[LChildIndex]);
      LChild.J2.TransposeMultiplyAdd(FForce, LChild.Multipliers);
    end;

    LBody.ResponseIndex[LBody.NumResponses] := AAuxiliaryIndex;
    LBody.NumResponses := LBody.NumResponses + 1;
  end;
end;

procedure TD3AFTree.CalculateForces(const ATimeStep: Single);
var
  LIndex: Integer;
  LChildIndex: Integer;
  LValue: Integer;
  LInvStep: Single;
  LBody: TD3AFBody;
  LChild: TD3AFConstraint;
  LPrimary: TD3AFConstraint;
  LProduct: TIdVecX;
begin
  // forces on bodies
  for LIndex := 0 to FSortedBodies.Count - 1 do
  begin
    LBody := FSortedBodies[LIndex];
    for LValue := 0 to 5 do
      LBody.TotalForce[LValue] := LBody.Current^.ExternalForce.P[LValue] + LBody.AuxiliaryForce[LValue];
  end;

  // if a single body don't waste time because there aren't any primary constraints
  if FSortedBodies.Count = 1 then
    Exit;

  LInvStep := 1.0 / ATimeStep;

  // initialize right hand side
  for LIndex := 0 to FSortedBodies.Count - 1 do
  begin
    LBody := FSortedBodies[LIndex];

    LBody.InverseWorldSpatialInertiaMultiply(LBody.Acceleration.Data, LBody.TotalForce.Data);
    for LValue := 0 to 5 do
      LBody.Acceleration[LValue] := LBody.Acceleration[LValue] + LBody.Current^.SpatialVelocity.P[LValue] * LInvStep;
    LPrimary := PrimaryOf(LBody);
    if Assigned(LPrimary) then
    begin
      // b = ( J * acc + c )
      LPrimary.J1.Multiply(LPrimary.Solution, LPrimary.Body1.Acceleration);
      LProduct := LPrimary.J2.Multiply(LPrimary.Body2.Acceleration);
      try
        LPrimary.Solution.AddAssign(LProduct);
      finally
        LProduct.Free;
      end;
      for LValue := 0 to LPrimary.Solution.Size - 1 do
        LPrimary.Solution[LValue] := LPrimary.Solution[LValue] +
          LInvStep * (LPrimary.C1[LValue] + LPrimary.C2[LValue]);
      LPrimary.IsZero := False;
    end;
    LBody.Solution.Zero;
    LBody.IsZero := True;
  end;

  // solve for primary constraints
  Solve;

  // calculate forces on bodies after applying primary constraints
  for LIndex := 0 to FSortedBodies.Count - 1 do
  begin
    LBody := FSortedBodies[LIndex];

    // add forces of all primary constraints acting on this body
    LPrimary := PrimaryOf(LBody);
    if Assigned(LPrimary) then
      LPrimary.J1.TransposeMultiplyAdd(LBody.TotalForce, LPrimary.Multipliers);
    for LChildIndex := 0 to LBody.Children.Count - 1 do
    begin
      LChild := PrimaryOf(LBody.Children[LChildIndex]);
      LChild.J2.TransposeMultiplyAdd(LBody.TotalForce, LChild.Multipliers);
    end;
  end;
end;

procedure TD3AFTree.SetMaxSubTreeAuxiliaryIndex;
var
  LIndex: Integer;
  LChildIndex: Integer;
  LBody: TD3AFBody;
  LChild: TD3AFBody;
begin
  // from the leaves up towards the root
  for LIndex := FSortedBodies.Count - 1 downto 0 do
  begin
    LBody := FSortedBodies[LIndex];

    LBody.MaxSubTreeAuxiliaryIndex := LBody.MaxAuxiliaryIndex;
    for LChildIndex := 0 to LBody.Children.Count - 1 do
    begin
      LChild := LBody.Children[LChildIndex];
      if LChild.MaxSubTreeAuxiliaryIndex > LBody.MaxSubTreeAuxiliaryIndex then
        LBody.MaxSubTreeAuxiliaryIndex := LChild.MaxSubTreeAuxiliaryIndex;
    end;
  end;
end;

procedure TD3AFTree.SortBodiesRecursive(const ABody: TD3AFBody);
var
  LIndex: Integer;
begin
  for LIndex := 0 to ABody.Children.Count - 1 do
    FSortedBodies.Add(ABody.Children[LIndex]);
  for LIndex := 0 to ABody.Children.Count - 1 do
    SortBodiesRecursive(ABody.Children[LIndex]);
end;

function TD3AFTree.SortBodies: Boolean;
var
  LIndex: Integer;
  LBody: TD3AFBody;
begin
  // find the root
  LIndex := 0;
  while (LIndex < FSortedBodies.Count) and Assigned(FSortedBodies[LIndex].Parent) do
    Inc(LIndex);

  if LIndex >= FSortedBodies.Count then
    Exit(False);

  LBody := FSortedBodies[LIndex];
  FSortedBodies.Clear;
  FSortedBodies.Add(LBody);
  SortBodiesRecursive(LBody);
  Result := True;
end;

end.
