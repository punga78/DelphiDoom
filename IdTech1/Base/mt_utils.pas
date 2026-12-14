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
// DESCRIPTION:
//  MultiThreading Utility functions: a facade over the runners of Framework\Threading
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit mt_utils;

{$I Doom32.inc}

interface

uses
  d_delphi,
  i_threads,
  DelphiDoom.Threading.Intf,
  DelphiDoom.Threading.JobRunner;

//==============================================================================
//
// MT_ConfigureThreads
//
// Gives the factory of pools, where the runners report a misuse and the memory
// primitives (composition root); MT_Init needs them
//
//==============================================================================
procedure MT_ConfigureThreads(const AFactory: IWorkerPoolFactory;
  const AMessages: IWorkerMessages; const AMemory: IWorkerMemoryOps);

//==============================================================================
//
// MT_Init
//
//==============================================================================
procedure MT_Init;

//==============================================================================
//
// MT_ShutDown
//
//==============================================================================
procedure MT_ShutDown;

//==============================================================================
//
// MT_ZeroMemory
//
//==============================================================================
procedure MT_ZeroMemory(const ADest: pointer;
  const ACount: integer; AThreadsUse: integer = 0);

//==============================================================================
//
// MT_memset
//
//==============================================================================
procedure MT_memset(const ADest: pointer; const AValue: integer;
  const ACount: integer; AThreadsUse: integer = 0);

//==============================================================================
//
// MT_memseti
//
//==============================================================================
procedure MT_memseti(const ADest: pointer; const AValue: integer;
  const ACount: integer; AThreadsUse: integer = 0);

//==============================================================================
//
// MT_memcpy
//
//==============================================================================
procedure MT_memcpy(const ADest: pointer; const ASource: pointer;
  const ACount: integer; AThreadsUse: integer = 0);

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t = nil; const AParms2: pointer = nil
  ); overload;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t = nil; const AParms4: pointer = nil
  ); overload;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t = nil; const AParms6: pointer = nil
  ); overload;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t = nil; const AParms8: pointer = nil
  ); overload;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t = nil; const AParms10: pointer = nil;
  const AFunc11: threadfunc_t = nil; const AParms11: pointer = nil;
  const AFunc12: threadfunc_t = nil; const AParms12: pointer = nil
  ); overload;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer;
  const AFunc13: threadfunc_t; const AParms13: pointer;
  const AFunc14: threadfunc_t = nil; const AParms14: pointer = nil;
  const AFunc15: threadfunc_t = nil; const AParms15: pointer = nil;
  const AFunc16: threadfunc_t = nil; const AParms16: pointer = nil;
  const AFunc17: threadfunc_t = nil; const AParms17: pointer = nil
  ); overload;

procedure MT_Execute4(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer
  );

procedure MT_Execute6(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer
  );

procedure MT_Execute8(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer
  );

procedure MT_Execute12(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer
  );

procedure MT_Execute16(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer;
  const AFunc13: threadfunc_t; const AParms13: pointer;
  const AFunc14: threadfunc_t; const AParms14: pointer;
  const AFunc15: threadfunc_t; const AParms15: pointer;
  const AFunc16: threadfunc_t; const AParms16: pointer
  );

type
  mt_range_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
    start, finish: integer;
  end;

  mt_range_p = ^mt_range_t;

type
  iterator_t = record // stile-ok: S05 S06 tipi storici della unit
    idx: integer;
    numidxs: integer;
    data: pointer;
  end;
  iterator_p = ^iterator_t;

//==============================================================================
//
// MT_Iterate
//
//==============================================================================
procedure MT_Iterate(const AFunc: threadfunc_t; const AData: pointer;
  const AThreadCount: integer = 0);

//==============================================================================
// MT_ScheduleTask
//
// Background tasks
//
//==============================================================================
function MT_ScheduleTask(const AProc: PProcedure): integer;

//==============================================================================
//
// MT_ExecutePendingTask
//
//==============================================================================
procedure MT_ExecutePendingTask(const AId: integer);

