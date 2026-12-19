{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptVariablesFailure                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptVariablesFailure.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>Where a failure of the variables goes: the application stops (or a test records it)</summary>
  IScriptVariablesFailure = interface
    ['{C71A94E0-3D6B-48F2-B5A9-0E8F1D2C6B47}']
    /// <summary>
    ///   Reports the failure. The application does not come back from the call; if it does the
    ///   variables raise EScriptVariablesException
    /// </summary>
    procedure Report(const AMessage: string);
  end;

implementation

end.
