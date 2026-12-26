{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idItem                                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Item.h, Item.cpp (idItem: Spawn, Think,  }
{  GetAttributes, GiveToPlayer, Pickup, the events, Save and Restore). The     }
{  highlight shell, the fx, the multiplayer rules, the snapshots and the       }
{  subclasses of idItem are not ported.                                        }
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
unit DelphiDoom.D3Game.Item;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.Collision.Types, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idItem: what a player picks up by touching it (or by being its activator). It may spin and bob, fall to the
  ///   floor, start hidden, wait to be triggered and come back after <c>respawn</c> seconds.
  /// </summary>
  TD3Item = class(TD3Entity)
  strict private
    FOrgOrigin: TIdVec3;
    FSpin: Boolean;
    FCanPickUp: Boolean;
    // renderEntity.bounds of the original: with no renderer, the bounds of the collision shape of the spawn
    FDropBounds: TGeoBounds;
    FDropToFloorEvent: TDoomScriptEventDef;
    FRespawnEvent: TDoomScriptEventDef;
    FRespawnFxEvent: TDoomScriptEventDef;
    procedure SpawnItem;
    procedure SpawnTriggerSize(const ASize: Single);
    procedure PostOwnerTouch(const AOwnerName: AnsiString);
    procedure ScheduleAfterPickup;
    procedure EventDropToFloor;
    procedure EventTouch(const AOther: TD3Entity);
    procedure EventTrigger(const AActivator: TD3Entity);
    procedure EventRespawn;
  public
    /// <summary>An item of the world, that can be picked up</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const ARegistry: TDoomScriptEventRegistry);
    /// <summary>idItem::Spawn (the spawn of idEntity runs first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   The <c>EVENT</c> lines: <c>&lt;dropToFloor&gt;</c>, <c>&lt;touch&gt;</c>, <c>activate</c>, <c>respawn</c> and
    ///   <c>&lt;respawnFx&gt;</c>
    /// </summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>
    ///   Declares <c>idItem</c> (superclass <c>idEntity</c>) with its events. It is not in <c>TD3WorldClasses</c>, so
    ///   that the numbers of the types of the golden files stay: call it before <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>idItem::Think: only the spin and the bob (an item does not run the physics)</summary>
    procedure Think; override;
    /// <summary>
    ///   idItem::GetAttributes: the keys that begin with <c>inv_</c> (case sensitive), without the prefix
    /// </summary>
    procedure GetAttributes(const AAttributes: TIdDict);
    /// <summary>
    ///   idItem::GiveToPlayer: the whole dictionary goes to the inventory with <c>inv_carry</c>, otherwise the
    ///   player takes the <c>inv_</c> attributes. False for a nil player or one that takes nothing.
    /// </summary>
    function GiveToPlayer(const APlayer: TD3Player): Boolean; virtual;
    /// <summary>idItem::Pickup: gives the item, activates the targets, hides it and schedules what comes next</summary>
    function Pickup(const APlayer: TD3Player): Boolean; virtual;
    /// <summary>Where the item was at the spawn: it bobs above it and comes back to it</summary>
    property OrgOrigin: TIdVec3 read FOrgOrigin;
    /// <summary>The <c>spin</c> key</summary>
    property Spin: Boolean read FSpin;
    /// <summary>False with <c>no_touch</c>, or with <c>triggerFirst</c> until it is triggered</summary>
    property CanPickUp: Boolean read FCanPickUp;
    /// <summary>
    ///   idItem::Save (T33): orgOrigin, spin, canPickUp and the bounds the item drops with (renderEntity.bounds of the
    ///   original). pulse, the shell and lastCycle are not members of the port.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idItem::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   True: an item given (Cmd_Give_f) or dropped is made by its spawn only, and what happens after it (the touch
    ///   of the owner, the pickup, the drop) is in the save of the entity and of its classes
    /// </summary>
    function RespawnsForRestore: Boolean; override;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.Geometry.TraceModel, DelphiDoom.Geometry.Vec3,
  DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Types;

