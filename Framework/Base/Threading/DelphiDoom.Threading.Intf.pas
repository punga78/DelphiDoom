{******************************************************************************}
{                                                                              }
{  DelphiDoom: threading library - the contract                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Threading.Intf;

{$I DelphiDoom.Threading.inc}

interface

uses
  DelphiDoom.Threading.Types, DelphiDoom.Threading.WorkerThread.Intf;

type
  /// <summary>A fixed set of workers, created together and closed together</summary>
  IWorkerPool = interface
    /// <summary>
    /// Reads the number of workers, which is fixed when the pool is created.
    /// </summary>
    ['{A2D94E17-5B0C-4F6E-B83D-70C1E4F52A96}']
    function GetCount: Integer;
    /// <summary>
    /// Returns the worker stored at the index; the pool keeps ownership of it.
    /// </summary>
    /// <exception cref="EArgumentOutOfRangeException">The index is outside 0..Count-1.</exception>
    function GetWorker(AIndex: Integer): IWorkerThread;
    /// <summary>Waits for every worker; the first job exception is raised after the last wait</summary>
    procedure WaitAll;
    /// <summary>Closes every worker (see IWorkerThread.Shutdown)</summary>
    procedure Shutdown;
    /// <summary>How many workers the pool has</summary>
    property Count: Integer read GetCount;
    /// <summary>A worker by index (EArgumentOutOfRangeException outside 0..Count-1)</summary>
    property Workers[AIndex: Integer]: IWorkerThread read GetWorker; default;
  end;

implementation

end.
