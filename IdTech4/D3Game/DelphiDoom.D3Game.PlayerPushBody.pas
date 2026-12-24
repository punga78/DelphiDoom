{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the physics of the player as idPush moves }
{  it                                                                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Physics_Actor.cpp                }
{  (idPhysics_Actor::ClipTranslation, ClipRotation, IsPushable) and            }
{  game\physics\Physics_Base.cpp (IsGroundEntity, IsGroundClipModel) for the   }
{  physics of the player, on the clip of the game.                             }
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
unit DelphiDoom.D3Game.PlayerPushBody;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.Physics.Player, DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>idPhysics_Player as idPush sees it: an actor physics that traces its box in the clip of the game</summary>
  TD3PlayerPushBody = class(TInterfacedObject, ID3PushBody)
  strict private
    FPhysics: TD3PhysicsPlayer;
    FClip: TD3Clip;
    FEntity: TObject;
    function IsGroundContact(const AEntityNum: Integer; const ACheckId: Boolean; const AId: Integer): Boolean;
  public
    /// <summary>The physics of the player (owned by it), the clip of the game and the player</summary>
    constructor Create(const APhysics: TD3PhysicsPlayer; const AClip: TD3Clip; const AEntity: TObject);
    /// <summary>idPhysics_Actor::IsPushable</summary>
    function IsPushable: Boolean;
    /// <summary>idPhysics_Base::GetClipMask</summary>
    function GetClipMask: Integer;
    /// <summary>idPhysics_Actor::GetContents</summary>
    function GetContents: Integer;
    /// <summary>idPhysics_Base::IsGroundEntity</summary>
    function IsGroundEntity(const AEntityNum: Integer): Boolean;
    /// <summary>idPhysics_Base::IsGroundClipModel</summary>
    function IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
    /// <summary>idPhysics_Actor::GetMass</summary>
    function GetMass: Single;
    /// <summary>idPhysics_Player::GetOrigin</summary>
    function GetOrigin: TIdVec3;
    /// <summary>idPhysics_Actor::GetAxis</summary>
    function GetAxis: TIdMat3;
    /// <summary>idPhysics_Player::SetOrigin</summary>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <summary>idPhysics_Player::SetAxis</summary>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <summary>idPhysics_Player::Translate</summary>
    procedure Translate(const ATranslation: TIdVec3);
    /// <summary>idPhysics_Player::Rotate</summary>
    procedure Rotate(const ARotation: TIdRotation);
    /// <summary>idPhysics_Actor::ClipTranslation</summary>
    procedure ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics_Actor::ClipRotation</summary>
    procedure ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
      const AModel: ID3PushClipModel);
    /// <summary>idPhysics_Player::SaveState</summary>
    procedure SaveState;
    /// <summary>idPhysics_Player::RestoreState</summary>
    procedure RestoreState;
    /// <summary>idPhysics_Player::EvaluateContacts</summary>
    procedure EvaluateContacts;
    /// <summary>idPhysics_Actor::DisableClip</summary>
    procedure DisableClip;
    /// <summary>idPhysics_Actor::EnableClip</summary>
    procedure EnableClip;
    /// <summary>True</summary>
    function IsActorPhysics: Boolean;
    /// <summary>idPhysics_Player::SetPushed</summary>
    procedure SetPushed(const ADeltaTime: Integer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert;

constructor TD3PlayerPushBody.Create(const APhysics: TD3PhysicsPlayer; const AClip: TD3Clip; const AEntity: TObject);
begin
  inherited Create;
  if not Assigned(APhysics) then
    raise EArgumentNilException.Create('APhysics');
  if not Assigned(AClip) then
    raise EArgumentNilException.Create('AClip');
  FPhysics := APhysics;
  FClip := AClip;
  FEntity := AEntity;
end;

function TD3PlayerPushBody.IsGroundContact(const AEntityNum: Integer; const ACheckId: Boolean;
  const AId: Integer): Boolean;
var
  LIndex: Integer;
  LContact: TContactInfo;
begin
  for LIndex := 0 to FPhysics.GetNumContacts - 1 do
  begin
    LContact := FPhysics.GetContact(LIndex);
    if (LContact.EntityNum = AEntityNum) and ((not ACheckId) or (LContact.Id = AId)) and
      (TD3ClipConvert.ToId(LContact.Normal) * -FPhysics.GetGravityNormal > 0.0) then
      Exit(True);
  end;
  Result := False;
end;

function TD3PlayerPushBody.IsPushable: Boolean;
begin
  Result := FPhysics.IsPushable;
end;

function TD3PlayerPushBody.GetClipMask: Integer;
begin
  Result := FPhysics.GetClipMask;
end;

function TD3PlayerPushBody.GetContents: Integer;
begin
  Result := FPhysics.GetContents;
end;

function TD3PlayerPushBody.IsGroundEntity(const AEntityNum: Integer): Boolean;
begin
  Result := IsGroundContact(AEntityNum, False, 0);
end;

function TD3PlayerPushBody.IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
begin
  Result := IsGroundContact(AEntityNum, True, AId);
end;

function TD3PlayerPushBody.GetMass: Single;
begin
  Result := FPhysics.GetMass;
end;

function TD3PlayerPushBody.GetOrigin: TIdVec3;
begin
  Result := FPhysics.GetOrigin;
end;

function TD3PlayerPushBody.GetAxis: TIdMat3;
begin
  Result := FPhysics.GetAxis;
end;

procedure TD3PlayerPushBody.SetOrigin(const AOrigin: TIdVec3);
begin
  FPhysics.SetOrigin(AOrigin);
end;

procedure TD3PlayerPushBody.SetAxis(const AAxis: TIdMat3);
begin
  FPhysics.SetAxis(AAxis);
end;

procedure TD3PlayerPushBody.Translate(const ATranslation: TIdVec3);
begin
  FPhysics.Translate(ATranslation);
end;

procedure TD3PlayerPushBody.Rotate(const ARotation: TIdRotation);
begin
  FPhysics.Rotate(ARotation);
end;

procedure TD3PlayerPushBody.ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
  const AModel: ID3PushClipModel);
