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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I ..\PascalScript\PascalScriptCodegen.inc}

// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit ddc_base;

interface

uses
  Windows,
  Classes,
  DelphiDoom.ScriptHost.Compiled,
  DelphiDoom.Ddc.LibraryApi.Intf;

const
  /// <summary>The version of the compiled scripts that the DLLs of the compilers write</summary>
  DDCVERSION = SCRIPT_COMPILED_VERSION;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface
  /// </summary>
  TDdcLibraryRoutines = class sealed
  strict private
    class var FInstance: THandle;
    class var FLocalLoad: Boolean;
    class var FApi: IDdcLibraryApi;
    class function Api: IDdcLibraryApi; static;
    class function localLoadLibrary(ALibraryFileName: PChar): HMODULE; stdcall; static;
    class function localFreeLibrary(var AModule: HMODULE): BOOL; stdcall; static;
  public
    /// <summary>Injects who loads the DLLs; nil gives back the functions of Windows.</summary>
    class procedure Configure(const AApi: IDdcLibraryApi); static;
    /// <summary>Loads the compiler DLL of a game and keeps its handle.</summary>
    class procedure dll_loadlibrary(const AGame: string); static;
    /// <summary>Frees the compiler DLL held by the unit.</summary>
    class procedure dll_freelibrary; static;
    /// <summary>Compiles a script with the DLL of the game; the messages of the compiler come back.</summary>
    class function dll_compile(const AGame: string; const ACode: string; var APCode: string; var AMessages: string): Boolean; static;
    /// <summary>The units of the compiler with the declarations of each one (caller frees).</summary>
    class function dll_getuntisfuncdeclarations(const AGame: string): TStringList; static;
    /// <summary>The lines of a text export of the compiler DLL (caller frees).</summary>
    class function dll_getpcharfunc(const AGame: string; const AFunctionPrefix: string): TStringList; static;
    /// <summary>The disassembly of the compiled code.</summary>
    class function dll_getdisassembly(const AGame: string; const APCode: string): string; static;
  end;

implementation

uses
  SysUtils,
  DelphiDoom.Ddc.LibraryApi.Windows;

type
  dllcompilefunc_t =
    function (
      const _inp: PChar; const _inpsize: Integer;
      var _out: PChar; var _outsize: Integer;
      var _msgs: PChar; var _msgssize: Integer): Boolean; stdcall;

type
  dll_getavailableunits_t =
    procedure (
      var _out: PChar; var _outsize: Integer); stdcall;

  dll_getunitfunctions_t =
    procedure (
      const _inp: PChar; const _inpsize: Integer;
      var _out: PChar; var _outsize: Integer); stdcall;

const
  MAXALLOCSIZE = $100000; // 1 MB :)

type
  dll_getpchar_t =
    procedure (
      var _out: PChar; var _outsize: Integer); stdcall;

type
  dll_getdisassembly_t =
    procedure (
      const _inp: PChar; const _inpsize: Integer;
      var _out: PChar; var _outsize: Integer); stdcall;

//==============================================================================
//
// Configure / Api
//
//==============================================================================
class procedure TDdcLibraryRoutines.Configure(const AApi: IDdcLibraryApi);
begin
  FApi := AApi;
end;

class function TDdcLibraryRoutines.Api: IDdcLibraryApi;
begin
  if not Assigned(FApi) then
    FApi := TDdcWindowsLibraryApi.Create;
  Result := FApi;
end;

//==============================================================================
//
// dll_loadlibrary
//
//==============================================================================
class procedure TDdcLibraryRoutines.dll_loadlibrary(const AGame: string);
var
  LLibraryName: string;
begin
  LLibraryName := 'ddc_' + AGame + '.dll';
  FInstance := Api.LoadLibrary(LLibraryName);
end;

//==============================================================================
//
// dll_freelibrary
//
//==============================================================================
class procedure TDdcLibraryRoutines.dll_freelibrary;
begin
  if FInstance <> 0 then
  begin
    Api.FreeLibrary(FInstance);
    FInstance := 0;
  end;
end;

//==============================================================================
//
// localLoadLibrary
//
//==============================================================================
class function TDdcLibraryRoutines.localLoadLibrary(ALibraryFileName: PChar): HMODULE; stdcall;
begin
  if FInstance = 0 then
  begin
    FInstance := Api.LoadLibrary(ALibraryFileName);
    FLocalLoad := True;
  end
  else
    FLocalLoad := False;
  Result := FInstance;
end;

//==============================================================================
//
// localFreeLibrary
//
//==============================================================================
class function TDdcLibraryRoutines.localFreeLibrary(var AModule: HMODULE): BOOL; stdcall;
begin
  if FLocalLoad then
  begin
    Result := Api.FreeLibrary(AModule);
    // AModule is often a copy of the handle: the next read must load the dll again
    FInstance := 0;
    FLocalLoad := False;
    AModule := 0;
  end
  else
    Result := False;
end;

