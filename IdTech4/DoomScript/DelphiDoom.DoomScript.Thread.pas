{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom script (id Tech 4) - TDoomScriptThread (idThread)          }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): game\script\             }
{  Script_Thread.h, Script_Thread.cpp. Copyright (C) 1999-2011 id Software     }
{  LLC, a ZeniMax Media company.                                               }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.DoomScript.Thread;

{$I DelphiDoom.DoomScript.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Scanner.IdDict, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventTarget, DelphiDoom.DoomScript.Defs,
  DelphiDoom.DoomScript.Interpreter, DelphiDoom.DoomScript.Context, DelphiDoom.DoomScript.SaveStream;

type
  /// <summary>
  ///   idThread: a script thread - an interpreter, what it is waiting for and its name. A thread is in
  ///   the list of its context from creation to destruction; it runs when <c>Execute</c> is called, by
  ///   the event "&lt;execute&gt;" of the queue or by its owner (<c>ManualControl</c>). A thread that
  ///   ends posts its own removal ("&lt;immediateremove&gt;") unless <c>ManualDelete</c> was called: then
  ///   the owner frees it. The time is always the one of the host.
  /// </summary>
  TDoomScriptThread = class(TDoomScriptThreadBase)
  strict private
    FContext: TDoomScriptContext;
    FInterpreter: TDoomScriptInterpreter;
    FSpawnArgs: TIdDict;
    FThreadNum: Integer;
    FThreadName: AnsiString;
    FLastExecuteTime: Integer;
    FCreationTime: Integer;
    FManualControl: Boolean;
    FWaitingForThread: TDoomScriptThread;
    FWaitingFor: Integer;
    FWaitingUntil: Integer;
    FHolder: TObject;
    function GetIsManualDelete: Boolean;
    procedure Init;
    procedure DebugCreate;
  public
    /// <summary>idThread(): a thread with no function, called "thread_N"</summary>
    constructor Create(const AContext: TDoomScriptContext);
    /// <summary>idThread( self, func ): enters a method of the script object of an entity</summary>
    constructor CreateForObject(const AContext: TDoomScriptContext; const AEntityNumber: Integer;
      const AFunction: TDoomScriptFunction);
    /// <summary>idThread( func ): enters a function</summary>
    constructor CreateForFunction(const AContext: TDoomScriptContext; const AFunction: TDoomScriptFunction);
    /// <summary>idThread( source, func, args ): <c>thread f( ... )</c> of a script</summary>
    constructor CreateCall(const AContext: TDoomScriptContext; const ASource: TDoomScriptInterpreter;
      const AFunction: TDoomScriptFunction; const AArgs: Integer);
    destructor Destroy; override;

    function GetThreadName: AnsiString; override;
    procedure SetThreadName(const AName: AnsiString); override;
    function StartThread(const ASource: TDoomScriptInterpreter; const AFunction: TDoomScriptFunction;
      const AArgs: Integer): Integer; override;

    /// <summary>Tells the thread not to remove itself when it ends</summary>
    procedure ManualDelete;
    /// <summary>
    ///   idThread::Save: writes the thread number, what it waits for, its interpreter state, spawn args,
    ///   name, times and the manual control flag. The order is fixed, <c>Restore</c> reads it back in the
    ///   same order.
    /// </summary>
    /// <param name="AWriteObject">Writes the reference to the thread it waits for (nil is allowed).</param>
    procedure Save(const AStream: TStream; const AWriteObject: TDoomScriptWriteObject);
    /// <summary>
    ///   idThread::Restore: reads what <c>Save</c> wrote into this thread. Raises EDoomScriptMemoryError if
    ///   the saved entity it waits for is out of range; a saved object that is not a thread leaves it waiting
    ///   for no thread.
    /// </summary>
    /// <param name="AReadObject">Resolves a saved reference to the thread it was waiting for.</param>
    procedure Restore(const AStream: TStream; const AReadObject: TDoomScriptReadObject);
    /// <summary>
    ///   Turns on the instruction trace of the interpreter of this thread (idThread::EnableDebugInfo).
    /// </summary>
    procedure EnableDebugInfo;
    /// <summary>Turns off the instruction trace of the interpreter of this thread.</summary>
    procedure DisableDebugInfo;
    /// <summary>
    ///   Clears what the thread waits for and tells the interpreter it is done for this run, so
    ///   <c>Execute</c> returns False at the next opportunity. Nothing resumes the thread by itself: the
    ///   caller must set a wait or restart it.
    /// </summary>
    procedure Pause;
    /// <summary>
    ///   Pauses the thread until <c>ATime</c> milliseconds after the time of the host; <c>Execute</c> then
    ///   posts the next "&lt;execute&gt;" event.
    /// </summary>
    procedure WaitMS(const ATime: Integer);
    /// <summary>
    ///   Same as <c>WaitMS</c> with the time in seconds, converted as SEC2MS does (rounded to nearest even).
    /// </summary>
    procedure WaitSec(const ATime: Single);
    /// <summary>
    ///   Pauses the thread for one frame (the frame length the host gives). A thread in manual control sets
    ///   no wake-up time, so its owner can run it again in the same frame.
    /// </summary>
    procedure WaitFrame;
    /// <summary>Waits until the entity calls <c>ObjectMoveDone</c></summary>
    procedure WaitForEntity(const AEntityNumber: Integer);
    /// <summary>
    ///   Pauses the thread until the given thread is destroyed (<c>ThreadCallback</c> then restarts it).
    /// </summary>
    procedure WaitForThread(const AThread: TDoomScriptThread);
    /// <summary>
    ///   idThread::CallFunction: makes the thread enter a function; any wait is cleared. If
    ///   <c>AClearStack</c> is true the call stack is emptied first, otherwise the function is called from
    ///   where the thread is.
    /// </summary>
    procedure CallFunction(const AFunction: TDoomScriptFunction; const AClearStack: Boolean); overload;
    /// <summary>
    ///   idThread::CallFunction( obj, func ): same as the other overload for a method of the script object of
    ///   an entity (<c>AEntityNumber</c>).
    /// </summary>
    procedure CallFunction(const AEntityNumber: Integer; const AFunction: TDoomScriptFunction;
      const AClearStack: Boolean); overload;
    /// <summary>
    ///   idThread::DisplayInfo: prints a report of the thread to the log: number, name, file and line,
    ///   creation time, status (dying, processing, or paused and why) and its call stack.
    /// </summary>
    procedure DisplayInfo;
    /// <summary>
    ///   True if the thread has been paused and has not been continued (<c>Pause</c>, a wait or
    ///   <c>DoneProcessing</c>).
    /// </summary>
    function IsDoneProcessing: Boolean;
    /// <summary>
    ///   True once <c>EndThread</c> was called; the thread leaves on its own at the next <c>Execute</c>.
    /// </summary>
    function IsDying: Boolean;
    /// <summary>Tells the thread to die: it exits on its own</summary>
    procedure EndThread;
    /// <summary>Runs the thread; true when it is done</summary>
    function Execute: Boolean;
    /// <summary>
    ///   Takes the thread out of the queue: it is not run by "&lt;execute&gt;" events any more, only when its
    ///   owner calls <c>Execute</c>. Pending execute events of the thread are cancelled.
    /// </summary>
    procedure ManualControl;
    /// <summary>Marks the thread as done for this run without touching what it waits for.</summary>
    procedure DoneProcessing;
    /// <summary>Lets a thread that was marked as done run again.</summary>
    procedure ContinueProcessing;
    /// <summary>
    ///   True if the thread waits for another thread or an entity, or for a time that is still in the future.
    /// </summary>
    function IsWaiting: Boolean;
    /// <summary>Forgets every wait: the entity (set to no entity), the thread and the time.</summary>
    procedure ClearWaitFor;
    /// <summary>True if the thread waits for exactly this entity handle.</summary>
    function IsWaitingFor(const AEntityNumber: Integer): Boolean;
    /// <summary>
    ///   idThread::ObjectMoveDone: if the thread was waiting for this entity, clears the wait and schedules
    ///   the thread to run at once.
    /// </summary>
    procedure ObjectMoveDone(const AEntityNumber: Integer); overload;
    /// <summary>
    ///   idThread::Callback: called when a thread is destroyed; if it is the one this thread waits for, the
    ///   wait ends and the thread is scheduled to run at once. A dying thread ignores it.
    /// </summary>
    procedure ThreadCallback(const AThread: TDoomScriptThread);
    /// <summary>
    ///   Schedules the thread to run after <c>ADelay</c> milliseconds, replacing any execute event already
    ///   queued for it. At time 0 or earlier the delay is made one longer so that it never runs inside the
    ///   event loop that posts it.
    /// </summary>
    procedure DelayedStart(ADelay: Integer);
    /// <summary>
    ///   Cancels any queued execute event and runs the thread now; returns what <c>Execute</c> returns (True
    ///   when the thread ended).
    /// </summary>
    function Start: Boolean;
    /// <summary>The thread this one waits for; nil if it waits for none.</summary>
    function WaitingOnThread: TDoomScriptThread;
    /// <summary>Raises the error of the interpreter, with file, line and thread name</summary>
    procedure Error(const AText: string);
    /// <summary>
    ///   Prints a warning with the file, line and thread name through the interpreter; the thread keeps
    ///   running.
    /// </summary>
    procedure Warning(const AText: string);

    /// <summary>idThread::GetThread: the thread with this number, nil if none</summary>
    class function GetThread(const AContext: TDoomScriptContext; const ANum: Integer): TDoomScriptThread; static;
    /// <summary>idThread::KillThread( name ): ends the threads whose name matches; a '*' ends the comparison</summary>
    class procedure KillThread(const AContext: TDoomScriptContext; const AName: AnsiString); overload; static;
    /// <summary>
    ///   idThread::KillThread( num ): tells the thread with this number to die; nothing if there is none.
    /// </summary>
    class procedure KillThread(const AContext: TDoomScriptContext; const ANum: Integer); overload; static;
    /// <summary>idThread::Restart: frees every thread and resets the numbering</summary>
    class procedure Restart(const AContext: TDoomScriptContext); static;
    /// <summary>idThread::ObjectMoveDone( threadnum, obj )</summary>
    class procedure ObjectMoveDone(const AContext: TDoomScriptContext; const AThreadNum,
      AEntityNumber: Integer); overload; static;
    /// <summary>idThread::ListThreads_f</summary>
    class procedure ListThreads(const AContext: TDoomScriptContext); static;
    /// <summary>idThread::CurrentThread</summary>
    class function CurrentThread(const AContext: TDoomScriptContext): TDoomScriptThread; static;
    /// <summary>The number of the thread that is running, 0 if none is.</summary>
    class function CurrentThreadNum(const AContext: TDoomScriptContext): Integer; static;
    /// <summary>
    ///   idThread::BeginMultiFrameEvent: starts a multi-frame event on the running thread; True when it
    ///   starts, False when that event is already in progress. Raises EDoomScriptError if no thread is
    ///   running, if <c>AEntity</c> is not the entity the thread is handling or if a different event is in
    ///   progress.
    /// </summary>
    class function BeginMultiFrameEvent(const AContext: TDoomScriptContext; const AEntity: TDoomScriptEventTarget;
      const AEvent: TDoomScriptEventDef): Boolean; static;
    /// <summary>
    ///   idThread::EndMultiFrameEvent: ends the multi-frame event of the running thread. Raises
    ///   EDoomScriptError if no thread is running or if <c>AEvent</c> is not the event in progress.
    /// </summary>
    class procedure EndMultiFrameEvent(const AContext: TDoomScriptContext; const AEntity: TDoomScriptEventTarget;
      const AEvent: TDoomScriptEventDef); static;

    /// <summary>The shared state of the machine this thread belongs to.</summary>
    property Context: TDoomScriptContext read FContext;
    /// <summary>The interpreter that runs the code of the thread; owned by the thread.</summary>
    property Interpreter: TDoomScriptInterpreter read FInterpreter;
    /// <summary>
    ///   The key and value pairs the thread was started with (idThread::spawnArgs), saved with it; owned by
    ///   the thread.
    /// </summary>
    property SpawnArgs: TIdDict read FSpawnArgs;
    /// <summary>
    ///   The number that identifies the thread to scripts; unique among the live threads and never 0. It is
    ///   assigned at creation and written only when a save is restored.
    /// </summary>
    property ThreadNum: Integer read FThreadNum write FThreadNum;
    /// <summary>The host time of the last <c>Execute</c> in milliseconds, 0 if it never ran.</summary>
    property LastExecuteTime: Integer read FLastExecuteTime;
    /// <summary>The host time at which the thread was created, in milliseconds.</summary>
    property CreationTime: Integer read FCreationTime;
    /// <summary>True after <c>ManualControl</c>: the owner runs the thread, the queue does not.</summary>
    property IsManualControl: Boolean read FManualControl;
    /// <summary>True after <c>ManualDelete</c>: the thread does not remove itself when it ends.</summary>
    property IsManualDelete: Boolean read GetIsManualDelete;
    /// <summary>
    ///   The object of the host that runs and frees the thread (not in the original, not saved): nil for a thread
    ///   made by the machine, as every thread of a restore is, until a host takes it
    /// </summary>
    property Holder: TObject read FHolder write FHolder;
    /// <summary>The entity handle the thread waits for, DS_ENTITYNUM_NONE if none.</summary>
    property WaitingFor: Integer read FWaitingFor;
    /// <summary>The host time (milliseconds) the thread waits for, 0 if it waits for no time.</summary>
    property WaitingUntil: Integer read FWaitingUntil;
  end;

implementation

const
  SNoCurrentThreadBegin = 'idThread::BeginMultiFrameEvent called without a current thread';
  SNoCurrentThreadEnd = 'idThread::EndMultiFrameEvent called without a current thread';
  SRestoreWaitingFor = 'idThread::Restore: invalid entity number %d';

{ TDoomScriptThread }

procedure TDoomScriptThread.Init;
begin
  FSpawnArgs := TIdDict.Create(FContext.Log);
  FInterpreter := TDoomScriptInterpreter.Create(FContext.ScriptProgram, FContext.Entities, FContext.Events,
    FContext.Host, FContext.Log, Self);
  // create a unique threadNum
  repeat
    Inc(FContext.ThreadIndex);
    if FContext.ThreadIndex = 0 then
      FContext.ThreadIndex := 1;
  until not Assigned(GetThread(FContext, FContext.ThreadIndex));
  FThreadNum := FContext.ThreadIndex;
  FContext.Threads.Add(Self);
  FCreationTime := FContext.Host.GetTime;
  FLastExecuteTime := 0;
  FManualControl := False;
  ClearWaitFor;
end;

procedure TDoomScriptThread.DebugCreate;
begin
  if FContext.Host.DebugScript then
    FContext.Print(Format('%d: create thread (%d) ''%s'''#10, [FContext.Host.GetTime, FThreadNum,
      string(FThreadName)]));
