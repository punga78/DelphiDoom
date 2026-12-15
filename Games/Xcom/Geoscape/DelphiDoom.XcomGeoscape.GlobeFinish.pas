{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the finish of the globe in true color:  }
{  one veil of colors, at the resolution of the display, made of the           }
{  atmosphere, the clouds and the lights of the cities (issue 212)             }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeFinish;

interface

uses
  System.SysUtils, DelphiDoom.XcomGeoscape.GlobeFinish.Types, DelphiDoom.XcomGeoscape.GlobeClouds;

type
  /// <summary>
  ///   Makes the veil of the finish of a view and keeps it: asked again for the same view, the same effects and
  ///   the same scale (the sun and the clouds may have moved a little) it gives the veil it made, with the same
  ///   version, so who lays it on a frame knows nothing changed. The veil is AView.Width x Scale by
  ///   AView.Height x Scale pixels, $AARRGGBB. It draws nothing of the game: no picture of 8 bits, no random numbers,
  ///   no state of the game is read or changed
  /// </summary>
  TXcomGlobeFinish = class
  strict private
    const
      SUN_STEP = 0.004;
    var
      FClouds: TXcomGlobeClouds;
      FTints: TArray<Cardinal>;
      FVersion: Integer;
      FBuilt: Boolean;
      FView: TXcomGlobeView;
      FParts: TXcomGlobeFinishParts;
      FScale: Integer;
      FCityCount: Integer;
    function IsCurrent(const AView: TXcomGlobeView; AParts: TXcomGlobeFinishParts; AScale,
      ACityCount: Integer): Boolean;
  public
    /// <summary>A finish with nothing made yet</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   Makes the veil again if the view, the effects, the scale or the cities are not the ones of the last call
    ///   (the sun and the clouds are given a little room); returns true when it did
    /// </summary>
    function Prepare(const AView: TXcomGlobeView; AParts: TXcomGlobeFinishParts; const ACities: TXcomGlobePoints;
      AScale: Integer): Boolean;
    /// <summary>The veil of the last call of Prepare</summary>
    property Tints: TArray<Cardinal> read FTints;
    /// <summary>Changes whenever the veil is made again</summary>
    property Version: Integer read FVersion;
    /// <summary>The clouds, for the tests (how many times their cover was made)</summary>
    property Clouds: TXcomGlobeClouds read FClouds;
  end;

implementation

uses
  System.Math, DelphiDoom.XcomGeoscape.GlobeAtmosphere, DelphiDoom.XcomGeoscape.GlobeCityLights;

constructor TXcomGlobeFinish.Create;
begin
  inherited Create;
  FClouds := TXcomGlobeClouds.Create;
end;

destructor TXcomGlobeFinish.Destroy;
begin
  FClouds.Free;
  inherited Destroy;
end;

function TXcomGlobeFinish.IsCurrent(const AView: TXcomGlobeView; AParts: TXcomGlobeFinishParts; AScale,
  ACityCount: Integer): Boolean;
begin
  Result := FBuilt and (AParts = FParts) and (AScale = FScale) and (ACityCount = FCityCount)
    and (AView.Width = FView.Width) and (AView.Height = FView.Height) and (AView.CenterX = FView.CenterX)
    and (AView.CenterY = FView.CenterY) and (AView.Radius = FView.Radius)
    and (AView.CenterLongitude = FView.CenterLongitude) and (AView.CenterLatitude = FView.CenterLatitude)
    and (Abs(AView.SunX - FView.SunX) < SUN_STEP) and (Abs(AView.SunY - FView.SunY) < SUN_STEP)
    and (Abs(AView.SunZ - FView.SunZ) < SUN_STEP)
    and ((not (gfClouds in AParts)) or (Abs(AView.CloudAngle - FView.CloudAngle) < 0.01));
end;

function TXcomGlobeFinish.Prepare(const AView: TXcomGlobeView; AParts: TXcomGlobeFinishParts;
  const ACities: TXcomGlobePoints; AScale: Integer): Boolean;
begin
  Result := False;
  if (AView.Width <= 0) or (AView.Height <= 0) or (AScale < 1) then
    Exit;
  if IsCurrent(AView, AParts, AScale, Length(ACities)) then
    Exit;
  FView := AView;
  FParts := AParts;
  FScale := AScale;
  FCityCount := Length(ACities);
  FBuilt := True;
  SetLength(FTints, AView.Width * AScale * AView.Height * AScale);
  FillChar(FTints[0], Length(FTints) * SizeOf(Cardinal), 0);
  // the clouds first, the haze over them, the lights on top
  if gfClouds in AParts then
    FClouds.Paint(AView, AScale, FTints);
  if gfAtmosphere in AParts then
    TXcomGlobeAtmosphere.Paint(AView, AScale, FTints);
  if gfCityLights in AParts then
    TXcomGlobeCityLights.Paint(AView, ACities, AScale, FTints);
  Inc(FVersion);
  Result := True;
end;

end.
