{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - what the SYSTEM functions ask of the application  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.System.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>Where the text that a script writes goes, and how a script formats it</summary>
  IScriptSystemOutput = interface
    ['{E4F07B31-5A92-4C6D-B8D3-7A1E96C05F28}']
    /// <summary>Writes the text as it is (the console of the game and the log of the output)</summary>
    procedure WriteText(const AText: string);
    /// <summary>Writes the text in the debug file of the game, if there is one</summary>
    procedure WriteDebug(const AText: string);
    /// <summary>
    ///   The text of a format (%d, %s, %f...) with its arguments; if the format is not valid the
    ///   application warns and the format itself is the text
    /// </summary>
    function FormatText(const AFormat: string; const AArguments: array of const): string;
  end;

implementation

end.
