{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idDoor                                    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idDoor, the class of }
{  func_door). The sounds are state only (no audio). The team hide and show,   }
{  the companion doors and the AAS area state (SetAASAreaState) are ported:    }
{  a door opens by <c>activate</c>, <c>open</c> or a trigger that targets it.  }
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
unit DelphiDoom.D3Game.Door;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.MoverBinary, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idDoor: a binary mover that opens by <c>lip</c> units short of its own size along <c>movedir</c> (or
  ///   <c>angle</c>), in <c>time</c> seconds or at <c>speed</c>. It can start open, be locked, wait <c>wait</c> seconds
  ///   (3 by default) before it closes, and fires the entities named by <c>triggerOpened</c> and
  ///   <c>triggerClosed</c> when it gets there.
  /// </summary>
  TD3Door = class(TD3MoverBinary)
  strict private
    FTriggerSize: Single;
    FCrusher: Boolean;
    FNoTouch: Boolean;
    FBuddy: AnsiString;
    FSyncLock: AnsiString;
    FRequires: AnsiString;
    FRemoveItem: Integer;
    FTrigger: TD3ClipModel;
    FNormalAxisIndex: Integer;
    FSoundTrigger: TD3ClipModel;
    FNextSoundTriggerTime: Integer;
    FDamage: Single;
    // companionDoor: a reference that does not keep the door (the original keeps a pointer)
    FCompanion: TD3EntityPtr;
    FAasAreaClosed: Boolean;
    procedure EventSpawnSoundTrigger;
    procedure EventTeamBlocked(const ABlockedEntity, ABlockingEntity: TD3Entity);
    procedure EventPartBlocked(const ABlockingEntity: TD3Entity);
    function CreateTriggerClip(const ABounds: TGeoBounds; const AId: Integer): TD3ClipModel;
    function CreateTriggerClipAt(const ABounds: TGeoBounds; const AId: Integer;
      const AOrigin: TGeoVec3): TD3ClipModel;
    class procedure SaveTrigger(const ATrigger: TD3ClipModel; const ASave: ID3SaveGame); static;
    function RestoreTrigger(const AId: Integer; const ARestore: ID3RestoreGame): TD3ClipModel;
    function HasLockedSound: Boolean;
    procedure CalcTriggerBounds(const ASize: Single; out ABounds: TGeoBounds);
    procedure EventTouch(const AOther: TD3Entity);
    procedure Use(const AOther, AActivator: TD3Entity);
    procedure EventActivate(const AActivator: TD3Entity);
    procedure EventStartOpen;
    procedure EventSpawnDoorTrigger;
    procedure NotifyEntities(const APrefix: AnsiString);
    function TeamMaster: TD3MoverBinary;
    procedure HideOnlyThis;
    procedure ShowOnlyThis;
    procedure SetAasAreaState(const AClosed: Boolean);
  protected
    procedure EventReachedBinaryMover; override;
    /// <summary>idDoor::Event_OpenPortal: the doors of the chain from this one open their portal and their AAS areas</summary>
    procedure OpenPortal; override;
    /// <summary>
    ///   idDoor::Event_ClosePortal: the visible doors of the chain from this one close their portal; their AAS areas
    ///   close if this door is locked or not touchable
    /// </summary>
    procedure ClosePortal; override;
  public
    destructor Destroy; override;
    /// <summary>idDoor::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines of idDoor</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idDoor::Open</summary>
    procedure Open;
    /// <summary>idDoor::Close</summary>
    procedure Close;
    /// <summary>idDoor::Lock: every door of the team gets the lock; a lock closes the door</summary>
    procedure Lock(const AValue: Integer);
    /// <summary>idDoor::IsLocked: the <c>locked</c> key</summary>
    function IsLocked: Integer;
    /// <summary>idDoor::IsOpen: anything but resting at pos1</summary>
    function IsOpen: Boolean;
    /// <summary>idDoor::IsNoTouch: the <c>no_touch</c> flag of the spawn</summary>
    function IsNoTouch: Boolean;
    /// <summary>
    ///   idDoor::SetCompanion: the door that is told when this one is blocked (the inner door of an elevator for the
    ///   doors of its floors); nil for none
    /// </summary>
    procedure SetCompanion(const ADoor: TD3Door);
    /// <summary>The companion door, nil if none or if it left the game</summary>
    function GetCompanion: TD3Door;
    /// <summary>
    ///   idDoor::Hide: the master hides the whole team; every door of the team hides its companion (unless it is of
    ///   the same team), disables its triggers, opens its area portal; every part loses its clip model
    /// </summary>
    procedure Hide; override;
    /// <summary>
    ///   idDoor::Show: as <c>Hide</c>, the other way; the area portal closes again only for a door at pos1
    /// </summary>
    procedure Show; override;
    /// <summary>The clip model of the trigger of the door (<c>Event_SpawnDoorTrigger</c>), nil before it exists or without a clip</summary>
    property Trigger: TD3ClipModel read FTrigger;
    /// <summary>The trigger of the sound of a locked door (<c>snd_locked</c>), nil before it exists or without a clip</summary>
    property SoundTrigger: TD3ClipModel read FSoundTrigger;
    /// <summary>The axis the trigger was expanded along (the thinnest of the team's bounds)</summary>
    property NormalAxisIndex: Integer read FNormalAxisIndex;
    /// <summary>aas_area_closed: the last state given to the AAS areas of the door</summary>
    property AasAreaClosed: Boolean read FAasAreaClosed;
    /// <summary>
    ///   idDoor::Save (T33): triggersize, crusher, noTouch, buddy, the time of the next locked sound, requires,
    ///   removeItem, syncLock, normalAxisIndex and the two triggers (whether they exist, their box, where they are
    ///   linked and their contents: WriteClipModel), the companion door and aas_area_closed. The local trigger
    ///   transform is not a member of the port; damage is written too (the port keeps it in the door).
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idDoor::Restore: a trigger of the save is made again where it was (the event that made it has already run in
    ///   the saved game), one the save does not have is freed; the AAS areas take the saved state again, on the
    ///   bounds of the physics restored before
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.MathCore.Float.Angles, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Player, DelphiDoom.Decl.Sound.Types, DelphiDoom.D3Game.Portals.Intf,
  DelphiDoom.MapFile.Aas.Types;

const
  // the damage of idDoor::Event_PartBlocked to what blocks the door, on no joint
  SDamageMoverCrush = 'damage_moverCrush';
  INVALID_JOINT = -1;
  // the ids of the clip models of the two triggers of a door
  DOOR_TRIGGER_ID = 255;
  SOUND_TRIGGER_ID = 254;
  // a locked door sounds again after this time
  LOCKED_SOUND_DELAY = 10000;

function IntArg(const AValue: Integer): TDoomScriptEventArg;
begin
  Result := Default(TDoomScriptEventArg);
  Result.Kind := DS_EVENT_INTEGER;
  Result.IntValue := AValue;
end;

class procedure TD3Door.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3Door;
  LPortals: ID3GamePortals;
  LMovedir: TIdVec3;
  LAbsMovedir: TIdVec3;
  LSize: TIdVec3;
  LDir: Single;
  LLip: Single;
  LSpeed: Single;
  LTime: Single;
  LDistance: Single;
  LWait: Single;
  LDamage: Single;
  LStartOpen: Boolean;
  LPos1: TIdVec3;
  LPos2: TIdVec3;
  LLocked: Integer;
  LZeroAngles: TIdAngles;
begin
  LSelf := TD3Door(AInstance);

  // get the direction to move
  if not LSelf.SpawnArgs.GetFloat('movedir', '0', LDir) then
  begin
    // no movedir, so angle defines movement direction and not orientation, a la oldschool Quake
    LZeroAngles.Zero;
    LSelf.SetAngles(LZeroAngles);
    LSelf.SpawnArgs.GetFloat('angle', '0', LDir);
  end;
  LMovedir := GetMovedir(LDir);

  // default speed of 400
  LSelf.SpawnArgs.GetFloat('speed', '400', LSpeed);
  // default wait of 2 seconds
  LSelf.SpawnArgs.GetFloat('wait', '3', LWait);
  LSelf.Wait := LWait;
  // default lip of 8 units
  LSelf.SpawnArgs.GetFloat('lip', '8', LLip);
  // by default no damage
  LSelf.SpawnArgs.GetFloat('damage', '0', LDamage);
  LSelf.FDamage := LDamage;
  // trigger size
  LSelf.SpawnArgs.GetFloat('triggersize', '120', LSelf.FTriggerSize);
  LSelf.SpawnArgs.GetBool('crusher', '0', LSelf.FCrusher);
  LSelf.SpawnArgs.GetBool('start_open', '0', LStartOpen);
  LSelf.SpawnArgs.GetBool('no_touch', '0', LSelf.FNoTouch);
  // ever separate piece of a door is considered solid when other team mates push entities
  LSelf.SolidForTeam := True;
  // expects syncLock to be a door that must be closed before this door will open
  LSelf.SpawnArgs.GetString('syncLock', '', LSelf.FSyncLock);
  LSelf.SpawnArgs.GetString('buddy', '', LSelf.FBuddy);
  LSelf.SpawnArgs.GetString('requires', '', LSelf.FRequires);
  LSelf.SpawnArgs.GetInt('removeItem', '0', LSelf.FRemoveItem);

  // first position at start
  LPos1 := LSelf.GetPhysics.GetOrigin;

  // calculate second position
  LAbsMovedir.SetValues(Abs(LMovedir.X), Abs(LMovedir.Y), Abs(LMovedir.Z));
  LSize := LSelf.GetPhysics.GetAbsBoundsMax - LSelf.GetPhysics.GetAbsBoundsMin;
  LDistance := (LAbsMovedir * LSize) - LLip;
  LPos2 := LPos1 + LMovedir * LDistance;

  // if "start_open", reverse position 1 and 2
  if LStartOpen then
    // post it after EV_SpawnBind
    LSelf.PostEventMS(LSelf.Game.GetEvents.StartOpen, 1);

  if LSelf.SpawnArgs.GetFloat('time', '1', LTime) then
    LSelf.InitTime(LPos1, LPos2, LTime, 0, 0)
  else
    LSelf.InitSpeed(LPos1, LPos2, LSpeed, 0, 0);

  if LSelf.MoveMaster = LSelf then
  begin
    if LSelf.FNoTouch or (LSelf.Health <> 0) then
    begin
      // non touch/shoot doors
      LSelf.PostEventMS(LSelf.Game.GetEvents.MatchTeam, 0, [IntArg(Ord(LSelf.MoverState)),
        IntArg(LSelf.Game.GetTime)]);
      if (LSelf.IsLocked <> 0) and LSelf.HasLockedSound then
        LSelf.PostEventMS(LSelf.Game.GetEvents.SpawnSoundTrigger, 0);
    end
    else
      // spawn trigger
      LSelf.PostEventMS(LSelf.Game.GetEvents.SpawnDoorTrigger, 0);
  end;

  // see if we are on an areaportal
  LPortals := LSelf.GamePortals;
  if Assigned(LPortals) then
    LSelf.AreaPortal := LPortals.FindPortal(LSelf.GetPhysics.GetAbsBoundsMin, LSelf.GetPhysics.GetAbsBoundsMax);
  if not LStartOpen then
    // start closed
    LSelf.ClosePortal;

  LLocked := LSelf.SpawnArgs.GetInt('locked');
  if LLocked <> 0 then
    // make sure all members of the team get locked
    LSelf.PostEventMS(LSelf.Game.GetEvents.DoorLock, 0, [IntArg(LLocked)]);

  if LSelf.SpawnArgs.GetBool('continuous') then
    LSelf.PostEventSec(LSelf.Game.GetEvents.Activate, LSelf.SpawnArgs.GetFloat('delay'), [EntityArg(LSelf)]);

  // sounds have a habit of stuttering when portals close, so make them unoccluded
  LSelf.AddSoundFlags(SSF_NO_OCCLUSION);

  LSelf.Enabled := True;
end;

procedure TD3Door.EventTeamBlocked(const ABlockedEntity, ABlockingEntity: TD3Entity);
var
  LCompanion: TD3Door;
  LArgs: TDoomScriptEventArgs;
begin
  // idDoor::Event_TeamBlocked
  SetBlocked(True);
  // crushers don't reverse
  if FCrusher then
    Exit;
  // reverse direction
  UseBinaryMover(MoveMaster.GetActivator);

  LCompanion := GetCompanion;
  if Assigned(LCompanion) then
  begin
    LArgs := Default(TDoomScriptEventArgs);
    LArgs[0] := EntityArg(ABlockedEntity);
    LArgs[1] := EntityArg(ABlockingEntity);
    LCompanion.ProcessEvent(Game.GetEvents.TeamBlocked, LArgs);
  end;
end;

procedure TD3Door.SetCompanion(const ADoor: TD3Door);
begin
  FCompanion := TD3EntityPtr.Make(Game, ADoor);
end;

function TD3Door.GetCompanion: TD3Door;
var
  LEntity: TD3Entity;
begin
  Result := nil;
  if not Assigned(Game) then
    Exit;
  LEntity := FCompanion.GetEntity(Game);
  if LEntity is TD3Door then
    Result := TD3Door(LEntity);
end;

function TD3Door.TeamMaster: TD3MoverBinary;
begin
  // the constructor of idMover_Binary makes the mover its own master: here MoveMaster is set by the spawn, and the
  // hide key of idEntity::Spawn comes before it
  Result := MoveMaster;
  if not Assigned(Result) then
    Result := Self;
end;

procedure TD3Door.HideOnlyThis;
begin
  // slave->idMover_Binary::Hide(): the entity, not the team again
  inherited Hide;
end;

procedure TD3Door.ShowOnlyThis;
begin
  inherited Show;
end;

procedure TD3Door.Hide;
var
  LMaster, LSlave: TD3MoverBinary;
  LSlaveDoor, LCompanion: TD3Door;
begin
  LMaster := TeamMaster;
  if LMaster <> Self then
  begin
    LMaster.Hide;
    Exit;
  end;
  LSlave := Self;
  while Assigned(LSlave) do
  begin
    if LSlave is TD3Door then
    begin
      LSlaveDoor := TD3Door(LSlave);
      LCompanion := LSlaveDoor.GetCompanion;
      if Assigned(LCompanion) and (LCompanion <> LMaster) and (LCompanion.TeamMaster <> LMaster) then
        LCompanion.Hide;
      if Assigned(LSlaveDoor.FTrigger) then
        LSlaveDoor.FTrigger.Disable;
      if Assigned(LSlaveDoor.FSoundTrigger) then
        LSlaveDoor.FSoundTrigger.Disable;
      if LSlaveDoor.AreaPortal <> 0 then
        LSlaveDoor.SetPortalState(True);
      LSlaveDoor.SetAasAreaState(False);
    end;
    // every entity has a physics (InitDefaultPhysics)
    LSlave.GetPhysics.DisableClip;
    if LSlave is TD3Door then
      TD3Door(LSlave).HideOnlyThis
    else
      LSlave.Hide;
    LSlave := LSlave.ActivateChain;
  end;
end;

procedure TD3Door.Show;
var
  LMaster, LSlave: TD3MoverBinary;
  LSlaveDoor, LCompanion: TD3Door;
begin
  LMaster := TeamMaster;
  if LMaster <> Self then
  begin
    LMaster.Show;
    Exit;
  end;
  LSlave := Self;
  while Assigned(LSlave) do
  begin
    if LSlave is TD3Door then
    begin
      LSlaveDoor := TD3Door(LSlave);
      LCompanion := LSlaveDoor.GetCompanion;
      if Assigned(LCompanion) and (LCompanion <> LMaster) and (LCompanion.TeamMaster <> LMaster) then
        LCompanion.Show;
      if Assigned(LSlaveDoor.FTrigger) then
        LSlaveDoor.FTrigger.Enable;
      if Assigned(LSlaveDoor.FSoundTrigger) then
        LSlaveDoor.FSoundTrigger.Enable;
      if (LSlaveDoor.AreaPortal <> 0) and (LSlaveDoor.MoverState = msPos1) then
        LSlaveDoor.SetPortalState(False);
      // the lock and no_touch of this door (the master), as the original
      LSlaveDoor.SetAasAreaState((IsLocked <> 0) or IsNoTouch);
    end;
    LSlave.GetPhysics.EnableClip;
    if LSlave is TD3Door then
      TD3Door(LSlave).ShowOnlyThis
    else
      LSlave.Show;
    LSlave := LSlave.ActivateChain;
  end;
end;

procedure TD3Door.EventPartBlocked(const ABlockingEntity: TD3Entity);
var
  LZero: TIdVec3;
begin
  // idDoor::Event_PartBlocked
  if (FDamage > 0.0) and Assigned(ABlockingEntity) then
  begin
    LZero.Zero;
    ABlockingEntity.Damage(Self, Self, LZero, SDamageMoverCrush, FDamage, INVALID_JOINT);
  end;
end;

destructor TD3Door.Destroy;
begin
  // the trigger clip model unlinks itself
  FSoundTrigger.Free;
  FTrigger.Free;
  inherited Destroy;
end;

class procedure TD3Door.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.TeamBlocked,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).EventTeamBlocked(TD3Door(ATarget).EntityFromArg(AArgs[0]),
        TD3Door(ATarget).EntityFromArg(AArgs[1]));
    end);
  AType.AddEvent(AEvents.PartBlocked,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).EventPartBlocked(TD3Door(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.Touch,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).EventTouch(TD3Door(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).EventActivate(TD3Door(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.StartOpen,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).EventStartOpen;
    end);
  AType.AddEvent(AEvents.SpawnDoorTrigger,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).EventSpawnDoorTrigger;
    end);
  AType.AddEvent(AEvents.SpawnSoundTrigger,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).EventSpawnSoundTrigger;
    end);
  AType.AddEvent(AEvents.DoorOpen,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).Open;
    end);
  AType.AddEvent(AEvents.DoorClose,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).Close;
    end);
  AType.AddEvent(AEvents.DoorLock,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Door(ATarget).Lock(AArgs[0].IntValue);
    end);
  AType.AddEvent(AEvents.DoorIsOpen,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := TD3Door(ATarget).Game.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(Ord(TD3Door(ATarget).IsOpen));
    end);
  AType.AddEvent(AEvents.DoorIsLocked,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
    begin
      LThreads := TD3Door(ATarget).Game.GetScriptThreads;
      if Assigned(LThreads) then
        LThreads.ReturnFloat(TD3Door(ATarget).IsLocked);
    end);
