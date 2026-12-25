{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: the texture layers of a      }
{  LightWave surface                                                           }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_lwo.cpp   }
{  (lwGetTexture, lwGetTHeader, lwGetTMap, lwGetImageMap, lwGetProcedural,    }
{  lwGetGradient). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media    }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.TextureReader;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.Lwo.Channel.Types,
  DelphiDoom.Models.Static.Lwo.ChunkReader;

type
  /// <summary>
  ///   Reads a texture block (SURF.BLOK of an LWO2 file) from the cursor of the surface chunk. Like
  ///   the original it works on the cursor without a sub view: the end of each part is found from the
  ///   sizes it computes
  /// </summary>
  TLwoTextureReader = class
  strict private
    class procedure ReadHeader(const AReader: TLwoChunkReader; ASize: Integer; var ATexture: TLwoTexture); static;
    class procedure ReadMap(const AReader: TLwoChunkReader; ASize: Integer; var AMap: TLwoTMap); static;
    class procedure ReadImageMap(const AReader: TLwoChunkReader; ASize: Integer; var ATexture: TLwoTexture); static;
    class procedure ReadProcedural(const AReader: TLwoChunkReader; ASize: Integer;
      var ATexture: TLwoTexture); static;
    class procedure ReadGradient(const AReader: TLwoChunkReader; ASize: Integer; var ATexture: TLwoTexture); static;
    class procedure ReadGradientKeys(const AReader: TLwoChunkReader; ASize: Integer;
      var AGradient: TLwoGradient); static;
    class function ReadVector(const AReader: TLwoChunkReader): TLwoVParam; static;
    class function ReadEParam(const AReader: TLwoChunkReader): TLwoEParam; static;
  public
    /// <summary>
    ///   lwGetTexture: AKind is IMAP, PROC or GRAD, ABlockSize what is left of the block after the
    ///   four letters of the kind
    /// </summary>
    class function Read(const AReader: TLwoChunkReader; ABlockSize: Integer; AKind: Cardinal): TLwoTexture; static;
  end;

implementation

const
  ID_IMAP = $494D4150;
  ID_PROC = $50524F43;
  ID_GRAD = $47524144;
  ID_TMAP = $544D4150;
  ID_AXIS = $41584953;
  /// <summary>sizeof( lwGradKey ) of the 32 bit game: the two list pointers and five floats</summary>
  GRADIENT_KEY_STRUCT_SIZE = 28;

{ TLwoTextureReader }

class function TLwoTextureReader.ReadEParam(const AReader: TLwoChunkReader): TLwoEParam;
begin
  Result.Value := AReader.ReadF4;
  Result.Envelope := AReader.ReadIndex;
end;

class function TLwoTextureReader.ReadVector(const AReader: TLwoChunkReader): TLwoVParam;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 2 do
    Result.Value[LIndex] := AReader.ReadF4;
  Result.Envelope := AReader.ReadIndex;
end;

class procedure TLwoTextureReader.ReadHeader(const AReader: TLwoChunkReader; ASize: Integer;
  var ATexture: TLwoTexture);
var
  LStart: Integer;
  LSubChunk: TLwoSubChunk;
begin
  LStart := AReader.Position;
  ATexture.Ord := AReader.ReadName;
  repeat
    LSubChunk := AReader.OpenSubChunk;
    case LSubChunk.Id of
      $4348414E: // CHAN
        ATexture.Channel := AReader.ReadU4;
      $4F504143: // OPAC
        begin
          ATexture.OpacityType := AReader.ReadI2;
          ATexture.Opacity := ReadEParam(AReader);
        end;
      $454E4142: // ENAB
        ATexture.Enabled := AReader.ReadI2;
      $4E454741: // NEGA
        ATexture.Negative := AReader.ReadI2;
      ID_AXIS:
        ATexture.Axis := AReader.ReadI2;
    end;
    AReader.CloseSubChunk(LSubChunk);
  until ASize <= AReader.Position - LStart;
end;

class procedure TLwoTextureReader.ReadMap(const AReader: TLwoChunkReader; ASize: Integer; var AMap: TLwoTMap);
var
  LStart: Integer;
  LSubChunk: TLwoSubChunk;
begin
  LStart := AReader.Position;
  repeat
    LSubChunk := AReader.OpenSubChunk;
    case LSubChunk.Id of
      $53495A45: // SIZE
        AMap.Size := ReadVector(AReader);
      $434E5452: // CNTR
        AMap.Center := ReadVector(AReader);
      $524F5441: // ROTA
        AMap.Rotate := ReadVector(AReader);
      $46414C4C: // FALL
        begin
          AMap.FallType := AReader.ReadU2;
          AMap.Falloff := ReadVector(AReader);
        end;
      $4F524546: // OREF
        AMap.RefObject := AReader.ReadName;
      $43535953: // CSYS
        AMap.CoordSys := AReader.ReadU2;
    end;
    AReader.CloseSubChunk(LSubChunk);
  until ASize <= AReader.Position - LStart;
end;

class procedure TLwoTextureReader.ReadImageMap(const AReader: TLwoChunkReader; ASize: Integer;
  var ATexture: TLwoTexture);
var
  LStart: Integer;
  LSubChunk: TLwoSubChunk;
