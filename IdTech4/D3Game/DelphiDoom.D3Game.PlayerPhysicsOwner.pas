{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the entity of the player as its physics   }
{  sees it                                                                     }
{                                                                              }
{  Port of Doom 3 (id Software): the parts of game\physics\Physics_Base.cpp    }
{  (the contact entities, AddContactEntitiesForContacts, ClearContacts) and    }
{  of idPhysics_Player::CheckGround (the impulse on the ground entity) that    }
{  reach the other entities.                                                   }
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
unit DelphiDoom.D3Game.PlayerPhysicsOwner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.PlayerPhysicsOwner.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>The player entity and the game behind ID3PlayerPhysicsOwner</summary>
  TD3PlayerPhysicsOwner = class(TInterfacedObject, ID3PlayerPhysicsOwner)
  strict private
    FSelf: TD3Entity;
    FGame: ID3EntityGame;
    FContactEntities: TList<TD3EntityPtr>;
    function EntityByNumber(const ANumber: Integer): TD3Entity;
  public
    /// <summary>The physics of <c>ASelf</c> in <c>AGame</c></summary>
    constructor Create(const ASelf: TD3Entity; const AGame: ID3EntityGame);
    destructor Destroy; override;
    /// <summary>self->Collide</summary>
    procedure Collide(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
    /// <summary>The impulse on the ground entity of CheckGround</summary>
    procedure ImpactGround(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
    /// <summary>idPhysics_Base::AddContactEntitiesForContacts</summary>
    procedure ContactsAdded(const AContacts: TList<TContactInfo>);
    /// <summary>The entities of idPhysics_Base::ClearContacts</summary>
    procedure ContactsCleared(const AContacts: TList<TContactInfo>);
    /// <summary>idPhysics_Base::AddContactEntity</summary>
    procedure AddContactEntity(const AEntity: TObject);
    /// <summary>idPhysics_Base::RemoveContactEntity</summary>
    procedure RemoveContactEntity(const AEntity: TObject);
    /// <summary>idPhysics_Base::ActivateContactEntities</summary>
    procedure ActivateContactEntities;
    /// <summary>The contact entities of idPhysics_Base::Save</summary>
    procedure SaveContactEntities(const ASave: ID3SaveGame);
    /// <summary>The contact entities of idPhysics_Base::Restore</summary>
    procedure RestoreContactEntities(const ARestore: ID3RestoreGame);
    /// <summary>gameLocal.Warning</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>The name of the player</summary>
    function GetName: AnsiString;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ContactEntitiesSave,
  DelphiDoom.D3Game.Physics.Impact.Intf;

const
  D3_IMPULSE_DIVISOR: Single = 10.0;

constructor TD3PlayerPhysicsOwner.Create(const ASelf: TD3Entity; const AGame: ID3EntityGame);
begin
  if not Assigned(ASelf) then
    raise EArgumentNilException.Create('ASelf');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  inherited Create;
  FSelf := ASelf;
  FGame := AGame;
  FContactEntities := TList<TD3EntityPtr>.Create;
end;

destructor TD3PlayerPhysicsOwner.Destroy;
begin
  FreeAndNil(FContactEntities);
  inherited Destroy;
end;

function TD3PlayerPhysicsOwner.EntityByNumber(const ANumber: Integer): TD3Entity;
begin
  Result := nil;
  if (ANumber >= 0) and (ANumber < D3_MAX_GENTITIES) then
    Result := FGame.GetEntityByNumber(ANumber);
end;

procedure TD3PlayerPhysicsOwner.Collide(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
begin
  FSelf.Collide(ATrace, AVelocity);
end;

procedure TD3PlayerPhysicsOwner.ImpactGround(const ATrace: TCollisionTrace; const AVelocity: TIdVec3);
var
  LGround: TD3Entity;
  LImpact: TD3ImpactInfo;
  LPoint: TIdVec3;
begin
  // groundEntityPtr = gameLocal.entities[ groundTrace.c.entityNum ] (the world too: it cannot move)
  LGround := EntityByNumber(ATrace.C.EntityNum);
  if not Assigned(LGround) then
    Exit;
  LPoint := ATrace.C.Point;
  LImpact := LGround.GetImpactInfo(ATrace.C.Id, LPoint);
  if LImpact.InvMass <> 0.0 then
    LGround.ApplyImpulse(ATrace.C.Id, LPoint, AVelocity / (LImpact.InvMass * D3_IMPULSE_DIVISOR));
end;

procedure TD3PlayerPhysicsOwner.ContactsAdded(const AContacts: TList<TContactInfo>);
var
  LContact: TContactInfo;
  LEntity: TD3Entity;
begin
  for LContact in AContacts do
  begin
    LEntity := EntityByNumber(LContact.EntityNum);
    if Assigned(LEntity) and (LEntity <> FSelf) then
      LEntity.AddContactEntity(FSelf);
  end;
end;

procedure TD3PlayerPhysicsOwner.ContactsCleared(const AContacts: TList<TContactInfo>);
var
  LContact: TContactInfo;
  LEntity: TD3Entity;
begin
  for LContact in AContacts do
  begin
    LEntity := EntityByNumber(LContact.EntityNum);
    if Assigned(LEntity) then
      LEntity.RemoveContactEntity(FSelf);
  end;
end;

procedure TD3PlayerPhysicsOwner.AddContactEntity(const AEntity: TObject);
var
  LPointer: TD3EntityPtr;
begin
  for LPointer in FContactEntities do
    if LPointer.GetEntity(FGame) = AEntity then
      Exit;
  FContactEntities.Add(TD3EntityPtr.Make(FGame, TD3Entity(AEntity)));
end;

procedure TD3PlayerPhysicsOwner.RemoveContactEntity(const AEntity: TObject);
var
  LIndex: Integer;
begin
  for LIndex := FContactEntities.Count - 1 downto 0 do
    if FContactEntities[LIndex].GetEntity(FGame) = AEntity then
      FContactEntities.Delete(LIndex);
end;

procedure TD3PlayerPhysicsOwner.ActivateContactEntities;
var
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  LIndex := 0;
  while LIndex < FContactEntities.Count do
  begin
    LEntity := FContactEntities[LIndex].GetEntity(FGame);
    if Assigned(LEntity) then
    begin
      LEntity.ActivatePhysics;
      Inc(LIndex);
    end
    else
      FContactEntities.Delete(LIndex);
  end;
end;

procedure TD3PlayerPhysicsOwner.SaveContactEntities(const ASave: ID3SaveGame);
begin
  TD3ContactEntitiesSave.SaveTo(FContactEntities, ASave);
end;

procedure TD3PlayerPhysicsOwner.RestoreContactEntities(const ARestore: ID3RestoreGame);
begin
  TD3ContactEntitiesSave.RestoreFrom(FContactEntities, ARestore);
end;

procedure TD3PlayerPhysicsOwner.Warning(const AText: AnsiString);
begin
  FGame.Warning(AText);
end;

function TD3PlayerPhysicsOwner.GetName: AnsiString;
begin
  Result := FSelf.GetName;
end;

end.