end;

procedure TD3Door.Open;
begin
  GotoPosition2;
end;

procedure TD3Door.Close;
begin
  GotoPosition1;
end;

procedure TD3Door.Lock(const AValue: Integer);
var
  LOther: TD3MoverBinary;
  LDoor: TD3Door;
begin
  // lock all the doors on the team
  LOther := MoveMaster;
  while Assigned(LOther) do
  begin
    if LOther is TD3Door then
    begin
      LDoor := TD3Door(LOther);
      if LOther = MoveMaster then
      begin
        // in this case the sound trigger never got spawned
        if (not Assigned(LDoor.FSoundTrigger)) and LDoor.HasLockedSound then
          LDoor.PostEventMS(Game.GetEvents.SpawnSoundTrigger, 0);
        if (AValue = 0) and (LDoor.SpawnArgs.GetInt('locked') <> 0) then
          LDoor.EmitSound('snd_unlocked', D3_SND_CHANNEL_ANY);
      end;
      LDoor.SpawnArgs.SetInt('locked', AValue);
      // IsHidden of this door, the state of the door of the team (as the original)
      if (AValue = 0) or (not IsHidden and (LDoor.MoverState = msPos1)) then
        LDoor.SetAasAreaState(AValue <> 0);
    end;
    LOther := LOther.ActivateChain;
  end;
  if AValue <> 0 then
    Close;
