//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_threads;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Threading.Types,
  DelphiDoom.Threading.Intf,
  DelphiDoom.Threading.WorkerThread.Intf, DelphiDoom.Threading.WorkerThreadFactory.Intf;

type
  // The job of a thread: the same type as TWorkerProc of Framework\Base\Threading
  threadfunc_t = TWorkerProc; // stile-ok: S06 nome storico condiviso con il progetto originale

type
  //
  // TDThread: thin facade over IWorkerThread (Framework\Base\Threading), kept for the units
  // that create their own threads (walls, fake 3d, depth buffer, menu shader, automap).
  // The thread waits on an event, is never suspended and is joined by Free.
  //
  TDThread = class // stile-ok: S05 threadfunc_t e' un alias
  private
    FWorker: IWorkerThread;
    FFunc: threadfunc_t;
  public
    /// <summary>Creates the worker thread; AFunc is the job of Activate without a function</summary>
    constructor Create(const AFunc: threadfunc_t = nil);
    /// <summary>Waits for the running job and releases the thread</summary>
    destructor Destroy; override;
    /// <summary>Runs the job of the thread</summary>
    procedure Activate(const AParms: pointer); overload;
    /// <summary>Runs the given job</summary>
    procedure Activate(const AFunc: threadfunc_t; const AParms: pointer); overload;
    /// <summary>Waits for the running job</summary>
    procedure Wait;
    /// <summary>True when no job is running</summary>
    function IsIdle: Boolean;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TThreadRoutines = class sealed // stile-ok: S05 classe delle routine accanto a TDThread
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      dotestactivethreads: boolean = true;
    /// <summary>Gives the factory of worker threads (composition root)</summary>
    class procedure I_ConfigureThreads(const AFactory: IWorkerThreadFactory); static;

    /// <summary>Nothing to do: kept for the callers</summary>
    class procedure TestActiveThreads; static;

    /// <summary>Atomic increment; returns the new value</summary>
    class function ThreadInc(var AValue: Integer): Integer; static;

    /// <summary>Atomic exchange; returns the old value</summary>
    class function ThreadSet(var AValue: Integer; const ANewValue: Integer): Integer; static;
  end;

implementation

uses
  Windows,
  i_system;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TThreadData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      threadfactory: IWorkerThreadFactory = nil;
  end;

//==============================================================================
//
// I_ConfigureThreads
//
//==============================================================================
class procedure TThreadRoutines.I_ConfigureThreads(const AFactory: IWorkerThreadFactory);
begin
  TThreadData.threadfactory := AFactory;
end;

//==============================================================================
//
// TDThread.Create
//
//==============================================================================
constructor TDThread.Create(const AFunc: threadfunc_t = nil);
begin
  inherited Create;
  if not Assigned(TThreadData.threadfactory) then
    I_Error('TDThread.Create(): Threads are not configured');
  FFunc := AFunc;
  FWorker := TThreadData.threadfactory.CreateWorker;
end;

//==============================================================================
//
// TDThread.Destroy
//
// Releasing the worker waits for the running job and for the thread to leave
//
//==============================================================================
destructor TDThread.Destroy;
begin
  FWorker := nil;
  inherited Destroy;
end;

//==============================================================================
// TDThread.Activate
//
// A new job waits for the previous one if it is still running
//
//==============================================================================
procedure TDThread.Activate(const AParms: pointer);
begin
  if not Assigned(FFunc) then
    I_Error('TDThread.Activate(): Null function pointer');
  FWorker.Submit(FFunc, AParms);
end;

//==============================================================================
//
// TDThread.Activate
//
//==============================================================================
procedure TDThread.Activate(const AFunc: threadfunc_t; const AParms: pointer);
begin
  FFunc := AFunc;
  Activate(AParms);
end;

//==============================================================================
//
// TDThread.Wait
//
//==============================================================================
procedure TDThread.Wait;
begin
  FWorker.Wait;
end;

//==============================================================================
//
// TDThread.IsIdle
//
//==============================================================================
function TDThread.IsIdle: Boolean;
begin
  Result := FWorker.IsIdle;
end;

//==============================================================================
//
// TestActiveThreads
//
//==============================================================================
class procedure TThreadRoutines.TestActiveThreads;
begin
end;

//==============================================================================
//
// ThreadInc
//
//==============================================================================
class function TThreadRoutines.ThreadInc(var AValue: Integer): Integer;
begin
  Result := InterlockedIncrement(AValue);
end;

//==============================================================================
//
// ThreadSet
//
//==============================================================================
class function TThreadRoutines.ThreadSet(var AValue: Integer; const ANewValue: Integer): Integer;
begin
  Result := InterlockedExchange(AValue, ANewValue);
end;

end.