//==============================================================================
//
// MT_WaitTask
//
//==============================================================================
procedure MT_WaitTask(const AId: integer);

//==============================================================================
//
// MT_WaitTasks
//
//==============================================================================
procedure MT_WaitTasks;

// JVAL: Execute code threads
const
  NUMEXECTHREADS = 64;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TWorkerRoutines = class sealed // stile-ok: S05 classe delle routine accanto ai record storici
  strict private
    class function MT_Runner: TWorkerJobRunner; static;

  public
    /// <summary>Gives the factory of pools, the messages and the memory primitives (composition root)</summary>
    class procedure MT_ConfigureThreads(const AFactory: IWorkerPoolFactory;
      const AMessages: IWorkerMessages; const AMemory: IWorkerMemoryOps); static;

    /// <summary>Creates the pools and the runners</summary>
    class procedure MT_Init; static;

    /// <summary>Releases the runners, waiting for their jobs</summary>
    class procedure MT_ShutDown; static;

    /// <summary>Zeroes a block of memory with more threads</summary>
    class procedure MT_ZeroMemory(const ADest: pointer;
      const ACount: integer; AThreadsUse: integer = 0); static;

    /// <summary>Fills a block of memory with a byte, with more threads</summary>
    class procedure MT_memset(const ADest: pointer; const AValue: integer;
      const ACount: integer; AThreadsUse: integer = 0); static;

    /// <summary>Fills a block of memory with an integer, with more threads</summary>
    class procedure MT_memseti(const ADest: pointer; const AValue: integer;
      const ACount: integer; AThreadsUse: integer = 0); static;

    /// <summary>Copies a block of memory with more threads</summary>
    class procedure MT_memcpy(const ADest: pointer; const ASource: pointer;
      const ACount: integer; AThreadsUse: integer = 0); static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t = nil; const AParms2: pointer = nil
      ); overload; static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t = nil; const AParms4: pointer = nil
      ); overload; static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer;
      const AFunc5: threadfunc_t; const AParms5: pointer;
      const AFunc6: threadfunc_t = nil; const AParms6: pointer = nil
      ); overload; static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer;
      const AFunc5: threadfunc_t; const AParms5: pointer;
      const AFunc6: threadfunc_t; const AParms6: pointer;
      const AFunc7: threadfunc_t; const AParms7: pointer;
      const AFunc8: threadfunc_t = nil; const AParms8: pointer = nil
      ); overload; static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer;
      const AFunc5: threadfunc_t; const AParms5: pointer;
      const AFunc6: threadfunc_t; const AParms6: pointer;
      const AFunc7: threadfunc_t; const AParms7: pointer;
      const AFunc8: threadfunc_t; const AParms8: pointer;
      const AFunc9: threadfunc_t; const AParms9: pointer;
      const AFunc10: threadfunc_t = nil; const AParms10: pointer = nil;
      const AFunc11: threadfunc_t = nil; const AParms11: pointer = nil;
      const AFunc12: threadfunc_t = nil; const AParms12: pointer = nil
      ); overload; static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer;
      const AFunc5: threadfunc_t; const AParms5: pointer;
      const AFunc6: threadfunc_t; const AParms6: pointer;
      const AFunc7: threadfunc_t; const AParms7: pointer;
      const AFunc8: threadfunc_t; const AParms8: pointer;
      const AFunc9: threadfunc_t; const AParms9: pointer;
      const AFunc10: threadfunc_t; const AParms10: pointer;
      const AFunc11: threadfunc_t; const AParms11: pointer;
      const AFunc12: threadfunc_t; const AParms12: pointer;
      const AFunc13: threadfunc_t; const AParms13: pointer;
      const AFunc14: threadfunc_t = nil; const AParms14: pointer = nil;
      const AFunc15: threadfunc_t = nil; const AParms15: pointer = nil;
      const AFunc16: threadfunc_t = nil; const AParms16: pointer = nil;
      const AFunc17: threadfunc_t = nil; const AParms17: pointer = nil
      ); overload; static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute4(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer
      ); static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute6(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer;
      const AFunc5: threadfunc_t; const AParms5: pointer;
      const AFunc6: threadfunc_t; const AParms6: pointer
      ); static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute8(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer;
      const AFunc5: threadfunc_t; const AParms5: pointer;
      const AFunc6: threadfunc_t; const AParms6: pointer;
      const AFunc7: threadfunc_t; const AParms7: pointer;
      const AFunc8: threadfunc_t; const AParms8: pointer
      ); static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute12(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer;
      const AFunc5: threadfunc_t; const AParms5: pointer;
      const AFunc6: threadfunc_t; const AParms6: pointer;
      const AFunc7: threadfunc_t; const AParms7: pointer;
      const AFunc8: threadfunc_t; const AParms8: pointer;
      const AFunc9: threadfunc_t; const AParms9: pointer;
      const AFunc10: threadfunc_t; const AParms10: pointer;
      const AFunc11: threadfunc_t; const AParms11: pointer;
      const AFunc12: threadfunc_t; const AParms12: pointer
      ); static;

    /// <summary>Executes the given jobs in parallel and waits for them</summary>
    class procedure MT_Execute16(
      const AFunc1: threadfunc_t; const AParms1: pointer;
      const AFunc2: threadfunc_t; const AParms2: pointer;
      const AFunc3: threadfunc_t; const AParms3: pointer;
      const AFunc4: threadfunc_t; const AParms4: pointer;
      const AFunc5: threadfunc_t; const AParms5: pointer;
      const AFunc6: threadfunc_t; const AParms6: pointer;
      const AFunc7: threadfunc_t; const AParms7: pointer;
      const AFunc8: threadfunc_t; const AParms8: pointer;
      const AFunc9: threadfunc_t; const AParms9: pointer;
      const AFunc10: threadfunc_t; const AParms10: pointer;
      const AFunc11: threadfunc_t; const AParms11: pointer;
      const AFunc12: threadfunc_t; const AParms12: pointer;
      const AFunc13: threadfunc_t; const AParms13: pointer;
      const AFunc14: threadfunc_t; const AParms14: pointer;
      const AFunc15: threadfunc_t; const AParms15: pointer;
      const AFunc16: threadfunc_t; const AParms16: pointer
      ); static;

    /// <summary>Runs AFunc on more threads, each with its iterator over the data</summary>
    class procedure MT_Iterate(const AFunc: threadfunc_t; const AData: pointer;
      const AThreadCount: integer = 0); static;

    /// <summary>Schedules a background task; -1 when it has been run at once</summary>
    class function MT_ScheduleTask(const AProc: PProcedure): integer; static;

    /// <summary>Executes a task that has not started yet</summary>
    class procedure MT_ExecutePendingTask(const AId: integer); static;

    /// <summary>Waits for a task</summary>
    class procedure MT_WaitTask(const AId: integer); static;

    /// <summary>Waits for all the tasks</summary>
    class procedure MT_WaitTasks; static;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Threading.Types,
  DelphiDoom.Threading.MemoryRunner,
  DelphiDoom.Threading.TaskScheduler,
  DelphiDoom.Threading.Factory,
  i_system;