end;

function TD3Door.IsLocked: Integer;
begin
  Result := SpawnArgs.GetInt('locked');
end;

function TD3Door.IsOpen: Boolean;
begin
  Result := MoverState <> msPos1;
end;

function TD3Door.IsNoTouch: Boolean;
begin
  Result := FNoTouch;
end;

procedure TD3Door.CalcTriggerBounds(const ASize: Single; out ABounds: TGeoBounds);
var
  LOther: TD3MoverBinary;
  LOtherBounds: TGeoBounds;
  LIndex: Integer;
  LBest: Integer;
  LThickness: Single;
  LBestThickness: Single;
  LOrigin: TGeoVec3;
begin
  // find the bounds of everything on the team
  ABounds.Mins := TD3ClipConvert.ToGeo(GetPhysics.GetAbsBoundsMin);
  ABounds.Maxs := TD3ClipConvert.ToGeo(GetPhysics.GetAbsBoundsMax);

  TakeDamage := True;
  LOther := ActivateChain;
  while Assigned(LOther) do
  begin
    if LOther is TD3Door then
    begin
      // find the bounds of everything on the team
      LOtherBounds.Mins := TD3ClipConvert.ToGeo(LOther.GetPhysics.GetAbsBoundsMin);
      LOtherBounds.Maxs := TD3ClipConvert.ToGeo(LOther.GetPhysics.GetAbsBoundsMax);
      ABounds.AddBounds(LOtherBounds);

      // set all of the slaves as shootable
      LOther.TakeDamage := True;
    end;
    LOther := LOther.ActivateChain;
  end;

  // find the thinnest axis, which will be the one we expand
  LBest := 0;
  for LIndex := 1 to 2 do
  begin
    LThickness := ABounds.Maxs[LIndex] - ABounds.Mins[LIndex];
    LBestThickness := ABounds.Maxs[LBest] - ABounds.Mins[LBest];
    if LThickness < LBestThickness then
      LBest := LIndex;
  end;
  FNormalAxisIndex := LBest;
  ABounds.Mins[LBest] := ABounds.Mins[LBest] - ASize;
  ABounds.Maxs[LBest] := ABounds.Maxs[LBest] + ASize;
  LOrigin := TD3ClipConvert.ToGeo(GetPhysics.GetOrigin);
  ABounds.Mins := ABounds.Mins - LOrigin;
  ABounds.Maxs := ABounds.Maxs - LOrigin;
