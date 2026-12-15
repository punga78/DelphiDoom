{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - how much of the day a place of the      }
{  globe has, from the angle between its surface and the sun (issue 212)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeLight;

interface

type
  /// <summary>The amount of day and of night of a place of the globe</summary>
  TXcomGlobeLight = class
  public
    /// <summary>A smooth step from 0 at AEdgeLow to 1 at AEdgeHigh (the edges can be given in either order)</summary>
    class function SmoothStep(AEdgeLow, AEdgeHigh, AValue: Double): Double; static;
    /// <summary>
    ///   0 in the night to 1 in the day, from the product of the normal of the surface and the direction of the sun
    ///   (1 at noon, 0 at the line where the sun is on the horizon, -1 at midnight)
    /// </summary>
    class function Day(ADot: Double): Double; static;
    /// <summary>1 - Day, with the dusk a little wider: the cities shine a little after the sun is gone</summary>
    class function Night(ADot: Double): Double; static;
  end;

implementation

class function TXcomGlobeLight.SmoothStep(AEdgeLow, AEdgeHigh, AValue: Double): Double;
var
  LPosition: Double;
begin
  LPosition := (AValue - AEdgeLow) / (AEdgeHigh - AEdgeLow);
  if LPosition < 0 then
    LPosition := 0
  else if LPosition > 1 then
    LPosition := 1;
  Result := LPosition * LPosition * (3 - 2 * LPosition);
end;

class function TXcomGlobeLight.Day(ADot: Double): Double;
begin
  Result := SmoothStep(-0.2, 0.3, ADot);
end;

class function TXcomGlobeLight.Night(ADot: Double): Double;
begin
  Result := SmoothStep(0.05, -0.3, ADot);
end;

end.
