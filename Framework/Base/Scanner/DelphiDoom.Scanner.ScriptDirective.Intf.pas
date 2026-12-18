{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - IScriptDirective                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.ScriptDirective.Intf;

{$I DelphiDoom.Scanner.inc}

interface

type
  /// <summary>
  ///   A directive that is not an include (#CVARFORCE, #CREATEPALETTE ...): the preprocessor
  ///   asks each one, in order, until one takes the line
  /// </summary>
  IScriptDirective = interface
    ['{E2A6F418-35B9-4D07-8C6E-91D4B7A3052F}']
    /// <summary>
    ///   AUpperLine is the line without its // comment, trimmed and in upper case. True if
    ///   the line is for this directive: it does not go to the output
    /// </summary>
    function Execute(const AUpperLine: string): Boolean;
  end;

implementation

end.