end;

procedure TD3Door.EventTouch(const AOther: TD3Entity);
begin
  if not Enabled then
    Exit;

  if Assigned(FTrigger) and (TouchTrace.C.Id = FTrigger.Id) then
  begin
    if not IsNoTouch and (IsLocked = 0) and (MoverState <> ms1To2) then
      Use(Self, AOther);
  end
  else if Assigned(FSoundTrigger) and (TouchTrace.C.Id = FSoundTrigger.Id) then
  begin
    if (AOther is TD3Player) and (IsLocked <> 0) and (Game.GetTime > FNextSoundTriggerTime) then
    begin
      EmitSound('snd_locked', D3_SND_CHANNEL_ANY);
      FNextSoundTriggerTime := Game.GetTime + LOCKED_SOUND_DELAY;
    end;
  end;
end;

function TD3Door.HasLockedSound: Boolean;
begin
  Result := Length(SpawnArgs.GetString('snd_locked')) > 0;
end;

function TD3Door.CreateTriggerClip(const ABounds: TGeoBounds; const AId: Integer): TD3ClipModel;
begin
  Result := CreateTriggerClipAt(ABounds, AId, TD3ClipConvert.ToGeo(GetPhysics.GetOrigin));
end;

function TD3Door.CreateTriggerClipAt(const ABounds: TGeoBounds; const AId: Integer;
  const AOrigin: TGeoVec3): TD3ClipModel;
