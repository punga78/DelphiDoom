{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a body of an articulated figure           }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Physics_AF.h and Physics_AF.cpp  }
{  (idAFBody: Init, SetClipModel, SetFriction, SetBouncyness, SetDensity,      }
{  GetPointVelocity). Not ported: the spatial inertia, the friction and        }
{  contact motor directions, the response of the constraint tree, Save and     }
{  Restore. The velocity is a linear and an angular velocity in the world      }
{  (idVec6 spatialVelocity of the original).                                   }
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
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.ClipModel;

type
  /// <summary>
  ///   idAFBody: a rigid body of the figure. The origin is the center of mass (the trace model is moved there when
  ///   the figure is loaded). The clip model belongs to the body.
  /// </summary>
  TD3AFBody = class
  strict private
    FName: AnsiString;
    FClipModel: TD3ClipModel;
    FMass: Single;
    FInverseMass: Single;
    FInverseInertiaTensor: TIdMat3;
    FLinearFriction: Single;
    FAngularFriction: Single;
    FContactFriction: Single;
    FBouncyness: Single;
    FClipMask: Integer;
    FClipMaskSet: Boolean;
    FSelfCollision: Boolean;
    FAttachedToWorld: Boolean;
    FWorldOrigin: TIdVec3;
    FWorldAxis: TIdMat3;
    FLinearVelocity: TIdVec3;
    FAngularVelocity: TIdVec3;
    FAcceleration: TIdVec3;
    FAngularAcceleration: TIdVec3;
  public
    /// <summary>idAFBody::idAFBody(name, clipModel, density): the body owns the clip model</summary>
    constructor Create(const AName: AnsiString; const AClipModel: TD3ClipModel; const ADensity: Single);
    destructor Destroy; override;
    /// <summary>idAFBody::SetClipModel: frees the one before if it is another</summary>
    procedure SetClipModel(const AClipModel: TD3ClipModel);
    /// <summary>
    ///   idAFBody::SetDensity: the mass and the inertia of the clip model at that density, the inertia times the scale.
    ///   False (a warning text in <c>AWarning</c>) for the mass that is not valid or a center of mass off the origin.
    /// </summary>
    function SetDensity(const ADensity: Single; const AInertiaScale: TIdMat3; out AWarning: AnsiString): Boolean;
    /// <summary>idAFBody::SetFriction: false for values out of range (nothing changes)</summary>
    function SetFriction(const ALinear, AAngular, AContact: Single): Boolean;
    /// <summary>idAFBody::SetBouncyness: false for a value out of range</summary>
    function SetBouncyness(const ABounce: Single): Boolean;
    /// <summary>idAFBody::SetClipMask</summary>
    procedure SetClipMask(const AMask: Integer);
    /// <summary>The inverse inertia tensor in the world: axis transposed times the one of the body times axis</summary>
    function GetInverseWorldInertia: TIdMat3;
    /// <summary>idAFBody::GetPointVelocity: the velocity of a point of the world that is fixed to the body</summary>
    function GetPointVelocity(const APoint: TIdVec3): TIdVec3;
    /// <summary>A push at a point of the world: the velocities change by the impulse</summary>
    procedure ApplyImpulse(const APoint, AImpulse: TIdVec3);
    /// <summary>The name of the body</summary>
    property Name: AnsiString read FName;
    /// <summary>The clip model (owned); a clip model that is not equal to the one of the file is replaced</summary>
    property ClipModel: TD3ClipModel read FClipModel;
    /// <summary>The mass</summary>
    property Mass: Single read FMass write FMass;
    /// <summary>1 / mass</summary>
    property InverseMass: Single read FInverseMass write FInverseMass;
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
    /// <summary>The body collides with the other bodies of the figure (not simulated here)</summary>
    property SelfCollision: Boolean read FSelfCollision write FSelfCollision;
    /// <summary>A constraint holds the body to the world: it does not collide with the world model</summary>
    property AttachedToWorld: Boolean read FAttachedToWorld write FAttachedToWorld;
    /// <summary>The position of the center of mass in the world</summary>
    property WorldOrigin: TIdVec3 read FWorldOrigin write FWorldOrigin;
    /// <summary>The orientation of the body: a vector of the body times this is a vector of the world</summary>
    property WorldAxis: TIdMat3 read FWorldAxis write FWorldAxis;
    /// <summary>The velocity of the center of mass</summary>
    property LinearVelocity: TIdVec3 read FLinearVelocity write FLinearVelocity;
    /// <summary>The angular velocity in the world</summary>
    property AngularVelocity: TIdVec3 read FAngularVelocity write FAngularVelocity;
    /// <summary>The change of the linear velocity over the last step, per second</summary>
    property Acceleration: TIdVec3 read FAcceleration write FAcceleration;
    /// <summary>The change of the angular velocity over the last step, per second</summary>
    property AngularAcceleration: TIdVec3 read FAngularAcceleration write FAngularAcceleration;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.TraceModel.Mass, DelphiDoom.D3Game.ClipConvert;

