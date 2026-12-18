{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptFunctionGroup                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptFunctionGroup.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  ps_compiler, ps_runtime, DelphiDoom.ScriptHost.Intf;

type
  /// <summary>
  ///   A unit of script (SYSTEM, PS_GAME, ...): the group knows its name and the functions that
  ///   belong to it
  /// </summary>
  IScriptFunctionGroup = interface
    ['{C2A47E19-6B3D-4A85-9F10-E58D2B7634A1}']
    /// <summary>The name that a script writes after "uses", in upper case</summary>
    function UnitName: string;
    /// <summary>Writes the functions of the unit, in the order in which scripts see them</summary>
    procedure Describe(const ATable: IScriptFunctionTable);
  end;

implementation

end.