//==============================================================================
//
// dll_compile
//
//==============================================================================
class function TDdcLibraryRoutines.dll_compile(const AGame: string; const ACode: string; var APCode: string; var AMessages: string): Boolean;
var
  LCompile: dllcompilefunc_t;
  LLibraryName: string;
  LFunctionName: string;
  LCodeLength, LPCodeLength, LMessagesLength: integer;
  LPCodeCapacity, LMessagesCapacity: integer;
  LIndex: integer;
  LInput, LOutput, LMessagesBuffer: PChar;
begin
  dll_LoadLibrary(PChar(AGame));
  if FInstance = 0 then
  begin
    LLibraryName := 'ddc_' + AGame + '.dll';
    AMessages := 'ERROR: ' + LLibraryName + ' not found.';
    Result := False;
    Exit;
  end;

  LFunctionName := 'dd_compile_' + AGame;
  LCompile := Api.GetProcAddress(FInstance, LFunctionName);
  if not Assigned(LCompile) then
  begin
    TDdcLibraryRoutines.localFreeLibrary(FInstance);
    AMessages := 'ERROR: ' + LFunctionName + '() could not be loaded. (incorrect version?)';
    Result := False;
    Exit;
  end;

  LCodeLength := Length(ACode);
  // the buffers hold characters of the dll's PChar (two bytes each since Delphi 2009)
  GetMem(LInput, LCodeLength * SizeOf(Char));
  for LIndex := 1 to LCodeLength do
    LInput[LIndex - 1] := ACode[LIndex];

  // Guess ?
  LPCodeCapacity := ((2 * LCodeLength) + 1024 * 16) and not 1023;
  LPCodeLength := LPCodeCapacity;
  LMessagesLength := LPCodeCapacity;
  LMessagesCapacity := LPCodeCapacity;

  GetMem(LOutput, LPCodeLength * SizeOf(Char));
  GetMem(LMessagesBuffer, LMessagesLength * SizeOf(Char));

  Result := LCompile(LInput, LCodeLength, LOutput, LPCodeLength, LMessagesBuffer, LMessagesLength);
  if (LPCodeLength > LPCodeCapacity) or (LMessagesLength > LMessagesCapacity) then
  begin
    FreeMem(LOutput, LPCodeCapacity);
    FreeMem(LMessagesBuffer, LMessagesCapacity);
    GetMem(LOutput, LPCodeLength * SizeOf(Char));
    GetMem(LMessagesBuffer, LMessagesLength * SizeOf(Char));
    LPCodeCapacity := LPCodeLength;
    LMessagesCapacity := LMessagesLength;
    Result := LCompile(LInput, LCodeLength, LOutput, LPCodeLength, LMessagesBuffer, LMessagesLength);
  end;

  SetLength(APCode, LPCodeLength);
  for LIndex := 0 to LPCodeLength - 1 do
    APCode[LIndex + 1] := LOutput[LIndex];

  SetLength(AMessages, LMessagesLength);
  for LIndex := 0 to LMessagesLength - 1 do
    AMessages[LIndex + 1] := LMessagesBuffer[LIndex];

  FreeMem(LOutput, LPCodeCapacity);
  FreeMem(LMessagesBuffer, LMessagesCapacity);
  FreeMem(LInput, LCodeLength);

  dll_FreeLibrary;
end;

// Returns a TStringList with the unit names
// The Object list of each unit string is a TStrinList with the unit declarations
//==============================================================================
//
// dll_getuntisfuncdeclarations
//
//==============================================================================
class function TDdcLibraryRoutines.dll_getuntisfuncdeclarations(const AGame: string): TStringList;
var
  LGetUnits: dll_getavailableunits_t;
  LGetUnitFunctions: dll_getunitfunctions_t;
  LInstance: THandle;
  LLibraryName: string;
  LFunctionName: string;
  LUnitNames: PChar;
  LUnitNamesLength: integer;
  LDeclarations: PChar;
  LDeclarationsLength: integer;
  LIndex, LUnit: integer;
  LText: string;
  LFunctions: TStringList;
