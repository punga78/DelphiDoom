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
  Classes,
  DelphiDoom.ScriptHost.Compiled;

const
  /// <summary>The version of the compiled scripts that the DLLs of the compilers write</summary>
  DDCVERSION = SCRIPT_COMPILED_VERSION;

//==============================================================================
//
// dll_loadlibrary
//
//==============================================================================
procedure dll_loadlibrary(const AGame: string);

//==============================================================================
//
// dll_freelibrary
//
//==============================================================================
procedure dll_freelibrary;

//==============================================================================
//
// dll_compile
//
//==============================================================================
function dll_compile(const AGame: string; const ACode: string; var APCode: string; var AMessages: string): Boolean;

//==============================================================================
//
// dll_getuntisfuncdeclarations
//
//==============================================================================
function dll_getuntisfuncdeclarations(const AGame: string): TStringList;

//==============================================================================
//
// dll_getpcharfunc
//
//==============================================================================
function dll_getpcharfunc(const AGame: string; const AFunctionPrefix: string): TStringList;

//==============================================================================
//
// dll_getdisassembly
//
//==============================================================================
function dll_getdisassembly(const AGame: string; const APCode: string): string;
implementation

uses
  Windows,
  SysUtils;

var
  inst: THandle = 0;

//==============================================================================
//
// dll_loadlibrary
//
//==============================================================================
procedure dll_loadlibrary(const AGame: string);
var
  LLibraryName: string;
begin
  LLibraryName := 'ddc_' + AGame + '.dll';
  inst := LoadLibrary(PChar(LLibraryName));
end;

//==============================================================================
//
// dll_freelibrary
//
//==============================================================================
procedure dll_freelibrary;
begin
  if inst <> 0 then
  begin
    FreeLibrary(inst);
    inst := 0;
  end;
end;

var
  localload: Boolean = False;

//==============================================================================
//
// localLoadLibrary
//
//==============================================================================
function localLoadLibrary(ALibraryFileName: PChar): HMODULE; stdcall;
begin
  if inst = 0 then
  begin
    inst := LoadLibrary(ALibraryFileName);
    localload := True;
  end
  else
    localload := False;
  Result := inst;
end;

//==============================================================================
//
// localFreeLibrary
//
//==============================================================================
function localFreeLibrary(var AModule: HMODULE): BOOL; stdcall;
begin
  if localload then
  begin
    Result := FreeLibrary(AModule);
    localload := False;
    AModule := 0;
  end
  else
    Result := False;
end;

type
  dllcompilefunc_t =
    function (
      const _inp: PChar; const _inpsize: Integer;
      var _out: PChar; var _outsize: Integer;
      var _msgs: PChar; var _msgssize: Integer): Boolean; stdcall;

//==============================================================================
//
// dll_compile
//
//==============================================================================
function dll_compile(const AGame: string; const ACode: string; var APCode: string; var AMessages: string): Boolean;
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
  if inst = 0 then
  begin
    LLibraryName := 'ddc_' + AGame + '.dll';
    AMessages := 'ERROR: ' + LLibraryName + ' not found.';
    Result := False;
    Exit;
  end;

  LFunctionName := 'dd_compile_' + AGame;
  LCompile := GetProcAddress(inst, PChar(LFunctionName));
  if not Assigned(LCompile) then
  begin
    localFreeLibrary(inst);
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

//==============================================================================
//
// dll_getuntisfuncdeclarations
//
//==============================================================================
function dll_getuntisfuncdeclarations(const AGame: string): TStringList;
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
  LInstance := localLoadLibrary(PChar(LLibraryName));
  if LInstance = 0 then
  begin
    Result := nil;
    Exit;
  end;

  LFunctionName := 'dd_getavailableunits_' + AGame;
  LGetUnits := GetProcAddress(LInstance, PChar(LFunctionName));
  if not Assigned(LGetUnits) then
  begin
    localFreeLibrary(LInstance);
    Result := nil;
    Exit;
  end;

  LFunctionName := 'dd_getunitfunctions_' + AGame;
  LGetUnitFunctions := GetProcAddress(LInstance, PChar(LFunctionName));
  if not Assigned(LGetUnitFunctions) then
  begin
    localFreeLibrary(LInstance);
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

  localFreeLibrary(LInstance);
end;

type
  dll_getpchar_t =
    procedure (
      var _out: PChar; var _outsize: Integer); stdcall;

//==============================================================================
//
// dll_getpcharfunc
//
//==============================================================================
function dll_getpcharfunc(const AGame: string; const AFunctionPrefix: string): TStringList;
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
  LInstance := localLoadLibrary(PChar(LLibraryName));
  if LInstance = 0 then
  begin
    Result := nil;
    Exit;
  end;

  LFunctionName := AFunctionPrefix + AGame;
  LFunction := GetProcAddress(LInstance, PChar(LFunctionName));
  if not Assigned(LFunction) then
  begin
    localFreeLibrary(LInstance);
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
  localFreeLibrary(LInstance);
end;

type
  dll_getdisassembly_t =
    procedure (
      const _inp: PChar; const _inpsize: Integer;
      var _out: PChar; var _outsize: Integer); stdcall;

//==============================================================================
//
// dll_getdisassembly
//
//==============================================================================
function dll_getdisassembly(const AGame: string; const APCode: string): string;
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
  LInstance := localLoadLibrary(PChar(LLibraryName));
  if LInstance = 0 then
  begin
    Exit;
  end;

  LFunctionName := 'dd_getdisassembly_' + AGame;
  LFunction := GetProcAddress(LInstance, PChar(LFunctionName));
  if not Assigned(LFunction) then
  begin
    localFreeLibrary(LInstance);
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
  localFreeLibrary(LInstance);
end;


end.
