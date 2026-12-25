{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: a surface of an LWO2 file    }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_lwo.cpp   }
{  (lwGetSurface, add_texture). Copyright (C) 1999-2011 id Software LLC, a     }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.SurfaceReader;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.Lwo.Types,
  DelphiDoom.Models.Static.Lwo.Channel.Types,
  DelphiDoom.Models.Static.Lwo.ChunkReader;

type
  /// <summary>Reads a SURF chunk of an LWO2 file (lwGetSurface) with all its channels</summary>
  TLwoSurfaceReader = class
  strict private
    class procedure ReadSubChunk(const AReader: TLwoChunkReader; const ASubChunk: TLwoSubChunk;
      var ASurface: TLwoSurface); static;
    class procedure ReadBlock(const AReader: TLwoChunkReader; const ASubChunk: TLwoSubChunk;
      var ASurface: TLwoSurface); static;
    class procedure AddTexture(var ASurface: TLwoSurface; const ATexture: TLwoTexture); static;
    class procedure InsertTexture(var AList: TArray<TLwoTexture>; const ATexture: TLwoTexture); static;
    class procedure InsertShader(var AList: TArray<TLwoPlugin>; const AShader: TLwoPlugin); static;
    class procedure ReadParam(const AReader: TLwoChunkReader; var AParam: TLwoTParam); static;
    class function ReadEParam(const AReader: TLwoChunkReader): TLwoEParam; static;
  public
    /// <summary>Raises EStaticModelException if the chunk is not valid</summary>
    class function Read(const AChunk: TBytes; AOffset: Integer): TLwoSurface; static;
  end;

implementation

uses
  DelphiDoom.Models.Static.Lwo.TextureReader,
  DelphiDoom.Models.Static.Lwo.ShaderReader;

{ TLwoSurfaceReader }

class function TLwoSurfaceReader.ReadEParam(const AReader: TLwoChunkReader): TLwoEParam;
begin
  Result.Value := AReader.ReadF4;
  Result.Envelope := AReader.ReadIndex;
end;

class procedure TLwoSurfaceReader.ReadParam(const AReader: TLwoChunkReader; var AParam: TLwoTParam);
begin
  AParam.Value := AReader.ReadF4;
  AParam.Envelope := AReader.ReadIndex;
end;

/// <summary>lwListInsert with compare_textures: before the first layer with a greater ordinal string</summary>
class procedure TLwoSurfaceReader.InsertTexture(var AList: TArray<TLwoTexture>; const ATexture: TLwoTexture);
var
  LPosition, LIndex: Integer;
begin
  LPosition := 0;
  while (LPosition < Length(AList)) and not (AList[LPosition].Ord > ATexture.Ord) do
    Inc(LPosition);
  SetLength(AList, Length(AList) + 1);
  for LIndex := High(AList) downto LPosition + 1 do
    AList[LIndex] := AList[LIndex - 1];
  AList[LPosition] := ATexture;
end;

class procedure TLwoSurfaceReader.InsertShader(var AList: TArray<TLwoPlugin>; const AShader: TLwoPlugin);
var
  LPosition, LIndex: Integer;
begin
  LPosition := 0;
  while (LPosition < Length(AList)) and not (AList[LPosition].Ord > AShader.Ord) do
    Inc(LPosition);
  SetLength(AList, Length(AList) + 1);
  for LIndex := High(AList) downto LPosition + 1 do
    AList[LIndex] := AList[LIndex - 1];
  AList[LPosition] := AShader;
end;

/// <summary>add_texture: a layer of a channel that does not exist is dropped</summary>
class procedure TLwoSurfaceReader.AddTexture(var ASurface: TLwoSurface; const ATexture: TLwoTexture);
begin
  case ATexture.Channel of
    $434F4C52: // COLR
      InsertTexture(ASurface.Channels.ColorTextures, ATexture);
    $4C554D49: // LUMI
      InsertTexture(ASurface.Channels.Luminosity.Textures, ATexture);
    $44494646: // DIFF
      InsertTexture(ASurface.Channels.Diffuse.Textures, ATexture);
    $53504543: // SPEC
      InsertTexture(ASurface.Channels.Specularity.Textures, ATexture);
    $474C4F53: // GLOS
      InsertTexture(ASurface.Channels.Glossiness.Textures, ATexture);
    $5245464C: // REFL
      InsertTexture(ASurface.Channels.Reflection.Value.Textures, ATexture);
    $5452414E: // TRAN
      InsertTexture(ASurface.Channels.Transparency.Value.Textures, ATexture);
    $52494E44: // RIND
      InsertTexture(ASurface.Channels.Eta.Textures, ATexture);
    $54524E4C: // TRNL
      InsertTexture(ASurface.Channels.Translucency.Textures, ATexture);
    $42554D50: // BUMP
      InsertTexture(ASurface.Channels.Bump.Textures, ATexture);
  end;
end;

