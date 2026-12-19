{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptDllLoader                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  A DLL in a PK3 cannot be loaded from the archive: it is copied to a         }
{  temporary file and loaded from there (the old ps_dll.pas).                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptDllLoader.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>The DLLs that scripts and models ask for, loaded once and counted</summary>
  IScriptDllLoader = interface
    ['{E50A63C8-7F21-4B9D-8D04-C1A97B3E6F58}']
    /// <summary>
    ///   Loads the DLL (or counts one more use of one already loaded) and gives its handle; 0 if
    ///   the DLL is not found or cannot be loaded
    /// </summary>
    function Load(const AName: string): NativeUInt;
    /// <summary>One use less; at the last one the library is unloaded. False if the DLL is not loaded</summary>
    function Unload(const AName: string): Boolean;
    /// <summary>Forgets the DLLs, without unloading them (the process ends soon: the old behaviour)</summary>
    procedure Shutdown;
  end;

implementation

end.
