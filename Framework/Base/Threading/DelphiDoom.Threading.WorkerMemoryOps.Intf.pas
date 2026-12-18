{******************************************************************************}
{                                                                              }
{  DelphiDoom: threading library - IWorkerMemoryOps                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Threading.WorkerMemoryOps.Intf;

{$I DelphiDoom.Threading.inc}

interface

uses
  DelphiDoom.Threading.Types;

type
  /// <summary>
  ///   The memory primitives the parallel fill and copy split among threads. The engine gives
  ///   its own (d_delphi), so a chunk is filled exactly as the single thread fills it
  /// </summary>
  IWorkerMemoryOps = interface
    /// <summary>
    /// Sets ACount bytes starting at ADest to 0; the engine uses ZeroMemory of d_delphi.
    /// </summary>
    ['{E7A03C58-61D4-4B2F-8F19-A5D6C0B93E74}']
    procedure Zero(ADest: Pointer; ACount: Integer);
    /// <summary>ACount bytes set to AValue</summary>
    procedure Fill(ADest: Pointer; AValue, ACount: Integer);
    /// <summary>ACount 32 bit integers set to AValue</summary>
    procedure FillInteger(ADest: Pointer; AValue, ACount: Integer);
    /// <summary>
    /// Copies ACount bytes from ASource to ADest with the memcpy of the engine; the blocks must not
    /// overlap.
    /// </summary>
    procedure Copy(ADest, ASource: Pointer; ACount: Integer);
  end;

implementation

end.
