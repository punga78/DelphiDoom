{******************************************************************************}
{                                                                              }
{  DelphiDoom: threading library - IWorkerThread                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Threading.WorkerThread.Intf;

{$I DelphiDoom.Threading.inc}

interface

uses
  DelphiDoom.Threading.Types;

type
  /// <summary>
  ///   One thread that waits for a job, runs it and goes back to waiting. The wait is on
  ///   events (no busy loops), the thread is never suspended, and closing it always waits for
  ///   the thread to leave. A worker may be driven by several threads: Submit calls are
  ///   serialised, and each one starts only after the previous job is over.
  /// </summary>
  IWorkerThread = interface
    ['{6F0B3C52-91E4-4C1B-8D7A-2E5C0A9D7B31}']
    /// <summary>
    ///   Gives a job to the thread and returns at once. If the previous job is still running
    ///   it waits for it first (and reports its exception, if it had one).
    ///   EThreadingException if the worker is closed or AProc is nil.
    /// </summary>
    procedure Submit(AProc: TWorkerProc; AParameter: Pointer);
    /// <summary>
    ///   Waits until the thread is idle (returns at once if it is). If the last job raised an
    ///   exception it is raised here, as an EWorkerJobException, once.
    /// </summary>
    procedure Wait;
    /// <summary>True when no job is running</summary>
    function IsIdle: Boolean;
    /// <summary>The value returned by the last job that finished</summary>
    function LastResult: Integer;
    /// <summary>
    ///   Waits for the running job, stops the thread and waits for it to leave. It can be
    ///   called more than once; after it Submit raises EThreadingException
    /// </summary>
    procedure Shutdown;
  end;

implementation

end.
