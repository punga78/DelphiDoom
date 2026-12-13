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

{$I Doom32.inc}

unit w_sprite;

interface

uses
  d_delphi,
  DelphiDoom.Imaging.Intf,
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
    //==============================================================================
    //
    // W_InitSprites
    //
    //==============================================================================
    class procedure W_InitSprites; static;
    //==============================================================================
    //
    // W_ShutDownSprites
    //
    //==============================================================================
    class procedure W_ShutDownSprites; static;
    //==============================================================================
    //
    // W_CacheSpriteNum
    //
    //==============================================================================
    class function W_CacheSpriteNum(const lump: integer; const ftranslation: pointer; const tag: integer): pointer; static;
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

var
  sprite_texturefiles: IEngineTextureFiles = nil;

const
  MAXSPRITETRANSLATIONS = 16;


type
  translationspriteitem_t = record
    translation: PByteArray;
    data: Pointer;
  end;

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
    fsize: integer;
    fitems: PPointerArray;
    ftrasnlatedsprites: Ptranslationsprite_tArray;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    procedure NotifySize(const lastsprite: integer);
    property Size: integer read fSize;
    property Items: PPointerArray read fitems;
    property Trasnlatedsprites: Ptranslationsprite_tArray read ftrasnlatedsprites;
  end;


