//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Dll loading (inside PK3 files)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I PascalScriptCodegen.inc}

unit ps_dll;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  DelphiDoom.ScriptHost.Dll.Intf,
  DelphiDoom.ScriptHost.ScriptDllLoader.Intf;

//==============================================================================
//
// PS_ConfigureDllLoader
//
//==============================================================================
procedure PS_ConfigureDllLoader(const ALoader: IScriptDllLoader);

//==============================================================================
//
// PS_PAKLoadDll
//
//==============================================================================
function PS_PAKLoadDll(const ADllName: string): NativeUInt;

//==============================================================================
//
// PS_PAKUnLoadDll
//
//==============================================================================
function PS_PAKUnLoadDll(const ADllName: string): boolean;

//==============================================================================
//
// PS_ShutDownDLLLoader
//
//==============================================================================
procedure PS_ShutDownDLLLoader;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TScriptDllRoutines = class sealed
  strict private
    // given by the composition root
    class var FLoader: IScriptDllLoader;
    class function PS_DllLoader: IScriptDllLoader; static;
  public
    /// <summary>Gives the loader of the DLLs (composition root).</summary>
    class procedure PS_ConfigureDllLoader(const ALoader: IScriptDllLoader); static;
    /// <summary>Loads a DLL of a script and returns its handle.</summary>
    class function PS_PAKLoadDll(const ADllName: string): NativeUInt; static;
    /// <summary>Releases a DLL loaded by PS_PAKLoadDll.</summary>
    class function PS_PAKUnLoadDll(const ADllName: string): boolean; static;
    /// <summary>Releases all the DLLs still loaded.</summary>
    class procedure PS_ShutDownDLLLoader; static;
  end;

implementation

uses
  DelphiDoom.ScriptHost.Types;

resourcestring
  SScriptDllLoaderMissing = 'PS_ConfigureDllLoader() was not called: the loader of the DLLs is missing';

procedure PS_ConfigureDllLoader(const ALoader: IScriptDllLoader);
begin
  TScriptDllRoutines.PS_ConfigureDllLoader(ALoader);
end;

function PS_PAKLoadDll(const ADllName: string): NativeUInt;
begin
  Result := TScriptDllRoutines.PS_PAKLoadDll(ADllName);
end;

function PS_PAKUnLoadDll(const ADllName: string): boolean;
begin
  Result := TScriptDllRoutines.PS_PAKUnLoadDll(ADllName);
end;

procedure PS_ShutDownDLLLoader;
begin
  TScriptDllRoutines.PS_ShutDownDLLLoader;
end;

//==============================================================================
//
// PS_ConfigureDllLoader
//
//==============================================================================
class procedure TScriptDllRoutines.PS_ConfigureDllLoader(const ALoader: IScriptDllLoader);
begin
  FLoader := ALoader;
end;

//==============================================================================
//
// PS_DllLoader
//
//==============================================================================
class function TScriptDllRoutines.PS_DllLoader: IScriptDllLoader;
begin
  if not Assigned(FLoader) then
    raise EScriptHostException.Create(SScriptDllLoaderMissing);
  result := FLoader;
end;

//==============================================================================
//
// PS_PAKLoadDll
//
//==============================================================================
class function TScriptDllRoutines.PS_PAKLoadDll(const ADllName: string): NativeUInt;
begin
  Result := TScriptDllRoutines.PS_DllLoader.Load(ADllName);
end;

//==============================================================================
//
// PS_PAKUnLoadDll
//
//==============================================================================
class function TScriptDllRoutines.PS_PAKUnLoadDll(const ADllName: string): boolean;
begin
  Result := TScriptDllRoutines.PS_DllLoader.Unload(ADllName);
end;

//==============================================================================
//
// PS_ShutDownDLLLoader
//
//==============================================================================
class procedure TScriptDllRoutines.PS_ShutDownDLLLoader;
begin
  TScriptDllRoutines.PS_DllLoader.Shutdown;
end;

end.
