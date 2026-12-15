{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - smooth noise in three dimensions for    }
{  the clouds of the globe (issue 212): a hash of the lattice, no random       }
{  numbers of the game                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeNoise;

{$Q-}{$R-} // the hash wraps around on purpose

interface

type
  /// <summary>
  ///   Value noise: a number between 0 and 1 for every point of the space, the same every time, made from a hash of
  ///   the corners of the cell of the lattice that holds the point
  /// </summary>
  TXcomGlobeNoise = class
  strict private
    class function Corner(AX, AY, AZ: Integer): Double; static;
  public
    /// <summary>The value at a point: the corners of its cell mixed with a smooth curve</summary>
    class function Value(AX, AY, AZ: Double): Double; static;
    /// <summary>
    ///   The sum of AOctaves values, each at twice the frequency and half the weight of the one before, scaled back
    ///   to the range 0..1
    /// </summary>
    class function Fractal(AX, AY, AZ: Double; AOctaves: Integer): Double; static;
  end;

implementation

uses
  System.Math;

class function TXcomGlobeNoise.Corner(AX, AY, AZ: Integer): Double;
var
  LHash: Cardinal;
begin
  LHash := Cardinal(AX) * 73856093;
  LHash := LHash xor (Cardinal(AY) * 19349663);
  LHash := LHash xor (Cardinal(AZ) * 83492791);
  LHash := LHash xor (LHash shr 13);
  LHash := LHash * 1274126177;
  LHash := LHash xor (LHash shr 16);
  Result := (LHash and $FFFFFF) / $FFFFFF;
end;

class function TXcomGlobeNoise.Value(AX, AY, AZ: Double): Double;
var
  LCellX, LCellY, LCellZ: Integer;
  LFractionX, LFractionY, LFractionZ: Double;
  LLowY, LHighY, LLowX, LHighX: Double;
begin
  LCellX := Floor(AX);
  LCellY := Floor(AY);
  LCellZ := Floor(AZ);
  LFractionX := AX - LCellX;
  LFractionY := AY - LCellY;
  LFractionZ := AZ - LCellZ;
  LFractionX := LFractionX * LFractionX * (3 - 2 * LFractionX);
  LFractionY := LFractionY * LFractionY * (3 - 2 * LFractionY);
  LFractionZ := LFractionZ * LFractionZ * (3 - 2 * LFractionZ);
  LLowY := Corner(LCellX, LCellY, LCellZ) * (1 - LFractionX) + Corner(LCellX + 1, LCellY, LCellZ) * LFractionX;
  LHighY := Corner(LCellX, LCellY + 1, LCellZ) * (1 - LFractionX) + Corner(LCellX + 1, LCellY + 1, LCellZ) * LFractionX;
  LLowX := LLowY * (1 - LFractionY) + LHighY * LFractionY;
  LLowY := Corner(LCellX, LCellY, LCellZ + 1) * (1 - LFractionX) + Corner(LCellX + 1, LCellY, LCellZ + 1) * LFractionX;
  LHighY := Corner(LCellX, LCellY + 1, LCellZ + 1) * (1 - LFractionX)
    + Corner(LCellX + 1, LCellY + 1, LCellZ + 1) * LFractionX;
  LHighX := LLowY * (1 - LFractionY) + LHighY * LFractionY;
  Result := LLowX * (1 - LFractionZ) + LHighX * LFractionZ;
end;

class function TXcomGlobeNoise.Fractal(AX, AY, AZ: Double; AOctaves: Integer): Double;
var
  LOctave: Integer;
  LWeight, LTotal, LSum, LFrequency: Double;
begin
  LWeight := 1;
  LTotal := 0;
  LSum := 0;
  LFrequency := 1;
  for LOctave := 1 to AOctaves do
  begin
    LSum := LSum + LWeight * Value(AX * LFrequency, AY * LFrequency, AZ * LFrequency);
    LTotal := LTotal + LWeight;
    LWeight := LWeight * 0.5;
    LFrequency := LFrequency * 2;
  end;
  if LTotal = 0 then
    Result := 0
  else
    Result := LSum / LTotal;
end;

end.
