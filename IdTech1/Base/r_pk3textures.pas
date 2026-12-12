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
//  Textrues in PK3 without TEXXTUREx equivalent
//  Flats in PK3 without F_START/F_END equivalent
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit r_pk3textures;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Pak.Intf,
  DelphiDoom.Renderer.Intf,
  DelphiDoom.Engine.Texture.Intf;

//==============================================================================
//
// R_ConfigurePK3Textures
// The external textures, the PAK file system, the selector of the images, the questions
// it asks of the engine and the hash of the names, given by the composition root
//
//==============================================================================
procedure R_ConfigurePK3Textures(const AFiles: IEngineTextureFiles; const APakFiles: IPakFileSystem;
  const ASelector: IRendererPk3NameSelector; const ACatalog: IRendererPk3Catalog;
  const AHash: IRendererPk3TextHash);

//==============================================================================
//
// R_ConfigurePK3Patches
// The writer of the patches of the textures, given by the composition root
//
//==============================================================================
procedure R_ConfigurePK3Patches(const ABuilder: IImagingColorPatchBuilder);

//==============================================================================
//
// R_InitPK3Textures
//
//==============================================================================
function R_InitPK3Textures: boolean;

var
  usepk3textures: boolean = false;

implementation

uses
  d_delphi,
  i_system,
  m_argv,
  mt_utils,
  r_data,
  r_defs,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Engine.Texture.Item,
  DelphiDoom.Renderer.Types,
  v_video,
  w_wadreader,
  w_wadwriter,
  w_wad;

var
  pk3_texturefiles: IEngineTextureFiles = nil;
  pk3_pakfiles: IPakFileSystem = nil;
  pk3_selector: IRendererPk3NameSelector = nil;
  pk3_catalog: IRendererPk3Catalog = nil;
  pk3_hash: IRendererPk3TextHash = nil;
  pk3_patchbuilder: IImagingColorPatchBuilder = nil;

//==============================================================================
//
// R_ConfigurePK3Textures
//
//==============================================================================
procedure R_ConfigurePK3Textures(const AFiles: IEngineTextureFiles; const APakFiles: IPakFileSystem;
  const ASelector: IRendererPk3NameSelector; const ACatalog: IRendererPk3Catalog;
  const AHash: IRendererPk3TextHash);
begin
  pk3_texturefiles := AFiles;
  pk3_pakfiles := APakFiles;
  pk3_selector := ASelector;
  pk3_catalog := ACatalog;
  pk3_hash := AHash;
end;

//==============================================================================
//
// R_ConfigurePK3Patches
//
//==============================================================================
procedure R_ConfigurePK3Patches(const ABuilder: IImagingColorPatchBuilder);
begin
  pk3_patchbuilder := ABuilder;
end;

//==============================================================================
//
// R_TextureAsPatch
// The patch is written by IImagingColorPatchBuilder (Framework\Imaging), the one of
// the sprites of w_sprite.pas: this function only gathers the colors of the texture
// and the default palette. The caller frees APatch with memfree
//
//==============================================================================
function R_TextureAsPatch(const ATexture: PTexture; var APatch: pointer; var ASize: integer): boolean;
var
  LColors: TImagingPixels;
  LPalette: TImagingPixels;
  LBytes: TArray<Byte>;
  LColumn: PLongWordArray;
  LWidth, LHeight: integer;
  LX, LY: integer;