const
  SInvalidMass = 'idAFBody::SetDensity: invalid mass for body ''%s''';
  SCenterOfMass = 'idAFBody::SetDentity: center of mass not at origin for body ''%s''';
  CENTER_OF_MASS_EPSILON: Single = 1.0;
  DIAGONAL_EPSILON: Single = 1e-3;

constructor TD3AFBody.Create(const AName: AnsiString; const AClipModel: TD3ClipModel; const ADensity: Single);
var
  LWarning: AnsiString;
begin
  inherited Create;
  FName := AName;
  FClipModel := AClipModel;
  FLinearFriction := -1.0;
  FAngularFriction := -1.0;
  FContactFriction := -1.0;
  FBouncyness := -1.0;
  FMass := 1.0;
  FInverseMass := 1.0;
  FInverseInertiaTensor := TIdMat3.Identity;
  FSelfCollision := True;
  FWorldOrigin.Zero;
  FWorldAxis := TIdMat3.Identity;
  FLinearVelocity.Zero;
  FAngularVelocity.Zero;
  FAcceleration.Zero;
  FAngularAcceleration.Zero;
  if Assigned(AClipModel) then
    SetDensity(ADensity, TIdMat3.Identity, LWarning);
end;

destructor TD3AFBody.Destroy;
begin
  FClipModel.Free;
  inherited Destroy;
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
  LInertia: TIdMat3;
  LCenter: TIdVec3;
  LMass: Single;
begin
  Result := True;
  AWarning := '';
  LProperties := FClipModel.GetMassProperties(ADensity);
  LMass := LProperties.Mass;
  LCenter := TD3ClipConvert.ToId(LProperties.CenterOfMass);
  LInertia := TD3ClipConvert.ToId(LProperties.InertiaTensor);

  // make sure we have a valid mass (a NaN fails the first test)
  if not (LMass > 0.0) then
  begin
    AWarning := AnsiString(Format(SInvalidMass, [string(FName)]));
    Result := False;
    LMass := 1.0;
    LCenter.Zero;
    LInertia := TIdMat3.Identity;
  end;

  // make sure the center of mass is at the body origin
  if Result and (not LCenter.Compare(TIdVec3.Create(0.0, 0.0, 0.0), CENTER_OF_MASS_EPSILON)) then
  begin
    AWarning := AnsiString(Format(SCenterOfMass, [string(FName)]));
    Result := False;
  end;

  FMass := LMass;
  FInverseMass := 1.0 / FMass;
  if AInertiaScale <> TIdMat3.Identity then
    LInertia := LInertia * AInertiaScale;
  if LInertia.IsDiagonal(DIAGONAL_EPSILON) then
  begin
    FInverseInertiaTensor := TIdMat3.Identity;
    FInverseInertiaTensor.Rows[0].X := 1.0 / LInertia.Rows[0].X;
    FInverseInertiaTensor.Rows[1].Y := 1.0 / LInertia.Rows[1].Y;
    FInverseInertiaTensor.Rows[2].Z := 1.0 / LInertia.Rows[2].Z;
  end
  else
    FInverseInertiaTensor := LInertia.Inverse;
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

function TD3AFBody.GetInverseWorldInertia: TIdMat3;
begin
  Result := FWorldAxis.Transpose * FInverseInertiaTensor * FWorldAxis;
end;

function TD3AFBody.GetPointVelocity(const APoint: TIdVec3): TIdVec3;
begin
  Result := FLinearVelocity + FAngularVelocity.Cross(APoint - FWorldOrigin);
end;

procedure TD3AFBody.ApplyImpulse(const APoint, AImpulse: TIdVec3);
begin
  FLinearVelocity := FLinearVelocity + FInverseMass * AImpulse;
  FAngularVelocity := FAngularVelocity + GetInverseWorldInertia * (APoint - FWorldOrigin).Cross(AImpulse);
end;

end.
