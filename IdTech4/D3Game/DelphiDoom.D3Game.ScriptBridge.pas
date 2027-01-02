{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the game seen by the script machine       }
{                                                                              }
{  Written for this repository. In the original the script system and the      }
{  game share the globals (gameLocal.entities, gameLocal.program, idEvent):    }
{  here this class is the one place where the two libraries meet.              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ScriptBridge;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef,
  DelphiDoom.DoomScript.ClassInfo, DelphiDoom.DoomScript.EventTarget, DelphiDoom.DoomScript.Machine,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.EntityFunctions.Intf, DelphiDoom.D3Game.SignalThreads.Intf, DelphiDoom.IdLib.Math.Vec3;

type
  /// <summary>
  ///   The handler of the game that a handler of the machine calls: the bridge owns it and drops the handler in
  ///   <c>UnbindClasses</c>, so that the machine, freed last, does not release what the handler captured
  /// </summary>
  TD3ScriptBridgeHandler = class
  strict private
    FHandler: TD3EventHandler;
  public
    /// <summary>Keeps the handler of an <c>EVENT</c> line of a class of the game</summary>
    constructor Create(const AHandler: TD3EventHandler);
    /// <summary>Drops the handler: what it captured is released now</summary>
    procedure Clear;
    /// <summary>The handler; nil after <c>Clear</c></summary>
    property Handler: TD3EventHandler read FHandler;
  end;

  /// <summary>
  ///   What connects the game to a script machine: the entities of the game are the entities the scripts name
  ///   (<c>$door1</c>, <c>sys.getEntity</c>), the events of their classes are the events a script sends them
  ///   (<c>$door1.open()</c>), the entityDefs' <c>spawnfunc</c> starts a script function, <c>MapPopulate</c> serves the
  ///   pending events and the events of an object that goes away are cancelled. It implements the interfaces that the
  ///   game takes (<c>ID3ScriptNames</c>, <c>ID3EntityObserver</c>, <c>ID3SpawnFunctions</c>, <c>ID3MapSteps</c>,
  ///   <c>ID3EventCanceller</c>, <c>ID3EventPoster</c>) without reference counting: the owner of the bridge keeps it
  ///   alive as long as the game and the machine are.
  ///   <para>Create it first, give its interfaces to the game's services, create the game, then <c>Attach</c> the game
  ///   and, once every class is declared, <c>BindClasses</c> (it declares the classes of the game in the machine
  ///   with the same names and superclasses and gives them the handlers of their <c>EVENT</c> lines).</para>
  /// </summary>
  // stile-ok: S05 il contenitore dei gestori serve solo a questa classe
  TD3ScriptBridge = class(TObject, IInterface, ID3ScriptNames, ID3EntityObserver, ID3SpawnFunctions, ID3MapSteps,
    ID3EventCanceller, ID3EventPoster, ID3EventQueue, ID3ScriptObjects, ID3ScriptFunctions, ID3ScriptThreads,
    ID3EntityFunctions, ID3SignalThreads)
  strict private
    FMachine: TDoomScriptMachine;
    FGame: TD3GameLocal;
    FTargets: TObjectList<TDoomScriptEventTarget>;
    FObjectByTarget: TDictionary<TObject, TD3Class>;
    FTargetByObject: TDictionary<TObject, TDoomScriptEventTarget>;
    FTargetByNumber: TDictionary<Integer, TDoomScriptEventTarget>;
    FHandlers: TObjectList<TD3ScriptBridgeHandler>;
    FRootBound: Boolean;
    function MakeHandler(const AHandler: TD3EventHandler): TDoomScriptEventHandler;
    function EnsureScriptClass(const AType: TD3TypeInfo): TDoomScriptClassInfo;
  protected
    function QueryInterface(const AIID: TGUID; out AObj): HResult; stdcall;
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
  public
    /// <summary>A bridge over a script machine (not owned)</summary>
    constructor Create(const AMachine: TDoomScriptMachine);
    /// <summary>Frees the event targets of the entities</summary>
    destructor Destroy; override;
    /// <summary>The game whose entities the scripts see (<c>Game.SpawnIds</c> gives the spawn ids)</summary>
    procedure Attach(const AGame: TD3GameLocal);
    /// <summary>
    ///   Declares in the machine every class of the game that it does not know, superclass first, with the handlers of
    ///   the <c>EVENT</c> lines of the classes (a script event reaches the object of the game)
    /// </summary>
    procedure BindClasses(const AClasses: TD3ClassSystem);
    /// <summary>
    ///   Drops the handlers of the game that <c>BindClasses</c> gave to the machine: the classes of the machine stay,
    ///   their events reach nothing any more.
    /// </summary>
    /// <remarks>
    ///   The handlers capture interfaces of the game and of this bridge, which are not reference counted; the machine
    ///   is freed after both, so its handlers must not keep them: call this before freeing the game and the bridge.
    /// </remarks>
    procedure UnbindClasses;
    { ID3ScriptNames }
    /// <summary>program.SetEntity: the name of an entity for the scripts</summary>
    procedure SetEntity(const AName: AnsiString; const AEntityNumber: Integer);
    { ID3EntityObserver }
    /// <summary>Adds the entity to the table of the machine</summary>
    procedure EntityRegistered(const AEntity: TObject; const AEntityNumber: Integer);
    /// <summary>Takes the entity out of the table of the machine</summary>
    procedure EntityUnregistered(const AEntityNumber: Integer);
    { ID3SpawnFunctions }
    /// <summary>A thread on the function of a <c>spawnfunc</c>; false if there is none</summary>
    function StartSpawnFunction(const AName: AnsiString): Boolean;
    { ID3EntityFunctions }
    /// <summary>A thread on a global function whose parameter is the entity; false if there is none</summary>
    function StartEntityFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    { ID3MapSteps: only the service of the events is done; the others are not ported }
    /// <summary>Not ported</summary>
    procedure SetSkill(const ASkill: Integer);
    /// <summary>Not ported</summary>
    procedure CacheDictionaryMedia(const ADict: TIdDict);
    /// <summary>Not ported</summary>
    procedure SpreadLocations;
    /// <summary>Not ported</summary>
    procedure RandomizeInitialSpawns;
    /// <summary>Not ported</summary>
    procedure SetSkipSpecular(const AValue: Boolean);
    /// <summary>idEvent::ServiceEvents: the events of the queue that are due</summary>
    procedure ServiceEvents;
    { ID3EventCanceller }
    /// <summary>idEvent::CancelEvents of an object that goes away</summary>
    procedure CancelEvents(const AObject: TObject);
    { ID3EventPoster }
    /// <summary>idClass::PostEventMS of an event with no arguments</summary>
    procedure PostEventMS(const AObject: TObject; const AEvent: TDoomScriptEventDef; const ATime: Integer); overload;
    { ID3EventQueue }
    /// <summary>idClass::PostEventMS</summary>
    procedure PostEventMS(const AObject: TObject; const AEvent: TDoomScriptEventDef; const ATime: Integer;
      const AArgs: array of TDoomScriptEventArg); overload;
    /// <summary>idClass::PostEventSec</summary>
    procedure PostEventSec(const AObject: TObject; const AEvent: TDoomScriptEventDef; const ASeconds: Single;
      const AArgs: array of TDoomScriptEventArg);
    /// <summary>idClass::CancelEvents( ev )</summary>
    procedure CancelEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef);
    { ID3ScriptObjects }
    /// <summary>idScriptObject::SetType on the object of the entity in the table of the machine</summary>
    function SetType(const AEntityNumber: Integer; const ATypeName: AnsiString): Boolean;
    { ID3ScriptFunctions }
    /// <summary>Whether the program has a function of that name</summary>
    function HasFunction(const AName: AnsiString): Boolean;
    { ID3ScriptThreads }
    /// <summary>idThread::ReturnFloat</summary>
    procedure ReturnFloat(const AValue: Single);
    /// <summary>idThread::ReturnInt</summary>
    procedure ReturnInteger(const AValue: Integer);
    /// <summary>idThread::ReturnString</summary>
    procedure ReturnString(const AText: AnsiString);
    /// <summary>idThread::ReturnVector</summary>
    procedure ReturnVector(const AValue: TIdVec3);
    /// <summary>idThread::ReturnEntity</summary>
    procedure ReturnEntity(const AEntityNumber: Integer);
    /// <summary>The number of the running thread, 0 if none</summary>
    function CurrentThreadNum: Integer;
    /// <summary>idThread::ObjectMoveDone</summary>
    procedure ObjectMoveDone(const AThreadNum, AEntityNumber: Integer);
    /// <summary>idThread::BeginMultiFrameEvent</summary>
    function BeginMultiFrameEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef): Boolean;
    /// <summary>idThread::EndMultiFrameEvent</summary>
    procedure EndMultiFrameEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef);
    { ID3SignalThreads }
    /// <summary>The program has the function of a signal</summary>
    function HasSignalFunction(const AFunctionName: AnsiString): Boolean;
    /// <summary>The thread of a signal enters the function on an empty stack and runs; nothing if it is gone</summary>
    procedure RunSignal(const AThreadNum, AEntityNumber: Integer; const AFunctionName: AnsiString);
  end;

