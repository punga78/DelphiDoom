{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - IScriptIncludeSource                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.ScriptIncludeSource.Intf;

{$I DelphiDoom.Scanner.inc}

interface

type
  /// <summary>Where the files and the lumps named by the #include directives come from</summary>
  IScriptIncludeSource = interface
    ['{4B9D7C21-6E08-4F53-A1D4-8C27E0B5F396}']
    /// <summary>The text of a file; an empty text if there is none</summary>
    function ReadFile(const AName: string): string;
    /// <summary>The text of all the files of that name (#include_all); empty if there are none</summary>
    function ReadAllFiles(const AName: string): string;
    /// <summary>The text of a lump (#include_wad); empty if there is none</summary>
    function ReadLump(const AName: string): string;
  end;

implementation

end.