var
  LTraceModel: TTraceModel;
  LClip: TD3Clip;
begin
  LClip := Game.GetClip;
  LTraceModel := TTraceModel.CreateBox(ABounds);
  try
    Result := TD3ClipModel.Create(LClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
  LClip.Link(Result, Self, AId, AOrigin, TGeoMat3.Identity);
  Result.Contents := CONTENTS_TRIGGER;
end;

procedure TD3Door.EventSpawnSoundTrigger;
var
  LBounds: TGeoBounds;
begin
  if Assigned(FSoundTrigger) then
    Exit;
  // with no clip there is nothing to touch, but the bounds still set the doors of the team shootable
  CalcTriggerBounds(FTriggerSize * 0.5, LBounds);
  if Assigned(Game.GetClip) then
    FSoundTrigger := CreateTriggerClip(LBounds, SOUND_TRIGGER_ID);
end;

procedure TD3Door.Use(const AOther, AActivator: TD3Entity);
var
  LSync: TD3Entity;
begin
  if RequirementMet(AActivator, FRequires, FRemoveItem) then
  begin
    if Length(FSyncLock) > 0 then
    begin
      LSync := Game.FindEntity(FSyncLock);
      if Assigned(LSync) and (LSync is TD3Door) and TD3Door(LSync).IsOpen then
        Exit;
    end;
    ActivateTargets(AActivator);
    UseBinaryMover(AActivator);
  end;
end;

procedure TD3Door.EventActivate(const AActivator: TD3Entity);
var
  LOldLock: Integer;
  LSync: TD3Entity;
begin
  if SpawnArgs.GetInt('locked') <> 0 then
  begin
    if Length(FBuddy) > 0 then
      // the buddy's shader parm is not ported
      Game.FindEntity(FBuddy);
    LOldLock := SpawnArgs.GetInt('locked');
    Lock(0);
    if LOldLock = 2 then
      Exit;
  end;

  if Length(FSyncLock) > 0 then
  begin
    LSync := Game.FindEntity(FSyncLock);
    if Assigned(LSync) and (LSync is TD3Door) and TD3Door(LSync).IsOpen then
      Exit;
  end;

  ActivateTargets(AActivator);
  UseBinaryMover(AActivator);
end;

procedure TD3Door.EventStartOpen;
var
  LTime: Single;
  LSpeed: Single;
  LPos1: TIdVec3;
  LPos2: TIdVec3;
begin
  // if "start_open", reverse position 1 and 2
  LPos1 := Pos2;
  LPos2 := GetPhysics.GetOrigin;
  SpawnArgs.GetFloat('speed', '400', LSpeed);
  if SpawnArgs.GetFloat('time', '1', LTime) then
    InitTime(LPos1, LPos2, LTime, 0, 0)
  else
    InitSpeed(LPos1, LPos2, LSpeed, 0, 0);
end;

procedure TD3Door.EventSpawnDoorTrigger;
var
  LOther: TD3MoverBinary;
  LToggle: Boolean;
  LBounds: TGeoBounds;
begin
  if Assigned(FTrigger) then
    // already have a trigger, so don't spawn a new one.
    Exit;

  // check if any of the doors are marked as toggled
  LToggle := False;
  LOther := MoveMaster;
  while Assigned(LOther) do
  begin
    if (LOther is TD3Door) and LOther.SpawnArgs.GetBool('toggle') then
    begin
      LToggle := True;
      Break;
    end;
    LOther := LOther.ActivateChain;
  end;

  if LToggle then
  begin
    // mark them all as toggled
    LOther := MoveMaster;
    while Assigned(LOther) do
    begin
      if LOther is TD3Door then
        LOther.SpawnArgs.SetValue('toggle', '1');
      LOther := LOther.ActivateChain;
    end;
    // don't spawn trigger
    Exit;
  end;

  if (IsLocked <> 0) and HasLockedSound then
    PostEventMS(Game.GetEvents.SpawnSoundTrigger, 0);

  // with no clip there is nothing to touch, but the bounds still set the doors of the team shootable
  CalcTriggerBounds(FTriggerSize, LBounds);
  if Assigned(Game.GetClip) then
    FTrigger := CreateTriggerClip(LBounds, DOOR_TRIGGER_ID);

  MatchActivateTeam(MoverState, Game.GetTime);
end;

procedure TD3Door.NotifyEntities(const APrefix: AnsiString);
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LEntity: TD3Entity;
begin
  LIndex := SpawnArgs.MatchPrefix(APrefix);
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
    begin
      LEntity := Game.FindEntity(LKeyValue.Value);
      if Assigned(LEntity) then
        LEntity.PostEventMS(Game.GetEvents.Activate, 0, [EntityArg(MoveMaster.GetActivator)]);
    end;
    LIndex := SpawnArgs.MatchPrefix(APrefix, LIndex);
  end;
end;

procedure TD3Door.OpenPortal;
var
  LSlave: TD3MoverBinary;
begin
  LSlave := Self;
  while Assigned(LSlave) do
  begin
    if LSlave is TD3Door then
    begin
      if LSlave.AreaPortal <> 0 then
        LSlave.SetPortalState(True);
      TD3Door(LSlave).SetAasAreaState(False);
    end;
    LSlave := LSlave.ActivateChain;
  end;
end;

procedure TD3Door.ClosePortal;
var
  LSlave: TD3MoverBinary;
begin
  LSlave := Self;
  while Assigned(LSlave) do
  begin
    if not LSlave.IsHidden and (LSlave is TD3Door) then
    begin
      if LSlave.AreaPortal <> 0 then
        LSlave.SetPortalState(False);
      // IsLocked and IsNoTouch of this door, as the original
      TD3Door(LSlave).SetAasAreaState((IsLocked <> 0) or IsNoTouch);
    end;
    LSlave := LSlave.ActivateChain;
  end;
end;

procedure TD3Door.SetAasAreaState(const AClosed: Boolean);
var
  LBounds: TGeoBounds;
begin
  // idDoor::SetAASAreaState: the bounds of the physics of the mover, where it is now
  FAasAreaClosed := AClosed;
  if not Assigned(Game) then
    Exit;
  LBounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(GetPhysics.GetAbsBoundsMin),
    TD3ClipConvert.ToGeo(GetPhysics.GetAbsBoundsMax));
  Game.SetAasAreaState(LBounds, AREACONTENTS_CLUSTERPORTAL or AREACONTENTS_OBSTACLE, AClosed);