end;

constructor TDoomScriptThread.Create(const AContext: TDoomScriptContext);
begin
  inherited Create(AContext.ThreadClass);
  FContext := AContext;
  Init;
  SetThreadName(AnsiString(Format('thread_%d', [FContext.ThreadIndex])));
  DebugCreate;
end;

constructor TDoomScriptThread.CreateForObject(const AContext: TDoomScriptContext; const AEntityNumber: Integer;
  const AFunction: TDoomScriptFunction);
begin
  inherited Create(AContext.ThreadClass);
  FContext := AContext;
  Init;
  SetThreadName(FContext.Entities.NameOf(AEntityNumber));
  FInterpreter.EnterObjectFunction(AEntityNumber, AFunction, False);
  DebugCreate;
end;

constructor TDoomScriptThread.CreateForFunction(const AContext: TDoomScriptContext;
  const AFunction: TDoomScriptFunction);
begin
  inherited Create(AContext.ThreadClass);
  FContext := AContext;
  Init;
  if Assigned(AFunction) then
    SetThreadName(AFunction.Name);
  FInterpreter.EnterFunction(AFunction, False);
  DebugCreate;
end;

constructor TDoomScriptThread.CreateCall(const AContext: TDoomScriptContext; const ASource: TDoomScriptInterpreter;
  const AFunction: TDoomScriptFunction; const AArgs: Integer);