// JVAL: General purpose threads
const
  MAXGPTHREADS = 16;

// JVAL: Tasks
const
  NUMTASKTHREADS = 8;

// The runners of Framework\Threading: the job runner (MT_Execute, MT_Iterate), the memory
// runner (MT_memXXX) and the task scheduler. They exist between MT_Init and MT_ShutDown.
var
  mt_jobs: TWorkerJobRunner = nil;
  mt_memory: TWorkerMemoryRunner = nil;
  mt_tasks: TWorkerTaskScheduler = nil;

var
  poolfactory: IWorkerPoolFactory = nil;
  threadmessages: IWorkerMessages = nil;
  threadmemory: IWorkerMemoryOps = nil;

procedure MT_ConfigureThreads(const AFactory: IWorkerPoolFactory;
  const AMessages: IWorkerMessages; const AMemory: IWorkerMemoryOps);
begin
  TWorkerRoutines.MT_ConfigureThreads(AFactory, AMessages, AMemory);
end;

procedure MT_Init;
begin
  TWorkerRoutines.MT_Init;
end;

procedure MT_ShutDown;
begin
  TWorkerRoutines.MT_ShutDown;
end;

procedure MT_ZeroMemory(const ADest: pointer;
  const ACount: integer; AThreadsUse: integer);