end;

procedure TD3Door.EventReachedBinaryMover;
begin
  if MoverState = ms2To1 then
  begin
    SetBlocked(False);
    NotifyEntities('triggerClosed');
  end
  else if MoverState = ms1To2 then
    NotifyEntities('triggerOpened');
  inherited EventReachedBinaryMover;
end;

class procedure TD3Door.SaveTrigger(const ATrigger: TD3ClipModel; const ASave: ID3SaveGame);
var
  LOrigin: TGeoVec3;
begin
  // the parts of WriteClipModel that a trigger of a door has: a box linked once, with no rotation
  ASave.WriteBool(Assigned(ATrigger));
  if not Assigned(ATrigger) then
    Exit;
  ASave.WriteBounds(ATrigger.Bounds);
  LOrigin := ATrigger.Origin;
  ASave.WriteFloat(LOrigin.X);
  ASave.WriteFloat(LOrigin.Y);
  ASave.WriteFloat(LOrigin.Z);
  ASave.WriteInt(ATrigger.Contents);
  ASave.WriteBool(ATrigger.IsEnabled);
end;

function TD3Door.RestoreTrigger(const AId: Integer; const ARestore: ID3RestoreGame): TD3ClipModel;
var
  LBounds: TGeoBounds;
  LOrigin: TGeoVec3;
  LContents: Integer;
  LEnabled: Boolean;
