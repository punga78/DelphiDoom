{******************************************************************************}
{                                                                              }
{  DelphiDoom: threading library - IWorkerMessages                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Threading.WorkerMessages.Intf;

{$I DelphiDoom.Threading.inc}

interface

uses
  DelphiDoom.Threading.Types;

type
  /// <summary>
  ///   Where the runners report a misuse. Error does not return in the engine (it stops the
  ///   program); a fake may raise
  /// </summary>
  IWorkerMessages = interface
    /// <summary>
    /// Reports a misuse of a runner that does not stop the program; the engine forwards it to
    /// I_Warning.
    /// </summary>
    ['{5B1E84D3-0C72-4A9F-B6E8-3D40F1A7C592}']
    procedure Warning(const AText: string);
    /// <summary>
    /// Reports a fatal misuse; the engine forwards it to I_Error, which stops the program.
    /// </summary>
    procedure Error(const AText: string);
  end;

implementation

end.