implementation

uses
  DelphiDoom.DoomScript.Defs, DelphiDoom.DoomScript.ScriptObject, DelphiDoom.DoomScript.Thread,
  DelphiDoom.D3Game.Entity;

{ TD3ScriptBridgeHandler }

constructor TD3ScriptBridgeHandler.Create(const AHandler: TD3EventHandler);
begin
  inherited Create;
  FHandler := AHandler;
end;

procedure TD3ScriptBridgeHandler.Clear;
begin
  FHandler := nil;
end;

{ TD3ScriptBridge }

constructor TD3ScriptBridge.Create(const AMachine: TDoomScriptMachine);
begin
  inherited Create;
  FMachine := AMachine;
  FTargets := TObjectList<TDoomScriptEventTarget>.Create(True);
  FObjectByTarget := TDictionary<TObject, TD3Class>.Create;
  FTargetByObject := TDictionary<TObject, TDoomScriptEventTarget>.Create;
  FTargetByNumber := TDictionary<Integer, TDoomScriptEventTarget>.Create;
  FHandlers := TObjectList<TD3ScriptBridgeHandler>.Create(True);
end;

destructor TD3ScriptBridge.Destroy;
begin
  // the handlers of the machine keep a bare pointer to their holder: they are not called after this
  FHandlers.Free;
  FTargetByNumber.Free;
  FTargetByObject.Free;
  FObjectByTarget.Free;
  FTargets.Free;
  inherited Destroy;