begin
  inherited Create(AContext.ThreadClass);
  FContext := AContext;
  Init;
  FInterpreter.ThreadCall(ASource, AFunction, AArgs);
  DebugCreate;
end;

destructor TDoomScriptThread.Destroy;
var
  LIndex: Integer;
  LCount: Integer;
  LThread: TDoomScriptThread;
begin
  // a constructor that failed before Init has no context parts to release
  if Assigned(FContext) and Assigned(FInterpreter) then
  begin
    if FContext.Host.DebugScript then
      FContext.Print(Format('%d: end thread (%d) ''%s'''#10, [FContext.Host.GetTime, FThreadNum,
        string(FThreadName)]));
    FContext.Threads.Remove(Self);
    LCount := FContext.Threads.Count;
    LIndex := 0;
    while (LIndex < LCount) and (LIndex < FContext.Threads.Count) do
    begin
      LThread := TDoomScriptThread(FContext.Threads[LIndex]);
      if LThread.WaitingOnThread = Self then
        LThread.ThreadCallback(Self);
      Inc(LIndex);
    end;
    if FContext.CurrentThread = Self then
      FContext.CurrentThread := nil;
    // idClass::~idClass
    FContext.Queue.CancelEvents(Self);
  end;
  FInterpreter.Free;
  FSpawnArgs.Free;
  inherited;