class procedure TLwoSurfaceReader.ReadBlock(const AReader: TLwoChunkReader; const ASubChunk: TLwoSubChunk;
  var ASurface: TLwoSurface);
var
  LType: Cardinal;
begin
  LType := AReader.ReadU4;
  case LType of
    $494D4150, $50524F43, $47524144: // IMAP, PROC, GRAD
      AddTexture(ASurface, TLwoTextureReader.Read(AReader, ASubChunk.Size - 4, LType));
    $53484452: // SHDR
      InsertShader(ASurface.Channels.Shaders, TLwoShaderReader.Read(AReader, ASubChunk.Size - 4));
  end;
end;

class procedure TLwoSurfaceReader.ReadSubChunk(const AReader: TLwoChunkReader; const ASubChunk: TLwoSubChunk;
  var ASurface: TLwoSurface);
begin
  case ASubChunk.Id of
    $434F4C52: // COLR
      begin
        ASurface.Red := AReader.ReadF4;
        ASurface.Green := AReader.ReadF4;
        ASurface.Blue := AReader.ReadF4;
        ASurface.Channels.ColorEnvelope := AReader.ReadIndex;
      end;
    $4C554D49: // LUMI
      ReadParam(AReader, ASurface.Channels.Luminosity);
    $44494646: // DIFF
      ReadParam(AReader, ASurface.Channels.Diffuse);
    $53504543: // SPEC
      ReadParam(AReader, ASurface.Channels.Specularity);
    $474C4F53: // GLOS
      ReadParam(AReader, ASurface.Channels.Glossiness);
    $5245464C: // REFL
      ReadParam(AReader, ASurface.Channels.Reflection.Value);
    $52464F50: // RFOP
      ASurface.Channels.Reflection.Options := AReader.ReadU2;
    $52494D47: // RIMG
      ASurface.Channels.Reflection.Clip := AReader.ReadIndex;
    $5253414E: // RSAN
      ASurface.Channels.Reflection.SeamAngle := AReader.ReadF4;
    $5452414E: // TRAN
      ReadParam(AReader, ASurface.Channels.Transparency.Value);
    $54524F50: // TROP
      ASurface.Channels.Transparency.Options := AReader.ReadU2;
    $54494D47: // TIMG
      ASurface.Channels.Transparency.Clip := AReader.ReadIndex;
    $52494E44: // RIND
      ReadParam(AReader, ASurface.Channels.Eta);
    $54524E4C: // TRNL
      ReadParam(AReader, ASurface.Channels.Translucency);
    $42554D50: // BUMP
      ReadParam(AReader, ASurface.Channels.Bump);
    $534D414E: // SMAN
      ASurface.Smooth := AReader.ReadF4;
    $53494445: // SIDE
      ASurface.Channels.SideFlags := AReader.ReadU2;
    $434C5248: // CLRH
      ASurface.Channels.ColorHilite := ReadEParam(AReader);
    $434C5246: // CLRF
      ASurface.Channels.ColorFilter := ReadEParam(AReader);
    $41445452: // ADTR
      ASurface.Channels.AdditiveTransparency := ReadEParam(AReader);
    $53485250: // SHRP
      ASurface.Channels.DiffuseSharpness := ReadEParam(AReader);
    $4756414C: // GVAL
      ASurface.Channels.Glow := ReadEParam(AReader);
    $4C494E45: // LINE
      begin
        ASurface.Channels.Line.Enabled := 1;
        if ASubChunk.Size >= 2 then
          ASurface.Channels.Line.Flags := AReader.ReadU2;
        if ASubChunk.Size >= 6 then
          ASurface.Channels.Line.Size.Value := AReader.ReadF4;
        if ASubChunk.Size >= 8 then
          ASurface.Channels.Line.Size.Envelope := AReader.ReadIndex;
      end;
    $414C5048: // ALPH
      begin
        ASurface.Channels.AlphaMode := AReader.ReadU2;
        ASurface.Channels.Alpha := AReader.ReadF4;
      end;
    $4156414C: // AVAL
      ASurface.Channels.Alpha := AReader.ReadF4;
    $424C4F4B: // BLOK
      ReadBlock(AReader, ASubChunk, ASurface);
  end;
end;

class function TLwoSurfaceReader.Read(const AChunk: TBytes; AOffset: Integer): TLwoSurface;
var
  LReader: TLwoChunkReader;
  LSubChunk: TLwoSubChunk;
begin
  Result := TLwoSurface.Default;
  LReader := TLwoChunkReader.Create(AChunk, 'SURF', AOffset);
  try
    Result.Name := LReader.ReadName;
    Result.Channels.SourceName := LReader.ReadName;
    while LReader.Position < Length(AChunk) do
    begin
      LSubChunk := LReader.OpenSubChunk;
      ReadSubChunk(LReader, LSubChunk, Result);
      LReader.CloseSubChunk(LSubChunk);
    end;
  finally
    LReader.Free;
  end;
end;

end.