begin
  TWorkerRoutines.MT_ZeroMemory(ADest, ACount, AThreadsUse);
end;

procedure MT_memset(const ADest: pointer; const AValue: integer;
  const ACount: integer; AThreadsUse: integer);
begin
  TWorkerRoutines.MT_memset(ADest, AValue, ACount, AThreadsUse);
end;

procedure MT_memseti(const ADest: pointer; const AValue: integer;
  const ACount: integer; AThreadsUse: integer);
begin
  TWorkerRoutines.MT_memseti(ADest, AValue, ACount, AThreadsUse);
end;

procedure MT_memcpy(const ADest: pointer; const ASource: pointer;
  const ACount: integer; AThreadsUse: integer);
begin
  TWorkerRoutines.MT_memcpy(ADest, ASource, ACount, AThreadsUse);
end;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer
  );
begin
  TWorkerRoutines.MT_Execute(
    AFunc1, AParms1, AFunc2, AParms2);
end;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer
  );
begin
  TWorkerRoutines.MT_Execute(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4);
end;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer
  );
begin
  TWorkerRoutines.MT_Execute(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4, AFunc5, AParms5,
    AFunc6, AParms6);
end;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer
  );
begin
  TWorkerRoutines.MT_Execute(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4, AFunc5, AParms5,
    AFunc6, AParms6, AFunc7, AParms7, AFunc8, AParms8);
end;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer
  );
begin
  TWorkerRoutines.MT_Execute(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4, AFunc5, AParms5,
    AFunc6, AParms6, AFunc7, AParms7, AFunc8, AParms8, AFunc9, AParms9, AFunc10, AParms10,
    AFunc11, AParms11, AFunc12, AParms12);
end;

procedure MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer;
  const AFunc13: threadfunc_t; const AParms13: pointer;
  const AFunc14: threadfunc_t; const AParms14: pointer;
  const AFunc15: threadfunc_t; const AParms15: pointer;
  const AFunc16: threadfunc_t; const AParms16: pointer;
  const AFunc17: threadfunc_t; const AParms17: pointer
  );
begin
  TWorkerRoutines.MT_Execute(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4, AFunc5, AParms5,
    AFunc6, AParms6, AFunc7, AParms7, AFunc8, AParms8, AFunc9, AParms9, AFunc10, AParms10,
    AFunc11, AParms11, AFunc12, AParms12, AFunc13, AParms13, AFunc14, AParms14, AFunc15, AParms15,
    AFunc16, AParms16, AFunc17, AParms17);
end;

procedure MT_Execute4(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer
  );
begin
  TWorkerRoutines.MT_Execute4(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4);
end;

procedure MT_Execute6(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer
  );
begin
  TWorkerRoutines.MT_Execute6(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4, AFunc5, AParms5,
    AFunc6, AParms6);
end;

procedure MT_Execute8(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer
  );
begin
  TWorkerRoutines.MT_Execute8(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4, AFunc5, AParms5,
    AFunc6, AParms6, AFunc7, AParms7, AFunc8, AParms8);
end;

procedure MT_Execute12(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer
  );
begin
  TWorkerRoutines.MT_Execute12(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4, AFunc5, AParms5,
    AFunc6, AParms6, AFunc7, AParms7, AFunc8, AParms8, AFunc9, AParms9, AFunc10, AParms10,
    AFunc11, AParms11, AFunc12, AParms12);
end;

procedure MT_Execute16(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer;
  const AFunc13: threadfunc_t; const AParms13: pointer;
  const AFunc14: threadfunc_t; const AParms14: pointer;
  const AFunc15: threadfunc_t; const AParms15: pointer;
  const AFunc16: threadfunc_t; const AParms16: pointer
  );