end;

function TDoomScriptThread.GetThreadName: AnsiString;
begin
  Result := FThreadName;
end;

procedure TDoomScriptThread.SetThreadName(const AName: AnsiString);
begin
  FThreadName := AName;
end;

function TDoomScriptThread.StartThread(const ASource: TDoomScriptInterpreter; const AFunction: TDoomScriptFunction;
  const AArgs: Integer): Integer;
var
  LThread: TDoomScriptThread;
begin
  LThread := TDoomScriptThread.CreateCall(FContext, ASource, AFunction, AArgs);
  Result := LThread.ThreadNum;
  LThread.Start;
end;

procedure TDoomScriptThread.ManualDelete;
begin
  FInterpreter.TerminateOnExit := False;
end;

function TDoomScriptThread.GetIsManualDelete: Boolean;
begin
  Result := not FInterpreter.TerminateOnExit;
end;

procedure TDoomScriptThread.Save(const AStream: TStream; const AWriteObject: TDoomScriptWriteObject);
begin
  // threads are restored in the same order: the number is checked then
  TDoomScriptSaveStream.WriteInt(AStream, FThreadNum);
  AWriteObject(AStream, FWaitingForThread);
  TDoomScriptSaveStream.WriteInt(AStream, FWaitingFor);
  TDoomScriptSaveStream.WriteInt(AStream, FWaitingUntil);
  FInterpreter.Save(AStream, AWriteObject);
  TDoomScriptSaveStream.WriteDict(AStream, FSpawnArgs);
  TDoomScriptSaveStream.WriteString(AStream, FThreadName);
  TDoomScriptSaveStream.WriteInt(AStream, FLastExecuteTime);
  TDoomScriptSaveStream.WriteInt(AStream, FCreationTime);
  TDoomScriptSaveStream.WriteBool(AStream, FManualControl);
