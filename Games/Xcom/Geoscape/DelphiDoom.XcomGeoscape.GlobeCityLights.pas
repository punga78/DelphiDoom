{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the lights of the cities on the night   }
{  side of the globe in true color (issue 212)                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeCityLights;

interface

uses
  DelphiDoom.XcomGeoscape.GlobeFinish.Types;

type
  /// <summary>
  ///   Paints a small warm glow at the place of every city that is on the side of the globe that faces us and in
  ///   the night. A city fades in with the dusk and out with the dawn, and dims towards the limb where it is seen
  ///   at a slant
  /// </summary>
  TXcomGlobeCityLights = class
  strict private
    const
      MINIMUM_FACING = 0.04;
      MINIMUM_NIGHT = 0.04;
  public
    /// <summary>The width of the glow of a city (one standard deviation) in pixels of the picture of the game</summary>
    class function GlowSigma(ARadius: Double): Double; static;
    /// <summary>
    ///   Where a city is on the picture of the game and how much it shines: false when it is on the far side or
    ///   in the day
    /// </summary>
    class function Locate(const AView: TXcomGlobeView; const ACity: TXcomGlobePoint; out AX, AY,
      AStrength: Double): Boolean; static;
    /// <summary>Lays the lights over ATints (AView.Width x AScale by AView.Height x AScale pixels)</summary>
    class procedure Paint(const AView: TXcomGlobeView; const ACities: TXcomGlobePoints; AScale: Integer;
      var ATints: TArray<Cardinal>); static;
  end;

implementation

uses
  System.Math, DelphiDoom.XcomGeoscape.GlobeLight, DelphiDoom.XcomGeoscape.TintPixel;

class function TXcomGlobeCityLights.GlowSigma(ARadius: Double): Double;
begin
  Result := 0.5 + ARadius / 300;
end;

class function TXcomGlobeCityLights.Locate(const AView: TXcomGlobeView; const ACity: TXcomGlobePoint; out AX, AY,
  AStrength: Double): Boolean;
var
  LDeltaLongitude, LNormalX, LNormalY, LNormalZ, LNight: Double;
begin
  Result := False;
  AX := 0;
  AY := 0;
  AStrength := 0;
  LDeltaLongitude := ACity.Longitude - AView.CenterLongitude;
  // the same unit vector Globe::polarToCart scales by the radius: x to the right, y down, z towards who looks
  LNormalX := Cos(ACity.Latitude) * Sin(LDeltaLongitude);
  LNormalY := Cos(AView.CenterLatitude) * Sin(ACity.Latitude)
    - Sin(AView.CenterLatitude) * Cos(ACity.Latitude) * Cos(LDeltaLongitude);
  LNormalZ := Sin(AView.CenterLatitude) * Sin(ACity.Latitude)
    + Cos(AView.CenterLatitude) * Cos(ACity.Latitude) * Cos(LDeltaLongitude);
  if LNormalZ < MINIMUM_FACING then
    Exit;
  LNight := TXcomGlobeLight.Night(LNormalX * AView.SunX + LNormalY * AView.SunY + LNormalZ * AView.SunZ);
  if LNight < MINIMUM_NIGHT then
    Exit;
  AX := AView.CenterX + AView.Radius * LNormalX;
  AY := AView.CenterY + AView.Radius * LNormalY;
  AStrength := LNight * Sqrt(LNormalZ);
  Result := True;
end;

class procedure TXcomGlobeCityLights.Paint(const AView: TXcomGlobeView; const ACities: TXcomGlobePoints;
  AScale: Integer; var ATints: TArray<Cardinal>);
var
  LIndex, LColumn, LRow, LFirstColumn, LLastColumn, LFirstRow, LLastRow, LWidth: Integer;
  LX, LY, LStrength, LSigma, LReach, LDeltaX, LDeltaY, LGlow: Double;
begin
  if AScale < 1 then
    Exit;
  LSigma := GlowSigma(AView.Radius);
  LReach := 3 * LSigma;
  LWidth := AView.Width * AScale;
  for LIndex := 0 to High(ACities) do
  begin
    if not Locate(AView, ACities[LIndex], LX, LY, LStrength) then
      Continue;
    LFirstColumn := Max(0, Floor((LX - LReach) * AScale));
    LLastColumn := Min(LWidth - 1, Ceil((LX + LReach) * AScale));
    LFirstRow := Max(0, Floor((LY - LReach) * AScale));
    LLastRow := Min(AView.Height * AScale - 1, Ceil((LY + LReach) * AScale));
    for LRow := LFirstRow to LLastRow do
      for LColumn := LFirstColumn to LLastColumn do
      begin
        LDeltaX := (LColumn + 0.5) / AScale - LX;
        LDeltaY := (LRow + 0.5) / AScale - LY;
        LGlow := Exp(-(LDeltaX * LDeltaX + LDeltaY * LDeltaY) / (2 * LSigma * LSigma));
        ATints[LRow * LWidth + LColumn] := TXcomTintPixel.Over(ATints[LRow * LWidth + LColumn],
          TXcomTintPixel.Make(255, 205 + Round(40 * LGlow * LGlow), 110 + Round(100 * LGlow * LGlow * LGlow),
          0.95 * LStrength * LGlow));
      end;
  end;
end;

end.
