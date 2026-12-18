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
//  Create sprite from texture images inside S_START/S_END namespace
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit w_sprite;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingColorPatchBuilder.Intf,
  DelphiDoom.Engine.Texture.Intf;

//==============================================================================
//
// W_ConfigureSpriteTextures
// The decoders of the sprites that are images (PNG, TGA...), given by the composition root
//
//==============================================================================
procedure W_ConfigureSpriteTextures(const AFiles: IEngineTextureFiles);

//==============================================================================
//
// W_ConfigureSpritePatches
// The writer of the patches of the sprites that are images, given by the
// composition root
//
//==============================================================================
procedure W_ConfigureSpritePatches(const ABuilder: IImagingColorPatchBuilder);

//==============================================================================
//
// W_CacheSpriteName
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TSpriteTextureRoutines = class sealed
  public
    /// <summary>Loads the lumps of the sprites</summary>
    class procedure W_InitSprites; static;
    /// <summary>Frees the sprites</summary>
    class procedure W_ShutDownSprites; static;
    /// <summary>The patch of a sprite lump, translated to the given colour translation</summary>
    class function W_CacheSpriteNum(const ALump: integer; const AFtranslation: pointer; const ATag: integer): pointer; static;
  end;

implementation

uses
  i_system,
  r_defs,
  DelphiDoom.Imaging.Types,
  DelphiDoom.Engine.Texture.Item,
  DelphiDoom.Texture.Types,
  v_video,
  w_wad,
  z_zone;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TSpriteTextureData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      sprite_texturefiles: IEngineTextureFiles = nil;
      sprite_patchbuilder: IImagingColorPatchBuilder = nil;
  end;

const
  MAXSPRITETRANSLATIONS = 16;


type
  // stile-ok: S06 historic record name of the engine
  translationspriteitem_t = record
    translation: PByteArray;
    data: Pointer;
  end;

  // stile-ok: S06 historic record name of the engine
  translationsprite_t = record
    numsprites: integer;
    overwrite: integer;
    sprites: array[0..MAXSPRITETRANSLATIONS - 1] of translationspriteitem_t;
  end;
  Ptranslationsprite_t = ^translationsprite_t;
  translationsprite_tArray = array[0..$FFFF] of translationsprite_t;
  Ptranslationsprite_tArray = ^translationsprite_tArray;