begin
  LStart := AReader.Position;
  repeat
    LSubChunk := AReader.OpenSubChunk;
    case LSubChunk.Id of
      ID_TMAP:
        ReadMap(AReader, LSubChunk.Size, ATexture.Map);
      $50524F4A: // PROJ
        ATexture.ImageMap.Projection := AReader.ReadU2;
      $564D4150: // VMAP
        ATexture.ImageMap.VMapName := AReader.ReadName;
      ID_AXIS:
        ATexture.ImageMap.Axis := AReader.ReadU2;
      $494D4147: // IMAG
        ATexture.ImageMap.Clip := AReader.ReadIndex;
      $57524150: // WRAP
        begin
          ATexture.ImageMap.WrapWidthType := AReader.ReadU2;
          ATexture.ImageMap.WrapHeightType := AReader.ReadU2;
        end;
      $57525057: // WRPW
        ATexture.ImageMap.WrapWidth := ReadEParam(AReader);
      $57525048: // WRPH
        ATexture.ImageMap.WrapHeight := ReadEParam(AReader);
      $41415354: // AAST
        begin
          ATexture.ImageMap.AntialiasFlags := AReader.ReadU2;
          ATexture.ImageMap.AntialiasStrength := AReader.ReadF4;
        end;
      $50495842: // PIXB
        ATexture.ImageMap.PixelBlend := AReader.ReadU2;
      $5354434B: // STCK
        ATexture.ImageMap.Stack := ReadEParam(AReader);
      $54414D50: // TAMP
        ATexture.ImageMap.Amplitude := ReadEParam(AReader);
    end;
    AReader.CloseSubChunk(LSubChunk);
  until ASize <= AReader.Position - LStart;
end;

class procedure TLwoTextureReader.ReadProcedural(const AReader: TLwoChunkReader; ASize: Integer;
  var ATexture: TLwoTexture);
var
  LStart: Integer;
  LSubChunk: TLwoSubChunk;
begin
  LStart := AReader.Position;
  repeat
    LSubChunk := AReader.OpenSubChunk;
    case LSubChunk.Id of
      ID_TMAP:
        ReadMap(AReader, LSubChunk.Size, ATexture.Map);
      ID_AXIS:
        ATexture.Procedural.Axis := AReader.ReadU2;
      $56414C55: // VALU
        begin
          ATexture.Procedural.Value[0] := AReader.ReadF4;
          if LSubChunk.Size >= 8 then
            ATexture.Procedural.Value[1] := AReader.ReadF4;
          if LSubChunk.Size >= 12 then
            ATexture.Procedural.Value[2] := AReader.ReadF4;
        end;
      $46554E43: // FUNC
        begin
          ATexture.Procedural.Name := AReader.ReadName;
          ATexture.Procedural.Data := AReader.ReadRest(LSubChunk);
        end;
    end;
    AReader.CloseSubChunk(LSubChunk);
  until ASize <= AReader.Position - LStart;
end;

class procedure TLwoTextureReader.ReadGradientKeys(const AReader: TLwoChunkReader; ASize: Integer;
  var AGradient: TLwoGradient);
var
  LIndex, LComponent: Integer;
begin
  // the original divides by the size of its struct, not by the 20 bytes of a key in the file: conserved
  SetLength(AGradient.Keys, ASize div GRADIENT_KEY_STRUCT_SIZE);
  for LIndex := 0 to High(AGradient.Keys) do
  begin
    AGradient.Keys[LIndex].Value := AReader.ReadF4;
    for LComponent := 0 to 3 do
      AGradient.Keys[LIndex].Rgba[LComponent] := AReader.ReadF4;
  end;
end;

class procedure TLwoTextureReader.ReadGradient(const AReader: TLwoChunkReader; ASize: Integer;
  var ATexture: TLwoTexture);
var
  LStart, LIndex: Integer;
  LSubChunk: TLwoSubChunk;
begin
  LStart := AReader.Position;
  repeat
    LSubChunk := AReader.OpenSubChunk;
    case LSubChunk.Id of
      ID_TMAP:
        ReadMap(AReader, LSubChunk.Size, ATexture.Map);
      $504E414D: // PNAM
        ATexture.Gradient.ParamName := AReader.ReadName;
      $494E414D: // INAM
        ATexture.Gradient.ItemName := AReader.ReadName;
      $47525354: // GRST
        ATexture.Gradient.Start := AReader.ReadF4;
      $4752454E: // GREN
        ATexture.Gradient.Stop := AReader.ReadF4;
      $47525054: // GRPT
        ATexture.Gradient.RepeatMode := AReader.ReadU2;
      $464B4559: // FKEY
        ReadGradientKeys(AReader, LSubChunk.Size, ATexture.Gradient);
      $494B4559: // IKEY
        begin
          SetLength(ATexture.Gradient.Interpolation, LSubChunk.Size div 2);
          for LIndex := 0 to High(ATexture.Gradient.Interpolation) do
            ATexture.Gradient.Interpolation[LIndex] := AReader.ReadI2;
        end;
    end;
    AReader.CloseSubChunk(LSubChunk);
  until ASize <= AReader.Position - LStart;
end;

class function TLwoTextureReader.Read(const AReader: TLwoChunkReader; ABlockSize: Integer;
  AKind: Cardinal): TLwoTexture;
var
  LHeaderSize, LRest: Integer;
begin
  Result := System.Default(TLwoTexture);
  Result.Kind := AKind;
  Result.Map.Size.Value[0] := 1.0;
  Result.Map.Size.Value[1] := 1.0;
  Result.Map.Size.Value[2] := 1.0;
  Result.Opacity.Value := 1.0;
  Result.Enabled := 1;
  LHeaderSize := AReader.ReadU2;
  ReadHeader(AReader, LHeaderSize, Result);
  // four bytes less than what is really left, as the original computes it
  LRest := ABlockSize - LHeaderSize - 6;
  case AKind of
    ID_IMAP:
      ReadImageMap(AReader, LRest, Result);
    ID_PROC:
      ReadProcedural(AReader, LRest, Result);
    ID_GRAD:
      ReadGradient(AReader, LRest, Result);
  end;
end;

end.
