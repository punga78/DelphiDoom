{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the contracts of the constants of the scripts     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Constants.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface
uses
  DelphiDoom.ScriptHost.ScriptConstantTable.Intf;


type
  /// <summary>
  ///   A part of the constants of the unit SYSTEM. The providers are asked in order: the order of
  ///   the constants is the one that the compiler of the scripts shows to the tools
  /// </summary>
  IScriptConstantProvider = interface
    /// <summary>
    /// Writes the constants this provider owns into the table.
    /// </summary>
    ['{5E19B7D3-C082-4A64-8F7D-B3D6A2E40195}']
    procedure Describe(const ATable: IScriptConstantTable);
  end;

implementation

end.
