{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - IScriptGameDefines                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.ScriptGameDefines.Intf;

{$I DelphiDoom.Scanner.inc}

interface

uses
  DelphiDoom.Scanner.ScriptDefinesSource.Intf;

type
  /// <summary>
  ///   The defines of the game (DOOM, SHAREWARE, OPENGL ...): the engine adds them while the
  ///   game starts and the preprocessor reads them at every script
  /// </summary>
  IScriptGameDefines = interface(IScriptDefinesSource)
    ['{0B7E4D29-61C3-4F8A-9E15-A2D8C6F30B71}']
    /// <summary>Adds a name in upper case; a name that is already there is not added again</summary>
    procedure Add(const AName: string);
    /// <summary>Forgets every name</summary>
    procedure Clear;
  end;

implementation

end.
