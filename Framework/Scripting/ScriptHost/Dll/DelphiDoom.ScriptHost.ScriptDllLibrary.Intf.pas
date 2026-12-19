{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - IScriptDllLibrary                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  A DLL in a PK3 cannot be loaded from the archive: it is copied to a         }
{  temporary file and loaded from there (the old ps_dll.pas).                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.ScriptDllLibrary.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>The operating system that loads libraries</summary>
  IScriptDllLibrary = interface
    ['{9C41E7D2-0B58-4E13-A6F9-3D2B85C07A14}']
    /// <summary>The handle of the loaded library, 0 if it could not be loaded</summary>
    function Load(const APath: string): NativeUInt;
    /// <summary>
    /// Releases a library handle obtained from Load.
    /// </summary>
    procedure Unload(const AHandle: NativeUInt);
  end;

implementation

end.
