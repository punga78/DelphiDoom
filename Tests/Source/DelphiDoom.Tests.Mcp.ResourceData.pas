{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - file di prova delle risorse in memoria    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.ResourceData;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   PNG, WAV, MIDI and MUS files made in memory for the tests of the resource tools: no file of
  ///   a game is used
  /// </summary>
  TMcpTestResources = class sealed
  public
    /// <summary>FNV-1a of the bytes</summary>
    class function Fnv1a(const ABytes: TBytes): Cardinal; static;
    /// <summary>The palette of Doom as the server has it (768 bytes R, G, B)</summary>
    class function DoomPalette: TBytes; static;
    /// <summary>A PNG (RGBA) of AWidth x AHeight pixels given as B, G, R, A</summary>
    class function PngFromBgra(const APixels: TBytes; AWidth, AHeight: Integer): TBytes; static;
    /// <summary>A palette PNG of indices with the 256 colors of APalette</summary>
    class function PngFromIndices(const AIndices: TBytes; AWidth, AHeight: Integer;
      const APalette: TBytes): TBytes; static;
    /// <summary>The pixels (B, G, R, A) of a PNG</summary>
    class function DecodePng(const APng: TBytes; out AWidth, AHeight: Integer): TBytes; static;
    /// <summary>APng with a grAb chunk (the offsets of ZDoom) after the header</summary>
    class function AddGrab(const APng: TBytes; ALeft, ATop: Integer): TBytes; static;
    /// <summary>The first index of APalette with the least squared distance from (ARed, AGreen, ABlue)</summary>
    class function NearestIndex(const APalette: TBytes; ARed, AGreen, ABlue: Integer): Integer; static;
    /// <summary>The first ACount indices of APalette whose color is used by no other index</summary>
    class function UniqueIndices(const APalette: TBytes; ACount: Integer): TArray<Integer>; static;
    /// <summary>A 16 bit PCM WAV with the interleaved samples</summary>
    class function Wav16(const ASamples: TArray<SmallInt>; AChannels, ARate: Integer): TBytes; static;
    /// <summary>A MIDI file of format 0 with one note</summary>
    class function SimpleMidi: TBytes; static;
    /// <summary>A small MUS file (header, one note, end of the score)</summary>
    class function SimpleMus: TBytes; static;
  end;

implementation

uses
  DelphiDoom.Zlib.Engine,
  DelphiDoom.Zlib.Client,
  DelphiDoom.Png.Intf,
  DelphiDoom.Png.Engine,
  DelphiDoom.Png.Client,
  DelphiDoom.Png.IndexedImage,
  DelphiDoom.Png.PaletteEncoder,
  DelphiDoom.Audio.WavBuilder,
  DelphiDoom.Mcp.PaletteColors;

const
  PNG_SIGNATURE_BYTES = 8;
  IHDR_CHUNK_BYTES = 25;

function Crc32(const ABytes: TBytes; AStart, ACount: Integer): Cardinal;
var
  LIndex: Integer;
  LBit: Integer;
begin
  Result := $FFFFFFFF;
  for LIndex := AStart to AStart + ACount - 1 do
  begin
    Result := Result xor ABytes[LIndex];
    for LBit := 0 to 7 do
      if (Result and 1) <> 0 then
        Result := (Result shr 1) xor $EDB88320
      else
        Result := Result shr 1;
  end;
  Result := not Result;
end;

procedure PutBigEndian(var ABytes: TBytes; AOffset: Integer; AValue: Cardinal);
begin
  ABytes[AOffset] := Byte(AValue shr 24);
  ABytes[AOffset + 1] := Byte((AValue shr 16) and $FF);
  ABytes[AOffset + 2] := Byte((AValue shr 8) and $FF);
  ABytes[AOffset + 3] := Byte(AValue and $FF);
end;

{ TMcpTestResources }

class function TMcpTestResources.Fnv1a(const ABytes: TBytes): Cardinal;
var
  LByte: Byte;
begin
  Result := 2166136261;
  for LByte in ABytes do
    Result := Cardinal((UInt64(Result xor LByte) * 16777619) and $FFFFFFFF);
end;

class function TMcpTestResources.DoomPalette: TBytes;
begin
  Result := TMcpPaletteColors.FromGame('doom');
end;

class function TMcpTestResources.PngFromBgra(const APixels: TBytes; AWidth, AHeight: Integer): TBytes;
var
  LClient: TPngClient;
begin
  LClient := TPngClient.Create(TPngEngine.Create(TZlibEngine.Create));
  try
    Result := LClient.Encode(APixels, AWidth, AHeight, DDPNG_FORMAT_BGRA);
  finally
    LClient.Free;
  end;
end;

class function TMcpTestResources.PngFromIndices(const AIndices: TBytes; AWidth, AHeight: Integer;
  const APalette: TBytes): TBytes;
var
  LZlib: TZlibClient;
  LEncoder: TPngPaletteEncoder;
begin
  LZlib := TZlibClient.Create(TZlibEngine.Create);
  try
    LEncoder := TPngPaletteEncoder.Create(LZlib);
    try
      Result := LEncoder.Encode(TIndexedImage.Wrap(AWidth, AHeight, AIndices), APalette);
    finally
      LEncoder.Free;
    end;
  finally
    LZlib.Free;
  end;
end;

class function TMcpTestResources.DecodePng(const APng: TBytes; out AWidth, AHeight: Integer): TBytes;
var
  LClient: TPngClient;
  LImage: TPngImage;
begin
  LClient := TPngClient.Create(TPngEngine.Create(TZlibEngine.Create));
  try
    LImage := LClient.Decode(APng);
  finally
    LClient.Free;
  end;
  AWidth := LImage.Info.Width;
  AHeight := LImage.Info.Height;
  Result := LImage.Pixels;
end;

class function TMcpTestResources.AddGrab(const APng: TBytes; ALeft, ATop: Integer): TBytes;
var
  LChunk: TBytes;
begin
  SetLength(LChunk, 20);
  PutBigEndian(LChunk, 0, 8);
  LChunk[4] := Ord('g');
  LChunk[5] := Ord('r');
  LChunk[6] := Ord('A');
  LChunk[7] := Ord('b');
  PutBigEndian(LChunk, 8, Cardinal(ALeft));
  PutBigEndian(LChunk, 12, Cardinal(ATop));
  PutBigEndian(LChunk, 16, Crc32(LChunk, 4, 12));
  Result := Copy(APng, 0, PNG_SIGNATURE_BYTES + IHDR_CHUNK_BYTES) + LChunk +
    Copy(APng, PNG_SIGNATURE_BYTES + IHDR_CHUNK_BYTES, MaxInt);
end;

class function TMcpTestResources.NearestIndex(const APalette: TBytes; ARed, AGreen, ABlue: Integer): Integer;
var
  LIndex: Integer;
  LDistance: Integer;
  LBest: Integer;
begin
  Result := 0;
  LBest := MaxInt;
  for LIndex := 0 to 255 do
  begin
    LDistance := Sqr(ARed - APalette[3 * LIndex]) + Sqr(AGreen - APalette[3 * LIndex + 1]) +
      Sqr(ABlue - APalette[3 * LIndex + 2]);
    if LDistance < LBest then
    begin
      LBest := LDistance;
      Result := LIndex;
    end;
  end;
end;

class function TMcpTestResources.UniqueIndices(const APalette: TBytes; ACount: Integer): TArray<Integer>;
var
  LIndex: Integer;
  LOther: Integer;
  LUnique: Boolean;
begin
  Result := nil;
  for LIndex := 0 to 255 do
  begin
    LUnique := True;
    for LOther := 0 to 255 do
      if (LOther <> LIndex) and (APalette[3 * LIndex] = APalette[3 * LOther]) and
        (APalette[3 * LIndex + 1] = APalette[3 * LOther + 1]) and
        (APalette[3 * LIndex + 2] = APalette[3 * LOther + 2]) then
        LUnique := False;
    if LUnique then
      Result := Result + [LIndex];
    if Length(Result) = ACount then
      Exit;
  end;
end;

class function TMcpTestResources.Wav16(const ASamples: TArray<SmallInt>; AChannels, ARate: Integer): TBytes;
begin
  Result := TWavBuilder.Build(ASamples, AChannels, ARate);
end;

class function TMcpTestResources.SimpleMidi: TBytes;
begin
  // MThd: format 0, one track, 96 ticks a quarter; MTrk: note on, note off after 96 ticks, end
  Result := TBytes.Create(
    Ord('M'), Ord('T'), Ord('h'), Ord('d'), 0, 0, 0, 6, 0, 0, 0, 1, 0, 96,
    Ord('M'), Ord('T'), Ord('r'), Ord('k'), 0, 0, 0, 12,
    $00, $90, 60, 100,
    $60, $80, 60, 0,
    $00, $FF, $2F, $00);
end;

class function TMcpTestResources.SimpleMus: TBytes;
begin
  // a MUS header (score of 5 bytes from offset 16, one channel, no instruments) and a score: the server
  // does not read it, it only keeps the bytes
  Result := TBytes.Create(
    Ord('M'), Ord('U'), Ord('S'), $1A, 5, 0, 16, 0, 1, 0, 0, 0, 0, 0, 0, 0,
    $90, 60, $10, $80, 60);
end;

end.
