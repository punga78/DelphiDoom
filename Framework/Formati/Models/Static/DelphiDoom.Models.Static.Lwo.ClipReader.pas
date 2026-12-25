{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: the image clips of a         }
{  LightWave object                                                            }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_lwo.cpp   }
{  (lwGetClip). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.ClipReader;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.Lwo.Channel.Types,
  DelphiDoom.Models.Static.Lwo.ChunkReader;

type
  /// <summary>Reads a CLIP chunk of an LWO2 file (lwGetClip)</summary>
  TLwoClipReader = class
  strict private
    class procedure ReadSource(const AReader: TLwoChunkReader; const ASource: TLwoSubChunk;
      var AClip: TLwoClip); static;
    class procedure ReadAttribute(const AReader: TLwoChunkReader; const ASubChunk: TLwoSubChunk;
      var AClip: TLwoClip); static;
    class function ReadEParam(const AReader: TLwoChunkReader): TLwoEParam; static;
  public
    /// <summary>Raises EStaticModelException if the chunk is not valid</summary>
    class function Read(const AChunk: TBytes; AOffset: Integer): TLwoClip; static;
  end;

implementation

{ TLwoClipReader }

class function TLwoClipReader.ReadEParam(const AReader: TLwoChunkReader): TLwoEParam;
begin
  Result.Value := AReader.ReadF4;
  Result.Envelope := AReader.ReadIndex;
end;

class procedure TLwoClipReader.ReadSource(const AReader: TLwoChunkReader; const ASource: TLwoSubChunk;
  var AClip: TLwoClip);
begin
  case AClip.Kind of
    $5354494C: // STIL
      AClip.Name := AReader.ReadName;
    $49534551: // ISEQ
      begin
        AClip.Digits := AReader.ReadU1;
        AClip.Flags := AReader.ReadU1;
        AClip.Offset := AReader.ReadI2;
        AClip.Start := AReader.ReadI2;
        AClip.Stop := AReader.ReadI2;
        AClip.Name := AReader.ReadName;
        AClip.Suffix := AReader.ReadName;
      end;
    $414E494D: // ANIM
      begin
        AClip.Name := AReader.ReadName;
        AClip.Server := AReader.ReadName;
        AClip.Data := AReader.ReadRest(ASource);
      end;
    $58524546: // XREF
      begin
        AClip.CrossIndex := AReader.ReadI4;
        AClip.Name := AReader.ReadName;
      end;
    $53544343: // STCC
      begin
        AClip.Low := AReader.ReadI2;
        AClip.High := AReader.ReadI2;
        AClip.Name := AReader.ReadName;
      end;
  end;
end;

class procedure TLwoClipReader.ReadAttribute(const AReader: TLwoChunkReader; const ASubChunk: TLwoSubChunk;
  var AClip: TLwoClip);
var
  LFilter: TLwoPlugin;
begin
  case ASubChunk.Id of
    $54494D45: // TIME
      begin
        AClip.StartTime := AReader.ReadF4;
        AClip.Duration := AReader.ReadF4;
        AClip.FrameRate := AReader.ReadF4;
      end;
    $434F4E54: // CONT
      AClip.Contrast := ReadEParam(AReader);
    $42524954: // BRIT
      AClip.Brightness := ReadEParam(AReader);
    $53415452: // SATR
      AClip.Saturation := ReadEParam(AReader);
    $48554520: // HUE
      AClip.Hue := ReadEParam(AReader);
    $47414D4D: // GAMM
      AClip.Gamma := ReadEParam(AReader);
    $4E454741: // NEGA
      AClip.Negative := AReader.ReadU2;
    $49464C54, $50464C54: // IFLT, PFLT
      begin
        LFilter := System.Default(TLwoPlugin);
        LFilter.Name := AReader.ReadName;
        LFilter.Flags := AReader.ReadU2;
        LFilter.Data := AReader.ReadRest(ASubChunk);
        if ASubChunk.Id = $49464C54 then
          AClip.ImageFilters := AClip.ImageFilters + [LFilter]
        else
          AClip.PixelFilters := AClip.PixelFilters + [LFilter];
      end;
  end;
end;

class function TLwoClipReader.Read(const AChunk: TBytes; AOffset: Integer): TLwoClip;
var
  LReader: TLwoChunkReader;
  LSubChunk: TLwoSubChunk;
begin
  Result := System.Default(TLwoClip);
  Result.Contrast.Value := 1.0;
  Result.Brightness.Value := 1.0;
  Result.Saturation.Value := 1.0;
  Result.Gamma.Value := 1.0;
  LReader := TLwoChunkReader.Create(AChunk, 'CLIP', AOffset);
  try
    Result.Index := LReader.ReadI4;
    // the first sub chunk is the source of the image; its id is the kind of the clip
    LSubChunk := LReader.OpenSubChunk;
    Result.Kind := LSubChunk.Id;
    ReadSource(LReader, LSubChunk, Result);
    LReader.CloseSubChunk(LSubChunk);
    while LReader.Position < Length(AChunk) do
    begin
      LSubChunk := LReader.OpenSubChunk;
      ReadAttribute(LReader, LSubChunk, Result);
      LReader.CloseSubChunk(LSubChunk);
    end;
  finally
    LReader.Free;
  end;
end;

end.
