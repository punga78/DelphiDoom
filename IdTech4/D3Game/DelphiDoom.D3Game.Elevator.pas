{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idElevator                                }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idElevator), with    }
{  the gui command changefloor and the states of the guis (SetGuiStates,       }
{  statusGui). The damage of a blocked part is the one of idMover.             }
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
unit DelphiDoom.D3Game.Elevator;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Door,
  DelphiDoom.D3Game.Mover, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.IdLib.Text.Lexer;

type
  // stile-ok: S05 stato e piano sono di supporto della sola classe
  /// <summary>elevatorState_t</summary>
  TD3ElevatorState = (esInit, esIdle, esWaitingOnDoors);

  /// <summary>floorInfo_s: where a floor is and the name of its door</summary>
  TD3ElevatorFloor = record  // stile-ok: S05 record di supporto della sola classe
    Floor: Integer;
    Door: AnsiString;
    Position: TIdVec3;
  end;

  /// <summary>
  ///   idElevator: a mover that goes between the floors given by the <c>floorPos_N</c> keys. It closes the inner door
  ///   (<c>innerdoor</c>, bound to the elevator) and the doors of the floors (<c>floorDoor_N</c>), moves when the inner
  ///   door is closed and opens the doors of the floor it reaches. A floor is asked for by <c>gotoFloor</c>, by
  ///   <c>activate</c> or by the touch of a player (keys <c>trigger</c> and <c>triggerFloor</c>).
  /// </summary>
  TD3Elevator = class(TD3Mover)  // stile-ok: S05 la sola classe della unit: i tipi sopra sono di supporto
  strict private
    FState: TD3ElevatorState;
    FFloors: TList<TD3ElevatorFloor>;
    FCurrentFloor: Integer;
    FPendingFloor: Integer;
    FLastFloor: Integer;
    FControlsDisabled: Boolean;
    FReturnTime: Single;
    FReturnFloor: Integer;
    FLastTouchTime: Integer;
    FEventGotoFloor: TDoomScriptEventDef;
    FEventPostArrival: TDoomScriptEventDef;
    procedure SpawnElevator;
    procedure BindInnerDoor(const ADoor: TD3Door);
    function InnerDoor: TD3Door;
    procedure OpenInnerDoor;
    procedure OpenFloorDoor(const AFloor: Integer);
    procedure CloseAllDoors;
    procedure DisableAllDoors;
    procedure EnableProperDoors;
    procedure PostGotoFloor(const AFloor: Integer; const ASeconds: Single);
    procedure EventTouch(const AOther: TD3Entity);
    procedure EventActivate;
    procedure EventTeamBlocked(const ABlockedEntity: TD3Entity);
    procedure EventPostFloorArrival;
    procedure SetStatusGuis(const AFloor: AnsiString);
    class function FloorState(const AFloor: Integer): AnsiString; static;
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const AEventTeamBlocked, AEventPostArrival, AEventGotoFloor: TDoomScriptEventDef); static;
  protected
    /// <summary>idElevator::DoneMoving: the arrival at a floor, delayed on the floor of <c>pauseOnFloor</c></summary>
    procedure DoneMoving; override;
  public
    /// <summary>
    ///   idElevator::HandleSingleGuiCommand: <c>changefloor N</c> of a gui. Nothing while the controls are disabled;
    ///   the floor the elevator is on opens the inner door and the door of the floor; another floor is asked half a
    ///   second later while the inner door is open, at once otherwise. A <c>;</c> is read and not handled, any other token is
    ///   put back. True for <c>changefloor</c>, also without a number
    /// </summary>
    function HandleSingleGuiCommand(const AEntityGui: TD3Entity; const ALexer: TIdLexer): Boolean; override;
    /// <summary>The events are the ones of the registry of the game, which <c>Declare</c> defines</summary>
    constructor Create(const AGame: TD3GameLocal; const AEventPostArrival, AEventGotoFloor: TDoomScriptEventDef);
    destructor Destroy; override;
    /// <summary>idElevator::Spawn (the spawns of idEntity and idMover run first)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idElevator::Save: the state, the floors, the floors of the moves, the return, the last touch</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idElevator::Restore. The floors that the spawn of the map restored again found go: the ones of the save take
    ///   their place (the original appends them to the empty list of an object that did not spawn).
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idElevator</c> (superclass <c>idMover</c>) with its events. It is not in <c>TD3WorldClasses</c>,
    ///   so that the numbers of the types of the golden files stay: call it after that and before
    ///   <c>TD3ClassSystem.Init</c>.
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal); static;
    /// <summary>idElevator::BeginMove: the controls and the doors are locked while the elevator moves</summary>
    procedure BeginMove; override;
    /// <summary>idElevator::Think: the state machine of the doors, then the physics</summary>
    procedure Think; override;
    /// <summary>
    ///   idElevator::Event_GotoFloor: nothing for a floor that is not there. While the inner door is open or blocked
    ///   the request is posted again after half a second.
    /// </summary>
    procedure GotoFloor(const AFloor: Integer);
    /// <summary>idElevator::GetFloorInfo: false for a floor that is not there</summary>
    function GetFloorInfo(const AFloor: Integer; out AInfo: TD3ElevatorFloor): Boolean;
    /// <summary>
    ///   idElevator::GetDoor: the door of that name, or the move master of its team; nil for no door of that name or
    ///   for a team whose master is not a door
    /// </summary>
    function GetDoor(const AName: AnsiString): TD3Door;
    /// <summary>The state of the doors</summary>
    property State: TD3ElevatorState read FState;
    /// <summary>The floor of the last move started (0 before the first)</summary>
    property CurrentFloor: Integer read FCurrentFloor;
    /// <summary>The floor asked for</summary>
    property PendingFloor: Integer read FPendingFloor;
    /// <summary>The floor before the last move</summary>
    property LastFloor: Integer read FLastFloor;
    /// <summary>True from the start of a move to the arrival (the gui command <c>changefloor</c> looks at it)</summary>
    property ControlsDisabled: Boolean read FControlsDisabled;
    /// <summary>The number of floors of <c>floorPos_N</c></summary>
    function FloorCount: Integer;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.Scanner.IdDict, DelphiDoom.Scanner.IdCNumbers,
  DelphiDoom.IdLib.Text.Token, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.MoverGuiTargets;

