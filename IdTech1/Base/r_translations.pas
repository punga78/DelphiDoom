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
//
// DESCRIPTION:
//  Translation tables
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_translations;

{$I Doom32.inc}

interface

uses
  p_mobj_h,
  DelphiDoom.Palette.Intf,
  DelphiDoom.Pak.Intf;

type
  translationtable_t = array[0..255] of byte;
  Ptranslationtable_t = ^translationtable_t;

//==============================================================================
//
// R_ConfigureTranslations
// The names of the translations of Framework\Palette and the PAK file system (a table can be a
// file of 256 bytes), given by the composition root. The blood colors are TTranslationBlood
//
//==============================================================================
procedure R_ConfigureTranslations(const ANames: ITranslationNames; const APakFiles: IPakFileSystem);

//==============================================================================
//
// R_InitTranslations
//
//==============================================================================
procedure R_InitTranslations;

//==============================================================================
//
// R_ShutDownTranslations
//
//==============================================================================
procedure R_ShutDownTranslations;

//==============================================================================
//
// R_InitMobjTranslation
//
//==============================================================================
procedure R_InitMobjTranslation(const AMo: Pmobj_t);

//==============================================================================
//
// R_SetMobjBloodTranslation
//
//==============================================================================
procedure R_SetMobjBloodTranslation(const AMo: Pmobj_t; const ABlood: integer);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererTranslations = class sealed
  public
    /// <summary>Takes the translation services of the composition root</summary>
    class procedure R_ConfigureTranslations(const ANames: ITranslationNames; const APakFiles: IPakFileSystem); static;
    /// <summary>Builds the colour translation tables</summary>
    class procedure R_InitTranslations; static;
    /// <summary>Frees the colour translation tables</summary>
    class procedure R_ShutDownTranslations; static;
    /// <summary>Sets the translation of a thing from its flags</summary>
    class procedure R_InitMobjTranslation(const AMo: Pmobj_t); static;
    /// <summary>Sets the blood colour translation of a thing</summary>
    class procedure R_SetMobjBloodTranslation(const AMo: Pmobj_t; const ABlood: integer); static;
  private // not strict: the unit reaches them outside the class too
    class function R_GetTranslationTable(const AName: string): Ptranslationtable_t; static;
  end;

implementation

uses
  Classes,
  d_delphi,
  i_system,
  r_draw,
  w_wad,
  z_zone,
  DelphiDoom.Wad.Pak.Types,
  DelphiDoom.Palette.Types,
  DelphiDoom.Palette.TranslationBlood;

var
  translation_names: ITranslationNames = nil;
  translation_pakfiles: IPakFileSystem = nil;
  // the table of each slot of translation_names: the first ones are the color regions
  translation_tables: TList = nil;

procedure R_ConfigureTranslations(const ANames: ITranslationNames; const APakFiles: IPakFileSystem);
begin
  TRendererTranslations.R_ConfigureTranslations(ANames, APakFiles);
end;

procedure R_InitTranslations;
begin
  TRendererTranslations.R_InitTranslations;
end;

procedure R_ShutDownTranslations;
begin
  TRendererTranslations.R_ShutDownTranslations;
end;

procedure R_InitMobjTranslation(const AMo: Pmobj_t);
begin
  TRendererTranslations.R_InitMobjTranslation(AMo);
end;

procedure R_SetMobjBloodTranslation(const AMo: Pmobj_t; const ABlood: integer);
begin
  TRendererTranslations.R_SetMobjBloodTranslation(AMo, ABlood);
end;

//==============================================================================
//
// R_ConfigureTranslations
//
//==============================================================================
class procedure TRendererTranslations.R_ConfigureTranslations(const ANames: ITranslationNames; const APakFiles: IPakFileSystem);
begin
  translation_names := ANames;
  translation_pakfiles := APakFiles;
end;

//==============================================================================
//
// R_InitTranslations
//
//==============================================================================
class procedure TRendererTranslations.R_InitTranslations;
var
  LI: integer;
begin
  if not Assigned(translation_names) then
    I_Error('R_InitTranslations(): the translation names are not configured (ComposeEngine was not called)');

  translation_tables := TList.Create;
  for LI := 0 to REGION_COUNT - 1 do
    translation_tables.Add(colorregions[LI]);