begin
  ATexture.SetDefaultAlphaChannel;

  LWidth := ATexture.GetWidth;
  LHeight := ATexture.GetHeight;
  SetLength(LColors, LWidth * LHeight);
  LColumn := malloc(LHeight * SizeOf(LongWord));
  for LX := 0 to LWidth - 1 do
  begin
    ATexture.GetColumn32(LX, LHeight, LColumn);
    for LY := 0 to LHeight - 1 do
      LColors[LY * LWidth + LX] := LColumn[LY];
  end;
  memfree(pointer(LColumn), LHeight * SizeOf(LongWord));

  SetLength(LPalette, IMAGING_PALETTE_SIZE);
  memcpy(@LPalette[0], default_palette, IMAGING_PALETTE_SIZE * SizeOf(LongWord));

  try
    LBytes := pk3_patchbuilder.Build(LColors, LWidth, LHeight, ATexture.LeftOffset, ATexture.TopOffset,
      LPalette, IMAGING_SPRITE_POST_LENGTH);
  except
    on E: EImagingException do
    begin
      I_Warning('R_TextureAsPatch(): %s'#13#10, [E.Message]);
      Exit(False);
    end;
  end;

  ASize := Length(LBytes);
  APatch := malloc(ASize);
  memcpy(APatch, @LBytes[0], ASize);
  Result := True;
end;

type
  TCopyFlatParameters = record
    Source: PLongWordArray;
    Destination: PByteArray;
    Size: integer;
  end;
  PCopyFlatParameters = ^TCopyFlatParameters;

//==============================================================================
//
// R_CopyFlat_thr
//
//==============================================================================
function R_CopyFlat_thr(AIterator: iterator_p): integer; stdcall;
var
  LParameters: PCopyFlatParameters;
  LIndex: integer;
begin
  LParameters := AIterator.data;
  LIndex := AIterator.idx;
  while LIndex < LParameters.Size do
  begin
    LParameters.Destination[LIndex] := V_FindAproxColorIndex(default_palette, LParameters.Source[LIndex]);
    Inc(LIndex, AIterator.numidxs);
  end;
  Result := 0;
end;

//==============================================================================
//
// R_TextureAsFlat
//
//==============================================================================
function R_TextureAsFlat(const ATexture: PTexture; var AFlat: pointer; var ASize: integer): boolean;
var
  LWidth, LHeight: integer;
  LSide: integer;
  LCache: PLongWordPArray;
  LIndex: integer;
  LParameters: TCopyFlatParameters;
begin
  Result := False;

  LWidth := ATexture.GetWidth;
  LHeight := ATexture.GetHeight;

  if (LWidth = 0) or (LHeight = 0) then
    Exit;

  if (LWidth mod LHeight <> 0) and (LHeight mod LWidth <> 0) then
    Exit;

  Result := True;

  ATexture.ConvertTo32bit;
  ATexture.RemoveTransparency;

  if LWidth > LHeight then
  begin
    LSide := LWidth;
    LCache := malloc(LHeight * SizeOf(PLongWordArray));
    for LIndex := 0 to LHeight - 1 do
    begin
      LCache[LIndex] := malloc(LWidth * SizeOf(LongWord));
      ATexture.GetRow32(LIndex, LWidth, LCache[LIndex]);
    end;
    ATexture.SetHeight(LWidth);
    for LIndex := 0 to LWidth - 1 do
      ATexture.SetRow32(LIndex, LCache[LIndex mod LHeight]);
    for LIndex := 0 to LHeight - 1 do
      memfree(Pointer(LCache[LIndex]), LWidth * SizeOf(LongWord));
    memfree(Pointer(LCache), LHeight * SizeOf(PLongWordArray));
  end
  else if LHeight > LWidth then
  begin
    LSide := LHeight;
    LCache := malloc(LWidth * SizeOf(PLongWordArray));
    for LIndex := 0 to LWidth - 1 do
    begin
      LCache[LIndex] := malloc(LHeight * SizeOf(LongWord));
      ATexture.GetColumn32(LIndex, LHeight, LCache[LIndex]);
    end;
    ATexture.SetWidth(LHeight);
    for LIndex := 0 to LHeight - 1 do
      ATexture.SetColumn32(LIndex, LCache[LIndex mod LWidth]);
    for LIndex := 0 to LWidth - 1 do
      memfree(Pointer(LCache[LIndex]), LHeight * SizeOf(LongWord));
    memfree(Pointer(LCache), LWidth * SizeOf(PLongWordArray));
  end
  else
    LSide := LHeight;

  if (LSide <> 64) and (LSide <> 128) and (LSide <> 256) and (LSide <> 512) and
    (LSide <> 1024) and (LSide <> 2048) and (LSide <> 4096) then
  begin
    if LSide < 64 then
      LSide := 64
    else if LSide < 128 then
      LSide := 128
    else if LSide < 256 then
      LSide := 256
    else if LSide < 512 then
      LSide := 512
    else if LSide < 1024 then
      LSide := 1024
    else if LSide < 2048 then
      LSide := 2048
    else
      LSide := 4096;
    ATexture.ScaleTo(LSide, LSide);
  end;

  ASize := LSide * LSide;
  AFlat := malloc(ASize);
  LParameters.Source := ATexture.GetImage;
  LParameters.Destination := AFlat;
  LParameters.Size := ASize;
  MT_Iterate(@R_CopyFlat_thr, @LParameters);
end;

//==============================================================================
//
// R_InitPK3Textures
//
//==============================================================================
function R_InitPK3Textures: boolean;
var
  LPatchWad: TWADWriter;
  LPatchFileName: string;
  LFlatWad: TWADWriter;
  LFlatFileName: string;
  LReader: TWadReader;
  LPatchesCached, LFlatsCached: Boolean;
  LTextureNames: TDStringList;
  LFlatNames: TDStringList;
  LEntryNames: TArray<string>;
  LSelected: TRendererPk3Names;
  LIndex: integer;
  LData: pointer;
  LSize: integer;
  LName8: char8_t;
  LPatchNames, LTextureList: TDMemoryStream;
  LMapTexture: maptexture_t;
  LPatchCount: integer;
  LTexture: PTexture;
begin
  Result := False;

  if not usepk3textures then
    Exit;

  if not Assigned(pk3_selector) or not Assigned(pk3_hash) or not Assigned(pk3_catalog) or
    not Assigned(pk3_patchbuilder) then
    I_Error('R_InitPK3Textures(): R_ConfigurePK3Textures() and R_ConfigurePK3Patches() were not called');

  // The names (already sorted) are chosen by TRendererPk3NameSelector
  SetLength(LEntryNames, pk3_pakfiles.EntryCount);
  for LIndex := 0 to pk3_pakfiles.EntryCount - 1 do
    LEntryNames[LIndex] := pk3_pakfiles.EntryName(LIndex);
  LSelected := pk3_selector.Select(LEntryNames, pk3_catalog);

  LTextureNames := TDStringList.Create;
  LFlatNames := TDStringList.Create;
  for LIndex := 0 to High(LSelected.Textures) do
    LTextureNames.Add(LSelected.Textures[LIndex]);
  for LIndex := 0 to High(LSelected.Flats) do
    LFlatNames.Add(LSelected.Flats[LIndex]);

  if LFlatNames.Count > 0 then
  begin
    LPatchFileName := M_SaveFileName('DATA\');
    MkDir(LPatchFileName);
    LPatchFileName := LPatchFileName + 'WADS\';
    MkDir(LPatchFileName);
    LPatchFileName := LPatchFileName + 'pk3tex_' + uitoa(pk3_pakfiles.GlobalHash) + '_' +
      itoa(pk3_hash.Compute(LTextureNames.Text)) + '.wad';
    // Check if the texture cache exists
    // (a PK3 with only flats has no texture WAD)
    LPatchesCached := LTextureNames.Count = 0;
    if (not LPatchesCached) and fexists(LPatchFileName) then
    begin
      LReader := TWadReader.Create;
      LReader.OpenWadFile(LPatchFileName);
      if LReader.NumEntries > 4 then
        if LReader.EntryName(0) = 'P_START' then
          LPatchesCached := True;
      LReader.Free;
    end;

    LFlatFileName := M_SaveFileName('DATA\');
    MkDir(LFlatFileName);
    LFlatFileName := LFlatFileName + 'WADS\';
    MkDir(LFlatFileName);
    LFlatFileName := LFlatFileName + 'pk3flat_' + uitoa(pk3_pakfiles.GlobalHash) + '_' +
      itoa(pk3_hash.Compute(LFlatNames.Text)) + '.wad';
    // Check if the flat cache exists
    LFlatsCached := False;
    if fexists(LFlatFileName) then
    begin
      LReader := TWadReader.Create;
      LReader.OpenWadFile(LFlatFileName);
      if LReader.NumEntries > 2 then
        if LReader.EntryName(0) = 'F_START' then
          LFlatsCached := True;
      LReader.Free;
    end;

    if LPatchesCached and LFlatsCached then
    begin
      if LTextureNames.Count > 0 then
        TWadRoutines.W_RuntimeLoad(LPatchFileName, F_ORIGIN_WAD);
      TWadRoutines.W_RuntimeLoad(LFlatFileName, F_ORIGIN_WAD);
      // the caller reads TEXTURE0 only if there is a texture WAD
      Result := LTextureNames.Count > 0;
    end
    else
    begin
      printf('R_InitPK3Textures(): Create textures and flats from PK3, please wait'#13#10);
      printf('---------------------------------------------------------------------'#13#10);
      printf('  This procedure is performed only once and it will not be repeated at next run'#13#10);
      printf('---------------------------------------------------------------------'#13#10);
      LPatchWad := TWadWriter.Create;
      LFlatWad := TWadWriter.Create;

      LPatchNames := TDMemoryStream.Create;  // PNAMES0
      LTextureList := TDMemoryStream.Create;  // TEXTURE0

      LPatchCount := 0; // Will be set after

      // PNAMES header
      LPatchNames.Write(LPatchCount, SizeOf(integer));

      // TEXTURE1 header
      LTextureList.Write(LPatchCount, SizeOf(integer));

      LPatchWad.AddSeparator('P_START');
      LFlatWad.AddSeparator('F_START');
      for LIndex := 0 to LFlatNames.Count - 1 do
      begin
        LTexture := pk3_texturefiles.LoadTexture(LFlatNames.Strings[LIndex]);
        if Assigned(LTexture) then
        begin
          if (LTextureNames.IndexOf(LFlatNames.Strings[LIndex]) >= 0) and
            R_TextureAsPatch(LTexture, LData, LSize) then
          begin
            LPatchWad.AddData(LFlatNames.Strings[LIndex], LData, LSize);
            memfree(LData, LSize);

            // Save PNAMES0 entry
            // LIndex indexes the flat names (the texture names are a subset of them):
            // the texture name of the same index was the wrong one, or out of range
            LName8 := TWadRoutines.stringtochar8(LFlatNames.Strings[LIndex]);
            LPatchNames.Write(LName8, 8);

            // Save TEXTURE0 entry
            ZeroMemory(@LMapTexture, SizeOf(maptexture_t));
            LMapTexture.name := LName8;
            LMapTexture.width := LTexture.GetWidth;
            LMapTexture.height := LTexture.GetHeight;
            LMapTexture.patchcount := 1;
            LMapTexture.patches[0].patch := LPatchCount;
            LTextureList.Write(LMapTexture, SizeOf(maptexture_t));

            Inc(LPatchCount);
          end;

          if R_TextureAsFlat(LTexture, LData, LSize) then
          begin
            LFlatWad.AddData(LFlatNames.Strings[LIndex], LData, LSize);
            memfree(LData, LSize);
          end;

          Dispose(LTexture, Destroy);
        end;
      end;
      LPatchWad.AddSeparator('P_END');
      LFlatWad.AddSeparator('F_END');

      if LPatchCount > 0 then
      begin
        LPatchNames.Seek(0, sFromBeginning);
        LPatchNames.Write(LPatchCount, SizeOf(integer));
        LPatchWad.AddData('PNAMES0', LPatchNames.Memory, LPatchNames.Size); // Unused
        LPatchNames.Free;

        LTextureList.Seek(0, sFromBeginning);
        LTextureList.Write(LPatchCount, SizeOf(integer));
        LPatchWad.AddData('TEXTURE0', LTextureList.Memory, LTextureList.Size);
        LTextureList.Free;

        LPatchWad.SaveToFile(LPatchFileName);

        TWadRoutines.W_RuntimeLoad(LPatchFileName, F_ORIGIN_WAD);
        Result := True;
      end
      else
      begin
        LPatchNames.Free;
        LTextureList.Free;
      end;

      if LFlatWad.NumEntries > 2 then
      begin
        LFlatWad.SaveToFile(LFlatFileName);

        TWadRoutines.W_RuntimeLoad(LFlatFileName, F_ORIGIN_WAD);
      end;

      LPatchWad.Free;
      LFlatWad.Free;
    end;
  end;

  LTextureNames.Free;
  LFlatNames.Free;
end;

end.