end;

procedure TDoomScriptThread.Restore(const AStream: TStream; const AReadObject: TDoomScriptReadObject);
var
  LObject: TObject;
  LWaitingFor: Integer;
begin
  FThreadNum := TDoomScriptSaveStream.ReadInt(AStream);
  LObject := AReadObject(AStream);
  if LObject is TDoomScriptThread then
    FWaitingForThread := TDoomScriptThread(LObject)
  else
    FWaitingForThread := nil;
  LWaitingFor := TDoomScriptSaveStream.ReadInt(AStream);
  if (LWaitingFor < 0) or (LWaitingFor >= DS_MAX_GENTITIES) then
    raise EDoomScriptMemoryError.CreateFmt(SRestoreWaitingFor, [LWaitingFor]);
  FWaitingFor := LWaitingFor;
  FWaitingUntil := TDoomScriptSaveStream.ReadInt(AStream);
  FInterpreter.Restore(AStream, AReadObject);
  TDoomScriptSaveStream.ReadDict(AStream, FSpawnArgs);
  FThreadName := TDoomScriptSaveStream.ReadString(AStream);
  FLastExecuteTime := TDoomScriptSaveStream.ReadInt(AStream);
  FCreationTime := TDoomScriptSaveStream.ReadInt(AStream);
  FManualControl := TDoomScriptSaveStream.ReadBool(AStream);