begin
  TWorkerRoutines.MT_Execute16(
    AFunc1, AParms1, AFunc2, AParms2, AFunc3, AParms3, AFunc4, AParms4, AFunc5, AParms5,
    AFunc6, AParms6, AFunc7, AParms7, AFunc8, AParms8, AFunc9, AParms9, AFunc10, AParms10,
    AFunc11, AParms11, AFunc12, AParms12, AFunc13, AParms13, AFunc14, AParms14, AFunc15, AParms15,
    AFunc16, AParms16);
end;

procedure MT_Iterate(const AFunc: threadfunc_t; const AData: pointer;
  const AThreadCount: integer);
begin
  TWorkerRoutines.MT_Iterate(AFunc, AData, AThreadCount);
end;

function MT_ScheduleTask(const AProc: PProcedure): integer;
begin
  Result := TWorkerRoutines.MT_ScheduleTask(AProc);
end;

procedure MT_ExecutePendingTask(const AId: integer);
begin
  TWorkerRoutines.MT_ExecutePendingTask(AId);
end;

procedure MT_WaitTask(const AId: integer);
begin
  TWorkerRoutines.MT_WaitTask(AId);
end;

procedure MT_WaitTasks;
begin
  TWorkerRoutines.MT_WaitTasks;
end;

//==============================================================================
//
// MT_ConfigureThreads
//
//==============================================================================
class procedure TWorkerRoutines.MT_ConfigureThreads(const AFactory: IWorkerPoolFactory;
  const AMessages: IWorkerMessages; const AMemory: IWorkerMemoryOps);
begin
  poolfactory := AFactory;
  threadmessages := AMessages;
  threadmemory := AMemory;
end;

//==============================================================================
//
// MT_Runner
//
//==============================================================================
class function TWorkerRoutines.MT_Runner: TWorkerJobRunner;
begin
  if not Assigned(mt_jobs) then
    I_Error('MT_Execute(): Threads are not initialized');
  Result := mt_jobs;
end;

//==============================================================================
//
// MT_ZeroMemory
//
//==============================================================================
class procedure TWorkerRoutines.MT_ZeroMemory(const ADest: pointer;
  const ACount: integer; AThreadsUse: integer);
begin
  if not Assigned(mt_memory) then
    TDelphiRoutines.ZeroMemory(ADest, ACount)
  else
    mt_memory.ZeroMemory(ADest, ACount, AThreadsUse);
end;

//==============================================================================
//
// MT_memset
//
//==============================================================================
class procedure TWorkerRoutines.MT_memset(const ADest: pointer; const AValue: integer;
  const ACount: integer; AThreadsUse: integer);
begin
  if not Assigned(mt_memory) then
    TDelphiRoutines.memset(ADest, AValue, ACount)
  else
    mt_memory.Fill(ADest, AValue, ACount, AThreadsUse);
end;

//==============================================================================
//
// MT_memseti
//
//==============================================================================
class procedure TWorkerRoutines.MT_memseti(const ADest: pointer; const AValue: integer;
  const ACount: integer; AThreadsUse: integer);
begin
  if not Assigned(mt_memory) then
    TDelphiRoutines.memseti(ADest, AValue, ACount)
  else
    mt_memory.FillInteger(ADest, AValue, ACount, AThreadsUse);
end;

//==============================================================================
//
// MT_memcpy
//
//==============================================================================
class procedure TWorkerRoutines.MT_memcpy(const ADest: pointer; const ASource: pointer;
  const ACount: integer; AThreadsUse: integer);
begin
  if not Assigned(mt_memory) then
    TDelphiRoutines.memcpy(ADest, ASource, ACount)
  else
    mt_memory.Copy(ADest, ASource, ACount, AThreadsUse);
end;

//==============================================================================
//
// MT_Init
//
//==============================================================================
class procedure TWorkerRoutines.MT_Init;
var
  LGeneralThreadCount: integer;
  LCpuCount: integer;
  LGeneralThreads: IWorkerPool;
  LExecThreads: IWorkerPool;
  LTaskThreads: IWorkerPool;
