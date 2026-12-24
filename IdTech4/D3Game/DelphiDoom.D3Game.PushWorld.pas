{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the game as idPush sees it                }
{                                                                              }
{  The parts of idGameLocal, idEntity and its subclasses that                  }
{  game\physics\Push.cpp uses: gameLocal.clip (EntitiesTouchingBounds,        }
{  Translation, Rotation), GetPhysics, IsType, the delta view angles of the    }
{  player, ApplyImpulse, Damage( "damage_crush" ), EV_Explode of a projectile  }
{  in the way, EV_Gib of a moveable item and of an active articulated figure.  }
{  Not ported: the noclip of the player, the delta view angles of the actors   }
{  that are not the player (kept by the original, read by nothing).            }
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
unit DelphiDoom.D3Game.PushWorld;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>
  ///   The entities of a game as idPush sees them. The physics of the player is pushed through
  ///   <c>TD3PlayerPushBody</c>, a physics that supports <c>ID3PushBody</c> (the monsters, the rigid bodies of the
  ///   moveables, the moveable items and the projectiles, the articulated figures) is pushed by itself, every other
  ///   one is not pushable
  ///   (<c>TD3StaticPushBody</c>).
  /// </summary>
  TD3GamePushWorld = class(TInterfacedObject, ID3PushWorld)
  strict private
    // the game is not reference counted and owns the push: a holder that outlives it must not call it
    [unsafe] FGame: ID3EntityGame;
    [unsafe] FWorld: ID3EntityWorld;
  public
    /// <summary>The push in that game; both must be given</summary>
    constructor Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
    /// <summary>gameLocal.clip.EntitiesTouchingBounds( bounds, -1, list, MAX_GENTITIES )</summary>
    function EntitiesTouchingBounds(const ABounds: TGeoBounds): TArray<TObject>;
    /// <summary>The physics of the entity for idPush</summary>
    function GetBody(const AEntity: TObject): ID3PushBody;
    /// <summary>entityNumber</summary>
    function GetEntityNumber(const AEntity: TObject): Integer;
    /// <summary>An idActor of the port or the player</summary>
    function IsActor(const AEntity: TObject): Boolean;
    /// <summary>False: the noclip of the player is not ported</summary>
    function IsNoclipPlayer(const AEntity: TObject): Boolean;
    /// <summary>An idMoveable</summary>
    function IsMoveable(const AEntity: TObject): Boolean;
    /// <summary>An idProjectile</summary>
    function IsProjectile(const AEntity: TObject): Boolean;
    /// <summary>An idAFEntity_Base (an actor too) with the key <c>gib</c> whose figure is active</summary>
    function IsActiveGibbingFigure(const AEntity: TObject): Boolean;
    /// <summary>An idMoveableItem with the key <c>gib</c></summary>
    function IsGibbingMoveableItem(const AEntity: TObject): Boolean;
    /// <summary><c>ProcessEvent( &amp;EV_Explode )</c>: nothing for an entity that does not answer it</summary>
    procedure Explode(const AEntity: TObject);
    /// <summary><c>ProcessEvent( &amp;EV_Gib, "damage_Gib" )</c>: nothing for an entity that does not answer it</summary>
    procedure Gib(const AEntity: TObject);
    /// <summary>Damage( pusher, pusher, vec3_origin, "damage_crush", 1.0f, joint )</summary>
    procedure Crush(const AEntity, APusher: TObject; const AClipModelId: Integer);
    /// <summary>idEntity::ApplyImpulse</summary>
    procedure ApplyImpulse(const AEntity, APusher: TObject; const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <summary>The delta view angles of the player (zero for the other actors)</summary>
    function GetDeltaViewAngles(const AEntity: TObject): TIdAngles;
    /// <summary>The delta view angles of the player (nothing for the other actors: only the original keeps them)</summary>
    procedure SetDeltaViewAngles(const AEntity: TObject; const AAngles: TIdAngles);
    /// <summary>gameLocal.clip.Translation with no pass entity</summary>
    procedure ClipTranslation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel;
      const AStart, AEnd: TIdVec3; const AAxis: TIdMat3; const AContentMask: Integer);
    /// <summary>gameLocal.clip.Rotation with no pass entity</summary>
    procedure ClipRotation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel; const AStart: TIdVec3;
      const ARotation: TIdRotation; const AAxis: TIdMat3; const AContentMask: Integer);
    /// <summary>gameLocal.Error</summary>
    procedure Error(const AText: AnsiString);
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Physics.Player, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Moveable,
  DelphiDoom.D3Game.StaticPushBody, DelphiDoom.D3Game.PlayerPushBody;

