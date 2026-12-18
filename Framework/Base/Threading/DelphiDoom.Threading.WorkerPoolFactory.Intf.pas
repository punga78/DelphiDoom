{******************************************************************************}
{                                                                              }
{  DelphiDoom: threading library - IWorkerPoolFactory                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Threading.WorkerPoolFactory.Intf;

{$I DelphiDoom.Threading.inc}

interface

uses
  DelphiDoom.Threading.Types, DelphiDoom.Threading.Intf;

type
  /// <summary>Makes pools</summary>
  IWorkerPoolFactory = interface
    ['{C7B52D09-4E61-4F38-A1D0-5993E2B8C614}']
    /// <summary>A pool of ACount workers (0 is a valid, empty pool)</summary>
    function CreatePool(ACount: Integer): IWorkerPool;
  end;

implementation

end.