begin
  if not Assigned(poolfactory) then
    I_Error('MT_Init(): Threads are not configured');
  LCpuCount := I_GetNumCPUs;
  LGeneralThreadCount := LCpuCount;
  if LGeneralThreadCount < 2 then
    LGeneralThreadCount := 2;
  if LGeneralThreadCount > MAXGPTHREADS then
    LGeneralThreadCount := MAXGPTHREADS;
  LGeneralThreads := poolfactory.CreatePool(LGeneralThreadCount);
  LExecThreads := poolfactory.CreatePool(NUMEXECTHREADS);
  LTaskThreads := poolfactory.CreatePool(NUMTASKTHREADS);
  mt_memory := TThreadingFactory.CreateMemoryRunner(LGeneralThreads, threadmemory);
  mt_jobs := TThreadingFactory.CreateJobRunner(LExecThreads, threadmessages, LCpuCount);
  mt_tasks := TThreadingFactory.CreateTaskScheduler(LTaskThreads);
end;

//==============================================================================
//
// MT_ShutDown
//
// Releasing a pool waits for its running jobs and for its threads to leave
//
//==============================================================================
class procedure TWorkerRoutines.MT_ShutDown;
begin
  FreeAndNil(mt_memory);
  FreeAndNil(mt_jobs);
  FreeAndNil(mt_tasks);
end;

class procedure TWorkerRoutines.MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4),
    TWorkerJob.Make(AFunc5, AParms5),
    TWorkerJob.Make(AFunc6, AParms6)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4),
    TWorkerJob.Make(AFunc5, AParms5),
    TWorkerJob.Make(AFunc6, AParms6),
    TWorkerJob.Make(AFunc7, AParms7),
    TWorkerJob.Make(AFunc8, AParms8)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4),
    TWorkerJob.Make(AFunc5, AParms5),
    TWorkerJob.Make(AFunc6, AParms6),
    TWorkerJob.Make(AFunc7, AParms7),
    TWorkerJob.Make(AFunc8, AParms8),
    TWorkerJob.Make(AFunc9, AParms9),
    TWorkerJob.Make(AFunc10, AParms10),
    TWorkerJob.Make(AFunc11, AParms11),
    TWorkerJob.Make(AFunc12, AParms12)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer;
  const AFunc13: threadfunc_t; const AParms13: pointer;
  const AFunc14: threadfunc_t; const AParms14: pointer;
  const AFunc15: threadfunc_t; const AParms15: pointer;
  const AFunc16: threadfunc_t; const AParms16: pointer;
  const AFunc17: threadfunc_t; const AParms17: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4),
    TWorkerJob.Make(AFunc5, AParms5),
    TWorkerJob.Make(AFunc6, AParms6),
    TWorkerJob.Make(AFunc7, AParms7),
    TWorkerJob.Make(AFunc8, AParms8),
    TWorkerJob.Make(AFunc9, AParms9),
    TWorkerJob.Make(AFunc10, AParms10),
    TWorkerJob.Make(AFunc11, AParms11),
    TWorkerJob.Make(AFunc12, AParms12),
    TWorkerJob.Make(AFunc13, AParms13),
    TWorkerJob.Make(AFunc14, AParms14),
    TWorkerJob.Make(AFunc15, AParms15),
    TWorkerJob.Make(AFunc16, AParms16),
    TWorkerJob.Make(AFunc17, AParms17)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute4(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute6(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4),
    TWorkerJob.Make(AFunc5, AParms5),
    TWorkerJob.Make(AFunc6, AParms6)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute8(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4),
    TWorkerJob.Make(AFunc5, AParms5),
    TWorkerJob.Make(AFunc6, AParms6),
    TWorkerJob.Make(AFunc7, AParms7),
    TWorkerJob.Make(AFunc8, AParms8)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute12(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4),
    TWorkerJob.Make(AFunc5, AParms5),
    TWorkerJob.Make(AFunc6, AParms6),
    TWorkerJob.Make(AFunc7, AParms7),
    TWorkerJob.Make(AFunc8, AParms8),
    TWorkerJob.Make(AFunc9, AParms9),
    TWorkerJob.Make(AFunc10, AParms10),
    TWorkerJob.Make(AFunc11, AParms11),
    TWorkerJob.Make(AFunc12, AParms12)
    ]);
