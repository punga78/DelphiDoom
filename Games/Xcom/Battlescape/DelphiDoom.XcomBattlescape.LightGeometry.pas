{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - where a pixel of the sprite  }
{  of a tile falls on the grid of the smooth light, worked out once for the    }
{  columns of a tile (issue 211)                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.LightGeometry;

interface

type
  /// <summary>
  ///   The geometry of TXcomTileLight: a pixel of the sprite of a tile is brought onto the rhombus of the floor along
  ///   its column and then lies in one cell of the 3x3 grid, with a weight for each of the four corners of the cell.
  ///   The light at the pixel is the sum of the four values times their weights, in parts of 65536.
  ///   For the 32 columns of a tile the points are kept in a table: inside a column only the rows that cross the
  ///   floor differ, every row above it is the same point and every row below it too
  /// </summary>
  TXcomLightGeometry = class sealed
  public
    type
      /// <summary>
      ///   One point: Corner is the index of the corner [column, row] of the cell in the values of the grid taken as
      ///   9 integers (column * 3 + row); the weights go to the corners [c, r], [c + 1, r], [c, r + 1], [c + 1, r + 1]
      /// </summary>
      TPoint = record
        Corner: Integer;
        Weight00: Integer;
        Weight10: Integer;
        Weight01: Integer;
        Weight11: Integer;
      end;

      /// <summary>A pointer to a point of the table</summary>
      PPoint = ^TPoint;

    const
      /// <summary>One level of shade (TXcomTileLight.LEVEL)</summary>
      LEVEL = 256;
      /// <summary>The columns of the sprite of a tile that are in the table</summary>
      COLUMNS = 32;
      /// <summary>The most points a column has (the rows over the floor, one above and one below)</summary>
      ROWS = 20;
      /// <summary>Where the center of the floor is in the 32x40 sprite of a tile</summary>
      CENTER_X = 16;
      CENTER_Y = 32;
  strict private
    class var
      FPoints: array[0..COLUMNS - 1, 0..ROWS - 1] of TPoint;
      FFirstRow: array[0..COLUMNS - 1] of Integer;
      FLastIndex: array[0..COLUMNS - 1] of Integer;
    class constructor Create;
  public
    /// <summary>
    ///   The point of the pixel (AX, AY) given from the top left corner of the sprite of the tile, for any pixel
    /// </summary>
    class function Locate(AX, AY: Integer): TPoint; static;
    /// <summary>The same as Locate for a pixel of the columns 0 to 31, taken from the table</summary>
    class function Point(AX, AY: Integer): PPoint; static; inline;
  end;

implementation

class constructor TXcomLightGeometry.Create;
var
  LColumn: Integer;
  LRow: Integer;
  LDoubleX: Integer;
  LLimit: Integer;
  LLast: Integer;
begin
  for LColumn := 0 to COLUMNS - 1 do
  begin
    LDoubleX := 2 * (LColumn - CENTER_X) + 1;
    LLimit := 16 - Abs(LDoubleX) div 2;
    if LLimit < 0 then
      LLimit := 0;
    // the rows whose center (2 * (y - CENTER_Y) + 1 in halves of pixel) is on the floor, and one more on each side:
    // every row above the first one is brought to the same point as that one, every row below the last one too
    FFirstRow[LColumn] := CENTER_Y - (LLimit + 1) div 2 - 1;
    LLast := CENTER_Y + (LLimit - 1) div 2 + 1;
    if LLimit = 0 then
      LLast := FFirstRow[LColumn] + 1;
    FLastIndex[LColumn] := LLast - FFirstRow[LColumn];
    for LRow := 0 to FLastIndex[LColumn] do
      FPoints[LColumn, LRow] := Locate(LColumn, FFirstRow[LColumn] + LRow);
  end;
end;

class function TXcomLightGeometry.Locate(AX, AY: Integer): TPoint;
var
  LDoubleX: Integer;
  LDoubleY: Integer;
  LLimit: Integer;
  LGridX: Integer;
  LGridY: Integer;
  LColumn: Integer;
  LRow: Integer;
  LFractionX: Integer;
  LFractionY: Integer;
begin
  // the center of the pixel from the center of the floor, in halves of pixel
  LDoubleX := 2 * (AX - CENTER_X) + 1;
  LDoubleY := 2 * (AY - CENTER_Y) + 1;
  // the floor is a rhombus of 32x16: the pixel is brought into it along its column
  LLimit := 16 - Abs(LDoubleX) div 2;
  if LLimit < 0 then
    LLimit := 0;
  if LDoubleY > LLimit then
    LDoubleY := LLimit
  else if LDoubleY < -LLimit then
    LDoubleY := -LLimit;
  // the two sides of the tile as coordinates of the grid: 0 to 2 cells of 256 parts
  LGridX := 8 * LDoubleX + 16 * LDoubleY + LEVEL;
  LGridY := 16 * LDoubleY - 8 * LDoubleX + LEVEL;
  if LGridX < 0 then
    LGridX := 0
  else if LGridX > 2 * LEVEL then
    LGridX := 2 * LEVEL;
  if LGridY < 0 then
    LGridY := 0
  else if LGridY > 2 * LEVEL then
    LGridY := 2 * LEVEL;
  LColumn := Ord(LGridX >= LEVEL);
  LRow := Ord(LGridY >= LEVEL);
  LFractionX := LGridX - LColumn * LEVEL;
  LFractionY := LGridY - LRow * LEVEL;
  Result.Corner := LColumn * 3 + LRow;
  Result.Weight00 := (LEVEL - LFractionX) * (LEVEL - LFractionY);
  Result.Weight10 := LFractionX * (LEVEL - LFractionY);
  Result.Weight01 := (LEVEL - LFractionX) * LFractionY;
  Result.Weight11 := LFractionX * LFractionY;
end;

class function TXcomLightGeometry.Point(AX, AY: Integer): PPoint;
var
  LIndex: Integer;
begin
  LIndex := AY - FFirstRow[AX];
  if LIndex < 0 then
    LIndex := 0
  else if LIndex > FLastIndex[AX] then
    LIndex := FLastIndex[AX];
  Result := @FPoints[AX, LIndex];
end;

end.
