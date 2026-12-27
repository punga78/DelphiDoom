{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - BMP of -framedump to PNG                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.FrameConverter;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Png.Intf,
  DelphiDoom.Png.Client,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.FrameConverter.Intf;

type
  /// <summary>
  ///   IMcpFrameConverter over the PNG library. It reads only the BMP that the parity tools of the
  ///   engine write (TParityBitmapWriter: headers of 54 bytes, 32 bits per pixel, no compression);
  ///   the BMP decoder of the texture library does not read 32 bits
  /// </summary>
  TMcpFrameConverter = class(TInterfacedObject, IMcpFrameConverter)
  strict private
    const
      FILE_HEADER_SIZE = 14;
      INFO_HEADER_SIZE = 40;
      BITMAP_SIGNATURE = $4D42;
      BYTES_PER_PIXEL = 4;
      // the largest frame of the engine is far below this side
      MAX_SIDE = 16384;
    type
      TBitmapHeaders = packed record
        Signature: Word;
        FileSize: Cardinal;
        Reserved: Cardinal;
        PixelOffset: Cardinal;
        HeaderSize: Cardinal;
        Width: Integer;
        Height: Integer;
        Planes: Word;
        BitCount: Word;
        Compression: Cardinal;
        ImageSize: Cardinal;
        XPixelsPerMeter: Integer;
        YPixelsPerMeter: Integer;
        ColorsUsed: Cardinal;
        ColorsImportant: Cardinal;
      end;
    var
      FPng: TPngClient;
  public
    /// <summary>APng encodes the PNG files</summary>
    /// <exception cref="EArgumentNilException">APng is nil</exception>
    constructor Create(const APng: IPng);
    /// <summary>Frees the PNG client</summary>
    destructor Destroy; override;
    /// <summary>The PNG of a BMP of 32 bits per pixel</summary>
    function BitmapToPng(const ABitmap: TBytes): TMcpFrameImage;
  end;

implementation

uses
  DelphiDoom.Mcp.Types;

resourcestring
  SNotFrame = 'The frame is not a BMP of 32 bits per pixel without compression';
  STruncated = 'The frame of %d x %d pixels is cut short (%d bytes)';

{ TMcpFrameConverter }

constructor TMcpFrameConverter.Create(const APng: IPng);
begin
  inherited Create;
  if not Assigned(APng) then
    raise EArgumentNilException.Create('APng');
  FPng := TPngClient.Create(APng);
end;

destructor TMcpFrameConverter.Destroy;
begin
  FPng.Free;
  inherited Destroy;
end;

function TMcpFrameConverter.BitmapToPng(const ABitmap: TBytes): TMcpFrameImage;
var
  LHeaders: TBitmapHeaders;
  LHeight: Integer;
  LRowBytes: Int64;
  LPixels: TBytes;
  LRow: Integer;
  LSourceRow: Integer;
  LPixel: Integer;
begin
  if Length(ABitmap) < SizeOf(LHeaders) then
    raise EMcpToolException.Create(SNotFrame);
  Move(ABitmap[0], LHeaders, SizeOf(LHeaders));
  LHeight := Abs(LHeaders.Height);
  if (LHeaders.Signature <> BITMAP_SIGNATURE) or (LHeaders.HeaderSize < INFO_HEADER_SIZE) or
    (LHeaders.BitCount <> 32) or (LHeaders.Compression <> 0) or (LHeaders.Planes <> 1) or
    (LHeaders.Width <= 0) or (LHeaders.Width > MAX_SIDE) or (LHeight = 0) or (LHeight > MAX_SIDE) or
    (LHeaders.PixelOffset < FILE_HEADER_SIZE + INFO_HEADER_SIZE) then
    raise EMcpToolException.Create(SNotFrame);
  LRowBytes := Int64(LHeaders.Width) * BYTES_PER_PIXEL;
  if Int64(LHeaders.PixelOffset) + LRowBytes * LHeight > Length(ABitmap) then
    raise EMcpToolException.CreateFmt(STruncated, [LHeaders.Width, LHeight, Length(ABitmap)]);

  SetLength(LPixels, LRowBytes * LHeight);
  for LRow := 0 to LHeight - 1 do
  begin
    // a positive height stores the rows from the bottom
    if LHeaders.Height > 0 then
      LSourceRow := LHeight - 1 - LRow
    else
      LSourceRow := LRow;
    Move(ABitmap[LHeaders.PixelOffset + LSourceRow * LRowBytes], LPixels[LRow * LRowBytes], LRowBytes);
  end;
  // the fourth byte is "unused" (0 in the engine): as alpha it would make the frame invisible
  for LPixel := 0 to LHeaders.Width * LHeight - 1 do
    LPixels[LPixel * BYTES_PER_PIXEL + 3] := $FF;

  Result.Png := FPng.Encode(LPixels, LHeaders.Width, LHeight, DDPNG_FORMAT_BGRA);
  Result.Width := LHeaders.Width;
  Result.Height := LHeight;
end;

end.