end;

class procedure TWorkerRoutines.MT_Execute16(
  const AFunc1: threadfunc_t; const AParms1: pointer;
  const AFunc2: threadfunc_t; const AParms2: pointer;
  const AFunc3: threadfunc_t; const AParms3: pointer;
  const AFunc4: threadfunc_t; const AParms4: pointer;
  const AFunc5: threadfunc_t; const AParms5: pointer;
  const AFunc6: threadfunc_t; const AParms6: pointer;
  const AFunc7: threadfunc_t; const AParms7: pointer;
  const AFunc8: threadfunc_t; const AParms8: pointer;
  const AFunc9: threadfunc_t; const AParms9: pointer;
  const AFunc10: threadfunc_t; const AParms10: pointer;
  const AFunc11: threadfunc_t; const AParms11: pointer;
  const AFunc12: threadfunc_t; const AParms12: pointer;
  const AFunc13: threadfunc_t; const AParms13: pointer;
  const AFunc14: threadfunc_t; const AParms14: pointer;
  const AFunc15: threadfunc_t; const AParms15: pointer;
  const AFunc16: threadfunc_t; const AParms16: pointer
  );
begin
  MT_Runner.Execute([
    TWorkerJob.Make(AFunc1, AParms1),
    TWorkerJob.Make(AFunc2, AParms2),
    TWorkerJob.Make(AFunc3, AParms3),
    TWorkerJob.Make(AFunc4, AParms4),
    TWorkerJob.Make(AFunc5, AParms5),
    TWorkerJob.Make(AFunc6, AParms6),
    TWorkerJob.Make(AFunc7, AParms7),
    TWorkerJob.Make(AFunc8, AParms8),
    TWorkerJob.Make(AFunc9, AParms9),
    TWorkerJob.Make(AFunc10, AParms10),
    TWorkerJob.Make(AFunc11, AParms11),
    TWorkerJob.Make(AFunc12, AParms12),
    TWorkerJob.Make(AFunc13, AParms13),
    TWorkerJob.Make(AFunc14, AParms14),
    TWorkerJob.Make(AFunc15, AParms15),
    TWorkerJob.Make(AFunc16, AParms16)
    ]);
end;

//==============================================================================
//
// MT_Iterate
//
//==============================================================================
class procedure TWorkerRoutines.MT_Iterate(const AFunc: threadfunc_t; const AData: pointer;
  const AThreadCount: integer);
begin
  MT_Runner.Iterate(AFunc, AData, AThreadCount);
end;

//==============================================================================
//
// MT_ScheduleTask
//
//==============================================================================
class function TWorkerRoutines.MT_ScheduleTask(const AProc: PProcedure): integer;
begin
  if not Assigned(mt_tasks) then
  begin
    AProc;
    Result := -1;
  end
  else
    Result := mt_tasks.Schedule(AProc);
end;

//==============================================================================
//
// MT_ExecutePendingTask
//
//==============================================================================
class procedure TWorkerRoutines.MT_ExecutePendingTask(const AId: integer);
begin
  if Assigned(mt_tasks) then
    mt_tasks.ExecutePending(AId);
end;

//==============================================================================
//
// MT_WaitTask
//
//==============================================================================
class procedure TWorkerRoutines.MT_WaitTask(const AId: integer);
begin
  if Assigned(mt_tasks) then
    mt_tasks.Wait(AId);
end;

//==============================================================================
//
// MT_WaitTasks
//
//==============================================================================
class procedure TWorkerRoutines.MT_WaitTasks;
begin
  if Assigned(mt_tasks) then
    mt_tasks.WaitAll;
end;

end.
