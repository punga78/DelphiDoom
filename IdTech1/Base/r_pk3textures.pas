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
  DelphiDoom.Imaging.ImagingColorFlatBuilder.Intf, DelphiDoom.Imaging.ImagingColorPatchBuilder.Intf,
  DelphiDoom.Pak.Intf,
  DelphiDoom.Renderer.Intf,
  DelphiDoom.TextureDefs.Intf,
  DelphiDoom.Engine.Texture.Intf,
  DelphiDoom.Engine.Texture.Item,
  DelphiDoom.Imaging.Types;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface. The old names of the cold ones stay as one line delegates
  /// </summary>
  TRendererPk3Textures = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      usepk3textures: boolean = false;
    /// <summary>Takes the PK3 catalog services of the composition root</summary>
    class procedure R_ConfigurePK3Textures(const AFiles: IEngineTextureFiles; const APakFiles: IPakFileSystem;
      const ASelector: IRendererPk3NameSelector; const ACatalog: IRendererPk3Catalog;
      const AHash: IRendererPk3TextHash); static;
    /// <summary>Takes the builder of the patches of the PK3 textures</summary>
    class procedure R_ConfigurePK3Patches(const ABuilder: IImagingColorPatchBuilder); static;
    /// <summary>Takes the builder of the flats of the PK3 textures</summary>
    class procedure R_ConfigurePK3Flats(const ABuilder: IImagingColorFlatBuilder); static;
    /// <summary>Takes the writer of the PK3 texture lumps</summary>
    class procedure R_ConfigurePK3Lumps(const AWriter: ITextureDefsPk3Writer); static;
    /// <summary>Adds the textures of the PK3 files, false when there are none</summary>
    class function R_InitPK3Textures: boolean; static;
  private // not strict: the unit reaches them outside the class too
    class function R_DefaultPalette: TImagingPixels; static;
    class function R_TextureAsPatch(const ATexture: PTexture; var APatch: pointer; var ASize: integer): boolean; static;
    class function R_TextureAsFlat(const ATexture: PTexture; var AFlat: pointer; var ASize: integer): boolean; static;
  end;

implementation

uses
  d_delphi,
  i_system,
  m_argv,
  r_data,
  r_defs,
  DelphiDoom.TextureDefs.Types,
  DelphiDoom.Renderer.Types,
  v_video,
  w_wadreader,
  w_wadwriter,
  w_wad;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TRendererPk3TexturesData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      pk3_texturefiles: IEngineTextureFiles = nil;
      pk3_pakfiles: IPakFileSystem = nil;
      pk3_selector: IRendererPk3NameSelector = nil;
      pk3_catalog: IRendererPk3Catalog = nil;
      pk3_hash: IRendererPk3TextHash = nil;
      pk3_patchbuilder: IImagingColorPatchBuilder = nil;
      pk3_flatbuilder: IImagingColorFlatBuilder = nil;
      pk3_lumpwriter: ITextureDefsPk3Writer = nil;
  end;

//==============================================================================
//
// R_ConfigurePK3Textures
//
//==============================================================================
class procedure TRendererPk3Textures.R_ConfigurePK3Textures(const AFiles: IEngineTextureFiles; const APakFiles: IPakFileSystem;
  const ASelector: IRendererPk3NameSelector; const ACatalog: IRendererPk3Catalog;
  const AHash: IRendererPk3TextHash);
begin
  TRendererPk3TexturesData.pk3_texturefiles := AFiles;
  TRendererPk3TexturesData.pk3_pakfiles := APakFiles;
  TRendererPk3TexturesData.pk3_selector := ASelector;
  TRendererPk3TexturesData.pk3_catalog := ACatalog;
  TRendererPk3TexturesData.pk3_hash := AHash;
end;

//==============================================================================
//
// R_ConfigurePK3Patches
//
//==============================================================================
class procedure TRendererPk3Textures.R_ConfigurePK3Patches(const ABuilder: IImagingColorPatchBuilder);
begin
  TRendererPk3TexturesData.pk3_patchbuilder := ABuilder;
end;

//==============================================================================
//
// R_ConfigurePK3Flats
//
//==============================================================================
class procedure TRendererPk3Textures.R_ConfigurePK3Flats(const ABuilder: IImagingColorFlatBuilder);
begin
  TRendererPk3TexturesData.pk3_flatbuilder := ABuilder;
end;

//==============================================================================
//
// R_ConfigurePK3Lumps
//
//==============================================================================
class procedure TRendererPk3Textures.R_ConfigurePK3Lumps(const AWriter: ITextureDefsPk3Writer);
begin
  TRendererPk3TexturesData.pk3_lumpwriter := AWriter;
end;

//==============================================================================
//
// R_DefaultPalette
// The 256 colors of the default palette, as the builders of Framework\Formati\Imaging ask them
//
//==============================================================================
class function TRendererPk3Textures.R_DefaultPalette: TImagingPixels;
begin
  SetLength(Result, IMAGING_PALETTE_SIZE);
  TDelphiRoutines.memcpy(@Result[0], TVideoRoutines.default_palette, IMAGING_PALETTE_SIZE * SizeOf(Cardinal));