begin
  Result := nil;
  if not ARestore.ReadBool then
    Exit;
  LBounds := ARestore.ReadBounds;
  LOrigin.X := ARestore.ReadFloat;
  LOrigin.Y := ARestore.ReadFloat;
  LOrigin.Z := ARestore.ReadFloat;
  LContents := ARestore.ReadInt;
  LEnabled := ARestore.ReadBool;
  if not Assigned(Game.GetClip) then
    Exit;
  Result := CreateTriggerClipAt(LBounds, AId, LOrigin);
  Result.Contents := LContents;
  if not LEnabled then
    Result.Disable;
end;

class procedure TD3Door.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LDoor: TD3Door;
begin
  LDoor := TD3Door(AInstance);
  ASave.WriteFloat(LDoor.FTriggerSize);
  ASave.WriteBool(LDoor.FCrusher);
  ASave.WriteBool(LDoor.FNoTouch);
  ASave.WriteString(LDoor.FBuddy);
  ASave.WriteInt(LDoor.FNextSoundTriggerTime);
  ASave.WriteString(LDoor.FRequires);
  ASave.WriteInt(LDoor.FRemoveItem);
  ASave.WriteString(LDoor.FSyncLock);
  ASave.WriteInt(LDoor.FNormalAxisIndex);
  SaveTrigger(LDoor.FTrigger, ASave);
  SaveTrigger(LDoor.FSoundTrigger, ASave);
  ASave.WriteFloat(LDoor.FDamage);
  // savefile->WriteObject( companionDoor )
  ASave.WriteInt(LDoor.FCompanion.Value);
  ASave.WriteBool(LDoor.FAasAreaClosed);