const
  SDamageCrush = 'damage_crush';
  // EV_Explode of Projectile.cpp, EV_Gib of AFEntity.cpp and its argument in Push.cpp
  SExplodeEvent = '<explode>';
  SGibEvent = 'gib';
  SDamageGib = 'damage_Gib';
  SGibKey = 'gib';
  // CLIPMODEL_ID_TO_JOINT_HANDLE( id ): INVALID_JOINT for an id of 0 or more
  INVALID_JOINT = -1;
  CRUSH_SCALE: Single = 1.0;
  SProjectileClass = 'idProjectile';
  SMoveableItemClass = 'idMoveableItem';

// IsType( idProjectile::Type ) by the name of the class: the projectiles and the moveable items of the port live with
// the actors and the items, which the push does not need to know
function IsOfClass(const AEntity: TObject; const AClassName: AnsiString): Boolean;
var
  LType: TD3TypeInfo;
begin
  LType := TD3Entity(AEntity).GetType;
  while Assigned(LType) do
  begin
    if LType.Name = AClassName then
      Exit(True);
    LType := LType.Super;
  end;
  Result := False;
end;

constructor TD3GamePushWorld.Create(const AGame: ID3EntityGame; const AWorld: ID3EntityWorld);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  FGame := AGame;
  FWorld := AWorld;
end;

function TD3GamePushWorld.EntitiesTouchingBounds(const ABounds: TGeoBounds): TArray<TObject>;
var
  LList: TList<TObject>;
begin
  LList := TList<TObject>.Create;
  try
    if Assigned(FGame.GetClip) then
      FGame.GetClip.EntitiesTouchingBounds(ABounds, -1, LList, D3_MAX_GENTITIES);
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

function TD3GamePushWorld.GetBody(const AEntity: TObject): ID3PushBody;
var
  LPhysics: ID3Physics;
  LObject: TObject;
begin
  LPhysics := TD3Entity(AEntity).GetPhysics;
  LObject := LPhysics as TObject;
  if (LObject is TD3PhysicsPlayer) and Assigned(FGame.GetClip) then
    Result := TD3PlayerPushBody.Create(TD3PhysicsPlayer(LObject), FGame.GetClip, AEntity)
  else if not Supports(LPhysics, ID3PushBody, Result) then
    Result := TD3StaticPushBody.Create(LPhysics);
end;

function TD3GamePushWorld.GetEntityNumber(const AEntity: TObject): Integer;
begin
  Result := TD3Entity(AEntity).EntityNumber;
end;

function TD3GamePushWorld.IsActor(const AEntity: TObject): Boolean;
begin
  Result := TD3Entity(AEntity).IsActor;
end;

function TD3GamePushWorld.IsNoclipPlayer(const AEntity: TObject): Boolean;
begin
  Result := False;
end;

function TD3GamePushWorld.IsMoveable(const AEntity: TObject): Boolean;
begin
  Result := AEntity is TD3Moveable;
end;

function TD3GamePushWorld.IsProjectile(const AEntity: TObject): Boolean;
begin
  Result := IsOfClass(AEntity, SProjectileClass);
end;

function TD3GamePushWorld.IsActiveGibbingFigure(const AEntity: TObject): Boolean;
begin
  // IsType( idAFEntity_Base::Type ) && spawnArgs.GetBool( "gib" ) && IsActiveAF(): the actors are figures too (only
  // an idAFEntity_Base answers IsActiveAF)
  Result := TD3Entity(AEntity).IsActiveAF and TD3Entity(AEntity).SpawnArgs.GetBool(SGibKey);
end;

function TD3GamePushWorld.IsGibbingMoveableItem(const AEntity: TObject): Boolean;
begin
  Result := IsOfClass(AEntity, SMoveableItemClass) and TD3Entity(AEntity).SpawnArgs.GetBool(SGibKey);
