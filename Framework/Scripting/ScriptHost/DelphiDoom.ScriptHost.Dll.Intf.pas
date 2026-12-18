{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - DLLs that live inside the PAK files               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  A DLL in a PK3 cannot be loaded from the archive: it is copied to a         }
{  temporary file and loaded from there (the old ps_dll.pas).                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Dll.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>Where the files of the DLLs come from and how they are named</summary>
  IScriptDllSource = interface
    ['{2F8C5B91-D3E4-4A07-9B6C-71E0A8D54C32}']
    /// <summary>
    ///   The name under which a DLL is remembered: the upper case short name (no folders). Two
    ///   requests with the same key are the same DLL
    /// </summary>
    function KeyOf(const AName: string): string;
    /// <summary>
    ///   Looks for the DLL (first as the script wrote it, in the folders of the game, then by its
    ///   short name in the DLL folder) and writes it to a new temporary file; false if it is
    ///   not found
    /// </summary>
    function Extract(const AName: string; out APath: string): Boolean;
  end;

implementation

end.
