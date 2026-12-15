{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the atmosphere of the globe in true     }
{  color: a blue glow of air around the edge of the sphere and a haze on its   }
{  limb, brighter on the side of the sun (issue 212)                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeAtmosphere;

interface

uses
  DelphiDoom.XcomGeoscape.GlobeFinish.Types;

type
  /// <summary>
  ///   Paints the atmosphere into a veil: a ring that starts inside the edge of the sphere (the haze of the limb,
  ///   seen through a long path of air) and goes on outside it, fading out. Only the ring is touched, at the
  ///   resolution of the veil. The sun side is brighter, the night side keeps a faint glow
  /// </summary>
  TXcomGlobeAtmosphere = class
  strict private
    const
      PEAK_OPACITY = 0.62;
      NIGHT_SHARE = 0.22;
  public
    /// <summary>How far outside the edge the glow goes, in pixels of the picture of the game</summary>
    class function GlowWidth(ARadius: Double): Double; static;
    /// <summary>How far inside the edge the haze goes, in pixels of the picture of the game</summary>
    class function HazeWidth(ARadius: Double): Double; static;
    /// <summary>
    ///   Lays the atmosphere over ATints (AView.Width x AScale by AView.Height x AScale pixels, rows from the top)
    /// </summary>
    class procedure Paint(const AView: TXcomGlobeView; AScale: Integer; var ATints: TArray<Cardinal>); static;
  end;

implementation

uses
  System.Math, DelphiDoom.XcomGeoscape.GlobeLight, DelphiDoom.XcomGeoscape.TintPixel;

class function TXcomGlobeAtmosphere.GlowWidth(ARadius: Double): Double;
begin
  Result := Max(3.0, ARadius * 0.07);
end;

class function TXcomGlobeAtmosphere.HazeWidth(ARadius: Double): Double;
begin
  Result := Max(2.0, ARadius * 0.05);
end;

class procedure TXcomGlobeAtmosphere.Paint(const AView: TXcomGlobeView; AScale: Integer;
  var ATints: TArray<Cardinal>);
var
  LGlow, LHaze, LReach, LX, LY, LDistance, LDepth, LOpacity, LDay, LDot, LNormalX, LNormalY, LNormalZ, LLength,
    LShare: Double;
  LColumn, LRow, LFirstColumn, LLastColumn, LFirstRow, LLastRow, LWidth, LRed, LGreen, LBlue: Integer;
begin
  if (AView.Radius <= 0) or (AScale < 1) then
    Exit;
  LGlow := GlowWidth(AView.Radius);
  LHaze := HazeWidth(AView.Radius);
  LReach := AView.Radius + LGlow;
  LWidth := AView.Width * AScale;
  LFirstColumn := Max(0, Floor((AView.CenterX - LReach) * AScale));
  LLastColumn := Min(LWidth - 1, Ceil((AView.CenterX + LReach) * AScale));
  LFirstRow := Max(0, Floor((AView.CenterY - LReach) * AScale));
  LLastRow := Min(AView.Height * AScale - 1, Ceil((AView.CenterY + LReach) * AScale));
  for LRow := LFirstRow to LLastRow do
    for LColumn := LFirstColumn to LLastColumn do
    begin
      LX := (LColumn + 0.5) / AScale - AView.CenterX;
      LY := (LRow + 0.5) / AScale - AView.CenterY;
      LDistance := Sqrt(LX * LX + LY * LY);
      if LDistance < AView.Radius - LHaze then
        Continue;
      if LDistance <= AView.Radius then
      begin
        // inside the edge: the haze grows towards the limb
        LDepth := (LDistance - (AView.Radius - LHaze)) / LHaze;
        LOpacity := PEAK_OPACITY * LDepth * LDepth;
        LNormalX := LX / AView.Radius;
        LNormalY := LY / AView.Radius;
        LNormalZ := Sqrt(Max(0.0, 1 - LNormalX * LNormalX - LNormalY * LNormalY));
      end
      else if LDistance < LReach then
      begin
        // outside: the glow fades out; the air there is lit as the limb is
        LDepth := 1 - (LDistance - AView.Radius) / LGlow;
        LOpacity := PEAK_OPACITY * LDepth * LDepth;
        LNormalX := LX / LDistance;
        LNormalY := LY / LDistance;
        LNormalZ := 0;
      end
      else
        Continue;
      LLength := Sqrt(LNormalX * LNormalX + LNormalY * LNormalY + LNormalZ * LNormalZ);
      LDot := (LNormalX * AView.SunX + LNormalY * AView.SunY + LNormalZ * AView.SunZ) / LLength;
      LDay := TXcomGlobeLight.Day(LDot);
      LShare := NIGHT_SHARE + (1 - NIGHT_SHARE) * LDay;
      LRed := Round(18 + 80 * LDay);
      LGreen := Round(40 + 130 * LDay);
      LBlue := Round(95 + 160 * LDay);
      ATints[LRow * LWidth + LColumn] := TXcomTintPixel.Over(ATints[LRow * LWidth + LColumn],
        TXcomTintPixel.Make(LRed, LGreen, LBlue, LOpacity * LShare));
    end;
end;

end.
