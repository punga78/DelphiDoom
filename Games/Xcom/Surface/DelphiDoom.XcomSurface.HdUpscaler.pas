{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - a sprite of 8 bits enlarged to colors    }
{  for the HD pack of sprites made from the data of the player (issue 217)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomSurface.HdUpscaler;

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Enlarges a picture of palette indexes (0 is transparent) into colors $AARRGGBB with the edge rules of
  ///   TXcomEdgeScaler. Sharp keeps only the colors of the picture. Otherwise the picture is enlarged twice as much
  ///   and every square of 2 x 2 pixels is averaged: the edges between two colors get in-between colors. The
  ///   silhouette against the transparent pixels stays the one of the game (the scaler does not smooth towards a hole,
  ///   and the HD painter keeps that silhouette anyway). Only integers, so the result is the same at 32 and 64 bit
  /// </summary>
  TXcomHdUpscaler = class
  strict private
    class function Average(const ASource: TArray<Cardinal>; ASourceWidth, AX, AY: Integer;
      const AColors: TArray<Cardinal>): Cardinal; static;
  public
    /// <summary>
    ///   The picture AScale (2, 3 or 4) times AWidth x AHeight, rows from the top. AColors gives the color of each
    ///   index used by the picture
    /// </summary>
    class function Upscale(const AIndexes: TBytes; AWidth, AHeight: Integer; const AColors: TArray<Cardinal>;
      AScale: Integer; ASharp: Boolean): TArray<Cardinal>; static;
  end;

implementation

uses
  DelphiDoom.XcomSurface.EdgeScaler;

const
  OPAQUE = Cardinal($FF000000);
  SAMPLES = 4;
  SBadPicture = 'XcomSurface: the picture to enlarge is smaller than its size';
  SBadColors = 'XcomSurface: the picture uses a color the palette does not have';

class function TXcomHdUpscaler.Average(const ASource: TArray<Cardinal>; ASourceWidth, AX, AY: Integer;
  const AColors: TArray<Cardinal>): Cardinal;
var
  LSample: Integer;
  LIndex: Cardinal;
  LColor: Cardinal;
  LRed: Cardinal;
  LGreen: Cardinal;
  LBlue: Cardinal;
begin
  LRed := 0;
  LGreen := 0;
  LBlue := 0;
  for LSample := 0 to SAMPLES - 1 do
  begin
    LIndex := ASource[(AY * 2 + LSample shr 1) * ASourceWidth + AX * 2 + (LSample and 1)];
    // the scaler never mixes holes and colors: the four samples come from one pixel that is all one or the other
    if LIndex = TXcomEdgeScaler.HOLE then
      Exit(0);
    LColor := AColors[LIndex];
    Inc(LRed, (LColor shr 16) and $FF);
    Inc(LGreen, (LColor shr 8) and $FF);
    Inc(LBlue, LColor and $FF);
  end;
  Result := OPAQUE or (((LRed + SAMPLES div 2) div SAMPLES) shl 16)
    or (((LGreen + SAMPLES div 2) div SAMPLES) shl 8)
    or ((LBlue + SAMPLES div 2) div SAMPLES);
end;

class function TXcomHdUpscaler.Upscale(const AIndexes: TBytes; AWidth, AHeight: Integer;
  const AColors: TArray<Cardinal>; AScale: Integer; ASharp: Boolean): TArray<Cardinal>;
var
  LCells: TArray<Cardinal>;
  LLarge: TArray<Cardinal>;
  LDouble: TArray<Cardinal>;
  LWork: TArray<Cardinal>;
  LWidth: Integer;
  LHeight: Integer;
  LIndex: Integer;
  LX: Integer;
  LY: Integer;
begin
  if (AWidth <= 0) or (AHeight <= 0) or (Length(AIndexes) < AWidth * AHeight) then
    raise EArgumentException.Create(SBadPicture);
  SetLength(LCells, AWidth * AHeight);
  for LIndex := 0 to High(LCells) do
  begin
    if AIndexes[LIndex] >= Length(AColors) then
      raise EArgumentException.Create(SBadColors);
    LCells[LIndex] := AIndexes[LIndex];
  end;
  // the indexes are enlarged, not the colors: a cell 0 is the hole of the scaler
  TXcomEdgeScaler.Expand(AScale, LCells, AWidth, AHeight, LLarge, LWork);
  LWidth := AWidth * AScale;
  LHeight := AHeight * AScale;
  SetLength(Result, LWidth * LHeight);
  if ASharp then
  begin
    for LIndex := 0 to High(Result) do
      if LLarge[LIndex] <> TXcomEdgeScaler.HOLE then
        Result[LIndex] := OPAQUE or AColors[LLarge[LIndex]];
    Exit;
  end;
  TXcomEdgeScaler.Expand(2, LLarge, LWidth, LHeight, LDouble, LWork);
  for LY := 0 to LHeight - 1 do
    for LX := 0 to LWidth - 1 do
      Result[LY * LWidth + LX] := Average(LDouble, LWidth * 2, LX, LY, AColors);
end;

end.
