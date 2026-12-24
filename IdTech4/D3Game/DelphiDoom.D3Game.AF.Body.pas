{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a body of an articulated figure           }
{                                                                              }
{  Port of idAFBody of Doom 3 (id Software): game\physics\Physics_AF.h and     }
{  Physics_AF.cpp (Init, SetClipModel, SetFriction, SetBouncyness,            }
{  SetDensity, the friction and contact motor directions, GetPointVelocity,    }
{  AddForce, InverseWorldSpatialInertiaMultiply, the two physics states and    }
{  the variables of the solver) and the changing part of Save and Restore.    }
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
unit DelphiDoom.D3Game.AF.Body;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.MathCore.Float.Types, DelphiDoom.MathCore.Float.VecX, DelphiDoom.MathCore.Float.MatX,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.AF.Types, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFBody: a rigid body of the figure. The origin is the center of mass (the trace model is moved there when
  ///   the figure is loaded). The clip model belongs to the body. The public fields are the variables of the solver,
  ///   that idPhysics_AF and idAFTree (friends of the class in the original) read and write.
  /// </summary>
  TD3AFBody = class
  strict private
    FName: AnsiString;
    FClipModel: TD3ClipModel;
    FLinearFriction: Single;
    FAngularFriction: Single;
    FContactFriction: Single;
    FBouncyness: Single;
    FClipMask: Integer;
    FClipMaskSet: Boolean;
    FSelfCollision: Boolean;
    FFrictionDirection: TIdVec3;
    FUseFrictionDirection: Boolean;
    FContactMotorDirection: TIdVec3;
    FUseContactMotorDirection: Boolean;
    FContactMotorVelocity: Single;
    FContactMotorForce: Single;
    FMass: Single;
    FInverseMass: Single;
    FCenterOfMass: TIdVec3;
    FInertiaTensor: TIdMat3;
    FInverseInertiaTensor: TIdMat3;
    FStates: array[0..1] of TD3AFBodyState;
    FCurrent: PD3AFBodyState;
    FNext: PD3AFBodyState;
    FDensityWarning: AnsiString;
    FRestoreLinked: Boolean;
    function GetWorldOrigin: TIdVec3;
    procedure SetWorldOrigin(const AValue: TIdVec3);
    function GetWorldAxis: TIdMat3;
    procedure SetWorldAxis(const AValue: TIdMat3);
    function GetLinearVelocity: TIdVec3;
    procedure SetLinearVelocity(const AValue: TIdVec3);
    function GetAngularVelocity: TIdVec3;
    procedure SetAngularVelocity(const AValue: TIdVec3);
  public
    { the variables of the solver (idPhysics_AF, idAFTree) }
    /// <summary>The saved state (SaveState)</summary>
    Saved: TD3AFBodyState;
    /// <summary>The origin when the rest test started to count</summary>
    AtRestOrigin: TIdVec3;
    /// <summary>The axis when the rest test started to count</summary>
    AtRestAxis: TIdMat3;
    /// <summary>The parent in the tree of primary constraints</summary>
    Parent: TD3AFBody;
    /// <summary>The children in the tree (not owned)</summary>
    Children: TList<TD3AFBody>;
    /// <summary>The primary constraint, a TD3AFConstraint with this body as body 1 (not owned)</summary>
    PrimaryConstraint: TObject;
    /// <summary>Every constraint on this body, TD3AFConstraint (not owned)</summary>
    Constraints: TList<TObject>;
    /// <summary>The tree the body is part of, a TD3AFTree (not owned)</summary>
    Tree: TObject;
    /// <summary>inverseWorldSpatialInertia</summary>
    InverseWorldSpatialInertia: TIdMatX;
    /// <summary>I: the spatial inertia transformed by the tree</summary>
    SpatialInertia: TIdMatX;
    /// <summary>invI</summary>
    InverseSpatialInertia: TIdMatX;
    /// <summary>J: the transformed constraint matrix</summary>
    J: TIdMatX;
    /// <summary>s: the temporary solution</summary>
    Solution: TIdVecX;
    /// <summary>The total force acting on the body</summary>
    TotalForce: TIdVecX;
    /// <summary>The force of the auxiliary constraints</summary>
    AuxiliaryForce: TIdVecX;
    /// <summary>The acceleration (6)</summary>
    Acceleration: TIdVecX;
    /// <summary>The forces in response to the auxiliary constraints, 8 floats each</summary>
    Response: TArray<Single>;
    /// <summary>The auxiliary row of each response</summary>
    ResponseIndex: TArray<Integer>;
    /// <summary>The number of responses</summary>
    NumResponses: Integer;
    /// <summary>The largest index of an auxiliary row on this body</summary>
    MaxAuxiliaryIndex: Integer;
    /// <summary>The same for this body and its children</summary>
    MaxSubTreeAuxiliaryIndex: Integer;
    /// <summary>The spatial inertia matrix is sparse</summary>
    SpatialInertiaSparse: Boolean;
    /// <summary>Solution is zero</summary>
    IsZero: Boolean;

    /// <summary>idAFBody::idAFBody(name, clipModel, density): the body owns the clip model</summary>
    constructor Create(const AName: AnsiString; const AClipModel: TD3ClipModel; const ADensity: Single);
    destructor Destroy; override;
    /// <summary>idAFBody::SetClipModel: frees the one before if it is another</summary>
    procedure SetClipModel(const AClipModel: TD3ClipModel);
    /// <summary>
    ///   idAFBody::SetDensity: the mass and the inertia of the clip model at that density, the inertia times the scale.
    ///   False with the text of the warning of the original in <c>AWarning</c> for a mass that is not valid or a center
    ///   of mass off the origin (the values are set anyway, the center of mass always at the origin).
    /// </summary>
    function SetDensity(const ADensity: Single; const AInertiaScale: TIdMat3; out AWarning: AnsiString): Boolean;
    /// <summary>idAFBody::SetFriction: false for values out of range (nothing changes)</summary>
    function SetFriction(const ALinear, AAngular, AContact: Single): Boolean;
    /// <summary>idAFBody::SetBouncyness: false for a value out of range</summary>
    function SetBouncyness(const ABounce: Single): Boolean;
    /// <summary>idAFBody::SetClipMask</summary>
    procedure SetClipMask(const AMask: Integer);
    /// <summary>idAFBody::SetFrictionDirection: a world direction, kept in the space of the body</summary>
    procedure SetFrictionDirection(const ADirection: TIdVec3);
    /// <summary>idAFBody::GetFrictionDirection: false if the body has friction in every direction</summary>
    function GetFrictionDirection(out ADirection: TIdVec3): Boolean;
    /// <summary>idAFBody::SetContactMotorDirection</summary>
    procedure SetContactMotorDirection(const ADirection: TIdVec3);
    /// <summary>idAFBody::GetContactMotorDirection</summary>
    function GetContactMotorDirection(out ADirection: TIdVec3): Boolean;
    /// <summary>The inverse inertia tensor in the world: axis transposed times the one of the body times axis</summary>
    function GetInverseWorldInertia: TIdMat3;
    /// <summary>idAFBody::GetPointVelocity: the velocity of a point of the world that is fixed to the body</summary>
    function GetPointVelocity(const APoint: TIdVec3): TIdVec3;
    /// <summary>idAFBody::AddForce: a force at a point of the world, added to the external force</summary>
    procedure AddForce(const APoint, AForce: TIdVec3);
    /// <summary>idAFBody::InverseWorldSpatialInertiaMultiply: ADestination = inverse spatial inertia * AVector (6)</summary>
    procedure InverseWorldSpatialInertiaMultiply(const ADestination, AVector: PIdSingleArray);
    /// <summary>The current and the next state change places (idPhysics_AF::SwapStates)</summary>
    procedure SwapStates;
    /// <summary>The mass and the inertia scaled (idPhysics_AF::BuildTrees with a forced total mass)</summary>
    procedure ScaleMass(const AScale: Single);
    /// <summary>The name of the body</summary>
    property Name: AnsiString read FName;
    /// <summary>The clip model (owned)</summary>
    property ClipModel: TD3ClipModel read FClipModel;
    /// <summary>The mass</summary>
    property Mass: Single read FMass;
    /// <summary>1 / mass</summary>
    property InverseMass: Single read FInverseMass;
    /// <summary>The center of mass relative to the origin (always zero)</summary>
    property CenterOfMass: TIdVec3 read FCenterOfMass;
    /// <summary>The inertia tensor in the space of the body</summary>
    property InertiaTensor: TIdMat3 read FInertiaTensor;
    /// <summary>The inverse inertia tensor in the space of the body</summary>
    property InverseInertiaTensor: TIdMat3 read FInverseInertiaTensor;
    /// <summary>-1 until the physics gives it the default of the figure</summary>
    property LinearFriction: Single read FLinearFriction write FLinearFriction;
    /// <summary>-1 until the physics gives it the default of the figure</summary>
    property AngularFriction: Single read FAngularFriction write FAngularFriction;
    /// <summary>-1 until the physics gives it the default of the figure</summary>
    property ContactFriction: Single read FContactFriction write FContactFriction;
    /// <summary>-1 until the physics gives it the default of the figure</summary>
    property Bouncyness: Single read FBouncyness write FBouncyness;
    /// <summary>The contents the body collides with</summary>
    property ClipMask: Integer read FClipMask write FClipMask;
    /// <summary>True once SetClipMask was called (a body takes the mask of the figure otherwise)</summary>
    property ClipMaskSet: Boolean read FClipMaskSet;
    /// <summary>The body collides with the other bodies of the figure</summary>
    property SelfCollision: Boolean read FSelfCollision write FSelfCollision;
    /// <summary>The velocity of the contact motor</summary>
    property ContactMotorVelocity: Single read FContactMotorVelocity write FContactMotorVelocity;
    /// <summary>The largest force of the contact motor</summary>
    property ContactMotorForce: Single read FContactMotorForce write FContactMotorForce;
    /// <summary>The warning of the SetDensity of the constructor, empty if none</summary>
    property DensityWarning: AnsiString read FDensityWarning;
    /// <summary>The current state</summary>
    property Current: PD3AFBodyState read FCurrent;
    /// <summary>The next state</summary>
    property Next: PD3AFBodyState read FNext;
    /// <summary>The position of the center of mass in the world (current state)</summary>
    property WorldOrigin: TIdVec3 read GetWorldOrigin write SetWorldOrigin;
    /// <summary>The orientation of the body: a vector of the body times this is a vector of the world</summary>
    property WorldAxis: TIdMat3 read GetWorldAxis write SetWorldAxis;
    /// <summary>The velocity of the center of mass (current state)</summary>
    property LinearVelocity: TIdVec3 read GetLinearVelocity write SetLinearVelocity;
    /// <summary>The angular velocity in the world (current state)</summary>
    property AngularVelocity: TIdVec3 read GetAngularVelocity write SetAngularVelocity;
    /// <summary>
    ///   idAFBody::Save (T33), the part that changes after the figure is loaded: the frictions, bouncyness, the clip
    ///   mask, the friction and contact motor directions, mass and inertia, the current, next and saved states, the
    ///   rest origin and axis and the contents of the clip model. The name, the tree and the constraints are the
    ///   structure of the figure, loaded again with the map.
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>idAFBody::Restore over the body of the same figure (the clip model is linked by the physics)</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>Whether the clip model was linked in the save the body was restored from</summary>
    property RestoreLinked: Boolean read FRestoreLinked;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.TraceModel.Mass,
  DelphiDoom.D3Game.ClipConvert;

const
  SInvalidMass = 'idAFBody::SetDensity: invalid mass for body ''%s''';
  SCenterOfMass = 'idAFBody::SetDentity: center of mass not at origin for body ''%s''';
  SSpatialInertiaNotSparse = 'spatial inertia is not sparse for body %s';
  SSaveBody = 'idAFBody::Restore: body ''%s'' differs from the save';
  DIAGONAL_EPSILON: Single = 1E-3;

constructor TD3AFBody.Create(const AName: AnsiString; const AClipModel: TD3ClipModel; const ADensity: Single);
begin
  inherited Create;
  // idAFBody::Init
  FName := AName;
  FLinearFriction := -1.0;
  FAngularFriction := -1.0;
  FContactFriction := -1.0;
  FBouncyness := -1.0;
  FMass := 1.0;
  FInverseMass := 1.0;
  FCenterOfMass.Zero;
  FInertiaTensor := TIdMat3.Identity;
  FInverseInertiaTensor := TIdMat3.Identity;
  FCurrent := @FStates[0];
  FNext := @FStates[1];
  FCurrent^.WorldOrigin.Zero;
  FCurrent^.WorldAxis := TIdMat3.Identity;
  FCurrent^.SpatialVelocity.Zero;
  FCurrent^.ExternalForce.Zero;
  FNext^ := FCurrent^;
  Saved := FCurrent^;
  AtRestOrigin.Zero;
  AtRestAxis := TIdMat3.Identity;
  FSelfCollision := True;
  IsZero := True;
  Children := TList<TD3AFBody>.Create;
  Constraints := TList<TObject>.Create;
  InverseWorldSpatialInertia := TIdMatX.Create;
  SpatialInertia := TIdMatX.Create;
  InverseSpatialInertia := TIdMatX.Create;
  J := TIdMatX.Create;
  Solution := TIdVecX.Create;
  Solution.Zero(6);
  TotalForce := TIdVecX.Create;
  TotalForce.Zero(6);
  AuxiliaryForce := TIdVecX.Create;
  AuxiliaryForce.Zero(6);
  Acceleration := TIdVecX.Create;
  Acceleration.Zero(6);

  FClipModel := AClipModel;
  if Assigned(AClipModel) then
  begin
    SetDensity(ADensity, TIdMat3.Identity, FDensityWarning);
    FCurrent^.WorldOrigin := TD3ClipConvert.ToId(AClipModel.Origin);
    FCurrent^.WorldAxis := TD3ClipConvert.ToId(AClipModel.Axis);
    FNext^ := FCurrent^;
  end;
end;

destructor TD3AFBody.Destroy;
begin
  Acceleration.Free;
  AuxiliaryForce.Free;
  TotalForce.Free;
  Solution.Free;
  J.Free;
  InverseSpatialInertia.Free;
  SpatialInertia.Free;
  InverseWorldSpatialInertia.Free;
  Constraints.Free;
  Children.Free;
  FClipModel.Free;
  inherited Destroy;
end;

function TD3AFBody.GetWorldOrigin: TIdVec3;
begin
  Result := FCurrent^.WorldOrigin;
end;

procedure TD3AFBody.SetWorldOrigin(const AValue: TIdVec3);
begin
  FCurrent^.WorldOrigin := AValue;
end;

function TD3AFBody.GetWorldAxis: TIdMat3;
begin
  Result := FCurrent^.WorldAxis;
end;

procedure TD3AFBody.SetWorldAxis(const AValue: TIdMat3);
begin
  FCurrent^.WorldAxis := AValue;
end;

function TD3AFBody.GetLinearVelocity: TIdVec3;
begin
  Result := FCurrent^.SpatialVelocity.GetSubVec3(0);
end;

procedure TD3AFBody.SetLinearVelocity(const AValue: TIdVec3);
begin
  FCurrent^.SpatialVelocity.SetSubVec3(0, AValue);
end;

function TD3AFBody.GetAngularVelocity: TIdVec3;
begin
  Result := FCurrent^.SpatialVelocity.GetSubVec3(1);
end;

procedure TD3AFBody.SetAngularVelocity(const AValue: TIdVec3);
begin
  FCurrent^.SpatialVelocity.SetSubVec3(1, AValue);
end;

procedure TD3AFBody.SetClipModel(const AClipModel: TD3ClipModel);
begin
  if Assigned(FClipModel) and (FClipModel <> AClipModel) then
    FClipModel.Free;
  FClipModel := AClipModel;
end;

function TD3AFBody.SetDensity(const ADensity: Single; const AInertiaScale: TIdMat3; out AWarning: AnsiString): Boolean;
var
  LProperties: TTraceModelMassProperties;
begin
  Result := True;
  AWarning := '';
  // get the body mass properties
  LProperties := FClipModel.GetMassProperties(ADensity);
  FMass := LProperties.Mass;
  FCenterOfMass := TD3ClipConvert.ToId(LProperties.CenterOfMass);
  FInertiaTensor := TD3ClipConvert.ToId(LProperties.InertiaTensor);

  // make sure we have a valid mass
  if (FMass <= 0.0) or IsNan(FMass) then
  begin
    AWarning := AnsiString(Format(SInvalidMass, [string(FName)]));
    Result := False;
    FMass := 1.0;
    FCenterOfMass.Zero;
    FInertiaTensor := TIdMat3.Identity;
  end;

  // make sure the center of mass is at the body origin
  if not FCenterOfMass.Compare(TIdVec3.Create(0.0, 0.0, 0.0), D3_AF_CENTER_OF_MASS_EPSILON) then
  begin
    AWarning := AnsiString(Format(SCenterOfMass, [string(FName)]));
    Result := False;
  end;
  FCenterOfMass.Zero;

  // calculate the inverse mass and inverse inertia tensor
  FInverseMass := 1.0 / FMass;
  if AInertiaScale <> TIdMat3.Identity then
    FInertiaTensor := FInertiaTensor * AInertiaScale;
  if FInertiaTensor.IsDiagonal(DIAGONAL_EPSILON) then
  begin
    FInertiaTensor.Rows[0].Y := 0.0;
    FInertiaTensor.Rows[0].Z := 0.0;
    FInertiaTensor.Rows[1].X := 0.0;
    FInertiaTensor.Rows[1].Z := 0.0;
    FInertiaTensor.Rows[2].X := 0.0;
    FInertiaTensor.Rows[2].Y := 0.0;
    FInverseInertiaTensor := TIdMat3.Identity;
    FInverseInertiaTensor.Rows[0].X := 1.0 / FInertiaTensor.Rows[0].X;
    FInverseInertiaTensor.Rows[1].Y := 1.0 / FInertiaTensor.Rows[1].Y;
    FInverseInertiaTensor.Rows[2].Z := 1.0 / FInertiaTensor.Rows[2].Z;
  end
  else
    FInverseInertiaTensor := FInertiaTensor.Inverse;
end;

procedure TD3AFBody.ScaleMass(const AScale: Single);
begin
  FMass := FMass * AScale;
  FInverseMass := 1.0 / FMass;
  FInertiaTensor := FInertiaTensor * AScale;
  FInverseInertiaTensor := FInertiaTensor.Inverse;
end;

function TD3AFBody.SetFriction(const ALinear, AAngular, AContact: Single): Boolean;
begin
  Result := not ((ALinear < 0.0) or (ALinear > 1.0) or (AAngular < 0.0) or (AAngular > 1.0) or (AContact < 0.0));
  if Result then
  begin
    FLinearFriction := ALinear;
    FAngularFriction := AAngular;
    FContactFriction := AContact;
  end;
end;

function TD3AFBody.SetBouncyness(const ABounce: Single): Boolean;
begin
  Result := (ABounce >= 0.0) and (ABounce <= 1.0);
  if Result then
    FBouncyness := ABounce;
end;

procedure TD3AFBody.SetClipMask(const AMask: Integer);
begin
  FClipMask := AMask;
  FClipMaskSet := True;
end;

procedure TD3AFBody.SetFrictionDirection(const ADirection: TIdVec3);
begin
  FFrictionDirection := ADirection * FCurrent^.WorldAxis.Transpose;
  FUseFrictionDirection := True;
end;

function TD3AFBody.GetFrictionDirection(out ADirection: TIdVec3): Boolean;
begin
  Result := FUseFrictionDirection;
  if Result then
    ADirection := FFrictionDirection * FCurrent^.WorldAxis
  else
    ADirection.Zero;
end;

procedure TD3AFBody.SetContactMotorDirection(const ADirection: TIdVec3);
begin
  FContactMotorDirection := ADirection * FCurrent^.WorldAxis.Transpose;
  FUseContactMotorDirection := True;
end;

function TD3AFBody.GetContactMotorDirection(out ADirection: TIdVec3): Boolean;
begin
  Result := FUseContactMotorDirection;
  if Result then
    ADirection := FContactMotorDirection * FCurrent^.WorldAxis
  else
    ADirection.Zero;
end;

function TD3AFBody.GetInverseWorldInertia: TIdMat3;
begin
  Result := FCurrent^.WorldAxis.Transpose * FInverseInertiaTensor * FCurrent^.WorldAxis;
end;

function TD3AFBody.GetPointVelocity(const APoint: TIdVec3): TIdVec3;
var
  LArm: TIdVec3;
begin
  LArm := APoint - FCurrent^.WorldOrigin;
  Result := FCurrent^.SpatialVelocity.GetSubVec3(0) + FCurrent^.SpatialVelocity.GetSubVec3(1).Cross(LArm);
end;

procedure TD3AFBody.AddForce(const APoint, AForce: TIdVec3);
begin
  FCurrent^.ExternalForce.SetSubVec3(0, FCurrent^.ExternalForce.GetSubVec3(0) + AForce);
  FCurrent^.ExternalForce.SetSubVec3(1, FCurrent^.ExternalForce.GetSubVec3(1) +
    (APoint - FCurrent^.WorldOrigin).Cross(AForce));
end;

procedure TD3AFBody.InverseWorldSpatialInertiaMultiply(const ADestination, AVector: PIdSingleArray);
var
  LMatrix: PIdSingleArray;
begin
  LMatrix := InverseWorldSpatialInertia.Data;
  if SpatialInertiaSparse then
  begin
    ADestination^[0] := LMatrix^[0 * 6 + 0] * AVector^[0];
    ADestination^[1] := LMatrix^[1 * 6 + 1] * AVector^[1];
    ADestination^[2] := LMatrix^[2 * 6 + 2] * AVector^[2];
    ADestination^[3] := LMatrix^[3 * 6 + 3] * AVector^[3] + LMatrix^[3 * 6 + 4] * AVector^[4] +
      LMatrix^[3 * 6 + 5] * AVector^[5];
    ADestination^[4] := LMatrix^[4 * 6 + 3] * AVector^[3] + LMatrix^[4 * 6 + 4] * AVector^[4] +
      LMatrix^[4 * 6 + 5] * AVector^[5];
    ADestination^[5] := LMatrix^[5 * 6 + 3] * AVector^[3] + LMatrix^[5 * 6 + 4] * AVector^[4] +
      LMatrix^[5 * 6 + 5] * AVector^[5];
  end
  else
    // the original warns (gameLocal.Warning) and leaves the destination as it was; the center of mass is always at the
    // origin here (SetDensity), so the matrix is always sparse
    raise EInvalidOpException.CreateFmt(SSpatialInertiaNotSparse, [string(FName)]);
end;

procedure TD3AFBody.SwapStates;
var
  LSwap: PD3AFBodyState;
begin
  LSwap := FCurrent;
  FCurrent := FNext;
  FNext := LSwap;
end;

procedure TD3AFBody.SaveTo(const ASave: ID3SaveGame);

  procedure SaveState(const AState: TD3AFBodyState);
  begin
    ASave.WriteVec3(AState.WorldOrigin);
    ASave.WriteMat3(AState.WorldAxis);
    ASave.WriteVec6(AState.SpatialVelocity);
    ASave.WriteVec6(AState.ExternalForce);
  end;

begin
  ASave.WriteString(FName);
  ASave.WriteFloat(FLinearFriction);
  ASave.WriteFloat(FAngularFriction);
  ASave.WriteFloat(FContactFriction);
  ASave.WriteFloat(FBouncyness);
  ASave.WriteInt(FClipMask);
  ASave.WriteBool(FClipMaskSet);
  ASave.WriteBool(FSelfCollision);
  ASave.WriteVec3(FFrictionDirection);
  ASave.WriteBool(FUseFrictionDirection);
  ASave.WriteVec3(FContactMotorDirection);
  ASave.WriteBool(FUseContactMotorDirection);
  ASave.WriteFloat(FContactMotorVelocity);
  ASave.WriteFloat(FContactMotorForce);
  ASave.WriteFloat(FMass);
  ASave.WriteFloat(FInverseMass);
  ASave.WriteVec3(FCenterOfMass);
  ASave.WriteMat3(FInertiaTensor);
  ASave.WriteMat3(FInverseInertiaTensor);
  SaveState(FCurrent^);
  SaveState(FNext^);
  SaveState(Saved);
  ASave.WriteVec3(AtRestOrigin);
  ASave.WriteMat3(AtRestAxis);
  ASave.WriteBool(Assigned(FClipModel));
  if Assigned(FClipModel) then
  begin
    ASave.WriteInt(FClipModel.Contents);
    ASave.WriteBool(FClipModel.IsEnabled);
    ASave.WriteBool(FClipModel.IsLinked);
  end;
end;

procedure TD3AFBody.RestoreFrom(const ARestore: ID3RestoreGame);

  procedure RestoreState(var AState: TD3AFBodyState);
  begin
    AState.WorldOrigin := ARestore.ReadVec3;
    AState.WorldAxis := ARestore.ReadMat3;
    AState.SpatialVelocity := ARestore.ReadVec6;
    AState.ExternalForce := ARestore.ReadVec6;
  end;

begin
  // the figure loaded again with the map: the same bodies in the same order
  if ARestore.ReadString <> FName then
    ARestore.Error(AnsiString(Format(SSaveBody, [string(FName)])));
  FLinearFriction := ARestore.ReadFloat;
  FAngularFriction := ARestore.ReadFloat;
  FContactFriction := ARestore.ReadFloat;
  FBouncyness := ARestore.ReadFloat;
  FClipMask := ARestore.ReadInt;
  FClipMaskSet := ARestore.ReadBool;
  FSelfCollision := ARestore.ReadBool;
  FFrictionDirection := ARestore.ReadVec3;
  FUseFrictionDirection := ARestore.ReadBool;
  FContactMotorDirection := ARestore.ReadVec3;
  FUseContactMotorDirection := ARestore.ReadBool;
  FContactMotorVelocity := ARestore.ReadFloat;
  FContactMotorForce := ARestore.ReadFloat;
  FMass := ARestore.ReadFloat;
  FInverseMass := ARestore.ReadFloat;
  FCenterOfMass := ARestore.ReadVec3;
  FInertiaTensor := ARestore.ReadMat3;
  FInverseInertiaTensor := ARestore.ReadMat3;
  RestoreState(FCurrent^);
  RestoreState(FNext^);
  RestoreState(Saved);
  AtRestOrigin := ARestore.ReadVec3;
  AtRestAxis := ARestore.ReadMat3;
  if ARestore.ReadBool <> Assigned(FClipModel) then
    ARestore.Error(AnsiString(Format(SSaveBody, [string(FName)])));
  if not Assigned(FClipModel) then
    Exit;
  FClipModel.Contents := ARestore.ReadInt;
  if ARestore.ReadBool then
    FClipModel.Enable
  else
    FClipModel.Disable;
  // whether the physics links the clip model again at the current state
  FRestoreLinked := ARestore.ReadBool;
end;

end.
