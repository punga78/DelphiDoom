{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape drawing library - the light of one tile as a   }
{  field that changes pixel by pixel (issue 211)                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattlescape.TileLight;

interface

type
  /// <summary>
  ///   The shade of the tiles around one tile, [x, y] from 0 to 2 with the tile in [1, 1]; NOT_LIT for a neighbour
  ///   that does not take part (not discovered, outside the map, behind a wall)
  /// </summary>
  TXcomLightNeighbours = array[0..2, 0..2] of Integer;

  /// <summary>
  ///   The shade over the floor of one tile as a grid of 3x3 points: the center has the shade of the tile, the edges
  ///   and the corners the mean with the neighbours. Two tiles that see each other have the same value on the edge
  ///   they share. The values are in parts of 256 of a shade level
  /// </summary>
  // stile-ok: S05 il record delle vicine serve solo a TXcomTileLight
  TXcomTileLight = record
  public
    const
      /// <summary>A neighbour that does not take part</summary>
      NOT_LIT = -1;
      /// <summary>One level of shade</summary>
      LEVEL = 256;
      /// <summary>Where the center of the floor is in the 32x40 sprite of a tile</summary>
      CENTER_X = 16;
      CENTER_Y = 32;
  strict private
    FValues: array[0..2, 0..2] of Integer;
    FUniform: Boolean;
  public
    /// <summary>Takes the shade of the tile ([1, 1], never NOT_LIT) and of its neighbours</summary>
    procedure Build(const ANeighbours: TXcomLightNeighbours);
    /// <summary>
    ///   The shade at a pixel given from the top left corner of the sprite of the tile. A pixel above or below the
    ///   floor takes the value of the point of the floor in its own column (a wall has the light of its foot)
    /// </summary>
    function ShadeAt(AX, AY: Integer): Integer;
    /// <summary>True when the whole field is the shade of the tile: nothing has to be changed</summary>
    property Uniform: Boolean read FUniform;
  end;

implementation

procedure TXcomTileLight.Build(const ANeighbours: TXcomLightNeighbours);
var
  LX: Integer;
  LY: Integer;
  LSum: Integer;
  LCount: Integer;
  LCenter: Integer;

  procedure Take(AColumn, ARow: Integer);
  begin
    if ANeighbours[AColumn, ARow] <> NOT_LIT then
    begin
      Inc(LSum, ANeighbours[AColumn, ARow]);
      Inc(LCount);
    end;
  end;

begin
  LCenter := ANeighbours[1, 1] * LEVEL;
  FUniform := True;
  for LX := 0 to 2 do
    for LY := 0 to 2 do
    begin
      LSum := 0;
      LCount := 0;
      // the tiles that touch the point: the tile itself, and the ones on the side or sides of the point
      Take(1, 1);
      if LX <> 1 then
        Take(LX, 1);
      if LY <> 1 then
        Take(1, LY);
      if (LX <> 1) and (LY <> 1) then
        Take(LX, LY);
      FValues[LX, LY] := (LSum * LEVEL) div LCount;
      if FValues[LX, LY] <> LCenter then
        FUniform := False;
    end;
end;

function TXcomTileLight.ShadeAt(AX, AY: Integer): Integer;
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
  Result := ((FValues[LColumn, LRow] * (LEVEL - LFractionX) + FValues[LColumn + 1, LRow] * LFractionX) *
    (LEVEL - LFractionY) + (FValues[LColumn, LRow + 1] * (LEVEL - LFractionX) +
    FValues[LColumn + 1, LRow + 1] * LFractionX) * LFractionY) div (LEVEL * LEVEL);
end;

end.