end;

function TD3ScriptBridge.QueryInterface(const AIID: TGUID; out AObj): HResult;
begin
  if GetInterface(AIID, AObj) then
    Result := 0
  else
    Result := E_NOINTERFACE;
end;

function TD3ScriptBridge._AddRef: Integer;
begin
  Result := -1;
end;

function TD3ScriptBridge._Release: Integer;
begin
  Result := -1;
end;

procedure TD3ScriptBridge.Attach(const AGame: TD3GameLocal);
begin
  FGame := AGame;
end;

function TD3ScriptBridge.MakeHandler(const AHandler: TD3EventHandler): TDoomScriptEventHandler;
var
  LHolder: TD3ScriptBridgeHandler;
  LObjectByTarget: TDictionary<TObject, TD3Class>;
begin
  // the handler of the machine captures object references only (not counted): UnbindClasses releases the handler of
  // the game, with what it captured, while the game and the bridge are alive
  LHolder := TD3ScriptBridgeHandler.Create(AHandler);
  FHandlers.Add(LHolder);
  LObjectByTarget := FObjectByTarget;
  Result :=
    procedure(const ATarget: TObject; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LObject: TD3Class;
    begin
      if Assigned(LHolder.Handler) and LObjectByTarget.TryGetValue(ATarget, LObject) then
        LHolder.Handler(LObject, AEvent, AArgs);
    end;
end;

procedure TD3ScriptBridge.UnbindClasses;
var
  LHolder: TD3ScriptBridgeHandler;
begin
  for LHolder in FHandlers do
    LHolder.Clear;
end;

function TD3ScriptBridge.EnsureScriptClass(const AType: TD3TypeInfo): TDoomScriptClassInfo;
var
  LIndex: Integer;
  LSuperName: AnsiString;
  LBinding: TD3EventBinding;
begin
  Result := FMachine.Classes.GetClass(AType.Name);
  if Assigned(Result) then
  begin
    // the machine has the root class already (idClass), empty: the game's idClass brings the events of every object
    // (<immediateremove>, remove), which the entities inherit
    if (not Assigned(AType.Super)) and (not FRootBound) then
    begin
      FRootBound := True;
      for LIndex := 0 to AType.EventBindingCount - 1 do
      begin
        LBinding := AType.EventBindingAt(LIndex);
        Result.AddEvent(LBinding.Event, MakeHandler(LBinding.Handler));
      end;
    end;
    Exit;
  end;
  LSuperName := '';
  if Assigned(AType.Super) then
  begin
    EnsureScriptClass(AType.Super);
    LSuperName := AType.Super.Name;
  end;
  Result := FMachine.Classes.Declare(AType.Name, LSuperName);
  for LIndex := 0 to AType.EventBindingCount - 1 do
  begin
    LBinding := AType.EventBindingAt(LIndex);
    Result.AddEvent(LBinding.Event, MakeHandler(LBinding.Handler));
  end;
end;

procedure TD3ScriptBridge.BindClasses(const AClasses: TD3ClassSystem);
var
  LIndex: Integer;
begin
  for LIndex := 0 to AClasses.DeclaredCount - 1 do
    EnsureScriptClass(AClasses.DeclaredClass(LIndex));
end;

procedure TD3ScriptBridge.SetEntity(const AName: AnsiString; const AEntityNumber: Integer);
begin
  // gameLocal.program.SetEntity( name, ent ); the script table learns the name of the entity too
  FMachine.ScriptProgram.SetEntity(AName, AEntityNumber);
  if (AEntityNumber >= 0) and FMachine.Entities.Exists(AEntityNumber) then
    FMachine.Entities.Rename(AEntityNumber, AName);
end;

procedure TD3ScriptBridge.EntityRegistered(const AEntity: TObject; const AEntityNumber: Integer);
var
  LInfo: TDoomScriptClassInfo;
  LTarget: TDoomScriptEventTarget;
begin
  LInfo := FMachine.Classes.GetClass(TD3Entity(AEntity).GetType.Name);
  if not Assigned(LInfo) then
    Exit;
  LTarget := TDoomScriptEventTarget.Create(LInfo);
  FTargets.Add(LTarget);
  FObjectByTarget.Add(LTarget, TD3Entity(AEntity));
  FTargetByObject.Add(AEntity, LTarget);
  FTargetByNumber.AddOrSetValue(AEntityNumber, LTarget);
  // the script table numbers the spawns as the game does
  FMachine.Entities.SpawnCount := FGame.SpawnIds[AEntityNumber];
  FMachine.Entities.Add(AEntityNumber, LTarget, '');
end;

procedure TD3ScriptBridge.EntityUnregistered(const AEntityNumber: Integer);
var
  LTarget: TDoomScriptEventTarget;
begin
  if not FTargetByNumber.TryGetValue(AEntityNumber, LTarget) then
    Exit;
  // the events posted for the entity go with it (the destructor of idClass)
  FMachine.Queue.CancelEvents(LTarget);
  FMachine.Entities.Remove(AEntityNumber);
  FTargetByNumber.Remove(AEntityNumber);
  FTargetByObject.Remove(FObjectByTarget[LTarget]);
  FObjectByTarget.Remove(LTarget);
  FTargets.Remove(LTarget);
end;

function TD3ScriptBridge.StartSpawnFunction(const AName: AnsiString): Boolean;
var
  LFunction: TDoomScriptFunction;
begin
  LFunction := FMachine.ScriptProgram.FindFunction(AName);
  Result := Assigned(LFunction);
  if Result then
    // idThread *thread = new idThread( func ); thread->DelayedStart( 0 );
    FMachine.CreateThread(LFunction).DelayedStart(0);
end;

function TD3ScriptBridge.StartEntityFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
var
  LFunction: TDoomScriptFunction;
  LThread: TDoomScriptThread;
begin
  LFunction := FMachine.ScriptProgram.FindFunction(AName);
  Result := Assigned(LFunction);
  if not Result then
    Exit;
  LThread := FMachine.CreateThread;
  LThread.CallFunction(AEntityNumber, LFunction, False);
  LThread.DelayedStart(0);
end;

procedure TD3ScriptBridge.SetSkill(const ASkill: Integer);
begin
end;

procedure TD3ScriptBridge.CacheDictionaryMedia(const ADict: TIdDict);
begin
end;

procedure TD3ScriptBridge.SpreadLocations;
begin
end;

procedure TD3ScriptBridge.RandomizeInitialSpawns;
begin
end;

procedure TD3ScriptBridge.SetSkipSpecular(const AValue: Boolean);
begin
end;

procedure TD3ScriptBridge.ServiceEvents;
begin
  FMachine.ServiceEvents;
end;

procedure TD3ScriptBridge.CancelEvents(const AObject: TObject);
var
  LTarget: TDoomScriptEventTarget;
begin
  if FTargetByObject.TryGetValue(AObject, LTarget) then
    FMachine.Queue.CancelEvents(LTarget);
end;

procedure TD3ScriptBridge.PostEventMS(const AObject: TObject; const AEvent: TDoomScriptEventDef;
  const ATime: Integer);
var
  LTarget: TDoomScriptEventTarget;
begin
  if FTargetByObject.TryGetValue(AObject, LTarget) then
    FMachine.Queue.PostEventMS(LTarget, AEvent, ATime);
end;

procedure TD3ScriptBridge.PostEventMS(const AObject: TObject; const AEvent: TDoomScriptEventDef;
  const ATime: Integer; const AArgs: array of TDoomScriptEventArg);
var
  LTarget: TDoomScriptEventTarget;
begin
  if FTargetByObject.TryGetValue(AObject, LTarget) then
    FMachine.Queue.PostEventMS(LTarget, AEvent, ATime, AArgs);
end;

procedure TD3ScriptBridge.PostEventSec(const AObject: TObject; const AEvent: TDoomScriptEventDef;
  const ASeconds: Single; const AArgs: array of TDoomScriptEventArg);
var
  LTarget: TDoomScriptEventTarget;
begin
  if FTargetByObject.TryGetValue(AObject, LTarget) then
    FMachine.Queue.PostEventSec(LTarget, AEvent, ASeconds, AArgs);
end;

procedure TD3ScriptBridge.CancelEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef);
var
  LTarget: TDoomScriptEventTarget;
