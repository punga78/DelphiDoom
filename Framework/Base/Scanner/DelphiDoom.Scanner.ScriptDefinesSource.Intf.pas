{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - IScriptDefinesSource                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.ScriptDefinesSource.Intf;

{$I DelphiDoom.Scanner.inc}

interface

type
  /// <summary>The names that every script finds defined before its first line (the defines of the game)</summary>
  IScriptDefinesSource = interface
    ['{6F1C2B94-8E37-4A05-9D62-B4E0A71C3D58}']
    /// <summary>Asked at each script: the list can change while the game starts</summary>
    function Defines: TArray<string>;
  end;

implementation

end.