const
  D3_ELEVATOR_CLASS_NAME = 'idElevator';
  D3_MOVER_CLASS_NAME = 'idMover';
  D3_FLOOR_POSITION_PREFIX: AnsiString = 'floorPos_';
  D3_INNER_DOOR_KEY: AnsiString = 'innerdoor';
  // the sounds of idMover_Binary that the inner door loses
  SDoorOpenSound = 'snd_open';
  SDoorCloseSound = 'snd_close';
  SDoorOpenedSound = 'snd_opened';
  // milliseconds between two touches that count
  D3_TOUCH_DELAY = 2000;
  // seconds from the touch of a player to the request of the floor
  D3_TOUCH_GOTO_DELAY = 0.25;
  // seconds before a floor is asked again while the inner door is not closed
  D3_DOOR_RETRY_DELAY = 0.5;
  SStatusGuiPrefix: AnsiString = 'statusGui';
  SFloorState: AnsiString = 'floor';
  SChangeFloorCommand = 'changefloor';
  SSeparator: AnsiString = ';';

function FloorArgument(const AFloor: Integer): TDoomScriptEventArg;
begin
  Result := Default(TDoomScriptEventArg);
  Result.Kind := DS_EVENT_INTEGER;
  Result.IntValue := AFloor;
end;

class procedure TD3Elevator.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry; const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LEventPostArrival: TDoomScriptEventDef;
  LEventGotoFloor: TDoomScriptEventDef;
begin
  LGame := AGame;
  LEventPostArrival := ARegistry.Define('postArrival');
  LEventGotoFloor := ARegistry.Define('gotoFloor', 'd');
  DeclareEvents(AClasses.Declare(D3_ELEVATOR_CLASS_NAME, D3_MOVER_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Elevator.Create(LGame, LEventPostArrival, LEventGotoFloor);
    end, TD3Elevator.SpawnClass), AEvents, ARegistry.Define('<teamblocked>', 'ee'), LEventPostArrival,
    LEventGotoFloor);
