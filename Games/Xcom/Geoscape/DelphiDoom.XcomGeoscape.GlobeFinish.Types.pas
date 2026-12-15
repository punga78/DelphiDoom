{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the types shared by the finish of the   }
{  globe in true color: atmosphere, clouds, lights of the cities (issue 212)   }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeFinish.Types;

interface

type
  /// <summary>One of the three effects of the finish</summary>
  TXcomGlobeFinishPart = (gfAtmosphere, gfClouds, gfCityLights);

  /// <summary>The effects that are on</summary>
  TXcomGlobeFinishParts = set of TXcomGlobeFinishPart;

  /// <summary>
  ///   Where the globe is and how it is lit, in pixels of the picture of the game (the finish is drawn at a whole
  ///   multiple of them). The sun is the direction seen from the center of the view, as Globe::getSunDirection
  ///   gives it: x to the right, y down, z towards who looks
  /// </summary>
  TXcomGlobeView = record
    Width: Integer;
    Height: Integer;
    CenterX: Double;
    CenterY: Double;
    Radius: Double;
    CenterLongitude: Double;
    CenterLatitude: Double;
    SunX: Double;
    SunY: Double;
    SunZ: Double;
    /// <summary>How far the clouds have turned round the poles, in radians</summary>
    CloudAngle: Double;
  end;

  /// <summary>A place on the earth, in radians</summary>
  TXcomGlobePoint = record
    Longitude: Double;
    Latitude: Double;
  end;

  /// <summary>The places of a list of cities</summary>
  TXcomGlobePoints = TArray<TXcomGlobePoint>;

implementation

end.
