{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the script state of idActor                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (idActor: the script).          }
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
unit DelphiDoom.D3Game.Actor.Script;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.ActorScripts.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The thread of the script object of an actor and its states: <c>init</c> first, then the functions that
  ///   <c>setState</c> and <c>setNextState</c> name (ConstructScriptObject, SetState, UpdateScript).
  /// </summary>
  TD3ActorScript = class
  strict private
    FEntityNumber: Integer;
    FThread: ID3ScriptThread;
    FState: AnsiString;
    FIdealState: AnsiString;
    procedure EnterState(const AName: AnsiString);
  public
    /// <summary>
    ///   idActor::ConstructScriptObject: the thread on <c>init</c> of the object of the entity; it runs at the first
    ///   <c>Update</c>
    /// </summary>
    procedure Construct(const AEntityNumber: Integer; const AThread: ID3ScriptThread);
    /// <summary>
    ///   idActor::Event_SetNextState: the state to enter at the next round. <c>AStop</c> (setState) also stops the
    ///   thread after the event.
    /// </summary>
    procedure SetNextState(const AName: AnsiString; const AStop: Boolean);
    /// <summary>
    ///   idActor::SetState( function ): the state and the ideal state are that function, and the thread calls it now
    ///   (it runs at the next <c>Update</c>)
    /// </summary>
    procedure SetState(const AName: AnsiString);
    /// <summary>idActor::UpdateScript: up to twenty state changes; false if it had to give up</summary>
    function Update: Boolean;
    /// <summary>idThread::EndThread</summary>
    procedure Stop;
    /// <summary>idThread::DoneProcessing of the thread: it stops after the running event</summary>
    procedure DoneProcessing;
    /// <summary>The thread goes (idActor::ShutdownThreads)</summary>
    procedure Shutdown;
    /// <summary>idThread::Warning of the thread; nothing without one</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>Whether <c>Construct</c> has given a thread</summary>
    function IsActive: Boolean;
    /// <summary>The name of the state function; empty before the first <c>setState</c></summary>
    property State: AnsiString read FState;
    /// <summary>The part of idActor::Save of the script (T33): the thread, the state and the ideal state</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The same part of idActor::Restore: the thread of the spawn takes the place of the save</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.D3Game.SaveScriptThread;

const
  STATE_CHANGES_PER_UPDATE = 20;

procedure TD3ActorScript.Construct(const AEntityNumber: Integer; const AThread: ID3ScriptThread);
begin
  FEntityNumber := AEntityNumber;
  FThread := AThread;
  FState := '';
  FIdealState := '';
  FThread.CallFunction(FEntityNumber, 'init');
end;

procedure TD3ActorScript.SetNextState(const AName: AnsiString; const AStop: Boolean);
begin
  FIdealState := AName;
  // asking the running state again enters it again
  if FIdealState = FState then
    FState := '';
  if AStop and Assigned(FThread) then
    FThread.DoneProcessing;
end;

procedure TD3ActorScript.SetState(const AName: AnsiString);
begin
  if not Assigned(FThread) then
    Exit;
  FIdealState := AName;
  EnterState(AName);
end;

procedure TD3ActorScript.EnterState(const AName: AnsiString);
begin
  FState := AName;
  FThread.CallFunction(FEntityNumber, AName);
end;

function TD3ActorScript.Update: Boolean;
var
  LRound: Integer;
begin
  Result := True;
  if not Assigned(FThread) then
    Exit;
  for LRound := 1 to STATE_CHANGES_PER_UPDATE do
  begin
    if FIdealState <> FState then
      EnterState(FIdealState);
    // don't call the script until it's done waiting
    if FThread.IsWaiting then
      Exit;
    FThread.Execute;
    if FIdealState = FState then
      Exit;
  end;
  Result := False;
end;

procedure TD3ActorScript.Stop;
begin
  if Assigned(FThread) then
    FThread.EndThread;
end;

procedure TD3ActorScript.DoneProcessing;
begin
  if Assigned(FThread) then
    FThread.DoneProcessing;
end;

procedure TD3ActorScript.Shutdown;
begin
  Stop;
  FThread := nil;
end;

procedure TD3ActorScript.Warning(const AText: AnsiString);
begin
  if Assigned(FThread) then
    FThread.Warning(AText);
end;

function TD3ActorScript.IsActive: Boolean;
begin
  Result := Assigned(FThread);
end;

procedure TD3ActorScript.SaveTo(const ASave: ID3SaveGame);
begin
  TD3SaveScriptThread.WriteThread(ASave, FThread);
  ASave.WriteString(FState);
  ASave.WriteString(FIdealState);
end;

procedure TD3ActorScript.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  TD3SaveScriptThread.ReadThread(ARestore, FThread);
  FState := ARestore.ReadString;
  FIdealState := ARestore.ReadString;
end;

end.