const
  D3_ITEM_CLASS_NAME = 'idItem';
  D3_INVENTORY_PREFIX: AnsiString = 'inv_';
  D3_SPIN_MASK = 4095;
  D3_SPIN_DEGREES: Single = 360.0;
  D3_SPIN_DIVISOR: Single = -4096.0;
  D3_BOB_SPEED: Single = 0.005;
  D3_BOB_SPEED_PER_ENTITY: Single = 0.00001;
  D3_BOB_TIME_OFFSET = 2000;
  D3_BOB_HEIGHT: Single = 4.0;
  D3_DROP_DISTANCE = 64;
  D3_REMOVE_DELAY_MSEC = 5000;
  D3_RESPAWN_FX_ADVANCE: Single = 0.5;

  SOwnerNotFound = 'Item couldn''t find owner ''%s''';

constructor TD3Item.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const ARegistry: TDoomScriptEventRegistry);
begin
  inherited Create(AWorld, AEventCanceller);
  FOrgOrigin.Zero;
  FCanPickUp := True;
  FDropToFloorEvent := ARegistry.Define('<dropToFloor>');
  FRespawnEvent := ARegistry.Define('respawn');
  FRespawnFxEvent := ARegistry.Define('<respawnFx>');
end;

class procedure TD3Item.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LRegistry: TDoomScriptEventRegistry;
begin
  LGame := AGame;
  LRegistry := ARegistry;
  DeclareEvents(AClasses.Declare(D3_ITEM_CLASS_NAME, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Item.Create(LGame, LGame, LRegistry);
    end, TD3Item.SpawnClass), AEvents, ARegistry);
end;

