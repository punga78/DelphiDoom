{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idMoveableItem                            }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idMoveableItem: Spawn, }
{  Think, Pickup, Event_DropToFloor, Event_Gib, Gib). Not ported: the smoke    }
{  trail and the smoke puff of the gib (no particles; the number it draws is   }
{  drawn), DropItem and DropItems (nothing drops items yet) and the snapshots  }
{  (Save and Restore: T33).                                                    }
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
unit DelphiDoom.D3Game.Item.Moveable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.CollisionModels.Intf, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.PhysicsRigidBody,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idMoveableItem: an item that is a rigid body (it falls, can be pushed) and is picked up through a small
  ///   trigger of its own that follows the body.
  /// </summary>
  TD3MoveableItem = class(TD3Item)
  strict private
    FGravity: ID3GravityCVar;
    FCollisionModels: ID3CollisionModels;
    // the rigid body; nil for a game with no clip or a model that cannot be loaded. The reference counts the object
    FBody: TD3PhysicsRigidBody;
    FBodyReference: IInterface;
    // the trigger of the pickup, owned: freed by the destructor
    FTrigger: TD3ClipModel;
    procedure SpawnMoveableItem;
    procedure SpawnTrigger;
    procedure SpawnBody;
    function GravityVector: TIdVec3;
    procedure RelinkTrigger;
    procedure EventGib;
  public
    /// <summary>A moveable item of the world. <c>AGravity</c> may be nil (the default gravity)</summary>
    constructor Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
      const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
    destructor Destroy; override;
    /// <summary>idMoveableItem::Spawn (the spawn of idItem runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   Adds the <c>EVENT</c> lines: <c>&lt;dropToFloor&gt;</c> (does nothing: the physics drops the item) and
    ///   <c>gib</c>
    /// </summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>
    ///   Declares <c>idMoveableItem</c> (superclass <c>idItem</c>) with its events; call it after
    ///   <c>TD3Item.Declare</c> and before <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal; const AGravity: ID3GravityCVar;
      const ACollisionModels: ID3CollisionModels); static;
    /// <summary>idMoveableItem::Think: the physics, and the trigger follows the body</summary>
    procedure Think; override;
    /// <summary>idMoveableItem::Pickup: once taken the trigger has no contents</summary>
    function Pickup(const APlayer: TD3Player): Boolean; override;
    /// <summary>The rigid body; nil if the entity has none</summary>
    property Body: TD3PhysicsRigidBody read FBody;
    /// <summary>The trigger of the pickup; nil if the game has no clip</summary>
    property Trigger: TD3ClipModel read FTrigger;
    /// <summary>
    ///   idMoveableItem::Save (T33): the rigid body (when the item has one) and the contents of the trigger, which is
    ///   linked again where the body is. The smoke and the gib are not ported.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idMoveableItem::Restore over the body and the trigger the spawn made</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.Geometry.Vec3, DelphiDoom.Collision.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Types;

const
  SMoveableItemClass = 'idMoveableItem';
  SItemClass = 'idItem';
  SDropToFloor = '<dropToFloor>';
  SGib = 'gib';
  // the smoke puff of idMoveableItem::Gib
  SSmokeGibKey = 'smoke_gib';
  SNoCollisionModel = 'idMoveableItem ''%s'': cannot load collision model %s' + #10;
  SNoSmoke = 'idMoveableItem ''%s'': the smoke trail ''%s'' is not ported';
  SSaveBody: AnsiString = 'idMoveableItem::Restore: the rigid body or the trigger differs from the save';

  D3_DEFAULT_GRAVITY: Single = 1066.0;
  D3_DEFAULT_TRIGGER_SIZE = '16.0';