end;

procedure TDoomScriptThread.EnableDebugInfo;
begin
  FInterpreter.Debug := True;
end;

procedure TDoomScriptThread.DisableDebugInfo;
begin
  FInterpreter.Debug := False;
end;

class function TDoomScriptThread.GetThread(const AContext: TDoomScriptContext; const ANum: Integer): TDoomScriptThread;
var
  LIndex: Integer;
begin
  for LIndex := 0 to AContext.Threads.Count - 1 do
    if TDoomScriptThread(AContext.Threads[LIndex]).FThreadNum = ANum then
      Exit(TDoomScriptThread(AContext.Threads[LIndex]));
  Result := nil;
end;

class function TDoomScriptThread.CurrentThread(const AContext: TDoomScriptContext): TDoomScriptThread;
begin
  Result := TDoomScriptThread(AContext.CurrentThread);
end;

class function TDoomScriptThread.CurrentThreadNum(const AContext: TDoomScriptContext): Integer;
begin
  if Assigned(AContext.CurrentThread) then
    Result := TDoomScriptThread(AContext.CurrentThread).FThreadNum
  else
    Result := 0;
end;

class function TDoomScriptThread.BeginMultiFrameEvent(const AContext: TDoomScriptContext;
  const AEntity: TDoomScriptEventTarget; const AEvent: TDoomScriptEventDef): Boolean;
begin
  if not Assigned(AContext.CurrentThread) then
    raise EDoomScriptError.Create(SNoCurrentThreadBegin);
  Result := TDoomScriptThread(AContext.CurrentThread).FInterpreter.BeginMultiFrameEvent(AEntity, AEvent);
end;

class procedure TDoomScriptThread.EndMultiFrameEvent(const AContext: TDoomScriptContext;
  const AEntity: TDoomScriptEventTarget; const AEvent: TDoomScriptEventDef);
begin
  if not Assigned(AContext.CurrentThread) then
    raise EDoomScriptError.Create(SNoCurrentThreadEnd);
  TDoomScriptThread(AContext.CurrentThread).FInterpreter.EndMultiFrameEvent(AEntity, AEvent);
end;

procedure TDoomScriptThread.DisplayInfo;
var
  LTime: Integer;
