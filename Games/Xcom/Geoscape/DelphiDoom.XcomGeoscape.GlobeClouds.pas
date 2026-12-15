{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the clouds of the globe in true color:  }
{  a procedural cover made from noise in three dimensions, carried round the   }
{  poles by the time of the game and lit by the sun (issue 212)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeClouds;

interface

uses
  System.SysUtils, DelphiDoom.XcomGeoscape.GlobeFinish.Types;

type
  /// <summary>
  ///   The clouds of the globe. The cover of a view (how thick the cloud is, and how much day the place has) is made
  ///   at the resolution of the picture of the game and kept while the view and the turn of the clouds stay the
  ///   same; laying it on a veil at a larger scale looks at the four cells round the pixel. The noise is
  ///   a function of the place on the earth and of the turn, so it needs no random numbers and gives the same
  ///   clouds every time
  /// </summary>
  TXcomGlobeClouds = class
  strict private
    const
      OCTAVES = 4;
      FREQUENCY = 2.6;
      THICKNESS_LOW = 0.50;
      THICKNESS_HIGH = 0.74;
      PEAK_OPACITY = 0.8;
    var
      FView: TXcomGlobeView;
      FValid: Boolean;
      FThickness: TBytes;
      FDay: TBytes;
      FBuilds: Integer;
    function SameView(const AView: TXcomGlobeView): Boolean;
    procedure Build(const AView: TXcomGlobeView);
  public
    /// <summary>
    ///   The thickness of the cloud (0 none, 255 the thickest) at a place of the sphere, in the frame of the sun
    ///   (AX to the right, AY down, AZ towards who looks: a unit vector), for a view and the turn of the clouds
    /// </summary>
    class function Thickness(const AView: TXcomGlobeView; AX, AY, AZ: Double): Double; static;
    /// <summary>
    ///   Lays the clouds over ATints (AView.Width x AScale by AView.Height x AScale pixels, rows from the top)
    /// </summary>
    procedure Paint(const AView: TXcomGlobeView; AScale: Integer; var ATints: TArray<Cardinal>);
    /// <summary>How many times the cover was made again (once for every view and every step of the turn)</summary>
    property Builds: Integer read FBuilds;
  end;

implementation

uses
  System.Math, DelphiDoom.XcomGeoscape.GlobeLight, DelphiDoom.XcomGeoscape.GlobeNoise,
  DelphiDoom.XcomGeoscape.TintPixel;

const
  // how far the clouds turn before the cover is made again: about half a degree
  ANGLE_STEP = 0.01;
  // how far the sun moves before the lit side of the clouds is made again
  SUN_STEP = 0.004;

function TXcomGlobeClouds.SameView(const AView: TXcomGlobeView): Boolean;
begin
  Result := FValid and (AView.Width = FView.Width) and (AView.Height = FView.Height)
    and (AView.CenterX = FView.CenterX) and (AView.CenterY = FView.CenterY) and (AView.Radius = FView.Radius)
    and (AView.CenterLongitude = FView.CenterLongitude) and (AView.CenterLatitude = FView.CenterLatitude)
    and (Abs(AView.CloudAngle - FView.CloudAngle) < ANGLE_STEP)
    and (Abs(AView.SunX - FView.SunX) < SUN_STEP) and (Abs(AView.SunY - FView.SunY) < SUN_STEP)
    and (Abs(AView.SunZ - FView.SunZ) < SUN_STEP);
end;

class function TXcomGlobeClouds.Thickness(const AView: TXcomGlobeView; AX, AY, AZ: Double): Double;
var
  LLatitudeSine, LAhead, LEast, LWorldX, LWorldY, LTurn, LNoise: Double;
begin
  // back from the frame of the view to the earth: sin(latitude) and cos(latitude) times the cosine and the sine of
  // the longitude measured from the center of the view
  LLatitudeSine := AY * Cos(AView.CenterLatitude) + AZ * Sin(AView.CenterLatitude);
  LAhead := AZ * Cos(AView.CenterLatitude) - AY * Sin(AView.CenterLatitude);
  LEast := AX;
  LTurn := AView.CenterLongitude + AView.CloudAngle;
  LWorldX := LAhead * Cos(LTurn) - LEast * Sin(LTurn);
  LWorldY := LEast * Cos(LTurn) + LAhead * Sin(LTurn);
  LNoise := TXcomGlobeNoise.Fractal(LWorldX * FREQUENCY + 11.5, LWorldY * FREQUENCY + 3.25,
    LLatitudeSine * FREQUENCY + 7.75, OCTAVES);
  Result := TXcomGlobeLight.SmoothStep(THICKNESS_LOW, THICKNESS_HIGH, LNoise);
end;

procedure TXcomGlobeClouds.Build(const AView: TXcomGlobeView);
var
  LRow, LColumn: Integer;
  LX, LY, LZ, LSquare: Double;
begin
  FView := AView;
  FValid := True;
  Inc(FBuilds);
  SetLength(FThickness, AView.Width * AView.Height);
  SetLength(FDay, AView.Width * AView.Height);
  if Length(FThickness) > 0 then
  begin
    FillChar(FThickness[0], Length(FThickness), 0);
    FillChar(FDay[0], Length(FDay), 0);
  end;
  for LRow := 0 to AView.Height - 1 do
    for LColumn := 0 to AView.Width - 1 do
    begin
      LX := (LColumn + 0.5 - AView.CenterX) / AView.Radius;
      LY := (LRow + 0.5 - AView.CenterY) / AView.Radius;
      LSquare := LX * LX + LY * LY;
      if LSquare >= 1 then
        Continue;
      LZ := Sqrt(1 - LSquare);
      FThickness[LRow * AView.Width + LColumn] := Round(255 * Thickness(AView, LX, LY, LZ));
      FDay[LRow * AView.Width + LColumn] :=
        Round(255 * TXcomGlobeLight.Day(LX * AView.SunX + LY * AView.SunY + LZ * AView.SunZ));
    end;
end;

procedure TXcomGlobeClouds.Paint(const AView: TXcomGlobeView; AScale: Integer; var ATints: TArray<Cardinal>);
var
  LRow, LColumn, LWidth, LCellX, LCellY, LNextX, LNextY, LShade: Integer;
  LU, LV, LFractionX, LFractionY, LThick, LDay: Double;
  function Cell(AX, AY: Integer; const ASource: TBytes): Double;
  begin
    Result := ASource[AY * AView.Width + AX];
  end;
begin
  if (AView.Radius <= 0) or (AScale < 1) or (AView.Width <= 0) or (AView.Height <= 0) then
    Exit;
  if not SameView(AView) then
    Build(AView);
  LWidth := AView.Width * AScale;
  for LRow := 0 to AView.Height * AScale - 1 do
  begin
    LV := (LRow + 0.5) / AScale - 0.5;
    LCellY := Floor(LV);
    LFractionY := LV - LCellY;
    LNextY := Min(LCellY + 1, AView.Height - 1);
    LCellY := Max(LCellY, 0);
    for LColumn := 0 to LWidth - 1 do
    begin
      LU := (LColumn + 0.5) / AScale - 0.5;
      LCellX := Floor(LU);
      LFractionX := LU - LCellX;
      LNextX := Min(LCellX + 1, AView.Width - 1);
      LCellX := Max(LCellX, 0);
      LThick := (Cell(LCellX, LCellY, FThickness) * (1 - LFractionX) + Cell(LNextX, LCellY, FThickness) * LFractionX)
        * (1 - LFractionY) + (Cell(LCellX, LNextY, FThickness) * (1 - LFractionX)
        + Cell(LNextX, LNextY, FThickness) * LFractionX) * LFractionY;
      if LThick < 1 then
        Continue;
      // the day is the one of the cell the pixel is in: it changes slowly
      LDay := Cell(Min(LColumn div AScale, AView.Width - 1), Min(LRow div AScale, AView.Height - 1), FDay) / 255;
      LShade := Round(40 + 215 * LDay);
      ATints[LRow * LWidth + LColumn] := TXcomTintPixel.Over(ATints[LRow * LWidth + LColumn],
        TXcomTintPixel.Make(LShade, LShade, Min(255, LShade + 12), PEAK_OPACITY * (LThick / 255) * (0.3 + 0.7 * LDay)));
    end;
  end;
end;

end.
