{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptFunctionSection                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptFunctionSection.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  ps_compiler, ps_runtime, DelphiDoom.ScriptHost.Intf;

type
  /// <summary>
  ///   A part of the functions of a unit of script (the keyboard, the textures...): it writes its
  ///   functions in the place of the unit where they have always been, and owns the objects that
  ///   the interpreter calls
  /// </summary>
  IScriptFunctionSection = interface
    /// <summary>
    /// Writes the functions of this section into the table of its script unit, in the order scripts
    /// see them.
    /// </summary>
    /// <param name="ATable">Table that receives the declarations and code addresses.</param>
    ['{3E8F6B24-D1A7-4C95-B0E3-7A52C9D84F16}']
    procedure Describe(const ATable: IScriptFunctionTable);
  end;

implementation

end.