begin
  LTime := FContext.Host.GetTime;
  FContext.Print(Format('%12d: ''%s'''#10'        File: %s(%d)'#10'     Created: %d (%d ms ago)'#10'      Status: ',
    [FThreadNum, string(FThreadName), string(FInterpreter.CurrentFile), FInterpreter.CurrentLine, FCreationTime,
    LTime - FCreationTime]));
  if FInterpreter.ThreadDying then
    FContext.Print('Dying'#10)
  else if FInterpreter.DoneProcessing then
  begin
    FContext.Print(Format('Paused since %d (%d ms)'#10'      Reason: ', [FLastExecuteTime, LTime - FLastExecuteTime]));
    if Assigned(FWaitingForThread) then
      FContext.Print(Format('Waiting for thread #%3d ''%s'''#10, [FWaitingForThread.FThreadNum,
        string(FWaitingForThread.FThreadName)]))
    else if (FWaitingFor <> DS_ENTITYNUM_NONE) and FContext.Entities.Exists(FWaitingFor) then
      FContext.Print(Format('Waiting for entity #%3d ''%s'''#10, [FWaitingFor,
        string(FContext.Entities.NameOf(FWaitingFor))]))
    else if FWaitingUntil <> 0 then
      FContext.Print(Format('Waiting until %d (%d ms total wait time)'#10, [FWaitingUntil,
        FWaitingUntil - FLastExecuteTime]))
    else
      FContext.Print('None'#10);
  end
  else
    FContext.Print('Processing'#10);
  FInterpreter.DisplayInfo;
  FContext.Print(#10);
end;

class procedure TDoomScriptThread.ListThreads(const AContext: TDoomScriptContext);
var
  LIndex: Integer;
  LThread: TDoomScriptThread;
begin
  for LIndex := 0 to AContext.Threads.Count - 1 do
  begin
    LThread := TDoomScriptThread(AContext.Threads[LIndex]);
    AContext.Print(Format('%3d: %-20s : %s(%d)'#10, [LThread.FThreadNum, string(LThread.FThreadName),
      string(LThread.FInterpreter.CurrentFile), LThread.FInterpreter.CurrentLine]));
  end;
  AContext.Print(Format('%d active threads'#10#10, [AContext.Threads.Count]));
end;

class procedure TDoomScriptThread.Restart(const AContext: TDoomScriptContext);
var
  LIndex: Integer;
begin
  // reset the threadIndex
  AContext.ThreadIndex := 0;
  AContext.CurrentThread := nil;
  LIndex := AContext.Threads.Count - 1;
  while LIndex >= 0 do
  begin
    if LIndex < AContext.Threads.Count then
      AContext.Threads[LIndex].Free;
    Dec(LIndex);
  end;
  AContext.Threads.Clear;
end;

procedure TDoomScriptThread.DelayedStart(ADelay: Integer);
begin
  FContext.Queue.CancelEvents(Self, FContext.EvExecute);
  if FContext.Host.GetTime <= 0 then
    Inc(ADelay);
  FContext.Queue.PostEventMS(Self, FContext.EvExecute, ADelay);
end;

function TDoomScriptThread.Start: Boolean;
begin
  FContext.Queue.CancelEvents(Self, FContext.EvExecute);
  Result := Execute;
end;

class procedure TDoomScriptThread.ObjectMoveDone(const AContext: TDoomScriptContext; const AThreadNum,
  AEntityNumber: Integer);
var
  LThread: TDoomScriptThread;
begin
  if AThreadNum = 0 then
    Exit;
  LThread := GetThread(AContext, AThreadNum);
  if Assigned(LThread) then
    LThread.ObjectMoveDone(AEntityNumber);
end;

procedure TDoomScriptThread.EndThread;
begin
  // Tell thread to die.  It will exit on its own.
  Pause;
  FInterpreter.ThreadDying := True;
end;

class procedure TDoomScriptThread.KillThread(const AContext: TDoomScriptContext; const AName: AnsiString);
var
  LIndex: Integer;
  LLength: Integer;
  LThread: TDoomScriptThread;
begin
  // see if the name uses a wild card
  LLength := Pos(AnsiChar('*'), AName) - 1;
  if LLength < 0 then
    LLength := Length(AName);
  // kill only those threads whose name matches name
  for LIndex := 0 to AContext.Threads.Count - 1 do
  begin
    LThread := TDoomScriptThread(AContext.Threads[LIndex]);
    if Copy(LThread.FThreadName, 1, LLength) = Copy(AName, 1, LLength) then
      LThread.EndThread;
  end;
end;

class procedure TDoomScriptThread.KillThread(const AContext: TDoomScriptContext; const ANum: Integer);
var
  LThread: TDoomScriptThread;
begin
  LThread := GetThread(AContext, ANum);
  if Assigned(LThread) then
    // Tell thread to die.  It will delete itself on it's own.
    LThread.EndThread;
end;

function TDoomScriptThread.Execute: Boolean;
var
  LOldThread: TDoomScriptThreadBase;
  LTime: Integer;
begin
  LTime := FContext.Host.GetTime;
  if FManualControl and (FWaitingUntil > LTime) then
    Exit(False);
  LOldThread := FContext.CurrentThread;
  FContext.CurrentThread := Self;
  FLastExecuteTime := LTime;
  ClearWaitFor;
  Result := FInterpreter.Execute;
  if Result then
  begin
    EndThread;
    if FInterpreter.TerminateOnExit then
      FContext.Queue.PostEventMS(Self, FContext.EvRemove, 0);
  end
  else if not FManualControl then
  begin
    if FWaitingUntil > FLastExecuteTime then
      FContext.Queue.PostEventMS(Self, FContext.EvExecute, FWaitingUntil - FLastExecuteTime)
    else if FInterpreter.MultiFrameEventInProgress then
      FContext.Queue.PostEventMS(Self, FContext.EvExecute, FContext.Host.GetFrameMsec);
  end;
  // As in the original, an error leaves this thread as the current one (no try/finally). The thread that was
  // current before may have been removed meanwhile: the original would keep its dangling pointer.
  if Assigned(LOldThread) and (FContext.Threads.IndexOf(LOldThread) < 0) then
    LOldThread := nil;
  FContext.CurrentThread := LOldThread;
end;

procedure TDoomScriptThread.ManualControl;
begin
  FManualControl := True;
  FContext.Queue.CancelEvents(Self, FContext.EvExecute);
end;

procedure TDoomScriptThread.DoneProcessing;
begin
  FInterpreter.DoneProcessing := True;
end;

procedure TDoomScriptThread.ContinueProcessing;
begin
  FInterpreter.DoneProcessing := False;
end;

function TDoomScriptThread.IsDoneProcessing: Boolean;
begin
  Result := FInterpreter.DoneProcessing;
end;

function TDoomScriptThread.IsDying: Boolean;
begin
  Result := FInterpreter.ThreadDying;
end;

function TDoomScriptThread.IsWaiting: Boolean;
begin
  if Assigned(FWaitingForThread) or (FWaitingFor <> DS_ENTITYNUM_NONE) then
    Exit(True);
  Result := (FWaitingUntil <> 0) and (FWaitingUntil > FContext.Host.GetTime);
end;

procedure TDoomScriptThread.CallFunction(const AFunction: TDoomScriptFunction; const AClearStack: Boolean);
begin
  ClearWaitFor;
  FInterpreter.EnterFunction(AFunction, AClearStack);
end;

procedure TDoomScriptThread.CallFunction(const AEntityNumber: Integer; const AFunction: TDoomScriptFunction;
  const AClearStack: Boolean);
begin
  ClearWaitFor;
  FInterpreter.EnterObjectFunction(AEntityNumber, AFunction, AClearStack);
end;

procedure TDoomScriptThread.ClearWaitFor;
begin
  FWaitingFor := DS_ENTITYNUM_NONE;
  FWaitingForThread := nil;
  FWaitingUntil := 0;
end;

function TDoomScriptThread.IsWaitingFor(const AEntityNumber: Integer): Boolean;
begin
  Result := FWaitingFor = AEntityNumber;
end;

procedure TDoomScriptThread.ObjectMoveDone(const AEntityNumber: Integer);
begin
  if IsWaitingFor(AEntityNumber) then
  begin
    ClearWaitFor;
    DelayedStart(0);
  end;
end;

procedure TDoomScriptThread.ThreadCallback(const AThread: TDoomScriptThread);
begin
  if FInterpreter.ThreadDying then
    Exit;
  if AThread = FWaitingForThread then
  begin
    ClearWaitFor;
    DelayedStart(0);
  end;
end;

function TDoomScriptThread.WaitingOnThread: TDoomScriptThread;
begin
  Result := FWaitingForThread;
end;

procedure TDoomScriptThread.Error(const AText: string);
begin
  FInterpreter.Error(AText);
end;

procedure TDoomScriptThread.Warning(const AText: string);
begin
  FInterpreter.Warning(AText);
end;

procedure TDoomScriptThread.Pause;
begin
  ClearWaitFor;
  FInterpreter.DoneProcessing := True;
end;

procedure TDoomScriptThread.WaitMS(const ATime: Integer);
begin
  Pause;
  FWaitingUntil := FContext.Host.GetTime + ATime;
end;

procedure TDoomScriptThread.WaitSec(const ATime: Single);
begin
  WaitMS(TDoomScriptConvert.SecToMs(ATime));
end;

procedure TDoomScriptThread.WaitFrame;
begin
  Pause;
  // manual control threads don't set waitingUntil so that they can be run again that frame if necessary
  if not FManualControl then
    FWaitingUntil := FContext.Host.GetTime + FContext.Host.GetFrameMsec;
end;

procedure TDoomScriptThread.WaitForEntity(const AEntityNumber: Integer);
begin
  Pause;
  FWaitingFor := AEntityNumber;
end;

procedure TDoomScriptThread.WaitForThread(const AThread: TDoomScriptThread);
begin
  Pause;
  FWaitingForThread := AThread;
end;

end.