end;

class procedure TD3Door.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LDoor: TD3Door;
begin
  LDoor := TD3Door(AInstance);
  LDoor.FTriggerSize := ARestore.ReadFloat;
  LDoor.FCrusher := ARestore.ReadBool;
  LDoor.FNoTouch := ARestore.ReadBool;
  LDoor.FBuddy := ARestore.ReadString;
  LDoor.FNextSoundTriggerTime := ARestore.ReadInt;
  LDoor.FRequires := ARestore.ReadString;
  LDoor.FRemoveItem := ARestore.ReadInt;
  LDoor.FSyncLock := ARestore.ReadString;
  LDoor.FNormalAxisIndex := ARestore.ReadInt;
  // a trigger the restored map may have made already goes: the one of the save takes its place
  FreeAndNil(LDoor.FTrigger);
  LDoor.FTrigger := LDoor.RestoreTrigger(DOOR_TRIGGER_ID, ARestore);
  FreeAndNil(LDoor.FSoundTrigger);
  LDoor.FSoundTrigger := LDoor.RestoreTrigger(SOUND_TRIGGER_ID, ARestore);
  LDoor.FDamage := ARestore.ReadFloat;
  LDoor.FCompanion := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LDoor.SetAasAreaState(ARestore.ReadBool);
end;

end.
