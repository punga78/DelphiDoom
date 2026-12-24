{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - a script thread of an actor               }
{                                                                              }
{  Written for this repository: an adapter over TDoomScriptThread.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ScriptThread;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.Machine, DelphiDoom.DoomScript.Thread, DelphiDoom.D3Game.ActorScripts.Intf,
  DelphiDoom.D3Game.SavedScriptThread.Intf;

type
  /// <summary><c>ID3ScriptThread</c> over a thread of the script machine, which it owns</summary>
  TD3ScriptThread = class(TInterfacedObject, ID3ScriptThread, ID3SavedScriptThread)
  strict private
    FMachine: TDoomScriptMachine;
    FThread: TDoomScriptThread;
  public
    /// <summary>A new thread of the machine (not owned), manual control and manual delete</summary>
    constructor Create(const AMachine: TDoomScriptMachine; const AName: AnsiString);
    /// <summary>Frees the thread, unless a restart of the program has done it</summary>
    destructor Destroy; override;
    /// <summary>A method of the script object of an entity, on an empty stack</summary>
    function CallFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>idThread::Execute</summary>
    function Execute: Boolean;
    /// <summary>idThread::IsWaiting</summary>
    function IsWaiting: Boolean;
    /// <summary>idThread::EndThread</summary>
    procedure EndThread;
    /// <summary>idThread::DoneProcessing</summary>
    procedure DoneProcessing;
    /// <summary>idThread::Warning</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>The place of the thread in the list of the machine; -1 if a restart freed it</summary>
    function GetThreadIndex: Integer;
    /// <summary>
    ///   The thread of that place of the list, after a restore of the machine: EArgumentException unless it is under
    ///   manual control and manual delete and no other owner has taken it
    /// </summary>
    procedure RebindThread(const AIndex: Integer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Defs, DelphiDoom.DoomScript.ScriptObject;

const
  SBadIndex = 'TD3ScriptThread.RebindThread: no thread at %d in the restored machine';
  SNotManual = 'TD3ScriptThread.RebindThread: the thread at %d is not under manual control and manual delete';
  SAlreadyBound = 'TD3ScriptThread.RebindThread: the thread at %d is already taken by another owner';

constructor TD3ScriptThread.Create(const AMachine: TDoomScriptMachine; const AName: AnsiString);
begin
  inherited Create;
  FMachine := AMachine;
  FThread := AMachine.CreateThread;
  FThread.ManualDelete;
  FThread.ManualControl;
  FThread.Holder := Self;
  if Length(AName) > 0 then
    FThread.SetThreadName(AName);
end;

destructor TD3ScriptThread.Destroy;
begin
  // idThread::Restart frees every thread of the machine; after a restore another thread may have the address of the
  // one freed (IndexOf only compares the pointers): it is freed only if it is still the one this object holds
  if Assigned(FThread) and (FMachine.Context.Threads.IndexOf(FThread) >= 0) and (FThread.Holder = Self) then
    FThread.Free;
  inherited Destroy;
end;

function TD3ScriptThread.CallFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
var
  LObject: TDoomScriptObject;
  LFunction: TDoomScriptFunction;
begin
  LObject := FMachine.Entities.ObjectOf(AEntityNumber);
  LFunction := nil;
  if Assigned(LObject) then
    LFunction := LObject.GetFunction(AName);
  Result := Assigned(LFunction);
  if Result then
    FThread.CallFunction(AEntityNumber, LFunction, True);
end;

function TD3ScriptThread.Execute: Boolean;
var
  LCurrent: TObject;
begin
  LCurrent := FMachine.Context.CurrentThread;
  try
    Result := FThread.Execute;
  except
    // an error leaves the failed thread as the current one
    FMachine.Context.CurrentThread := TDoomScriptThread(LCurrent);
    raise;
  end;
end;

function TD3ScriptThread.IsWaiting: Boolean;
begin
  Result := FThread.IsWaiting;
end;

procedure TD3ScriptThread.EndThread;
begin
  FThread.EndThread;
end;

procedure TD3ScriptThread.DoneProcessing;
begin
  FThread.DoneProcessing;
end;

procedure TD3ScriptThread.Warning(const AText: AnsiString);
begin
  FThread.Warning(string(AText));
end;

function TD3ScriptThread.GetThreadIndex: Integer;
begin
  Result := FMachine.Context.Threads.IndexOf(FThread);
end;

procedure TD3ScriptThread.RebindThread(const AIndex: Integer);
var
  LThread: TDoomScriptThread;
begin
  if (AIndex < 0) or (AIndex >= FMachine.NumThreads) then
    raise EArgumentException.CreateFmt(SBadIndex, [AIndex]);
  LThread := FMachine.ThreadAt(AIndex);
  // a thread of the queue would also run and free itself; one taken by another owner would run twice a frame and be
  // freed twice (the thread of the spawn is gone with the restart of the program: it is not touched)
  if not (LThread.IsManualControl and LThread.IsManualDelete) then
    raise EArgumentException.CreateFmt(SNotManual, [AIndex]);
  if Assigned(LThread.Holder) and (LThread.Holder <> Self) then
    raise EArgumentException.CreateFmt(SAlreadyBound, [AIndex]);
  // the thread of the save keeps its manual control and manual delete (idThread::Restore)
  FThread := LThread;
  FThread.Holder := Self;
end;

end.