begin
  if FTargetByObject.TryGetValue(AObject, LTarget) then
    FMachine.Queue.CancelEvents(LTarget, AEvent);
end;

function TD3ScriptBridge.SetType(const AEntityNumber: Integer; const ATypeName: AnsiString): Boolean;
var
  LObject: TDoomScriptObject;
begin
  LObject := FMachine.Entities.ObjectOf(AEntityNumber);
  Result := Assigned(LObject) and LObject.SetType(ATypeName);
end;

function TD3ScriptBridge.HasFunction(const AName: AnsiString): Boolean;
begin
  Result := Assigned(FMachine.ScriptProgram.FindFunction(AName));
end;

procedure TD3ScriptBridge.ReturnFloat(const AValue: Single);
begin
  FMachine.ScriptProgram.ReturnFloat(AValue);
end;

procedure TD3ScriptBridge.ReturnInteger(const AValue: Integer);
begin
  // idThread::ReturnInt writes a float: the language has no integers
  FMachine.ScriptProgram.ReturnFloat(AValue);
end;

procedure TD3ScriptBridge.ReturnString(const AText: AnsiString);
begin
  FMachine.ScriptProgram.ReturnString(AText);
end;

procedure TD3ScriptBridge.ReturnVector(const AValue: TIdVec3);
begin
  FMachine.ScriptProgram.ReturnVector(AValue);