end;

//==============================================================================
//
// R_TextureAsPatch
// The patch is written by IImagingColorPatchBuilder (Framework\Formati\Imaging), the one of
// the sprites of w_sprite.pas: this function only gathers the colors of the texture
// and the default palette. The caller frees APatch with memfree
//
//==============================================================================
class function TRendererPk3Textures.R_TextureAsPatch(const ATexture: PTexture; var APatch: pointer; var ASize: integer): boolean;
var
  LColors: TImagingPixels;
  LBytes: TArray<Byte>;
  LColumn: PLongWordArray;
  LWidth, LHeight: integer;
  LX, LY: integer;
begin
  ATexture.SetDefaultAlphaChannel;

  LWidth := ATexture.GetWidth;
  LHeight := ATexture.GetHeight;
  SetLength(LColors, LWidth * LHeight);
  LColumn := TDelphiRoutines.malloc(LHeight * SizeOf(Cardinal));
  for LX := 0 to LWidth - 1 do
  begin
    ATexture.GetColumn32(LX, LHeight, LColumn);
    for LY := 0 to LHeight - 1 do
      LColors[LY * LWidth + LX] := LColumn[LY];
  end;
  TDelphiRoutines.memfree(pointer(LColumn), LHeight * SizeOf(Cardinal));

  try
    LBytes := TRendererPk3TexturesData.pk3_patchbuilder.Build(LColors, LWidth, LHeight, ATexture.LeftOffset, ATexture.TopOffset,
      R_DefaultPalette, IMAGING_SPRITE_POST_LENGTH);
  except
    on E: EImagingException do
    begin
      I_Warning('R_TextureAsPatch(): %s'#13#10, [E.Message]);
      Exit(False);
    end;
  end;

  ASize := Length(LBytes);
  APatch := TDelphiRoutines.malloc(ASize);
  TDelphiRoutines.memcpy(APatch, @LBytes[0], ASize);
  Result := True;
end;

//==============================================================================
//
// R_TextureAsFlat
// The flat is written by IImagingColorFlatBuilder (Framework\Formati\Imaging): this function
// only gathers the colors of the texture and the default palette. False when the two
// sides are not one a multiple of the other. The caller frees AFlat with memfree
//
//==============================================================================
class function TRendererPk3Textures.R_TextureAsFlat(const ATexture: PTexture; var AFlat: pointer; var ASize: integer): boolean;
var
  LColors: TImagingPixels;
  LBytes: TArray<Byte>;
  LWidth, LHeight: integer;
begin
  ATexture.ConvertTo32bit;

  LWidth := ATexture.GetWidth;
  LHeight := ATexture.GetHeight;
  SetLength(LColors, LWidth * LHeight);
  if Length(LColors) > 0 then
    TDelphiRoutines.memcpy(@LColors[0], ATexture.GetImage, Length(LColors) * SizeOf(Cardinal));

  try
    if not TRendererPk3TexturesData.pk3_flatbuilder.Build(LColors, LWidth, LHeight, R_DefaultPalette, LBytes) then
      Exit(False);
  except
    on E: EImagingException do
    begin
      I_Warning('R_TextureAsFlat(): %s'#13#10, [E.Message]);
      Exit(False);
    end;
  end;

  ASize := Length(LBytes);
  AFlat := TDelphiRoutines.malloc(ASize);
  TDelphiRoutines.memcpy(AFlat, @LBytes[0], ASize);
  Result := True;
end;

//==============================================================================
//
// R_InitPK3Textures
//
//==============================================================================
class function TRendererPk3Textures.R_InitPK3Textures: boolean;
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
  LEntries: TArray<TTextureDefsPk3Entry>;
  LBytes: TArray<Byte>;
  LPatchCount: integer;
  LTexture: PTexture;
begin
  Result := False;

  if not usepk3textures then
    Exit;

  if not Assigned(TRendererPk3TexturesData.pk3_selector) or not Assigned(TRendererPk3TexturesData.pk3_hash) or not Assigned(TRendererPk3TexturesData.pk3_catalog) or
    not Assigned(TRendererPk3TexturesData.pk3_patchbuilder) or not Assigned(TRendererPk3TexturesData.pk3_flatbuilder) or not Assigned(TRendererPk3TexturesData.pk3_lumpwriter) then
    I_Error('R_InitPK3Textures(): R_ConfigurePK3Textures(), R_ConfigurePK3Patches(), ' +
      'R_ConfigurePK3Flats() and R_ConfigurePK3Lumps() were not called');

  // The names (already sorted) are chosen by TRendererPk3NameSelector
  SetLength(LEntryNames, TRendererPk3TexturesData.pk3_pakfiles.EntryCount);
  for LIndex := 0 to TRendererPk3TexturesData.pk3_pakfiles.EntryCount - 1 do
    LEntryNames[LIndex] := TRendererPk3TexturesData.pk3_pakfiles.EntryName(LIndex);
  LSelected := TRendererPk3TexturesData.pk3_selector.Select(LEntryNames, TRendererPk3TexturesData.pk3_catalog);

  LTextureNames := TDStringList.Create;
  LFlatNames := TDStringList.Create;
  for LIndex := 0 to High(LSelected.Textures) do
    LTextureNames.Add(LSelected.Textures[LIndex]);
  for LIndex := 0 to High(LSelected.Flats) do
    LFlatNames.Add(LSelected.Flats[LIndex]);

  if LFlatNames.Count > 0 then
  begin
    LPatchFileName := TArgvRoutines.M_SaveFileName('DATA\');
    TDelphiRoutines.MkDir(LPatchFileName);
    LPatchFileName := LPatchFileName + 'WADS\';
    TDelphiRoutines.MkDir(LPatchFileName);
    LPatchFileName := LPatchFileName + 'pk3tex_' + TDelphiRoutines.uitoa(TRendererPk3TexturesData.pk3_pakfiles.GlobalHash) + '_' +
      TDelphiRoutines.itoa(TRendererPk3TexturesData.pk3_hash.Compute(LTextureNames.Text)) + '.wad';
    // Check if the texture cache exists
    // (a PK3 with only flats has no texture WAD)
    LPatchesCached := LTextureNames.Count = 0;
    if (not LPatchesCached) and TDelphiRoutines.fexists(LPatchFileName) then
    begin
      LReader := TWadReader.Create;
      LReader.OpenWadFile(LPatchFileName);
      if LReader.NumEntries > 4 then
        if LReader.EntryName(0) = 'P_START' then
          LPatchesCached := True;
      LReader.Free;
    end;

    LFlatFileName := TArgvRoutines.M_SaveFileName('DATA\');
    TDelphiRoutines.MkDir(LFlatFileName);
    LFlatFileName := LFlatFileName + 'WADS\';
    TDelphiRoutines.MkDir(LFlatFileName);
    LFlatFileName := LFlatFileName + 'pk3flat_' + TDelphiRoutines.uitoa(TRendererPk3TexturesData.pk3_pakfiles.GlobalHash) + '_' +
      TDelphiRoutines.itoa(TRendererPk3TexturesData.pk3_hash.Compute(LFlatNames.Text)) + '.wad';
    // Check if the flat cache exists
    LFlatsCached := False;
    if TDelphiRoutines.fexists(LFlatFileName) then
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
      TDelphiRoutines.printf('R_InitPK3Textures(): Create textures and flats from PK3, please wait'#13#10);
      TDelphiRoutines.printf('---------------------------------------------------------------------'#13#10);
      TDelphiRoutines.printf('  This procedure is performed only once and it will not be repeated at next run'#13#10);
      TDelphiRoutines.printf('---------------------------------------------------------------------'#13#10);
      LPatchWad := TWadWriter.Create;
      LFlatWad := TWadWriter.Create;

      // the entries of PNAMES0 and TEXTURE0, one for each patch written
      SetLength(LEntries, LFlatNames.Count);
      LPatchCount := 0;

      LPatchWad.AddSeparator('P_START');
      LFlatWad.AddSeparator('F_START');
      for LIndex := 0 to LFlatNames.Count - 1 do
      begin
        LTexture := TRendererPk3TexturesData.pk3_texturefiles.LoadTexture(LFlatNames.Strings[LIndex]);
        if Assigned(LTexture) then
        begin
          if (LTextureNames.IndexOf(LFlatNames.Strings[LIndex]) >= 0) and
            R_TextureAsPatch(LTexture, LData, LSize) then
          begin
            LPatchWad.AddData(LFlatNames.Strings[LIndex], LData, LSize);
            TDelphiRoutines.memfree(LData, LSize);

            // LIndex indexes the flat names (the texture names are a subset of them):
            // the texture name of the same index was the wrong one, or out of range
            LName8 := TWadRoutines.stringtochar8(LFlatNames.Strings[LIndex]);
            Move(LName8, LEntries[LPatchCount].Name, SizeOf(LName8));
            LEntries[LPatchCount].Width := LTexture.GetWidth;
            LEntries[LPatchCount].Height := LTexture.GetHeight;

            Inc(LPatchCount);
          end;

          if R_TextureAsFlat(LTexture, LData, LSize) then
          begin
            LFlatWad.AddData(LFlatNames.Strings[LIndex], LData, LSize);
            TDelphiRoutines.memfree(LData, LSize);
          end;

          Dispose(LTexture, Destroy);
        end;
      end;
      LPatchWad.AddSeparator('P_END');
      LFlatWad.AddSeparator('F_END');

      if LPatchCount > 0 then
      begin
        SetLength(LEntries, LPatchCount);
        LBytes := TRendererPk3TexturesData.pk3_lumpwriter.WritePatchNames(LEntries);
        LPatchWad.AddData('PNAMES0', @LBytes[0], Length(LBytes)); // Unused
        LBytes := TRendererPk3TexturesData.pk3_lumpwriter.WriteTextures(LEntries);
        LPatchWad.AddData('TEXTURE0', @LBytes[0], Length(LBytes));

        LPatchWad.SaveToFile(LPatchFileName);

        TWadRoutines.W_RuntimeLoad(LPatchFileName, F_ORIGIN_WAD);
        Result := True;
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
