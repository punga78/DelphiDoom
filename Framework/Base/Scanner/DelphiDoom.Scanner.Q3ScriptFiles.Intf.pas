{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - IQ3ScriptFiles                                }
{  Quake III Arena (what botimport gave to l_script.c and l_precomp.c)         }
{                                                                              }
{  Port of the Quake III Arena GPL Source Code (id Software), code\botlib.     }
{  Copyright (C) 1999-2005 Id Software, Inc. Licensed under the GNU General    }
{  Public License, version 2 or later.                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.Q3ScriptFiles.Intf;

{$I DelphiDoom.Scanner.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>botimport.FS_FOpenFile, FS_Read and FS_FCloseFile as one call</summary>
  IQ3ScriptFiles = interface
    ['{7A1D9C34-5B2E-4F60-8C7D-1B8D2E3F4A52}']
    /// <summary>The whole file with the given path (relative to the game), or False if it is not there</summary>
    function TryRead(const APath: AnsiString; out AData: TBytes): Boolean;
  end;

implementation

end.
