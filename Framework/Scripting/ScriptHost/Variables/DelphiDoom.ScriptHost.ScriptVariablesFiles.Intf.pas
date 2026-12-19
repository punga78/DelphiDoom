{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptVariablesFiles                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptVariablesFiles.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>Whole files, as the variables of the scripts save and load themselves</summary>
  IScriptVariablesFiles = interface
    ['{5B8D2E61-F3A4-4C07-9E15-A62D70B4C83F}']
    /// <summary>All the bytes of the file</summary>
    function ReadFile(const AName: string): TBytes;
    /// <summary>Writes the bytes in the file, which is created or replaced</summary>
    procedure WriteFile(const AName: string; const ABytes: TBytes);
  end;

implementation

end.