class procedure TD3Item.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define('<dropToFloor>'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Item(ATarget).EventDropToFloor;
    end);
  AType.AddEvent(AEvents.Touch,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Item(ATarget).EventTouch(TD3Item(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Item(ATarget).EventTrigger(TD3Item(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(ARegistry.Define('respawn'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Item(ATarget).EventRespawn;
    end);
  // idEntityFx::StartFx is not ported: the event is answered and does nothing
  AType.AddEvent(ARegistry.Define('<respawnFx>'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
    end);
end;

class procedure TD3Item.SpawnClass(const AInstance: TD3Class);
begin
  TD3Item(AInstance).SpawnItem;
end;

procedure TD3Item.SpawnItem;
var
  LModel: TD3ClipModel;
  LOwnerName: AnsiString;
  LTriggerSize: Single;
begin
  if SpawnArgs.GetBool('dropToFloor') then
    PostEventMS(FDropToFloorEvent, 0);

  FDropBounds := Default(TGeoBounds);
  LModel := GetPhysics.GetClipModel;
  if Assigned(LModel) then
    FDropBounds := LModel.Bounds;

  if SpawnArgs.GetFloat('triggersize', '0', LTriggerSize) then
    SpawnTriggerSize(LTriggerSize);

  if SpawnArgs.GetBool('start_off') then
  begin
    GetPhysics.SetContents(0);
    Hide;
  end
  else
    GetPhysics.SetContents(CONTENTS_TRIGGER);

  LOwnerName := SpawnArgs.GetString('owner');
  if LOwnerName <> '' then
    PostOwnerTouch(LOwnerName);

  if SpawnArgs.GetBool('spin') then
  begin
    FSpin := True;
    BecomeActive(D3_TH_THINK);
  end;

  FOrgOrigin := GetPhysics.GetOrigin;

  FCanPickUp := not (SpawnArgs.GetBool('triggerFirst') or SpawnArgs.GetBool('no_touch'));
end;

procedure TD3Item.SpawnTriggerSize(const ASize: Single);
var
  LClip: TD3Clip;
  LModel: TD3ClipModel;
  LBounds: TGeoBounds;
  LTraceModel: TTraceModel;
  LAxisIndex: Integer;
begin
  LClip := nil;
  if Assigned(Game) then
    LClip := Game.GetClip;
  if not Assigned(LClip) then
    Exit;

  for LAxisIndex := 0 to 2 do
  begin
    LBounds.Mins[LAxisIndex] := -ASize;
    LBounds.Maxs[LAxisIndex] := ASize;
  end;

  LTraceModel := TTraceModel.CreateBox(LBounds);
  try
    // the original loads the shape in the clip model it has; an item with none would change the default one of the
    // clip: here it gets its own
    LModel := GetPhysics.GetClipModel;
    if Assigned(LModel) then
      LModel.LoadModel(LTraceModel)
    else
      LModel := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  // links it again (and keeps it, if it is the same)
  GetPhysics.SetClipModel(LModel);
end;

procedure TD3Item.PostOwnerTouch(const AOwnerName: AnsiString);
var
  LOwner: TD3Entity;
  LNoTrace: TDoomScriptEventArg;
begin
  LOwner := nil;
  if Assigned(Game) then
    LOwner := Game.FindEntity(AOwnerName);
  if not Assigned(LOwner) then
    World.Error(AnsiString(Format(SOwnerNotFound, [string(AOwnerName)])));

  // the NULL trace of the original
  LNoTrace := Default(TDoomScriptEventArg);
  LNoTrace.Kind := DS_EVENT_INTEGER;
  PostEventMS(Game.GetEvents.Touch, 0, [EntityArg(LOwner), LNoTrace]);
end;

procedure TD3Item.Think;
var
  LAngles: TIdAngles;
  LOrigin: TIdVec3;
  LTime: Integer;
  LEntityStep: Single;
  LScale: Single;
  LPhase: Single;
  LCosine: Single;
  LHeight: Single;
begin
  // idEntity::Think is not called: the original runs no physics for an item
  if ((ThinkFlags and D3_TH_THINK) = 0) or (not FSpin) or (not Assigned(Game)) then
    Exit;

  LTime := Game.GetTime;

  LAngles.Zero;
  LAngles.Yaw := (LTime and D3_SPIN_MASK) * D3_SPIN_DEGREES / D3_SPIN_DIVISOR;
  SetAngles(LAngles);

  LEntityStep := EntityNumber * D3_BOB_SPEED_PER_ENTITY;
  LScale := D3_BOB_SPEED + LEntityStep;
  LPhase := (LTime + D3_BOB_TIME_OFFSET) * LScale;
  LCosine := Cos(LPhase);
  LHeight := D3_BOB_HEIGHT + LCosine * D3_BOB_HEIGHT;

  LOrigin := FOrgOrigin;
  LOrigin.Z := LOrigin.Z + LHeight;
  SetOrigin(LOrigin);
end;

procedure TD3Item.GetAttributes(const AAttributes: TIdDict);
var
  LKeyValue: TIdKeyValue;
  LIndex: Integer;
  LPrefixLength: Integer;
begin
  LPrefixLength := Length(D3_INVENTORY_PREFIX);
  for LIndex := 0 to SpawnArgs.GetNumKeyVals - 1 do
    if SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) and
      (Copy(LKeyValue.Key, 1, LPrefixLength) = D3_INVENTORY_PREFIX) then
      AAttributes.SetValue(Copy(LKeyValue.Key, LPrefixLength + 1, MaxInt), LKeyValue.Value);
end;

function TD3Item.GiveToPlayer(const APlayer: TD3Player): Boolean;
var
  LAttributes: TIdDict;
begin
  if not Assigned(APlayer) then
    Exit(False);

  if SpawnArgs.GetBool('inv_carry') then
    Exit(APlayer.GiveInventoryItem(SpawnArgs));

  LAttributes := TIdDict.Create;
  try
    GetAttributes(LAttributes);
    Result := APlayer.GiveItem(LAttributes, SpawnArgs);
  finally
    LAttributes.Free;
  end;
end;

function TD3Item.Pickup(const APlayer: TD3Player): Boolean;
begin
  if not GiveToPlayer(APlayer) then
    Exit(False);

  // play pickup sound
  EmitSound('snd_acquire', D3_SND_CHANNEL_ITEM);

  // trigger our targets
  ActivateTargets(APlayer);

  // clear our contents so the object isn't picked up twice
  GetPhysics.SetContents(0);

  // hide the model
  Hide;

  ScheduleAfterPickup;

  BecomeInactive(D3_TH_THINK);
  Result := True;
end;

procedure TD3Item.ScheduleAfterPickup;
var
  LRespawn: Single;
  LNoRespawn: Boolean;
begin
  LRespawn := SpawnArgs.GetFloat('respawn');
  LNoRespawn := SpawnArgs.GetBool('no_respawn');

  if (LRespawn <> 0) and (not SpawnArgs.GetBool('dropped')) and (not LNoRespawn) then
  begin
    if SpawnArgs.GetString('fxRespawn') <> '' then
      PostEventSec(FRespawnFxEvent, LRespawn - D3_RESPAWN_FX_ADVANCE);
    PostEventSec(FRespawnEvent, LRespawn);
  end
  else if (not SpawnArgs.GetBool('inv_objective')) and (not LNoRespawn) then
  begin
    // give some time for the pickup sound to play
    if (not SpawnArgs.GetBool('inv_carry')) and Assigned(Game) then
      PostEventMS(Game.GetEvents.Remove, D3_REMOVE_DELAY_MSEC);
  end;
end;

procedure TD3Item.EventDropToFloor;
var
  LClip: TD3Clip;
  LTrace: TCollisionTrace;
  LStart: TIdVec3;
  LEnd: TIdVec3;
  LMaster: TD3Entity;
begin
  // don't drop the floor if bound to another entity
  LMaster := GetBindMaster;
  if Assigned(LMaster) and (LMaster <> Self) then
    Exit;

  LClip := nil;
  if Assigned(Game) then
    LClip := Game.GetClip;
  if not Assigned(LClip) then
    Exit;

  LStart := RenderOrigin;
  LEnd := LStart;
  LEnd.Z := LEnd.Z - D3_DROP_DISTANCE;

  // an item with no shape is a point (a degenerate box is not traced)
  if FDropBounds.Maxs[0] > FDropBounds.Mins[0] then
    LClip.TraceBounds(LTrace, TD3ClipConvert.ToGeo(LStart), TD3ClipConvert.ToGeo(LEnd), FDropBounds,
      CONTENTS_SOLID or CONTENTS_CORPSE, Self)
  else
    LClip.TracePoint(LTrace, TD3ClipConvert.ToGeo(LStart), TD3ClipConvert.ToGeo(LEnd),
      CONTENTS_SOLID or CONTENTS_CORPSE, Self);
  SetOrigin(TD3ClipConvert.ToId(LTrace.EndPos));
end;

procedure TD3Item.EventTouch(const AOther: TD3Entity);
begin
  if not (AOther is TD3Player) then
    Exit;

  if not FCanPickUp then
    Exit;

  Pickup(TD3Player(AOther));
end;

procedure TD3Item.EventTrigger(const AActivator: TD3Entity);
begin
  if (not FCanPickUp) and SpawnArgs.GetBool('triggerFirst') then
  begin
    FCanPickUp := True;
    Exit;
  end;

  if AActivator is TD3Player then
    Pickup(TD3Player(AActivator));
end;

procedure TD3Item.EventRespawn;
begin
  BecomeActive(D3_TH_THINK);
  Show;
  GetPhysics.SetContents(CONTENTS_TRIGGER);
  SetOrigin(FOrgOrigin);
  EmitSound('snd_respawn', D3_SND_CHANNEL_ITEM);
  // don't double respawn
  CancelEvent(FRespawnEvent);
end;

class procedure TD3Item.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LItem: TD3Item;
begin
  LItem := TD3Item(AInstance);
  ASave.WriteVec3(LItem.FOrgOrigin);
  ASave.WriteBool(LItem.FSpin);
  ASave.WriteBool(LItem.FCanPickUp);
  ASave.WriteBounds(LItem.FDropBounds);
end;

class procedure TD3Item.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LItem: TD3Item;
begin
  LItem := TD3Item(AInstance);
  LItem.FOrgOrigin := ARestore.ReadVec3;
  LItem.FSpin := ARestore.ReadBool;
  LItem.FCanPickUp := ARestore.ReadBool;
  LItem.FDropBounds := ARestore.ReadBounds;
end;

function TD3Item.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

end.