end;

procedure TD3ScriptBridge.ReturnEntity(const AEntityNumber: Integer);
begin
  FMachine.ScriptProgram.ReturnEntity(AEntityNumber);
end;

function TD3ScriptBridge.CurrentThreadNum: Integer;
begin
  Result := TDoomScriptThread.CurrentThreadNum(FMachine.Context);
end;

procedure TD3ScriptBridge.ObjectMoveDone(const AThreadNum, AEntityNumber: Integer);
begin
  TDoomScriptThread.ObjectMoveDone(FMachine.Context, AThreadNum, AEntityNumber);
end;

function TD3ScriptBridge.BeginMultiFrameEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef): Boolean;
var
  LTarget: TDoomScriptEventTarget;
begin
  // the interpreter knows the target of the machine, not the object of the game
  if not FTargetByObject.TryGetValue(AObject, LTarget) then
    Exit(False);
  Result := TDoomScriptThread.BeginMultiFrameEvent(FMachine.Context, LTarget, AEvent);
end;

procedure TD3ScriptBridge.EndMultiFrameEvent(const AObject: TObject; const AEvent: TDoomScriptEventDef);
var
  LTarget: TDoomScriptEventTarget;
begin
  if FTargetByObject.TryGetValue(AObject, LTarget) then
    TDoomScriptThread.EndMultiFrameEvent(FMachine.Context, LTarget, AEvent);
end;

function TD3ScriptBridge.HasSignalFunction(const AFunctionName: AnsiString): Boolean;
begin
  Result := Assigned(FMachine.ScriptProgram.FindFunction(AFunctionName));
end;

procedure TD3ScriptBridge.RunSignal(const AThreadNum, AEntityNumber: Integer; const AFunctionName: AnsiString);
var
  LThread: TDoomScriptThread;
  LCurrent: TObject;
begin
  LThread := TDoomScriptThread.GetThread(FMachine.Context, AThreadNum);
  if not Assigned(LThread) then
    Exit;
  LThread.CallFunction(AEntityNumber, FMachine.ScriptProgram.FindFunction(AFunctionName), True);
  LCurrent := FMachine.Context.CurrentThread;
  try
    LThread.Execute;
  except
    // an error leaves the failed thread as the current one
    FMachine.Context.CurrentThread := TDoomScriptThread(LCurrent);
    raise;
  end;
end;

end.