begin
  LLibraryName := 'ddc_' + AGame + '.dll';
  LInstance := TDdcLibraryRoutines.localLoadLibrary(PChar(LLibraryName));
  if LInstance = 0 then
  begin
    Result := nil;
    Exit;
  end;

  LFunctionName := 'dd_getavailableunits_' + AGame;
  LGetUnits := Api.GetProcAddress(LInstance, LFunctionName);
  if not Assigned(LGetUnits) then
  begin
    TDdcLibraryRoutines.localFreeLibrary(LInstance);
    Result := nil;
    Exit;
  end;

  LFunctionName := 'dd_getunitfunctions_' + AGame;
  LGetUnitFunctions := Api.GetProcAddress(LInstance, LFunctionName);
  if not Assigned(LGetUnitFunctions) then
  begin
    TDdcLibraryRoutines.localFreeLibrary(LInstance);
    Result := nil;
    Exit;
  end;

  Result := TStringList.Create;

  GetMem(LUnitNames, MAXALLOCSIZE * SizeOf(Char));
  GetMem(LDeclarations, MAXALLOCSIZE * SizeOf(Char));

  LUnitNamesLength := MAXALLOCSIZE;
  LGetUnits(LUnitNames, LUnitNamesLength);

  SetLength(LText, LUnitNamesLength);
  for LIndex := 0 to LUnitNamesLength - 1 do
    LText[LIndex + 1] := LUnitNames[LIndex];

  Result.Text := LText;

  for LUnit := 0 to Result.Count - 1 do
  begin
    LText := Result.Strings[LUnit];
    for LIndex := 1 to Length(LText) do
      LUnitNames[LIndex - 1] := LText[LIndex];
    LFunctions := TStringList.Create;

    LDeclarationsLength := MAXALLOCSIZE;
    LGetUnitFunctions(LUnitNames, Length(LText), LDeclarations, LDeclarationsLength);

    SetLength(LText, LDeclarationsLength);
    for LIndex := 0 to LDeclarationsLength - 1 do
      LText[LIndex + 1] := LDeclarations[LIndex];
    LFunctions.Text := LText;

    Result.Objects[LUnit] := LFunctions;
  end;

  FreeMem(LUnitNames, MAXALLOCSIZE);
  FreeMem(LDeclarations, MAXALLOCSIZE);

  TDdcLibraryRoutines.localFreeLibrary(LInstance);
end;

//==============================================================================
//
// dll_getpcharfunc
//
//==============================================================================
class function TDdcLibraryRoutines.dll_getpcharfunc(const AGame: string; const AFunctionPrefix: string): TStringList;
var
  LFunction: dll_getpchar_t;
  LInstance: THandle;
  LLibraryName: string;
  LFunctionName: string;
  LBuffer: PChar;
  LBufferLength: integer;
  LText: string;
  LIndex: integer;
begin
  LLibraryName := 'ddc_' + AGame + '.dll';
  LInstance := TDdcLibraryRoutines.localLoadLibrary(PChar(LLibraryName));
  if LInstance = 0 then
  begin
    Result := nil;
    Exit;
  end;

  LFunctionName := AFunctionPrefix + AGame;
  LFunction := Api.GetProcAddress(LInstance, LFunctionName);
  if not Assigned(LFunction) then
  begin
    TDdcLibraryRoutines.localFreeLibrary(LInstance);
    Result := nil;
    Exit;
  end;

  Result := TStringList.Create;

  GetMem(LBuffer, MAXALLOCSIZE * SizeOf(Char));
  LBufferLength := MAXALLOCSIZE;
  LFunction(LBuffer, LBufferLength);

  SetLength(LText, LBufferLength);
  for LIndex := 0 to LBufferLength - 1 do
    if LBuffer[LIndex] = #0 then
      LText[LIndex + 1] := ' '
    else
      LText[LIndex + 1] := LBuffer[LIndex];

  Result.Text := LText;

  FreeMem(LBuffer, MAXALLOCSIZE);
  TDdcLibraryRoutines.localFreeLibrary(LInstance);
end;

//==============================================================================
//
// dll_getdisassembly
//
//==============================================================================
class function TDdcLibraryRoutines.dll_getdisassembly(const AGame: string; const APCode: string): string;
var
  LFunction: dll_getdisassembly_t;
  LInstance: THandle;
  LLibraryName: string;
  LFunctionName: string;
  LBuffer: PChar;
  LBufferLength: integer;
  LInput: PChar;
  LInputLength: integer;
  LIndex: integer;
begin
  Result := '';

  LLibraryName := 'ddc_' + AGame + '.dll';
  LInstance := TDdcLibraryRoutines.localLoadLibrary(PChar(LLibraryName));
  if LInstance = 0 then
  begin
    Exit;
  end;

  LFunctionName := 'dd_getdisassembly_' + AGame;
  LFunction := Api.GetProcAddress(LInstance, LFunctionName);
  if not Assigned(LFunction) then
  begin
    TDdcLibraryRoutines.localFreeLibrary(LInstance);
    Exit;
  end;

  LInputLength := Length(APCode);
  GetMem(LInput, LInputLength * SizeOf(Char));
  for LIndex := 0 to LInputLength - 1 do
    LInput[LIndex] := APCode[LIndex + 1];
  GetMem(LBuffer, MAXALLOCSIZE * SizeOf(Char));
  LBufferLength := MAXALLOCSIZE;
  LFunction(LInput, LInputLength, LBuffer, LBufferLength);

  SetLength(Result, LBufferLength);
  for LIndex := 0 to LBufferLength - 1 do
    if LBuffer[LIndex] = #0 then
      Result[LIndex + 1] := ' '
    else
      Result[LIndex + 1] := LBuffer[LIndex];

  FreeMem(LBuffer, MAXALLOCSIZE);
  FreeMem(LInput, LInputLength);
  TDdcLibraryRoutines.localFreeLibrary(LInstance);
end;

end.