type
  TSpriteLumpCache = class(TObject)
  private
    FSize: integer;
    FItems: PPointerArray;
    FTrasnlatedsprites: Ptranslationsprite_tArray;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    procedure NotifySize(const ALastsprite: integer);
    property Size: integer read FSize;
    property Items: PPointerArray read FItems;
    property Trasnlatedsprites: Ptranslationsprite_tArray read FTrasnlatedsprites;
  end;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the names of the old free routines (issue #266): a
  ///   class of the implementation, so the uses of the interface and the order of initialization stay as they were
  /// </summary>
  TSpriteTextureRoutinesLocal = class sealed
  public
    class var
      spritecache: TSpriteLumpCache;
  public
    /// <summary>Converts an external image to the patch format of the engine</summary>
    class function W_TextureAsPatch(const ATex: PTexture; const ATag: integer; const AUser: pointer): pointer; static;
    /// <summary>The patch of a sprite lump without colour translation</summary>
    class function W_CacheSpriteNumUntranslated(const ALump: integer; const ATag: integer): pointer; static;
  end;

//==============================================================================
//
// W_ConfigureSpriteTextures
//
//==============================================================================
procedure W_ConfigureSpriteTextures(const AFiles: IEngineTextureFiles);
begin
  TSpriteTextureData.sprite_texturefiles := AFiles;
end;

//==============================================================================
//
// TSpriteLumpCache.Create
//
//==============================================================================
constructor TSpriteLumpCache.Create;
begin
  FSize := 0;
  FItems := nil;
  FTrasnlatedsprites := nil;
  Inherited;
end;

//==============================================================================
//
// TSpriteLumpCache.Destroy
//
//==============================================================================
destructor TSpriteLumpCache.Destroy;
begin
  TDelphiRoutines.memfree(pointer(FItems), FSize * SizeOf(pointer));
  TDelphiRoutines.memfree(pointer(FTrasnlatedsprites), FSize * SizeOf(translationsprite_t));
  FSize := 0;
  Inherited;
end;

//==============================================================================
//
// TSpriteLumpCache.NotifySize
//
//==============================================================================
procedure TSpriteLumpCache.NotifySize(const ALastsprite: integer);
begin
  if FSize <> 0 then
    I_Error('TSpriteLumpCache.NotifySize(): Internal Error - Can not notify sprite cache size twice!');

  FItems := TDelphiRoutines.mallocz(ALastsprite * SizeOf(pointer));
  FTrasnlatedsprites := TDelphiRoutines.mallocz(ALastsprite * SizeOf(translationsprite_t));
  FSize := ALastsprite;
end;

//==============================================================================
//
// W_InitSprites
//
//==============================================================================
class procedure TSpriteTextureRoutines.W_InitSprites;
begin
  TSpriteTextureRoutinesLocal.spritecache := TSpriteLumpCache.Create;
  TSpriteTextureRoutinesLocal.spritecache.NotifySize(TWadRoutines.W_NumLumps);
end;

//==============================================================================
//
// W_ShutDownSprites
//
//==============================================================================
class procedure TSpriteTextureRoutines.W_ShutDownSprites;
begin
  TSpriteTextureRoutinesLocal.spritecache.Free;
end;

//==============================================================================
//
// W_ConfigureSpritePatches
//
//==============================================================================
procedure W_ConfigureSpritePatches(const ABuilder: IImagingColorPatchBuilder);
begin
  TSpriteTextureData.sprite_patchbuilder := ABuilder;
end;

//==============================================================================
//
// W_TextureAsPatch
// The patch is written by IImagingColorPatchBuilder (Framework\Formati\Imaging): this
// function only gathers the colors of the texture and the default palette
//
//==============================================================================
class function TSpriteTextureRoutinesLocal.W_TextureAsPatch(const ATex: PTexture; const ATag: integer; const AUser: pointer): pointer;
var
  LColors: TImagingPixels;
  LPalette: TImagingPixels;
  LPatch: TArray<Byte>;
  LCol: PLongWordArray;
  LW, LH: integer;
  LX, LY: integer;
begin
  if not Assigned(TSpriteTextureData.sprite_patchbuilder) then
    I_Error('W_TextureAsPatch(): the sprite patch builder is not configured');

  ATex.SetDefaultAlphaChannel;

  LW := ATex.GetWidth;
  LH := ATex.GetHeight;
  SetLength(LColors, LW * LH);
  LCol := TDelphiRoutines.malloc(LH * SizeOf(Cardinal));
  for LX := 0 to LW - 1 do
  begin
    ATex.GetColumn32(LX, LH, LCol);
    for LY := 0 to LH - 1 do
      LColors[LY * LW + LX] := LCol[LY];
  end;
  TDelphiRoutines.memfree(pointer(LCol), LH * SizeOf(Cardinal));

  SetLength(LPalette, IMAGING_PALETTE_SIZE);
  TDelphiRoutines.memcpy(@LPalette[0], TVideoRoutines.default_palette, IMAGING_PALETTE_SIZE * SizeOf(Cardinal));

  try
    LPatch := TSpriteTextureData.sprite_patchbuilder.Build(LColors, LW, LH, ATex.LeftOffset, ATex.TopOffset, LPalette,
      IMAGING_SPRITE_POST_LENGTH);
  except
    on E: EImagingException do
    begin
      I_Warning('W_TextureAsPatch(): %s'#13#10, [E.Message]);
      result := nil;
      exit;
    end;
  end;

  result := TZoneRoutines.Z_Malloc(Length(LPatch), ATag, AUser);
  TDelphiRoutines.memcpy(result, @LPatch[0], Length(LPatch));
end;

//==============================================================================
//
// W_CacheSpriteNumUntranslated
//
//==============================================================================
class function TSpriteTextureRoutinesLocal.W_CacheSpriteNumUntranslated(const ALump: integer; const ATag: integer): pointer;
var
  LExt: string;
  LStrm: TAttachableMemoryStream;
  LBuf: array[0..3] of byte;
  LTex: PTexture;
  LData: pointer;
  LN: integer;
begin
  LData := TSpriteTextureRoutinesLocal.spritecache.Items[ALump];
  if NativeInt(LData) > 1 then
  begin
    result := LData;
    Exit;
  end
  else
    result := TWadRoutines.W_CacheLumpNum(ALump, ATag);

  if NativeInt(LData) = 1 then
    Exit;

  TSpriteTextureRoutinesLocal.spritecache.Items[ALump] := Pointer($1);

  LStrm := TAttachableMemoryStream.Create;
  LStrm.Attach(result, TWadRoutines.W_LumpLength(ALump));

  TDelphiRoutines.ZeroMemory(@LBuf, SizeOf(LBuf));

  LN := LStrm.Read(LBuf, 4);
  if LN <> 4 then
  begin
    LStrm.Free;
    Exit;
  end;

  if (LBuf[1] = $50) and (LBuf[2] = $4E) and (LBuf[3] = $47) then // PNG
    LExt := TEXTURE_PNG_SPRITE_EXTENSION
  else if (LBuf[0] = $42) and (LBuf[1] = $4D) then // BMP
    LExt := '.BMP'
  else
  begin
    LStrm.Free;
    Exit;
  end;

  LStrm.Seek(0, sFromBeginning);

  if (not Assigned(TSpriteTextureData.sprite_texturefiles)) or not TSpriteTextureData.sprite_texturefiles.IsTextureExtension(LExt) then
    I_Error('W_CacheSpriteNum(): Internal Error - texture manager is null');

  LTex := new(PTexture, Create);
  if TSpriteTextureData.sprite_texturefiles.Decode(LStrm, LExt, LTex) then
    result := W_TextureAsPatch(LTex, ATag, @TSpriteTextureRoutinesLocal.spritecache.Items[ALump])
  else
    result := nil;
  Dispose(LTex, Destroy);
  LStrm.Free;
end;

//==============================================================================
//
// W_CacheSpriteNum
//
//==============================================================================
class function TSpriteTextureRoutines.W_CacheSpriteNum(const ALump: integer; const AFtranslation: pointer; const ATag: integer): pointer;
var
  LI: integer;
  LTrn: Ptranslationsprite_t;
  LPatch, LNewpatch: Ppatch_t;
  LFreespot: integer;
  LSz: integer;
  LCol: integer;
  LColumn: Pcolumn_t;
  LCheckcols: TDNumberList;
  LOffs, LCount: integer;
  LSource: PByte;
  LFtrans: PByteArray;
begin
  if not Assigned(AFtranslation) then
  begin
    result := TSpriteTextureRoutinesLocal.W_CacheSpriteNumUntranslated(ALump, ATag);
    exit;
  end;

  LTrn := @TSpriteTextureRoutinesLocal.spritecache.Trasnlatedsprites[ALump];
  for LI := 0 to LTrn.numsprites - 1 do
  begin
    if LTrn.sprites[LI].translation = AFtranslation then
    begin
      result := LTrn.sprites[LI].data;
      exit;
    end;
  end;

  if LTrn.numsprites < MAXSPRITETRANSLATIONS then
  begin
    LFreespot := LTrn.numsprites;
    inc(LTrn.numsprites);
  end
  else
  begin
    LFreespot := -1;
    for LI := 0 to MAXSPRITETRANSLATIONS - 1 do
      if not Assigned(LTrn.sprites[LI].data) then
      begin
        LFreespot := LI;
        break;
      end;

    if LFreespot < 0 then
    begin
      LFreespot := LTrn.overwrite;
      Inc(LTrn.overwrite);
      if LTrn.overwrite = MAXSPRITETRANSLATIONS then
        LTrn.overwrite := 0;
    end;
  end;

  LPatch := TSpriteTextureRoutinesLocal.W_CacheSpriteNumUntranslated(ALump, ATag);
  if not Assigned(LPatch) then
  begin
    result := nil;
    exit;
  end;

  if Assigned(LTrn.sprites[LFreespot].data) then
    TZoneRoutines.Z_Free(LTrn.sprites[LFreespot].data);

  LSz := TZoneRoutines.Z_Size(LPatch);
  LNewpatch := TZoneRoutines.Z_Malloc(LSz, ATag, @LTrn.sprites[LFreespot].data);
  TDelphiRoutines.memcpy(LNewpatch, LPatch, LSz);

  LFtrans := AFtranslation;
  LTrn.sprites[LFreespot].translation := AFtranslation;

  LCheckcols := TDNumberList.Create;

  for LCol := 0 to LNewpatch.width - 1 do
  begin
    LOffs := LNewpatch.columnofs[LCol];
    // JVAL: Avoid compressed columns
    if LCheckcols.IndexOf(LOffs) < 0 then
      LCheckcols.Add(LOffs)
    else
      Continue;

    LColumn := Pcolumn_t(NativeInt(LNewpatch) + LOffs);

    // step through the posts in a column
    while LColumn.topdelta <> $ff do
    begin
      LSource := PByte(NativeInt(LColumn) + 3);
      LCount := LColumn.length;

      while LCount > 0 do
      begin
        LSource^ := LFtrans[LSource^];
        inc(LSource);
        dec(LCount);
      end;
      LColumn := Pcolumn_t(NativeInt(LColumn) + LColumn.length + 4);
    end;

  end;

  LCheckcols.Free;

  result := LNewpatch;
end;

end.
