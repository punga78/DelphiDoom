{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a level of a mega texture                      }
{                                                                              }
{  Port of idTextureLevel (UpdateForCenter, UpdateTile, Invalidate) of         }
{  renderer\MegaTexture.cpp of the Doom 3 GPL Source Code. Copyright (C)       }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,   }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and trademarks, }
{  no use of the licensors' names for publicity, warranty disclaimer). The     }
{  repository as a whole is GPL v2 or later.                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureLevel;

{$I DelphiDoom.D3Backend.inc}

// The integer arithmetic of the tiles wraps as the int of the original (a corner of a center out of range)
{$Q-}
{$R-}

interface

uses
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTextureFile.Intf,
  DelphiDoom.D3Backend.MegaTextureGl.Intf,
  DelphiDoom.D3Backend.MegaTextureSettings.Intf;

type
  /// <summary>
  ///   idTextureLevel: the image of one level of a mega texture, a window of TILE_PER_LEVEL x TILE_PER_LEVEL tiles of
  ///   the level around the view, kept in the slots of the image as a torus (a global tile always goes to the slot of
  ///   its coordinates modulo TILE_PER_LEVEL). The original keeps a pointer to its idMegaTexture to reach the file:
  ///   here the file is given
  /// </summary>
  TD3MegaTextureLevel = class
  strict private
    FFile: ID3MegaTextureFile;
    FGl: ID3MegaTextureGl;
    FSettings: ID3MegaTextureSettings;
    FTileOffset: Integer;
    FTilesWide: Integer;
    FTilesHigh: Integer;
    FImage: ID3BackendImage;
    FTileMap: array[0..D3_MEGA_TILE_PER_LEVEL - 1, 0..D3_MEGA_TILE_PER_LEVEL - 1] of TD3MegaTextureTile;
    FParms: TD3MegaTextureParms;
    class function TruncToInteger(const AValue: Double): Integer; static;
    procedure MipMapInPlace(var AData: array of Byte; const ASize: Integer);
  public
    /// <summary>
    ///   The level of ATilesWide x ATilesHigh tiles from the slot ATileOffset of AFile, as InitFromMegaFile makes it:
    ///   everything masked (parms -1, 0, 0, tilesWide / TILE_PER_LEVEL), no tile loaded. EArgumentNilException if a
    ///   dependency is nil
    /// </summary>
    constructor Create(const AFile: ID3MegaTextureFile; const AGl: ID3MegaTextureGl;
      const ASettings: ID3MegaTextureSettings; const ATileOffset, ATilesWide, ATilesHigh: Integer);
    /// <summary>
    ///   idTextureLevel::UpdateForCenter: the window of tiles around ACenter (0.0 to 1.0 on the whole texture), the
    ///   parameters of the mask, the image bound on the current unit and the tiles that changed uploaded
    /// </summary>
    procedure UpdateForCenter(const ACenterS, ACenterT: Single);
    /// <summary>
    ///   idTextureLevel::UpdateTile: the global tile in its slot, read from the file (zeros off the map, 128 where the
    ///   file is short) and uploaded with its mip maps, if the slot has another tile. ED3BackendException if the slot
    ///   is not the one of the global tile
    /// </summary>
    procedure UpdateTile(const ALocalX, ALocalY, AGlobalX, AGlobalY: Integer);
    /// <summary>idTextureLevel::Invalidate: every tile is loaded again at the next update</summary>
    procedure Invalidate;
    /// <summary>The global tile in a slot (D3_MEGA_INVALID_TILE after Invalidate)</summary>
    function Tile(const ALocalX, ALocalY: Integer): TD3MegaTextureTile;
    /// <summary>The members of the level</summary>
    function Info: TD3MegaTextureLevelInfo;
    /// <summary>image: the image of the level (ImageFromFunction of the mega texture)</summary>
    property Image: ID3BackendImage read FImage write FImage;
    /// <summary>parms: what the vertex program receives for the level</summary>
    property Parms: TD3MegaTextureParms read FParms;
  end;

implementation

uses
  System.SysUtils,
  System.Math,
  DelphiDoom.D3Backend.Types;

const
  // the literal 0.5 of UpdateForCenter is a double
  HALF: Double = 0.5;
  // the side of the coloured block of r_showMegaTextureLabels
  LABEL_SIDE = 8;

resourcestring
  SMegaLevelFileNil = 'A level of a mega texture needs its file';
  SMegaLevelGlNil = 'A level of a mega texture needs the GL calls';
  SMegaLevelSettingsNil = 'A level of a mega texture needs the cvars';
  // the text of common->Error in MegaTexture.cpp
  SMegaLevelBadMod = 'idTextureLevel::UpdateTile: bad coordinate mod';

{ TD3MegaTextureLevel }

constructor TD3MegaTextureLevel.Create(const AFile: ID3MegaTextureFile; const AGl: ID3MegaTextureGl;
  const ASettings: ID3MegaTextureSettings; const ATileOffset, ATilesWide, ATilesHigh: Integer);
begin
  inherited Create;
  if not Assigned(AFile) then
    raise EArgumentNilException.Create(SMegaLevelFileNil);
  if not Assigned(AGl) then
    raise EArgumentNilException.Create(SMegaLevelGlNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SMegaLevelSettingsNil);
  FFile := AFile;
  FGl := AGl;
  FSettings := ASettings;
  FTileOffset := ATileOffset;
  FTilesWide := ATilesWide;
  FTilesHigh := ATilesHigh;
  // initially mask everything
  FParms[0] := -1;
  FParms[1] := 0;
  FParms[2] := 0;
  FParms[3] := Single(ATilesWide) / D3_MEGA_TILE_PER_LEVEL;
  Invalidate;
end;

class function TD3MegaTextureLevel.TruncToInteger(const AValue: Double): Integer;
begin
  // (int) of the original: toward zero; a value without an int (a NaN of a degenerate mapping, a huge center) is
  // the "integer indefinite" of the x87 and of SSE, where Trunc would raise
  if IsNan(AValue) or (AValue >= 2147483648.0) or (AValue <= -2147483649.0) then
    Exit(Low(Integer));
  Result := Trunc(AValue);
end;

procedure TD3MegaTextureLevel.UpdateForCenter(const ACenterS, ACenterT: Single);
var
  LCenter: array[0..1] of Single;
  LGlobalTileCorner: array[0..1] of Integer;
  LLocalTileOffset: array[0..1] of Integer;
  LGlobal: Single;
  LIndex, LX, LY: Integer;
  LGlobalTileX, LGlobalTileY: Integer;
begin
  LCenter[0] := ACenterS;
  LCenter[1] := ACenterT;
  if (FTilesWide <= D3_MEGA_TILE_PER_LEVEL) and (FTilesHigh <= D3_MEGA_TILE_PER_LEVEL) then
  begin
    LGlobalTileCorner[0] := 0;
    LGlobalTileCorner[1] := 0;
    LLocalTileOffset[0] := 0;
    LLocalTileOffset[1] := 0;
    // orient the mask so that it doesn't mask anything at all
    FParms[0] := 0.25;
    FParms[1] := 0.25;
    FParms[3] := 0.25;
  end
  else
    for LIndex := 0 to 1 do
    begin
      // this value will be outside the 0.0 to 1.0 range unless
      // we are in the corner of the megaTexture
      LGlobal := (Double(LCenter[LIndex]) * FParms[3] - HALF) * D3_MEGA_TILE_PER_LEVEL;

      LGlobalTileCorner[LIndex] := TruncToInteger(Double(LGlobal) + HALF);

      LLocalTileOffset[LIndex] := LGlobalTileCorner[LIndex] and (D3_MEGA_TILE_PER_LEVEL - 1);

      // scaling for the mask texture to only allow the proper window
      // of tiles to show through
      FParms[LIndex] := Single(-LGlobalTileCorner[LIndex]) / D3_MEGA_TILE_PER_LEVEL;
    end;

  FImage.Bind;

  for LX := 0 to D3_MEGA_TILE_PER_LEVEL - 1 do
    for LY := 0 to D3_MEGA_TILE_PER_LEVEL - 1 do
    begin
      LGlobalTileX := LGlobalTileCorner[0] + ((LX - LLocalTileOffset[0]) and (D3_MEGA_TILE_PER_LEVEL - 1));
      LGlobalTileY := LGlobalTileCorner[1] + ((LY - LLocalTileOffset[1]) and (D3_MEGA_TILE_PER_LEVEL - 1));

      UpdateTile(LX, LY, LGlobalTileX, LGlobalTileY);
    end;
end;

procedure TD3MegaTextureLevel.MipMapInPlace(var AData: array of Byte; const ASize: Integer);
var
  LX, LY, LChannel: Integer;
  LIn, LIn2, LOut: Integer;
begin
  // ASize is the new side: every pixel is the mean of a 2 x 2 block of the side before, written at the start of the
  // buffer in the order of the original
  for LY := 0 to ASize - 1 do
  begin
    LIn := LY * ASize * 16;
    LIn2 := LIn + ASize * 8;
    LOut := LY * ASize * 4;
    for LX := 0 to ASize - 1 do
      for LChannel := 0 to 3 do
        AData[LOut + LX * 4 + LChannel] := (AData[LIn + LX * 8 + LChannel] + AData[LIn + LX * 8 + 4 + LChannel] +
          AData[LIn2 + LX * 8 + LChannel] + AData[LIn2 + LX * 8 + 4 + LChannel]) shr 2;
  end;
end;

procedure TD3MegaTextureLevel.UpdateTile(const ALocalX, ALocalY, AGlobalX, AGlobalY: Integer);
var
  LData: array[0..D3_MEGA_TILE_BYTES - 1] of Byte;
  LTileNum: Integer;
  LColor: TD3MegaTextureColor;
  LX, LY: Integer;
  LLevel, LSize: Integer;
begin
  if (FTileMap[ALocalX, ALocalY].X = AGlobalX) and (FTileMap[ALocalX, ALocalY].Y = AGlobalY) then
    Exit;
  if ((AGlobalX and (D3_MEGA_TILE_PER_LEVEL - 1)) <> ALocalX) or
    ((AGlobalY and (D3_MEGA_TILE_PER_LEVEL - 1)) <> ALocalY) then
    raise ED3BackendException.Create(SMegaLevelBadMod);

  FTileMap[ALocalX, ALocalY].X := AGlobalX;
  FTileMap[ALocalX, ALocalY].Y := AGlobalY;

  if (AGlobalX >= FTilesWide) or (AGlobalX < 0) or (AGlobalY >= FTilesHigh) or (AGlobalY < 0) then
    // off the map
    FillChar(LData, SizeOf(LData), 0)
  else
  begin
    // extract the data from the full image (FIXME: background load from disk). The stride is TILE_SIZE whatever the
    // tileSize of the header; the position is 64 bit where the int of the original overflows from 32768 tiles
    LTileNum := FTileOffset + AGlobalY * FTilesWide + AGlobalX;
    FillChar(LData, SizeOf(LData), 128);
    FFile.ReadAt(Int64(LTileNum) * D3_MEGA_TILE_BYTES, LData, D3_MEGA_TILE_BYTES);
  end;

  if FSettings.ShowMegaTextureLabels then
  begin
    // put a color marker in it
    LColor[0] := 255 * ALocalX div D3_MEGA_TILE_PER_LEVEL;
    LColor[1] := 255 * ALocalY div D3_MEGA_TILE_PER_LEVEL;
    LColor[2] := 0;
    LColor[3] := 0;
    for LX := 0 to LABEL_SIDE - 1 do
      for LY := 0 to LABEL_SIDE - 1 do
        Move(LColor, LData[((LY + D3_MEGA_TILE_SIZE div 2 - 4) * D3_MEGA_TILE_SIZE + LX + D3_MEGA_TILE_SIZE div 2 - 4) *
          4], SizeOf(LColor));
  end;

  // upload all the mip-map levels
  LLevel := 0;
  LSize := D3_MEGA_TILE_SIZE;
  while True do
  begin
    FGl.TexSubImage2D(LLevel, ALocalX * LSize, ALocalY * LSize, LSize, @LData[0]);
    LSize := LSize shr 1;
    Inc(LLevel);

    if LSize = 0 then
      Break;

    // mip-map in place
    MipMapInPlace(LData, LSize);
  end;
end;

procedure TD3MegaTextureLevel.Invalidate;
var
  LX, LY: Integer;
begin
  for LX := 0 to D3_MEGA_TILE_PER_LEVEL - 1 do
    for LY := 0 to D3_MEGA_TILE_PER_LEVEL - 1 do
    begin
      FTileMap[LX, LY].X := D3_MEGA_INVALID_TILE;
      FTileMap[LX, LY].Y := D3_MEGA_INVALID_TILE;
    end;
end;

function TD3MegaTextureLevel.Tile(const ALocalX, ALocalY: Integer): TD3MegaTextureTile;
begin
  Result := FTileMap[ALocalX, ALocalY];
end;

function TD3MegaTextureLevel.Info: TD3MegaTextureLevelInfo;
begin
  Result.TileOffset := FTileOffset;
  Result.TilesWide := FTilesWide;
  Result.TilesHigh := FTilesHigh;
  Result.Parms := FParms;
end;

end.