type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the names of the old free routines (issue #266): a
  ///   class of the implementation, so the uses of the interface and the order of initialization stay as they were
  /// </summary>
  TSpriteTextureRoutinesLocal = class sealed
  public
    class function W_TextureAsPatch(const tex: PTexture; const tag: integer; const user: pointer): pointer; static;
    class function W_CacheSpriteNumUntranslated(const lump: integer; const tag: integer): pointer; static;
  end;

//==============================================================================
//
// W_ConfigureSpriteTextures
//
//==============================================================================
procedure W_ConfigureSpriteTextures(const AFiles: IEngineTextureFiles);
begin
  sprite_texturefiles := AFiles;
end;

//==============================================================================
//
// TSpriteLumpCache.Create
//
//==============================================================================
constructor TSpriteLumpCache.Create;
begin
  fsize := 0;
  fitems := nil;
  ftrasnlatedsprites := nil;
  Inherited;
end;

//==============================================================================
//
// TSpriteLumpCache.Destroy
//
//==============================================================================
destructor TSpriteLumpCache.Destroy;
begin
  memfree(pointer(fitems), fsize * SizeOf(pointer));
  memfree(pointer(ftrasnlatedsprites), fsize * SizeOf(translationsprite_t));
  fsize := 0;
  Inherited;
end;

//==============================================================================
//
// TSpriteLumpCache.NotifySize
//
//==============================================================================
procedure TSpriteLumpCache.NotifySize(const lastsprite: integer);
begin
  if fsize <> 0 then
    I_Error('TSpriteLumpCache.NotifySize(): Internal Error - Can not notify sprite cache size twice!');

  fitems := mallocz(lastsprite * SizeOf(pointer));
  ftrasnlatedsprites := mallocz(lastsprite * SizeOf(translationsprite_t));
  fsize := lastsprite;
end;

var
  spritecache: TSpriteLumpCache;

//==============================================================================
//
// W_InitSprites
//
//==============================================================================
class procedure TSpriteTextureRoutines.W_InitSprites;
begin
  spritecache := TSpriteLumpCache.Create;
  spritecache.NotifySize(TWadRoutines.W_NumLumps);
end;

//==============================================================================
//
// W_ShutDownSprites
//
//==============================================================================
class procedure TSpriteTextureRoutines.W_ShutDownSprites;
begin
  spritecache.Free;
end;

var
  sprite_patchbuilder: IImagingColorPatchBuilder = nil;

//==============================================================================
//
// W_ConfigureSpritePatches
//
//==============================================================================
procedure W_ConfigureSpritePatches(const ABuilder: IImagingColorPatchBuilder);
begin
  sprite_patchbuilder := ABuilder;
end;

//==============================================================================
//
// W_TextureAsPatch
// The patch is written by IImagingColorPatchBuilder (Framework\Imaging): this
// function only gathers the colors of the texture and the default palette
//
//==============================================================================
class function TSpriteTextureRoutinesLocal.W_TextureAsPatch(const tex: PTexture; const tag: integer; const user: pointer): pointer;
var
  colors: TImagingPixels;
  palette: TImagingPixels;
  patch: TArray<Byte>;
  col: PLongWordArray;
  w, h: integer;
  x, y: integer;
begin
  if sprite_patchbuilder = nil then
    I_Error('W_TextureAsPatch(): the sprite patch builder is not configured');

  tex.SetDefaultAlphaChannel;

  w := tex.GetWidth;
  h := tex.GetHeight;
  SetLength(colors, w * h);
  col := malloc(h * SizeOf(LongWord));
  for x := 0 to w - 1 do
  begin
    tex.GetColumn32(x, h, col);
    for y := 0 to h - 1 do
      colors[y * w + x] := col[y];
  end;
  memfree(pointer(col), h * SizeOf(LongWord));

  SetLength(palette, IMAGING_PALETTE_SIZE);
  memcpy(@palette[0], default_palette, IMAGING_PALETTE_SIZE * SizeOf(LongWord));

  try
    patch := sprite_patchbuilder.Build(colors, w, h, tex.LeftOffset, tex.TopOffset, palette,
      IMAGING_SPRITE_POST_LENGTH);
  except
    on E: EImagingException do
    begin
      I_Warning('W_TextureAsPatch(): %s'#13#10, [E.Message]);
      result := nil;
      exit;
    end;
  end;

  result := Z_Malloc(Length(patch), tag, user);
  memcpy(result, @patch[0], Length(patch));
end;

//==============================================================================
//
// W_CacheSpriteNumUntranslated
//
//==============================================================================
class function TSpriteTextureRoutinesLocal.W_CacheSpriteNumUntranslated(const lump: integer; const tag: integer): pointer;
var
  ext: string;
  strm: TAttachableMemoryStream;
  buf: array[0..3] of byte;
  tex: PTexture;
  data: pointer;
  N: integer;
begin
  data := spritecache.Items[lump];
  if NativeInt(data) > 1 then
  begin
    result := data;
    Exit;
  end
  else
    result := TWadRoutines.W_CacheLumpNum(lump, tag);

  if NativeInt(data) = 1 then
    Exit;

  spritecache.Items[lump] := Pointer($1);

  strm := TAttachableMemoryStream.Create;
  strm.Attach(result, TWadRoutines.W_LumpLength(lump));

  ZeroMemory(@buf, SizeOf(buf));

  N := strm.Read(buf, 4);
  if N <> 4 then
  begin
    strm.Free;
    Exit;
  end;

  if (buf[1] = $50) and (buf[2] = $4E) and (buf[3] = $47) then // PNG
    ext := TEXTURE_PNG_SPRITE_EXTENSION
  else if (buf[0] = $42) and (buf[1] = $4D) then // BMP
    ext := '.BMP'
  else
  begin
    strm.Free;
    Exit;
  end;

  strm.Seek(0, sFromBeginning);

  if (sprite_texturefiles = nil) or not sprite_texturefiles.IsTextureExtension(ext) then
    I_Error('W_CacheSpriteNum(): Internal Error - texture manager is null');

  tex := new(PTexture, Create);
  if sprite_texturefiles.Decode(strm, ext, tex) then
    result := W_TextureAsPatch(tex, tag, @spritecache.Items[lump])
  else
    result := nil;
  Dispose(tex, Destroy);
  strm.Free;
end;

//==============================================================================
//
// W_CacheSpriteNum
//
//==============================================================================
class function TSpriteTextureRoutines.W_CacheSpriteNum(const lump: integer; const ftranslation: pointer; const tag: integer): pointer;
var
  i: integer;
  trn: Ptranslationsprite_t;
  patch, newpatch: Ppatch_t;
  freespot: integer;
  sz: integer;
  col: integer;
  column: Pcolumn_t;
  checkcols: TDNumberList;
  offs, count: integer;
  source: PByte;
  ftrans: PByteArray;
begin
  if ftranslation = nil then
  begin
    result := TSpriteTextureRoutinesLocal.W_CacheSpriteNumUntranslated(lump, tag);
    exit;
  end;

  trn := @spritecache.Trasnlatedsprites[lump];
  for i := 0 to trn.numsprites - 1 do
  begin
    if trn.sprites[i].translation = ftranslation then
    begin
      result := trn.sprites[i].data;
      exit;
    end;
  end;

  if trn.numsprites < MAXSPRITETRANSLATIONS then
  begin
    freespot := trn.numsprites;
    inc(trn.numsprites);
  end
  else
  begin
    freespot := -1;
    for i := 0 to MAXSPRITETRANSLATIONS - 1 do
      if trn.sprites[i].data = nil then
      begin
        freespot := i;
        break;
      end;

    if freespot < 0 then
    begin
      freespot := trn.overwrite;
      Inc(trn.overwrite);
      if trn.overwrite = MAXSPRITETRANSLATIONS then
        trn.overwrite := 0;
    end;
  end;

  patch := TSpriteTextureRoutinesLocal.W_CacheSpriteNumUntranslated(lump, tag);
  if patch = nil then
  begin
    result := nil;
    exit;
  end;

  if trn.sprites[freespot].data <> nil then
    Z_Free(trn.sprites[freespot].data);

  sz := Z_Size(patch);
  newpatch := Z_Malloc(sz, tag, @trn.sprites[freespot].data);
  memcpy(newpatch, patch, sz);

  ftrans := ftranslation;
  trn.sprites[freespot].translation := ftranslation;

  checkcols := TDNumberList.Create;

  for col := 0 to newpatch.width - 1 do
  begin
    offs := newpatch.columnofs[col];
    // JVAL: Avoid compressed columns
    if checkcols.IndexOf(offs) < 0 then
      checkcols.Add(offs)
    else
      Continue;

    column := Pcolumn_t(NativeInt(newpatch) + offs);

    // step through the posts in a column
    while column.topdelta <> $ff do
    begin
      source := PByte(NativeInt(column) + 3);
      count := column.length;

      while count > 0 do
      begin
        source^ := ftrans[source^];
        inc(source);
        dec(count);
      end;
      column := Pcolumn_t(NativeInt(column) + column.length + 4);
    end;

  end;

  checkcols.Free;

  result := newpatch;
end;

end.
