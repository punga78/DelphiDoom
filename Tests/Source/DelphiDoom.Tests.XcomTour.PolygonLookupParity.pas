{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom libraries - the search of the polygon    }
{  of the globe of Geoscape on TXcomPolygonLandMap.FindPolygon against a copy  }
{  of the function that the globe had before (issue #259): the same polygon    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomTour.PolygonLookupParity;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('XcomTour')]
  TTestXcomPolygonLookupParity = class
  public
    [Test]
    procedure DovrebbeTrovareLoStessoPoligonoDellaVecchiaRicercaDelGlobo;
    [Test]
    procedure DovrebbeNonTrovareNullaSenzaPoligoni;
    [Test]
    procedure DovrebbeDareLoStessoRisultatoDiInsideLandDellaMappaDelleTerre;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.XcomMod.RuleGlobe, DelphiDoom.XcomMod.Polygon,
  DelphiDoom.XcomStrategy.PolygonLandMap, DelphiDoom.XcomStrategy.LandMap.Intf;

/// <summary>TXcomGlobe.GetPolygonFromLonLat before issue #259, copied as it was</summary>
function LegacyPolygonFromLonLat(ARules: TXcomRuleGlobe; ALon, ALat: Double): TXcomPolygon;
const
  Z_DISCARD = 0.75;
var
  LCosLat, LSinLat, LX, LY, LZ, LX2, LY2, LCLat, LCLon: Double;
  LPolygon: TXcomPolygon;
  LPoint, LNext: Integer;
  LOdd: Boolean;
begin
  Result := nil;
  LCosLat := Cos(ALat);
  LSinLat := Sin(ALat);
  for LPolygon in ARules.Polygons do
  begin
    LZ := 0;
    for LPoint := 0 to LPolygon.Points - 1 do
    begin
      LZ := LCosLat * Cos(LPolygon.GetLatitude(LPoint)) * Cos(LPolygon.GetLongitude(LPoint) - ALon) +
        LSinLat * Sin(LPolygon.GetLatitude(LPoint));
      if LZ < Z_DISCARD then
        Break;
    end;
    if LZ < Z_DISCARD then
      Continue;
    LOdd := False;
    LCLat := LPolygon.GetLatitude(0);
    LCLon := LPolygon.GetLongitude(0);
    LX := Cos(LCLat) * Sin(LCLon - ALon);
    LY := LCosLat * Sin(LCLat) - LSinLat * Cos(LCLat) * Cos(LCLon - ALon);
    for LPoint := 0 to LPolygon.Points - 1 do
    begin
      LNext := (LPoint + 1) mod LPolygon.Points;
      LCLat := LPolygon.GetLatitude(LNext);
      LCLon := LPolygon.GetLongitude(LNext);
      LX2 := Cos(LCLat) * Sin(LCLon - ALon);
      LY2 := LCosLat * Sin(LCLat) - LSinLat * Cos(LCLat) * Cos(LCLon - ALon);
      if ((LY > 0) <> (LY2 > 0)) and (0 < (LX2 - LX) * (0 - LY) / (LY2 - LY) + LX) then
        LOdd := not LOdd;
      LX := LX2;
      LY := LY2;
    end;
    if LOdd then
      Exit(LPolygon);
  end;
end;

/// <summary>Polygons of 3 to 8 points around random centers, small and large, some of them overlapping</summary>
procedure FillRules(ARules: TXcomRuleGlobe; ACount: Integer);
var
  LIndex, LPoint, LPoints: Integer;
  LPolygon: TXcomPolygon;
  LCenterLon, LCenterLat, LSize: Double;
begin
  for LIndex := 1 to ACount do
  begin
    LPoints := 3 + Random(6);
    LPolygon := TXcomPolygon.Create(LPoints);
    LCenterLon := Random * 2 * Pi;
    LCenterLat := (Random - 0.5) * Pi * 0.9;
    LSize := 0.02 + Random * 0.6;
    for LPoint := 0 to LPoints - 1 do
    begin
      LPolygon.SetLongitude(LPoint, LCenterLon + LSize * Cos(2 * Pi * LPoint / LPoints) * (0.5 + Random));
      LPolygon.SetLatitude(LPoint, LCenterLat + LSize * Sin(2 * Pi * LPoint / LPoints) * (0.5 + Random));
    end;
    ARules.Polygons.Add(LPolygon);
  end;
end;

procedure TTestXcomPolygonLookupParity.DovrebbeTrovareLoStessoPoligonoDellaVecchiaRicercaDelGlobo;
var
  LRules: TXcomRuleGlobe;
  LSet, LProbe: Integer;
  LLon, LLat: Double;
  LFound: Integer;
begin
  RandSeed := 259;
  LFound := 0;
  for LSet := 1 to 20 do
  begin
    LRules := TXcomRuleGlobe.Create;
    try
      FillRules(LRules, 5 + Random(40));
      for LProbe := 1 to 3000 do
      begin
        LLon := Random * 2 * Pi;
        LLat := (Random - 0.5) * Pi;
        // the same object, not only an equal answer
        if Assigned(LegacyPolygonFromLonLat(LRules, LLon, LLat)) then
          Inc(LFound);
        Assert.IsTrue(LegacyPolygonFromLonLat(LRules, LLon, LLat) = TXcomPolygonLandMap.FindPolygon(LRules, LLon, LLat),
          Format('set %d probe %d', [LSet, LProbe]));
      end;
    finally
      LRules.Free;
    end;
  end;
  // the sample must have both answers, or it proves nothing
  Assert.IsTrue(LFound > 1000, 'polygons found: ' + IntToStr(LFound));
  Assert.IsTrue(LFound < 20 * 3000 - 1000, 'polygons found: ' + IntToStr(LFound));
end;

procedure TTestXcomPolygonLookupParity.DovrebbeNonTrovareNullaSenzaPoligoni;
var
  LRules: TXcomRuleGlobe;
begin
  LRules := TXcomRuleGlobe.Create;
  try
    Assert.IsNull(TXcomPolygonLandMap.FindPolygon(LRules, 1.0, 0.5));
    Assert.IsNull(LegacyPolygonFromLonLat(LRules, 1.0, 0.5));
  finally
    LRules.Free;
  end;
end;

procedure TTestXcomPolygonLookupParity.DovrebbeDareLoStessoRisultatoDiInsideLandDellaMappaDelleTerre;
var
  LRules: TXcomRuleGlobe;
  LMap: IXcomLandMap;
  LProbe: Integer;
  LLon, LLat: Double;
begin
  RandSeed := 2590;
  LRules := TXcomRuleGlobe.Create;
  try
    FillRules(LRules, 30);
    LMap := TXcomPolygonLandMap.Create(LRules);
    for LProbe := 1 to 5000 do
    begin
      LLon := Random * 2 * Pi;
      LLat := (Random - 0.5) * Pi;
      Assert.AreEqual(Assigned(LegacyPolygonFromLonLat(LRules, LLon, LLat)), LMap.InsideLand(LLon, LLat));
    end;
  finally
    LRules.Free;
  end;
end;

end.