end;

//==============================================================================
//
// R_ShutDownTranslations
//
//==============================================================================
class procedure TRendererTranslations.R_ShutDownTranslations;
begin
  translation_tables.Free;
  translation_tables := nil;
end;

//==============================================================================
//
// R_GetTranslationTable
//
//==============================================================================
class function TRendererTranslations.R_GetTranslationTable(const AName: string): Ptranslationtable_t;
var
  LKey: string;
  LSlot: integer;
  LCandidates: TArray<string>;
  LCandidate: string;
  LFound: boolean;
  LNewtrans: Ptranslationtable_t;

  function _dotry_pk3(const APk3name: string): Boolean;
  var
    LStrm: TDStream;
  begin
    LStrm := translation_pakfiles.Open(APk3name, TPakLookupMode.Short, nil, '');
    LStrm.OnBeginBusy := I_BeginDiskBusy;
    Result := (LStrm.IOResult = 0) and (LStrm.Size = SizeOf(translationtable_t));
    if Result then
    begin
      LNewtrans := Z_Malloc(SizeOf(translationtable_t), PU_STATIC, nil);
      LStrm.Read(LNewtrans^, SizeOf(translationtable_t));
    end;
    LStrm.Free;
  end;

  function _dotry_wad(const AWadname: string): Boolean;
  var
    LLumpname: string;
    LLump: integer;
  begin
    // 'CR_' + a name of 6 or more characters is not a lump name, and stringtochar8
    // stops the game with I_Error for it
    if Length(AWadname) > 8 then
    begin
      Result := False;
      Exit;
    end;
    LLumpname := TWadRoutines.char8tostring(TWadRoutines.stringtochar8(AWadname));
    LLump := TWadRoutines.W_CheckNumForName(LLumpname);
    if LLump >= 0 then
      if TWadRoutines.W_LumpLength(LLump) = SizeOf(translationtable_t) then
      begin
        LNewtrans := Z_Malloc(SizeOf(translationtable_t), PU_STATIC, nil);
        TWadRoutines.W_ReadLump(LLump, LNewtrans);
        Result := True;
        Exit;
      end;
    Result := False;
  end;

  // The old code passed the nested functions as plain function pointers, which
  // lost the frame of this function: a table in a lump or a PK3 could not be loaded
  function _try_load(const AViapk3: boolean): Boolean;
  var
    LC: string;
  begin
    for LC in LCandidates do
      if (AViapk3 and _dotry_pk3(LC)) or (not AViapk3 and _dotry_wad(LC)) then
      begin
        Result := True;
        Exit;
      end;
    Result := False;
  end;

begin
  LSlot := translation_names.FindSlot(AName, LKey);
  if LSlot >= 0 then
  begin
    Result := Ptranslationtable_t(translation_tables[LSlot]);
    Exit;
  end;

  LNewtrans := nil;
  LCandidates := translation_names.LumpCandidates(AName);
  LFound := _try_load(true);
  if not LFound then
    _try_load(false);

  Result := LNewtrans;
  if Assigned(Result) then
  begin
    LSlot := translation_names.AddSlot(LKey);
    while translation_tables.Count <= LSlot do
      translation_tables.Add(nil);
    translation_tables[LSlot] := Result;
  end;
end;

//==============================================================================
//
// R_InitMobjTranslation
//
//==============================================================================
class procedure TRendererTranslations.R_InitMobjTranslation(const AMo: Pmobj_t);
begin
  if AMo.translationname = '' then
    AMo.translationtable := nil
  else
    AMo.translationtable := R_GetTranslationTable(string(AMo.translationname));
end;

//==============================================================================
//
// R_SetMobjBloodTranslation
//
//==============================================================================
class procedure TRendererTranslations.R_SetMobjBloodTranslation(const AMo: Pmobj_t; const ABlood: integer);
begin
  AMo.translationname := ShortString(TTranslationBlood.NameOf(ABlood));
  AMo.translationtable := R_GetTranslationTable(string(AMo.translationname));
end;

end.
