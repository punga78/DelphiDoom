{******************************************************************************}
{                                                                              }
{  DelphiDoom: threading library - IWorkerThreadFactory                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Threading.WorkerThreadFactory.Intf;

{$I DelphiDoom.Threading.inc}

interface

uses
  DelphiDoom.Threading.Types, DelphiDoom.Threading.WorkerThread.Intf;

type
  /// <summary>Makes workers; the tests give a fake one</summary>
  IWorkerThreadFactory = interface
    /// <summary>
    /// Makes one worker; the real factory starts a Windows thread that waits for its first job.
    /// </summary>
    ['{3E8F1A64-D2B7-4A09-9C45-B6E70D18F3A2}']
    function CreateWorker: IWorkerThread;
  end;

implementation

end.