end;

class procedure TD3Elevator.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const AEventTeamBlocked, AEventPostArrival, AEventGotoFloor: TDoomScriptEventDef);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Elevator(ATarget).EventActivate;
    end);
  // nothing posts the blocked event here (idPush is not ported)
  AType.AddEvent(AEventTeamBlocked,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Elevator(ATarget).EventTeamBlocked(TD3Elevator(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEventPostArrival,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Elevator(ATarget).EventPostFloorArrival;
    end);
  AType.AddEvent(AEventGotoFloor,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Elevator(ATarget).GotoFloor(AArgs[0].IntValue);
    end);
  AType.AddEvent(AEvents.Touch,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Elevator(ATarget).EventTouch(TD3Elevator(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

constructor TD3Elevator.Create(const AGame: TD3GameLocal;
  const AEventPostArrival, AEventGotoFloor: TDoomScriptEventDef);
begin
  inherited Create(AGame, AGame);
  FEventPostArrival := AEventPostArrival;
  FEventGotoFloor := AEventGotoFloor;
  FFloors := TList<TD3ElevatorFloor>.Create;
  FState := esInit;
end;

destructor TD3Elevator.Destroy;
begin
  inherited Destroy;
  FFloors.Free;
end;

class procedure TD3Elevator.SpawnClass(const AInstance: TD3Class);
begin
  TD3Elevator(AInstance).SpawnElevator;
end;

class procedure TD3Elevator.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LElevator: TD3Elevator;
  LIndex: Integer;
begin
  LElevator := TD3Elevator(AInstance);
  ASave.WriteInt(Ord(LElevator.FState));
  ASave.WriteInt(LElevator.FFloors.Count);
  for LIndex := 0 to LElevator.FFloors.Count - 1 do
  begin
    ASave.WriteVec3(LElevator.FFloors[LIndex].Position);
    ASave.WriteString(LElevator.FFloors[LIndex].Door);
    ASave.WriteInt(LElevator.FFloors[LIndex].Floor);
  end;
  ASave.WriteInt(LElevator.FCurrentFloor);
  ASave.WriteInt(LElevator.FPendingFloor);
  ASave.WriteInt(LElevator.FLastFloor);
  ASave.WriteBool(LElevator.FControlsDisabled);
  ASave.WriteFloat(LElevator.FReturnTime);
  ASave.WriteInt(LElevator.FReturnFloor);
  ASave.WriteInt(LElevator.FLastTouchTime);
end;

class procedure TD3Elevator.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LElevator: TD3Elevator;
  LCount: Integer;
  LIndex: Integer;
  LFloor: TD3ElevatorFloor;
begin
  LElevator := TD3Elevator(AInstance);
  LElevator.FState := TD3ElevatorState(ARestore.ReadInt);
  LCount := ARestore.ReadInt;
  LElevator.FFloors.Clear;
  for LIndex := 0 to LCount - 1 do
  begin
    LFloor.Position := ARestore.ReadVec3;
    LFloor.Door := ARestore.ReadString;
    LFloor.Floor := ARestore.ReadInt;
    LElevator.FFloors.Add(LFloor);
  end;
  LElevator.FCurrentFloor := ARestore.ReadInt;
  LElevator.FPendingFloor := ARestore.ReadInt;
  LElevator.FLastFloor := ARestore.ReadInt;
  LElevator.FControlsDisabled := ARestore.ReadBool;
  LElevator.FReturnTime := ARestore.ReadFloat;
  LElevator.FReturnFloor := ARestore.ReadInt;
  LElevator.FLastTouchTime := ARestore.ReadInt;
end;

procedure TD3Elevator.SpawnElevator;
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LFloor: TD3ElevatorFloor;
begin
  FLastFloor := 0;
  FCurrentFloor := 0;
  FPendingFloor := SpawnArgs.GetInt('floor', '1');
  SetGuiStates(FloorState(FPendingFloor));
  FReturnTime := SpawnArgs.GetFloat('returnTime');
  FReturnFloor := SpawnArgs.GetInt('returnFloor');

  LIndex := SpawnArgs.MatchPrefix(D3_FLOOR_POSITION_PREFIX);
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
    begin
      // atoi of the rest of the key: 0 for a suffix that is not a number
      LFloor.Floor := TIdCNumbers.Atoi(Copy(LKeyValue.Key, Length(D3_FLOOR_POSITION_PREFIX) + 1, MaxInt));
      LFloor.Door := SpawnArgs.GetString(AnsiString('floorDoor_') + AnsiString(IntToStr(LFloor.Floor)));
      LFloor.Position := SpawnArgs.GetVector(LKeyValue.Key);
      FFloors.Add(LFloor);
    end;
    LIndex := SpawnArgs.MatchPrefix(D3_FLOOR_POSITION_PREFIX, LIndex);
  end;

  FLastTouchTime := 0;
  FState := esInit;
  BecomeActive(D3_TH_THINK or D3_TH_PHYSICS);
  PostEventMS(Game.GetEvents.InitGuiTargets, 0);
  FControlsDisabled := False;
end;

function TD3Elevator.GetFloorInfo(const AFloor: Integer; out AInfo: TD3ElevatorFloor): Boolean;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FFloors.Count - 1 do
    if FFloors[LIndex].Floor = AFloor then
    begin
      AInfo := FFloors[LIndex];
      Exit(True);
    end;
  AInfo := Default(TD3ElevatorFloor);
  Result := False;
end;

function TD3Elevator.FloorCount: Integer;
begin
  Result := FFloors.Count;
end;

function TD3Elevator.GetDoor(const AName: AnsiString): TD3Door;
var
  LEntity: TD3Entity;
  LMaster: TD3MoverBinary;
begin
  Result := nil;
  if Length(AName) = 0 then
    Exit;
  LEntity := Game.FindEntity(AName);
  if not (LEntity is TD3Door) then
    Exit;
  LMaster := TD3Door(LEntity).MoveMaster;
  if LMaster = LEntity then
    Result := TD3Door(LEntity)
  else if LMaster is TD3Door then
    Result := TD3Door(LMaster);
end;

function TD3Elevator.InnerDoor: TD3Door;
begin
  Result := GetDoor(SpawnArgs.GetString(D3_INNER_DOOR_KEY));
end;

// idMover_Binary::BindTeam
procedure TD3Elevator.BindInnerDoor(const ADoor: TD3Door);
var
  LSlave: TD3MoverBinary;
begin
  LSlave := ADoor;
  while Assigned(LSlave) do
  begin
    LSlave.Bind(Self, True);
    LSlave := LSlave.ActivateChain;
  end;
end;

procedure TD3Elevator.Think;
var
  LDoor: TD3Door;
  LFloorDoor: TD3Door;
  LInfo: TD3ElevatorFloor;
  LIndex: Integer;
begin
  LDoor := InnerDoor;
  if FState = esInit then
  begin
    FState := esIdle;
    if Assigned(LDoor) then
    begin
      BindInnerDoor(LDoor);
      // the inner door moves silently (the elevator sounds)
      LDoor.SpawnArgs.SetValue(SDoorOpenSound, '');
      LDoor.SpawnArgs.SetValue(SDoorCloseSound, '');
      LDoor.SpawnArgs.SetValue(SDoorOpenedSound, '');
    end;
    for LIndex := 0 to FFloors.Count - 1 do
    begin
      LFloorDoor := GetDoor(FFloors[LIndex].Door);
      if Assigned(LFloorDoor) then
        LFloorDoor.SetCompanion(LDoor);
    end;
    GotoFloor(FPendingFloor);
    DisableAllDoors;
    SetGuiStates(FloorState(FPendingFloor));
  end
  else if FState = esWaitingOnDoors then
  begin
    if not Assigned(LDoor) or not LDoor.IsOpen then
    begin
      FState := esIdle;
      FLastFloor := FCurrentFloor;
      FCurrentFloor := FPendingFloor;
      if GetFloorInfo(FCurrentFloor, LInfo) then
        MoveToPos(LInfo.Position);
    end;
  end;
  inherited Think;
end;

procedure TD3Elevator.PostGotoFloor(const AFloor: Integer; const ASeconds: Single);
begin
  PostEventSec(FEventGotoFloor, ASeconds, [FloorArgument(AFloor)]);
end;

procedure TD3Elevator.GotoFloor(const AFloor: Integer);
var
  LInfo: TD3ElevatorFloor;
  LDoor: TD3Door;
begin
  if not GetFloorInfo(AFloor, LInfo) then
    Exit;
  LDoor := InnerDoor;
  if Assigned(LDoor) and (LDoor.IsBlocked or LDoor.IsOpen) then
  begin
    PostGotoFloor(AFloor, D3_DOOR_RETRY_DELAY);
    Exit;
  end;
  DisableAllDoors;
  CloseAllDoors;
  FState := esWaitingOnDoors;
  FPendingFloor := AFloor;
end;

procedure TD3Elevator.OpenFloorDoor(const AFloor: Integer);
var
  LInfo: TD3ElevatorFloor;
  LDoor: TD3Door;
begin
  if not GetFloorInfo(AFloor, LInfo) then
    Exit;
  LDoor := GetDoor(LInfo.Door);
  if Assigned(LDoor) then
    LDoor.Open;
end;

procedure TD3Elevator.OpenInnerDoor;
var
  LDoor: TD3Door;
begin
  LDoor := InnerDoor;
  if Assigned(LDoor) then
    LDoor.Open;
end;

procedure TD3Elevator.CloseAllDoors;
var
  LDoor: TD3Door;
  LIndex: Integer;
begin
  LDoor := InnerDoor;
  if Assigned(LDoor) then
    LDoor.Close;
  for LIndex := 0 to FFloors.Count - 1 do
  begin
    LDoor := GetDoor(FFloors[LIndex].Door);
    if Assigned(LDoor) then
      LDoor.Close;
  end;
end;

procedure TD3Elevator.DisableAllDoors;
var
  LDoor: TD3Door;
  LIndex: Integer;
begin
  LDoor := InnerDoor;
  if Assigned(LDoor) then
    LDoor.Enable(False);
  for LIndex := 0 to FFloors.Count - 1 do
  begin
    LDoor := GetDoor(FFloors[LIndex].Door);
    if Assigned(LDoor) then
      LDoor.Enable(False);
  end;
end;

procedure TD3Elevator.EnableProperDoors;
var
  LDoor: TD3Door;
  LIndex: Integer;
begin
  LDoor := InnerDoor;
  if Assigned(LDoor) then
    LDoor.Enable(True);
  for LIndex := 0 to FFloors.Count - 1 do
    if FFloors[LIndex].Floor = FCurrentFloor then
    begin
      LDoor := GetDoor(FFloors[LIndex].Door);
      if Assigned(LDoor) then
      begin
        LDoor.Enable(True);
        Break;
      end;
    end;
end;

procedure TD3Elevator.BeginMove;
begin
  FControlsDisabled := True;
  CloseAllDoors;
  DisableAllDoors;
  SetStatusGuis('');
  // the states of the moves: 4 (MOVER_2TO1) going to the first floor, 3 (MOVER_1TO2) going to the others
  if FPendingFloor = 1 then
    SetGuiStates(D3_GUI_MOVER_2TO1)
  else
    SetGuiStates(D3_GUI_MOVER_1TO2);
  inherited BeginMove;
end;

procedure TD3Elevator.DoneMoving;
begin
  inherited DoneMoving;
  EnableProperDoors;
  SetStatusGuis(AnsiString(IntToStr(FCurrentFloor)));
  if SpawnArgs.GetInt('pauseOnFloor', '-1') = FCurrentFloor then
    PostEventSec(FEventPostArrival, SpawnArgs.GetFloat('pauseTime'))
  else
    EventPostFloorArrival;
end;

procedure TD3Elevator.EventPostFloorArrival;
begin
  OpenFloorDoor(FCurrentFloor);
  OpenInnerDoor;
  SetGuiStates(FloorState(FCurrentFloor));
  FControlsDisabled := False;
  if (FReturnTime > 0) and (FReturnFloor <> FCurrentFloor) then
    PostGotoFloor(FReturnFloor, FReturnTime);
end;

class function TD3Elevator.FloorState(const AFloor: Integer): AnsiString;
begin
  // guiBinaryMoverStates[ MOVER_POS1 ] on the first floor, [ MOVER_POS2 ] on the others
  if AFloor = 1 then
    Result := D3_GUI_MOVER_POS1
  else
    Result := D3_GUI_MOVER_POS2;
end;

procedure TD3Elevator.SetStatusGuis(const AFloor: AnsiString);
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LEntity: TD3Entity;
begin
  LIndex := SpawnArgs.MatchPrefix(SStatusGuiPrefix);
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
    begin
      LEntity := Game.FindEntity(LKeyValue.Value);
      // UpdateVisuals of the original: the presenter compares the parameters at every frame
      if Assigned(LEntity) and Assigned(LEntity.Guis) then
        LEntity.Guis.SetState(SFloorState, AFloor, Game.GetTime);
    end;
    LIndex := SpawnArgs.MatchPrefix(SStatusGuiPrefix, LIndex);
  end;
end;

function TD3Elevator.HandleSingleGuiCommand(const AEntityGui: TD3Entity; const ALexer: TIdLexer): Boolean;
var
  LToken: TIdToken;
  LFloor: TIdToken;
  LNewFloor: Integer;
  LDoor: TD3Door;
begin
  Result := False;
  if FControlsDisabled then
    Exit;
  LToken := TIdToken.Create;
  if not ALexer.ReadToken(LToken) then
    Exit;
  if LToken.IsText(SSeparator) then
    Exit;
  if not SameText(string(LToken.Text), SChangeFloorCommand) then
  begin
    ALexer.UnreadToken(LToken);
    Exit;
  end;
  LFloor := TIdToken.Create;
  if ALexer.ReadToken(LFloor) then
  begin
    LNewFloor := TIdCNumbers.Atoi(LFloor.Text);
    if LNewFloor = FCurrentFloor then
    begin
      // open currentFloor and interior doors
      OpenInnerDoor;
      OpenFloorDoor(FCurrentFloor);
    end
    else
    begin
      LDoor := GetDoor(SpawnArgs.GetString(D3_INNER_DOOR_KEY));
      if Assigned(LDoor) and LDoor.IsOpen then
        PostGotoFloor(LNewFloor, D3_DOOR_RETRY_DELAY)
      else
        GotoFloor(LNewFloor);
    end;
  end;
  Result := True;
end;

procedure TD3Elevator.EventTouch(const AOther: TD3Entity);
var
  LTriggerFloor: Integer;
begin
  if Game.GetTime < FLastTouchTime + D3_TOUCH_DELAY then
    Exit;
  if not Assigned(AOther) or not AOther.IsPlayer then
    Exit;
  FLastTouchTime := Game.GetTime;
  // the time of the touch counts also while the elevator moves
  if (ThinkFlags and D3_TH_PHYSICS) <> 0 then
    Exit;
  LTriggerFloor := SpawnArgs.GetInt('triggerFloor');
  if SpawnArgs.GetBool('trigger') and (LTriggerFloor <> FCurrentFloor) then
    PostGotoFloor(LTriggerFloor, D3_TOUCH_GOTO_DELAY);
end;

procedure TD3Elevator.EventActivate;
var
  LTriggerFloor: Integer;
begin
  LTriggerFloor := SpawnArgs.GetInt('triggerFloor');
  if SpawnArgs.GetBool('trigger') and (LTriggerFloor <> FCurrentFloor) then
    GotoFloor(LTriggerFloor);
end;

procedure TD3Elevator.EventTeamBlocked(const ABlockedEntity: TD3Entity);
var
  LDoor: TD3Door;
begin
  if ABlockedEntity = Self then
    GotoFloor(FLastFloor)
  else if ABlockedEntity is TD3Door then
  begin
    // open the doors if the inner one is blocked
    LDoor := InnerDoor;
    if Assigned(LDoor) and (TD3Door(ABlockedEntity).MoveMaster = LDoor.MoveMaster) then
    begin
      LDoor.SetBlocked(True);
      OpenInnerDoor;
      OpenFloorDoor(FCurrentFloor);
    end;
  end;
end;

end.
