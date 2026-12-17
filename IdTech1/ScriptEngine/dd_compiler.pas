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
//  DESCRIPTION:
//    Stand alone script compiler
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

// stile-ok: S03 l'unit non aveva include: le opzioni vengono dal progetto
unit dd_compiler;

interface

uses
  ps_compiler,
  ps_defs;

// Starts the engine tables the compiler reads. It must run after ComposeEngine (the
// console, the scanner and the Dehacked parser need their services), so the library
// project calls it from its own begin block and not from the unit initialization.
{$IFDEF DOOM}
function dd_compile_doom(
{$ENDIF}
{$IFDEF HERETIC}
function dd_compile_heretic(
{$ENDIF}
{$IFDEF HEXEN}
function dd_compile_hexen(
{$ENDIF}
{$IFDEF STRIFE}
function dd_compile_strife(
{$ENDIF}
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer;
  var AMessages: PChar; var AMessagesSize: Integer): Boolean; stdcall;

{$IFDEF DOOM}
procedure dd_getavailableunits_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getavailableunits_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getavailableunits_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getavailableunits_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getunitfunctions_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getunitfunctions_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getunitfunctions_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getunitfunctions_strife(
{$ENDIF}
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getconstants_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getconstants_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getconstants_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getconstants_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getvariables_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getvariables_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getvariables_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getvariables_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_gettypes_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_gettypes_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_gettypes_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_gettypes_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getclasses_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getclasses_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getclasses_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getclasses_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getdisassembly_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getdisassembly_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getdisassembly_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getdisassembly_strife(
{$ENDIF}
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getevents_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getevents_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getevents_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getevents_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getactordeffunctions_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getactordeffunctions_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getactordeffunctions_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getactordeffunctions_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getmobjinfocsv_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getmobjinfocsv_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getmobjinfocsv_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getmobjinfocsv_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getstatescsv_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getstatescsv_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getstatescsv_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getstatescsv_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getspritescsv_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getspritescsv_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getspritescsv_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getspritescsv_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;

{$IFDEF DOOM}
procedure dd_getactordef_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getactordef_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getactordef_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getactordef_strife(
{$ENDIF}
  var AIndex: integer; var AOutput: PChar; var AOutputSize: Integer); stdcall;

type
  /// <summary>
  ///   The functions of the DLL ddc_<game>, as static methods (issue #266). The exported names, one per game, stay in the
  ///   interface as one line delegates with the calling convention that ddc and DD_IDE expect
  /// </summary>
  TScriptCompilerRoutines = class sealed
  strict private
    class function DD_Compile(const AInput: string; var AOutput: string; var AMessages: string): boolean; static;
    class procedure DD_CopyStringToPChar(const AText: string; var AOutput: PChar; var AOutputSize: Integer); static;
    class procedure DD_CopyPCharToString(const AInput: PChar; const AInputSize: Integer; var AText: string); static;
    class function IfRVariantStringValue(const AValue: PIfRVariant): string; static;
    class function IfBaseTypeToString(const ABaseType: byte): string; static;
    class function PS_ScriptOnUsesEx(ASender: TPSPascalCompiler; const AName: TbtString): Boolean; static;
    class function PS_ScriptOnUsesExClasses(ASender: TPSPascalCompiler; const AName: TbtString): Boolean; static;
  private
    class procedure DD_ShutDownDoomEngine; static;
  public
    /// <summary>Starts the engine tables that the compiler reads (after ComposeEngine)</summary>
    class procedure DD_InitDoomEngine; static;
    /// <summary>Compiles a script</summary>
    class function dd_compileBuffers(
      const AInput: PChar; const AInputSize: Integer;
      var AOutput: PChar; var AOutputSize: Integer;
      var AMessages: PChar; var AMessagesSize: Integer): Boolean; stdcall; static;
    /// <summary>The names of the units of the scripts</summary>
    class procedure dd_getavailableunits(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The declarations of a unit</summary>
    class procedure dd_getunitfunctions(
      const AInput: PChar; const AInputSize: Integer;
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The constants that scripts see</summary>
    class procedure dd_getconstants(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The variables that scripts see</summary>
    class procedure dd_getvariables(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The types that scripts see</summary>
    class procedure dd_gettypes(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The classes that scripts see</summary>
    class procedure dd_getclasses(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The text of a compiled script</summary>
    class procedure dd_getdisassembly(
      const AInput: PChar; const AInputSize: Integer;
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The events and their templates</summary>
    class procedure dd_getevents(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The declarations of the actions of the states</summary>
    class procedure dd_getactordeffunctions(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The mobj types as CSV</summary>
    class procedure dd_getmobjinfocsv(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The states as CSV</summary>
    class procedure dd_getstatescsv(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The sprites as CSV</summary>
    class procedure dd_getspritescsv(
      var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
    /// <summary>The ACTORDEF text of a mobj type</summary>
    class procedure dd_getactordef(
      var AIndex: integer; var AOutput: PChar; var AOutputSize: Integer); stdcall; static;
  end;

implementation

uses
  Classes,
  SysUtils,
  d_delphi,
  deh_base,
  deh_main,
  info,
  info_h,
  info_common,
  sc_consts,
  sc_states,
  DelphiDoom.ScriptHost.Events.Table,
  ps_import,
  DelphiDoom.ScriptHost.Compiler,
  ps_main,
  DelphiDoom.ScriptHost.Intf,
  uPSDisassembly,
  ps_utils;

//==============================================================================
//
// DD_InitDoomEngine
//
//==============================================================================
class procedure TScriptCompilerRoutines.DD_InitDoomEngine;
begin
  FormatSettings.ThousandSeparator := #0;
  FormatSettings.DecimalSeparator := '.';

  TScriptImportRoutines.PS_InitProcLists;
  TStateNamesRoutines.SC_DefaultStatedefLump;
  TInfoRoutines.Info_Init(true);
  TDehMainRoutines.DEH_Init;
  // the constants of the scripts (the console commands of the game are not needed here)
  TScriptConstRoutines.SC_InitConsts;
  TStateNamesRoutines.SC_ParseStatedefLump;
end;

//==============================================================================
//
// TScriptCompilerRoutines.DD_ShutDownDoomEngine
//
//==============================================================================
class procedure TScriptCompilerRoutines.DD_ShutDownDoomEngine;
begin
  TStateNamesRoutines.statenames.Free;
  TScriptConstRoutines.SC_ShutDownConsts;
  TDehMainRoutines.DEH_ShutDown;
  TInfoCommonRoutines.Info_ShutDown;
  TScriptImportRoutines.PS_ShutDownProcLists;
end;

//==============================================================================
//
// TScriptCompilerRoutines.DD_Compile
//
//==============================================================================
class function TScriptCompilerRoutines.DD_Compile(
  const AInput: string; var AOutput: string; var AMessages: string): boolean;
var
  LCompiler: TDoomCompiler;
  LIndex: integer;
  LCode: TbtString;
begin
  try
    LCompiler := TDoomCompiler.CreateDoomCompiler(TScriptImportRoutines.PS_HostServices);
    try
      LCompiler.OnExportCheck := ScriptOnExportCheck;
      Result := LCompiler.CompileDoomScript(TbtString(AInput), LCode);
      // bytecode is binary: map every byte to the character with the same code
      SetLength(AOutput, Length(LCode));
      for LIndex := 1 to Length(LCode) do
        AOutput[LIndex] := Char(Ord(LCode[LIndex]));
      AMessages := '';

      for LIndex := 0 to LCompiler.MsgCount - 1 do
      begin
        AMessages := AMessages + ' Pos: ' + TDelphiRoutines.IntToStrZfill(6, LCompiler.Msg[LIndex].Pos) +
                         ' Compiler: ' + string(LCompiler.Msg[LIndex].MessageToString) + #13#10;
      end;
    finally
      LCompiler.Free;
    end;
  finally
  end;
end;

class function TScriptCompilerRoutines.dd_compileBuffers(
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer;
  var AMessages: PChar; var AMessagesSize: Integer): Boolean; stdcall;
var
  LInput: string;
  LOutput: string;
  LMessages: string;
  LIndex: integer;
  LOutputLength: integer;
  LMessagesLength: integer;
begin
  SetLength(LInput, AInputSize);
  for LIndex := 0 to AInputSize - 1 do
    LInput[LIndex + 1] := AInput[LIndex];
  LOutput := '';
  LMessages := '';
  Result := DD_Compile(LInput, LOutput, LMessages);
  LOutputLength := Length(LOutput);
  for LIndex := 0 to TDelphiRoutines.MinI(LOutputLength, AOutputSize) - 1 do
    AOutput[LIndex] := LOutput[LIndex + 1];
  AOutputSize := LOutputLength;
  LMessagesLength := Length(LMessages);
  for LIndex := 0 to TDelphiRoutines.MinI(LMessagesLength, AMessagesSize) - 1 do
    AMessages[LIndex] := LMessages[LIndex + 1];
  AMessagesSize := LMessagesLength;
end;

{$IFDEF DOOM}
function dd_compile_doom(
{$ENDIF}
{$IFDEF HERETIC}
function dd_compile_heretic(
{$ENDIF}
{$IFDEF HEXEN}
function dd_compile_hexen(
{$ENDIF}
{$IFDEF STRIFE}
function dd_compile_strife(
{$ENDIF}
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer;
  var AMessages: PChar; var AMessagesSize: Integer): Boolean; stdcall;
begin
  Result := TScriptCompilerRoutines.dd_compileBuffers(AInput, AInputSize, AOutput, AOutputSize, AMessages, AMessagesSize);
end;

//==============================================================================
//
// TScriptCompilerRoutines.DD_CopyStringToPChar
//
//==============================================================================
class procedure TScriptCompilerRoutines.DD_CopyStringToPChar(
  const AText: string; var AOutput: PChar; var AOutputSize: Integer);
var
  LIndex: integer;
  LMaxSize: integer;
  LLength: integer;
  LCopyLength: integer;
begin
  LMaxSize := AOutputSize;
  LLength := Length(AText);
  AOutputSize := LLength;
  if LLength > LMaxSize then
    LCopyLength := LMaxSize
  else
    LCopyLength := LLength;
  for LIndex := 1 to LCopyLength do
    AOutput[LIndex - 1] := AText[LIndex];
end;

//==============================================================================
//
// TScriptCompilerRoutines.DD_CopyPCharToString
//
//==============================================================================
class procedure TScriptCompilerRoutines.DD_CopyPCharToString(
  const AInput: PChar; const AInputSize: Integer; var AText: string);
var
  LIndex: integer;
begin
  SetLength(AText, AInputSize);
  for LIndex := 0 to AInputSize - 1 do
    AText[LIndex + 1] := AInput[LIndex];
end;

class procedure TScriptCompilerRoutines.dd_getavailableunits(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LUnitList: string;
  LName: string;
begin
  try
    // the names of the units, one for each line, as the old sorted list gave them
    LUnitList := '';
    for LName in TScriptImportRoutines.PS_ScriptRegistry.UnitNames do
      LUnitList := LUnitList + LName + #13#10;
    DD_CopyStringToPChar(LUnitList, AOutput, AOutputSize);
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getavailableunits_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getavailableunits_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getavailableunits_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getavailableunits_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getavailableunits(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getunitfunctions(
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LUnitName: string;
  LDeclarations: string;
begin
  try
    DD_CopyPCharToString(AInput, AInputSize, LUnitName);
    // empty for an unknown unit (the case of the name does not matter)
    LDeclarations := TScriptImportRoutines.PS_ScriptRegistry.Declarations(LUnitName);
    DD_CopyStringToPChar(LDeclarations, AOutput, AOutputSize);
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getunitfunctions_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getunitfunctions_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getunitfunctions_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getunitfunctions_strife(
{$ENDIF}
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getunitfunctions(AInput, AInputSize, AOutput, AOutputSize);
end;

//==============================================================================
//
// TScriptCompilerRoutines.IfRVariantStringValue
//
//==============================================================================
class function TScriptCompilerRoutines.IfRVariantStringValue(const AValue: PIfRVariant): string;
var
  LIndex: integer;
begin
  if not Assigned(AValue) then
  begin
    Result := 'nil';
    Exit;
  end;

  case AValue.FType.BaseType of
    btType:
      Result := string(AValue^.ttype.OriginalName);
{$IFNDEF PS_NOWIDESTRING}
    btWideString:
      Result := TbtWideString(AValue^.twidestring);
    btUnicodeString:
      Result := TbtUnicodeString(AValue^.twidestring);
    btWideChar:
      Result := AValue^.twidechar;
{$ENDIF}
    btSingle:
      Result := string(FloatToStr(AValue^.tsingle));
    btDouble:
      Result := string(FloatToStr(AValue^.tdouble));
    btExtended:
      Result := string(FloatToStr(AValue^.textended));
    btCurrency:
      Result := string(FloatToStr(AValue^.tcurrency));
    btChar:
      Result := '#' + IntToHex(Ord(AValue^.tchar) , 2);
    btSet:
      begin
        Result := '[';
        for LIndex := 1 to Length(TbtString(AValue^.tstring)) do
          if LIndex = Length(TbtString(AValue^.tstring)) then
            Result := Result + ' ' + IntToHex(Ord(TbtString(AValue^.tstring)[LIndex]), 2)
          else
            Result := Result + ' ' + IntToHex(Ord(TbtString(AValue^.tstring)[LIndex]), 2) + ',';
        Result := Result + ']';
      end;
    btString:
      begin
        Result := string(TbtString(AValue^.tstring));
      end;
    btEnum:
      begin
        Result := string(IntToStr(AValue^.tu32));
      end;
    btS8:
      Result := string(IntToStr(AValue^.ts8));
    btU8:
      Result := string(IntToStr(AValue^.tu8));
    btS16:
      Result := string(IntToStr(AValue^.ts16));
    btU16:
      Result := string(IntToStr(AValue^.tu16));
    btS32:
      Result := string(IntToStr(AValue^.ts32));
    btU32:
      Result := string(IntToStr(AValue^.tu32));
{$IFNDEF PS_NOINT64}
    bts64:
      Result := SysUtils.IntToStr(AValue^.ts64);
{$ENDIF}
    btProcPtr:
      Result := IntToHex(AValue^.tu32, 8);
  else
    Result := '';
  end;
end;

//==============================================================================
//
// TScriptCompilerRoutines.IfBaseTypeToString
//
//==============================================================================
class function TScriptCompilerRoutines.IfBaseTypeToString(const ABaseType: byte): string;
begin
  case ABaseType of
    btType:
      Result := 'TypeDef';
{$IFNDEF PS_NOWIDESTRING}
    btWideString:
      Result := 'WideString';
    btUnicodeString:
      Result := 'UnicodeString';
    btWideChar:
      Result := 'WideChar';
{$ENDIF}
    btSingle:
      Result := 'Single';
    btDouble:
      Result := 'Double';
    btExtended:
      Result := 'Extended';
    btCurrency:
      Result := 'Currency';
    btChar:
      Result := 'Char';
    btSet:
      Result := 'Set';
    btString:
      Result := 'String';
    btEnum:
      Result := 'Enum';
    btS8:
      Result := 'Signed Byte';
    btU8:
      Result := 'Unsigned Byte';
    btS16:
      Result := 'Signed Int16';
    btU16:
      Result := 'Unsigned Int16';
    btS32:
      Result := 'Signed Int32';
    btU32:
      Result := 'Unsigned Int32';
{$IFNDEF PS_NOINT64}
    bts64:
      Result := 'Signed Int64';
{$ENDIF}
    btProcPtr:
      Result := 'Proc Pointer';
    btClass:
      Result := 'Class';
    btArray:
      Result := 'Array';
    btStaticArray:
      Result := 'Static Array';
    btRecord:
      Result := 'Record';
    btPointer:
      Result := 'Pointer';
    btPChar:
      Result := 'PChar';
    btResourcePointer:
      Result := 'Resource Pointer';
    btVariant:
      Result := 'Variant';
    btInterface:
      Result := 'Interface';
    btNotificationVariant:
      Result := 'Notification Variant';
    btExtClass:
      Result := 'External Class';
  else
    Result := '';
  end;
end;

const
  STUB_SCRIPT_ALL = 'uses all; begin end.';

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TScriptCompilerData = class sealed
  public
    class var
      cconsts: string;
      cvars: string;
      ctypes: string;
      cclasses: string;
  end;

//==============================================================================
//
// TScriptCompilerRoutines.PS_ScriptOnUsesEx
//
//==============================================================================
class function TScriptCompilerRoutines.PS_ScriptOnUsesEx(ASender: TPSPascalCompiler; const AName: TbtString): Boolean;
var
  LIndex: integer;
  LConstant: TPSConstant;
  LVariable: TPSVar;
  LType: TPSType;
  LBaseType: string;
begin
  Result := PS_ScriptOnUses(ASender, AName);
  TScriptCompilerData.cconsts := '';
  TScriptCompilerData.cvars := '';
  TScriptCompilerData.ctypes := '';
  for LIndex := 0 to ASender.GetConstCount - 1 do
  begin
    LConstant := ASender.GetConst(LIndex);
    TScriptCompilerData.cconsts := TScriptCompilerData.cconsts + string(LConstant.OrgName) + '=' + IfRVariantStringValue(LConstant.Value) + #13#10;
  end;
  for LIndex := 0 to ASender.GetVarCount - 1 do
  begin
    LVariable := ASender.GetVar(LIndex);
    TScriptCompilerData.cvars := TScriptCompilerData.cvars + string(LVariable.OrgName) + '=' + string(LVariable.aType.OriginalName) + #13#10;
  end;
  for LIndex := 0 to ASender.GetTypeCount - 1 do
  begin
    LType := ASender.GetType(LIndex);
    if Assigned(LType) then
    begin
      if LType.BaseType = btTypeCopy then
        LBaseType := IfBaseTypeToString(TPSTypeLink(LType).LinkTypeNo.BaseType)
      else
      LBaseType := IfBaseTypeToString(LType.BaseType);
      if LBaseType = '' then
        LBaseType := 'type #' + string(IntToStr(LType.BaseType));
      TScriptCompilerData.ctypes := TScriptCompilerData.ctypes + string(LType.OriginalName) + '=' + LBaseType + #13#10;
    end;
  end;
end;

//==============================================================================
//
// TScriptCompilerRoutines.PS_ScriptOnUsesExClasses
//
//==============================================================================
class function TScriptCompilerRoutines.PS_ScriptOnUsesExClasses(
  ASender: TPSPascalCompiler; const AName: TbtString): Boolean;
var
  LClassIndex, LMember: integer;
  LClass: TPSCompileTimeClass;
  LParent: TPSCompileTimeClass;
  LText: string;
  LDeclaration: string;
  LItem: TPSDelphiClassItem;
  LHead, LTail, LKind, LParameter: string;
begin
  Result := PS_ScriptOnUses(ASender, AName);
  TScriptCompilerData.cclasses := '';
  for LClassIndex := 0 to ASender.Classes.Count - 1 do
  begin
    LClass := ASender.Classes[LClassIndex];
    LParent := LClass.ClassInheritsFrom;
    if Assigned(LParent) then
      TScriptCompilerData.cclasses := TScriptCompilerData.cclasses + string(LClass.RTLClassName) + '=Inherits from ' + string(LParent.RTLClassName) + ';'
    else
      TScriptCompilerData.cclasses := TScriptCompilerData.cclasses + string(LClass.RTLClassName) + '=Inherits from TObject;';
    while Assigned(LClass) do
    begin
      for LMember := LClass.Count - 1 downto 0 do
      begin
        LItem := LClass.Items[LMember];
        if Assigned(LItem) then
        begin
          if LItem is TPSDelphiClassItemProperty then
          begin
            LText := 'property ';
            LDeclaration := Trim(string(LItem.RTLDeclaration));
            LDeclaration := StringReplace(LDeclaration, '  ', ' ', [rfReplaceAll]);
            TDelphiRoutines.splitstring(LDeclaration, LHead, LTail, ' ');
            TDelphiRoutines.splitstring(LTail, LKind, LParameter, ' ');
            LParameter := Trim(LParameter);
            if LParameter <> '' then
              LDeclaration := LHead + '[' + LParameter + ']: ' + LKind
            else
              LDeclaration := LHead + ': ' + LKind;
          end
          else
          begin
            LText := '';
            LDeclaration := Trim(string(LItem.RTLDeclaration));
          end;
          LText := LText + LDeclaration;
          if Length(LText) > 0 then
          begin
            if LText[Length(LText)] <> ';' then
              LText := LText + ';';
            TScriptCompilerData.cclasses := TScriptCompilerData.cclasses + '|' + LText;
          end;
        end;
      end;
      LClass := LClass.ClassInheritsFrom;
    end;
    TScriptCompilerData.cclasses := TScriptCompilerData.cclasses + #13#10;
  end;
end;

class procedure TScriptCompilerRoutines.dd_getconstants(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LCode: TbtString;
  LCompiler: TDoomCompiler;
begin
  try
    LCompiler := TDoomCompiler.CreateDoomCompiler(TScriptImportRoutines.PS_HostServices);
    LCompiler.OnUses := PS_ScriptOnUsesEx;
    try
      if LCompiler.CompileDoomScript(STUB_SCRIPT_ALL, LCode) then
        DD_CopyStringToPChar(TScriptCompilerData.cconsts, AOutput, AOutputSize);
    finally
      LCompiler.Free;
    end;
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getconstants_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getconstants_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getconstants_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getconstants_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getconstants(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getvariables(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LCode: TbtString;
  LCompiler: TDoomCompiler;
begin
  try
    LCompiler := TDoomCompiler.CreateDoomCompiler(TScriptImportRoutines.PS_HostServices);
    LCompiler.OnUses := PS_ScriptOnUsesEx;
    try
      if LCompiler.CompileDoomScript(STUB_SCRIPT_ALL, LCode) then
        DD_CopyStringToPChar(TScriptCompilerData.cvars, AOutput, AOutputSize);
    finally
      LCompiler.Free;
    end;
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getvariables_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getvariables_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getvariables_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getvariables_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getvariables(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_gettypes(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LCode: TbtString;
  LCompiler: TDoomCompiler;
begin
  try
    LCompiler := TDoomCompiler.CreateDoomCompiler(TScriptImportRoutines.PS_HostServices);
    LCompiler.OnUses := PS_ScriptOnUsesEx;
    try
      if LCompiler.CompileDoomScript(STUB_SCRIPT_ALL, LCode) then
        DD_CopyStringToPChar(TScriptCompilerData.ctypes, AOutput, AOutputSize);
    finally
      LCompiler.Free;
    end;
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_gettypes_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_gettypes_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_gettypes_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_gettypes_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_gettypes(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getclasses(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LCode: TbtString;
  LCompiler: TDoomCompiler;
begin
  try
    LCompiler := TDoomCompiler.CreateDoomCompiler(TScriptImportRoutines.PS_HostServices);
    LCompiler.OnUses := PS_ScriptOnUsesExClasses;
    try
      if LCompiler.CompileDoomScript(STUB_SCRIPT_ALL, LCode) then
        DD_CopyStringToPChar(TScriptCompilerData.cclasses, AOutput, AOutputSize);
    finally
      LCompiler.Free;
    end;
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getclasses_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getclasses_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getclasses_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getclasses_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getclasses(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getdisassembly(
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LCode: string;
  LIndex: integer;
  LDisassembly: string;
begin
  try
    SetLength(LCode, AInputSize);
    for LIndex := 0 to AInputSize - 1 do
      LCode[LIndex + 1] := AInput[LIndex];
    // the conversion of the code to 8 bit goes through the system code page, as it always did
    if not IFPS3DataToText(TbtString(LCode), LDisassembly) then
    begin
      AOutputSize := 0;
      Exit;
    end;
    DD_CopyStringToPChar(LDisassembly, AOutput, AOutputSize);
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getdisassembly_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getdisassembly_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getdisassembly_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getdisassembly_strife(
{$ENDIF}
  const AInput: PChar; const AInputSize: Integer;
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getdisassembly(AInput, AInputSize, AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getevents(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LEvents: string;
  LIndex: integer;
begin
  LEvents := '';
  for LIndex := Low(SCRIPT_EVENT_SIGNATURES) to High(SCRIPT_EVENT_SIGNATURES) do
    LEvents := LEvents + string(SCRIPT_EVENT_SIGNATURES[LIndex].Name) + '|' +
      string(SCRIPT_EVENT_SIGNATURES[LIndex].Template) + #13#10;
  DD_CopyStringToPChar(LEvents, AOutput, AOutputSize);
end;

{$IFDEF DOOM}
procedure dd_getevents_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getevents_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getevents_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getevents_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getevents(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getactordeffunctions(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LFunctions: string;
  LIndex: integer;
begin
  try
    LFunctions := '';
    for LIndex := 0 to TDehBaseRoutines.DEH_ActionCount - 1 do
      LFunctions := LFunctions + TDehBaseRoutines.DEH_ActionDeclaration(LIndex) + #13#10;
    DD_CopyStringToPChar(LFunctions, AOutput, AOutputSize);
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getactordeffunctions_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getactordeffunctions_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getactordeffunctions_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getactordeffunctions_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getactordeffunctions(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getmobjinfocsv(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LText: string;
  LList: TDStringList;
begin
  try
    LList := TDehBaseRoutines.DEH_MobjInfoCSV;
    LText := LList.Text;
    LList.Free;
    DD_CopyStringToPChar(LText, AOutput, AOutputSize);
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getmobjinfocsv_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getmobjinfocsv_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getmobjinfocsv_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getmobjinfocsv_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getmobjinfocsv(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getstatescsv(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LText: string;
  LList: TDStringList;
begin
  try
    LList := TDehBaseRoutines.DEH_StatesCSV;
    LText := LList.Text;
    LList.Free;
    DD_CopyStringToPChar(LText, AOutput, AOutputSize);
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getstatescsv_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getstatescsv_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getstatescsv_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getstatescsv_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getstatescsv(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getspritescsv(
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LText: string;
  LList: TDStringList;
begin
  try
    LList := TDehBaseRoutines.DEH_SpritesCSV;
    LText := LList.Text;
    LList.Free;
    DD_CopyStringToPChar(LText, AOutput, AOutputSize);
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getspritescsv_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getspritescsv_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getspritescsv_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getspritescsv_strife(
{$ENDIF}
  var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getspritescsv(AOutput, AOutputSize);
end;

class procedure TScriptCompilerRoutines.dd_getactordef(
  var AIndex: integer; var AOutput: PChar; var AOutputSize: Integer); stdcall;
var
  LDeclaration: string;
begin
  try
    if TDelphiRoutines.IsIntegerInRange(AIndex, 0, Ord(DO_NUMMOBJTYPES) - 1) then
    begin
      LDeclaration := TDehBaseRoutines.DEH_ActorDeclaration(AIndex);
      DD_CopyStringToPChar(LDeclaration, AOutput, AOutputSize);
    end
    else
      AOutputSize := 0;
  finally
  end;
end;

{$IFDEF DOOM}
procedure dd_getactordef_doom(
{$ENDIF}
{$IFDEF HERETIC}
procedure dd_getactordef_heretic(
{$ENDIF}
{$IFDEF HEXEN}
procedure dd_getactordef_hexen(
{$ENDIF}
{$IFDEF STRIFE}
procedure dd_getactordef_strife(
{$ENDIF}
  var AIndex: integer; var AOutput: PChar; var AOutputSize: Integer); stdcall;
begin
  TScriptCompilerRoutines.dd_getactordef(AIndex, AOutput, AOutputSize);
end;

initialization
  // DD_InitDoomEngine is called by the library project after ComposeEngine

finalization
  TScriptCompilerRoutines.DD_ShutDownDoomEngine;

end.