constructor TD3MoveableItem.Create(const AGame: TD3GameLocal; const ARegistry: TDoomScriptEventRegistry;
  const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
begin
  inherited Create(AGame, AGame, ARegistry);
  FGravity := AGravity;
  FCollisionModels := ACollisionModels;
end;

destructor TD3MoveableItem.Destroy;
begin
  // the body goes with the reference, the trigger is the item's own
  FTrigger.Free;
  inherited Destroy;
end;

class procedure TD3MoveableItem.Declare(const AClasses: TD3ClassSystem; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal; const AGravity: ID3GravityCVar; const ACollisionModels: ID3CollisionModels);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
  LGravity: ID3GravityCVar;
  LCollisionModels: ID3CollisionModels;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  LGravity := AGravity;
  LCollisionModels := ACollisionModels;
  DeclareEvents(AClasses.Declare(SMoveableItemClass, SItemClass,
    function: TD3Class
    begin
      Result := TD3MoveableItem.Create(LGame, LRegistry, LGravity, LCollisionModels);
    end, TD3MoveableItem.SpawnClass), ARegistry);
end;

class procedure TD3MoveableItem.DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define(SDropToFloor),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // the physics will drop the moveable to the floor
    end);
  AType.AddEvent(ARegistry.Define(SGib, 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoveableItem(ATarget).EventGib;
    end);
end;

class procedure TD3MoveableItem.SpawnClass(const AInstance: TD3Class);
begin
  TD3MoveableItem(AInstance).SpawnMoveableItem;
end;

function TD3MoveableItem.GravityVector: TIdVec3;
var
  LGravity: Single;
begin
  LGravity := D3_DEFAULT_GRAVITY;
  if Assigned(FGravity) then
    LGravity := FGravity.GetGravity;
  Result := TIdVec3.Create(0, 0, -LGravity);
end;

procedure TD3MoveableItem.SpawnMoveableItem;
var
  LSmokeName: AnsiString;
begin
  SpawnTrigger;
  SpawnBody;

  LSmokeName := SpawnArgs.GetString('smoke_trail', '');
  if (LSmokeName <> '') and Assigned(Game) then
    Game.Warning(AnsiString(Format(SNoSmoke, [string(GetName), string(LSmokeName)])));
end;

procedure TD3MoveableItem.SpawnTrigger;
var
  LClip: TD3Clip;
  LSize: Single;
  LBounds: TGeoBounds;
  LTraceModel: TTraceModel;
  LAxisIndex: Integer;
begin
  LClip := nil;
  if Assigned(Game) then
    LClip := Game.GetClip;
  if not Assigned(LClip) then
    Exit;

  // create a trigger for item pickup
  LSize := SpawnArgs.GetFloat('triggersize', D3_DEFAULT_TRIGGER_SIZE);
  for LAxisIndex := 0 to 2 do
  begin
    LBounds.Mins[LAxisIndex] := -LSize;
    LBounds.Maxs[LAxisIndex] := LSize;
  end;
  LTraceModel := TTraceModel.CreateBox(LBounds);
  try
    FTrigger := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  LClip.Link(FTrigger, Self, 0, TD3ClipConvert.ToGeo(GetPhysics.GetOrigin),
    TD3ClipConvert.ToGeo(GetPhysics.GetAxis));
  FTrigger.Contents := CONTENTS_TRIGGER;
end;

procedure TD3MoveableItem.SpawnBody;
var
  LClip: TD3Clip;
  LClipModelName: AnsiString;
  LTraceModel: TTraceModel;
  LModel: TD3ClipModel;
  LHandle: Integer;
  LDensity, LFriction, LBouncyness: Single;
  LOrigin: TIdVec3;
begin
  LClip := nil;
  if Assigned(Game) then
    LClip := Game.GetClip;
  if (not Assigned(LClip)) or (not Assigned(FCollisionModels)) then
    Exit;

  // check if a clip model is set, else use the visual model
  LClipModelName := SpawnArgs.GetString('clipmodel', '');
  if LClipModelName = '' then
    LClipModelName := SpawnArgs.GetString('model');

  // load the trace model
  LTraceModel := TTraceModel.Create;
  try
    LHandle := FCollisionModels.LoadModel(LClipModelName);
    if (LHandle = 0) or (not LClip.Manager.TrmFromModel(LHandle, LTraceModel)) then
    begin
      // the original stops the game here
      Game.Warning(AnsiString(Format(SNoCollisionModel, [string(GetName), string(LClipModelName)])));
      Exit;
    end;

    // if the model should be shrunk
    if SpawnArgs.GetBool('clipshrink') then
      LTraceModel.Shrink(CM_CLIP_EPSILON);
    LModel := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;

  // get rigid body properties
  LDensity := EnsureRange(SpawnArgs.GetFloat('density', '0.5'), 0.001, 1000.0);
  LFriction := EnsureRange(SpawnArgs.GetFloat('friction', '0.05'), 0.0, 1.0);
  LBouncyness := EnsureRange(SpawnArgs.GetFloat('bouncyness', '0.6'), 0.0, 1.0);

  // setup the physics: the origin and axis of the default physics, before it loses its clip model
  LOrigin := GetPhysics.GetOrigin;
  FBody := TD3PhysicsRigidBody.Create(CreatePhysicsHost, Game, LClip, Self);
  FBodyReference := FBody;
  FBody.SetBody(LModel, LDensity);
  FBody.SetOrigin(LOrigin);
  FBody.SetAxis(GetPhysics.GetAxis);
  FBody.SetBouncyness(LBouncyness);
  FBody.SetFriction(0.6, 0.6, LFriction);
  FBody.SetGravity(GravityVector);
  FBody.SetContents(CONTENTS_RENDERMODEL);
  FBody.SetClipMask(CONTENTS_SOLID or CONTENTS_MOVEABLECLIP);
  SetPhysics(FBody);
end;

procedure TD3MoveableItem.RelinkTrigger;
begin
  if (not Assigned(FTrigger)) or (not Assigned(Game)) or (not Assigned(Game.GetClip)) then
    Exit;
  Game.GetClip.Link(FTrigger, Self, 0, TD3ClipConvert.ToGeo(GetPhysics.GetOrigin),
    TD3ClipConvert.ToGeo(TIdMat3.Identity));
end;

procedure TD3MoveableItem.Think;
begin
  RunPhysics;

  // update trigger position
  if (ThinkFlags and D3_TH_PHYSICS) <> 0 then
    RelinkTrigger;

  // Present is not ported for entities that are not animated
end;

function TD3MoveableItem.Pickup(const APlayer: TD3Player): Boolean;
begin
  Result := inherited Pickup(APlayer);
  if Result and Assigned(FTrigger) then
    FTrigger.Contents := 0;
end;

procedure TD3MoveableItem.EventGib;
begin
  if not Assigned(Game) then
    Exit;
  // the smoke puff is not emitted; the number of EmitSmoke is drawn all the same (part of the sequence of the game)
  if Length(SpawnArgs.GetString(SSmokeGibKey)) > 0 then
    Game.CRandomFloat;
  // remove the entity
  PostEventMS(Game.GetEvents.Remove, 0);
end;

class procedure TD3MoveableItem.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LItem: TD3MoveableItem;
begin
  LItem := TD3MoveableItem(AInstance);
  ASave.WriteBool(Assigned(LItem.FBody));
  if Assigned(LItem.FBody) then
    LItem.FBody.SaveTo(ASave);
  ASave.WriteBool(Assigned(LItem.FTrigger));
  if Assigned(LItem.FTrigger) then
  begin
    ASave.WriteInt(LItem.FTrigger.Contents);
    ASave.WriteBool(LItem.FTrigger.IsEnabled);
  end;
end;

class procedure TD3MoveableItem.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LItem: TD3MoveableItem;
begin
  LItem := TD3MoveableItem(AInstance);
  if ARestore.ReadBool <> Assigned(LItem.FBody) then
    ARestore.Error(SSaveBody);
  if Assigned(LItem.FBody) then
    LItem.FBody.RestoreFrom(ARestore);
  if ARestore.ReadBool <> Assigned(LItem.FTrigger) then
    ARestore.Error(SSaveBody);
  if not Assigned(LItem.FTrigger) then
    Exit;
  LItem.FTrigger.Contents := ARestore.ReadInt;
  if ARestore.ReadBool then
    LItem.FTrigger.Enable
  else
    LItem.FTrigger.Disable;
  LItem.RelinkTrigger;
end;

end.