end;

// the event the class of the entity answers by that name (the handler of the most derived class, as the event map)
function FindEventByName(const AEntity: TObject; const AName: AnsiString): TDoomScriptEventDef;
var
  LType: TD3TypeInfo;
  LIndex: Integer;
  LBinding: TD3EventBinding;
begin
  LType := TD3Entity(AEntity).GetType;
  while Assigned(LType) do
  begin
    for LIndex := 0 to LType.EventBindingCount - 1 do
    begin
      LBinding := LType.EventBindingAt(LIndex);
      if Assigned(LBinding.Event) and (LBinding.Event.Name = AName) then
        Exit(LBinding.Event);
    end;
    LType := LType.Super;
  end;
  Result := nil;
end;

procedure TD3GamePushWorld.Explode(const AEntity: TObject);
var
  LEvent: TDoomScriptEventDef;
begin
  LEvent := FindEventByName(AEntity, SExplodeEvent);
  if Assigned(LEvent) then
    TD3Entity(AEntity).ProcessEvent(LEvent);
end;

procedure TD3GamePushWorld.Gib(const AEntity: TObject);
var
  LEvent: TDoomScriptEventDef;
  LArgs: TDoomScriptEventArgs;
begin
  LEvent := FindEventByName(AEntity, SGibEvent);
  if not Assigned(LEvent) then
    Exit;
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0].Kind := DS_EVENT_STRING;
  LArgs[0].StringValue := SDamageGib;
  TD3Entity(AEntity).ProcessEvent(LEvent, LArgs);
end;

procedure TD3GamePushWorld.Crush(const AEntity, APusher: TObject; const AClipModelId: Integer);
var
  LJoint: Integer;
  LZero: TIdVec3;
begin
  if AClipModelId >= 0 then
    LJoint := INVALID_JOINT
  else
    LJoint := -1 - AClipModelId;
  LZero.Zero;
  TD3Entity(AEntity).Damage(TD3Entity(APusher), TD3Entity(APusher), LZero, SDamageCrush, CRUSH_SCALE, LJoint);
end;

procedure TD3GamePushWorld.ApplyImpulse(const AEntity, APusher: TObject; const AId: Integer; const APoint,
  AImpulse: TIdVec3);
begin
  TD3Entity(AEntity).ApplyImpulse(AId, APoint, AImpulse);
end;

function TD3GamePushWorld.GetDeltaViewAngles(const AEntity: TObject): TIdAngles;
begin
  Result.Zero;
  if AEntity is TD3Player then
    Result := TD3Player(AEntity).View.Angles.DeltaViewAngles
  else if AEntity is TD3Entity then
    Result := TD3Entity(AEntity).GetDeltaViewAngles;
end;

procedure TD3GamePushWorld.SetDeltaViewAngles(const AEntity: TObject; const AAngles: TIdAngles);
begin
  // idActor::SetDeltaViewAngles: idAI::Think adds the yaw to current_yaw and ideal_yaw and clears it
  if AEntity is TD3Player then
    TD3Player(AEntity).View.Angles.SetDeltaViewAngles(AAngles)
  else if AEntity is TD3Entity then
    TD3Entity(AEntity).SetDeltaViewAngles(AAngles);
end;

procedure TD3GamePushWorld.ClipTranslation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel;
  const AStart, AEnd: TIdVec3; const AAxis: TIdMat3; const AContentMask: Integer);
begin
  FGame.GetClip.Translation(AResults, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), AModel.GetClipModel,
    TD3ClipConvert.ToGeo(AAxis), AContentMask, nil);
end;

procedure TD3GamePushWorld.ClipRotation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel;
  const AStart: TIdVec3; const ARotation: TIdRotation; const AAxis: TIdMat3; const AContentMask: Integer);
begin
  FGame.GetClip.Rotation(AResults, TD3ClipConvert.ToGeo(AStart), ARotation, AModel.GetClipModel,
    TD3ClipConvert.ToGeo(AAxis), AContentMask, nil);
end;

procedure TD3GamePushWorld.Error(const AText: AnsiString);
begin
  FWorld.Error(AText);
end;

end.