var
  LOwn, LOther: TD3ClipModel;
  LStart: TGeoVec3;
begin
  LOwn := FPhysics.GetClipModel;
  LStart := LOwn.Origin;
  if Assigned(AModel) and Assigned(AModel.GetClipModel) then
  begin
    LOther := AModel.GetClipModel;
    FClip.TranslationModel(AResults, LStart, TD3ClipConvert.ToGeo(TD3ClipConvert.ToId(LStart) + ATranslation), LOwn,
      LOwn.Axis, FPhysics.GetClipMask, LOther.Handle, LOther.Origin, LOther.Axis);
  end
  else
    FClip.Translation(AResults, LStart, TD3ClipConvert.ToGeo(TD3ClipConvert.ToId(LStart) + ATranslation), LOwn,
      LOwn.Axis, FPhysics.GetClipMask, FEntity);
end;

procedure TD3PlayerPushBody.ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
  const AModel: ID3PushClipModel);
var
  LOwn, LOther: TD3ClipModel;
begin
  LOwn := FPhysics.GetClipModel;
  if Assigned(AModel) and Assigned(AModel.GetClipModel) then
  begin
    LOther := AModel.GetClipModel;
    FClip.RotationModel(AResults, LOwn.Origin, ARotation, LOwn, LOwn.Axis, FPhysics.GetClipMask, LOther.Handle,
      LOther.Origin, LOther.Axis);
  end
  else
    FClip.Rotation(AResults, LOwn.Origin, ARotation, LOwn, LOwn.Axis, FPhysics.GetClipMask, FEntity);
end;

procedure TD3PlayerPushBody.SaveState;
begin
  FPhysics.SaveState;
end;

procedure TD3PlayerPushBody.RestoreState;
begin
  FPhysics.RestoreState;
end;

procedure TD3PlayerPushBody.EvaluateContacts;
begin
  FPhysics.EvaluateContacts;
end;

procedure TD3PlayerPushBody.DisableClip;
begin
  FPhysics.DisableClip;
end;

procedure TD3PlayerPushBody.EnableClip;
begin
  FPhysics.EnableClip;
end;

function TD3PlayerPushBody.IsActorPhysics: Boolean;
begin
  Result := True;
end;

procedure TD3PlayerPushBody.SetPushed(const ADeltaTime: Integer);
begin
  FPhysics.SetPushed(ADeltaTime);
end;

end.
