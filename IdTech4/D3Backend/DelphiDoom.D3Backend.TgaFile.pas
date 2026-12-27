{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 ARB2 backend - the TGA file of a capture                 }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\Image_files.cpp (R_WriteTGA) and    }
{  the conversion of renderer\RenderSystem.cpp (CaptureRenderToFile: the RGB  }
{  pixels of glReadPixels with an alpha of 255).                               }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.TgaFile;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   R_WriteTGA: an uncompressed 32 bit TGA (type 2) of RGBA pixels, written as BGRA with the alpha of the pixels.
  ///   With <c>AFlipVertical</c> (the rows of OpenGL, from the bottom) the flip bit of the header is not set. Not the
  ///   encoder of Framework\Sistema\Screenshot: that one takes BGRA rows and forces the alpha.
  /// </summary>
  TD3TgaFile = class sealed
  public
    const
      /// <summary>The bytes of the header</summary>
      HEADER_SIZE = 18;
    /// <summary>
    ///   The bytes that CaptureRenderToFile reads (<c>( width + 3 ) * height</c> pixels of 3 bytes: the extra space
    ///   for the padding of OpenGL to the words)
    /// </summary>
    class function ReadBufferSize(const AWidth, AHeight: Integer): Integer; static;
    /// <summary>
    ///   CaptureRenderToFile: the RGB pixels read become RGBA with the alpha at 255, pixel after pixel as the
    ///   original copies them (the padding of the rows is not taken out: with a width whose row of 3 bytes is not a
    ///   multiple of 4 the rows slide, as in the original)
    /// </summary>
    class function RgbaFromRead(const ARead: TBytes; const AWidth, AHeight: Integer): TBytes; static;
    /// <summary>
    ///   R_WriteTGA: the header and <c>AWidth x AHeight</c> pixels of ARgba (which must have at least as many);
    ///   EArgumentException otherwise
    /// </summary>
    class function Encode(const ARgba: TBytes; const AWidth, AHeight: Integer; const AFlipVertical: Boolean): TBytes;
      static;
  end;

implementation

const
  STooFewPixels = 'R_WriteTGA: %d bytes for %d x %d pixels';
  // the flip bit, for normal top to bottom raster order
  TGA_FLIP_BIT = 1 shl 5;
  TGA_UNCOMPRESSED = 2;
  TGA_PIXEL_BITS = 32;

class function TD3TgaFile.ReadBufferSize(const AWidth, AHeight: Integer): Integer;
begin
  Result := (AWidth + 3) * AHeight * 3;
end;

class function TD3TgaFile.RgbaFromRead(const ARead: TBytes; const AWidth, AHeight: Integer): TBytes;
var
  LCount: Integer;
  LIndex: Integer;
begin
  LCount := (AWidth + 3) * AHeight;
  if Length(ARead) < LCount * 3 then
    raise EArgumentException.CreateFmt(STooFewPixels, [Length(ARead), AWidth, AHeight]);
  SetLength(Result, LCount * 4);
  for LIndex := 0 to LCount - 1 do
  begin
    Result[LIndex * 4] := ARead[LIndex * 3];
    Result[LIndex * 4 + 1] := ARead[LIndex * 3 + 1];
    Result[LIndex * 4 + 2] := ARead[LIndex * 3 + 2];
    Result[LIndex * 4 + 3] := $FF;
  end;
end;

class function TD3TgaFile.Encode(const ARgba: TBytes; const AWidth, AHeight: Integer;
  const AFlipVertical: Boolean): TBytes;
var
  LSize: Integer;
  LIndex: Integer;
begin
  LSize := AWidth * AHeight * 4 + HEADER_SIZE;
  if (AWidth < 0) or (AHeight < 0) or (Length(ARgba) < LSize - HEADER_SIZE) then
    raise EArgumentException.CreateFmt(STooFewPixels, [Length(ARgba), AWidth, AHeight]);
  SetLength(Result, LSize);
  FillChar(Result[0], HEADER_SIZE, 0);
  Result[2] := TGA_UNCOMPRESSED;
  Result[12] := AWidth and 255;
  Result[13] := (AWidth shr 8) and 255;
  Result[14] := AHeight and 255;
  Result[15] := (AHeight shr 8) and 255;
  Result[16] := TGA_PIXEL_BITS;
  if not AFlipVertical then
    Result[17] := TGA_FLIP_BIT;
  // swap rgb to bgr
  LIndex := HEADER_SIZE;
  while LIndex < LSize do
  begin
    Result[LIndex] := ARgba[LIndex - HEADER_SIZE + 2];
    Result[LIndex + 1] := ARgba[LIndex - HEADER_SIZE + 1];
    Result[LIndex + 2] := ARgba[LIndex - HEADER_SIZE];
    Result[LIndex + 3] := ARgba[LIndex - HEADER_SIZE + 3];
    Inc(LIndex, 4);
  end;
end;

end.
