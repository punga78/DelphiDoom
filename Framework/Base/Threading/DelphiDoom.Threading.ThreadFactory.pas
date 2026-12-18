{******************************************************************************}
{                                                                              }
{  DelphiDoom: threading library - the factory of worker threads                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Threading.ThreadFactory;

{$I DelphiDoom.Threading.inc}

interface

uses
  DelphiDoom.Threading.Intf,
  DelphiDoom.Threading.WorkerThread.Intf, DelphiDoom.Threading.WorkerThreadFactory.Intf;

type
  /// <summary>Makes the real worker threads (one Windows thread each)</summary>
  TWorkerThreadFactory = class(TInterfacedObject, IWorkerThreadFactory)
  public
    /// <summary>
    /// Starts a new Windows thread that waits for jobs and returns its worker.
    /// </summary>
    /// <exception cref="EThreadingException">The thread could not be started.</exception>
    function CreateWorker: IWorkerThread;
  end;

implementation

uses
  DelphiDoom.Threading.WorkerThread;

{ TWorkerThreadFactory }

function TWorkerThreadFactory.CreateWorker: IWorkerThread;
begin
  Result := TWorkerThread.Create;
end;

end.
