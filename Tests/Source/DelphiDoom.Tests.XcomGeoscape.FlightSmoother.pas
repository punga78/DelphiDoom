{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the crafts and UFOs drawn between two steps of    }
{  the time of the geoscape (issue 208): one step late, never past the place   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.FlightSmoother;

interface

uses
  DUnitX.TestFramework, DelphiDoom.XcomGeoscape.FlightSmoother;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomFlightSmoother = class
  strict private
    const
      EPSILON = 1E-12;
    var
      FSmoother: TXcomFlightSmoother;
    /// <summary>A frame that tells where the target AKey is</summary>
    procedure Frame(AMilliseconds: Cardinal; AKey: Pointer; ALongitude, ALatitude: Double);
    procedure CheckDrawnAt(AKey: Pointer; ATrueLongitude, ATrueLatitude, AExpectedLongitude,
      AExpectedLatitude: Double);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnBersaglioMaiDettoDovrebbeRestareDovE;
    [Test]
    procedure UnBersaglioNuovoDovrebbeEssereDisegnatoDovE;
    [Test]
    procedure UnaMossaDovrebbeEssereDisegnataInUnPassoDalPostoDiPrima;
    [Test]
    procedure IlPassoDovrebbeDurareIlTempoTraDueMosse;
    [Test]
    procedure UnBersaglioFermoNonDovrebbeAndareOltreIlSuoPosto;
    [Test]
    procedure UnSaltoLungoNonDovrebbeEssereSeguito;
    [Test]
    procedure LaLongitudineDovrebbePassareDallaParteCorta;
    [Test]
    procedure UnBersaglioNonPiuDettoDovrebbeEssereDimenticato;
    [Test]
    procedure DueBersagliDovrebberoMuoversiOgnunoPerConto;
    [Test]
    procedure MossoDovrebbeValereAncheDopoUnSaltoESoloPerIlSuoFotogramma;
  end;

implementation

uses
  System.Math, DelphiDoom.XcomGeoscape.GlobeGlide;

const
  // the keys are only compared, never read: any distinct pointer will do
  KEY_CRAFT = Pointer(1);
  KEY_UFO = Pointer(2);

procedure TTestXcomFlightSmoother.Setup;
begin
  FSmoother := TXcomFlightSmoother.Create;
end;

procedure TTestXcomFlightSmoother.TearDown;
begin
  FSmoother.Free;
end;

procedure TTestXcomFlightSmoother.Frame(AMilliseconds: Cardinal; AKey: Pointer; ALongitude, ALatitude: Double);
begin
  FSmoother.BeginFrame(AMilliseconds);
  FSmoother.Observe(AKey, ALongitude, ALatitude);
  FSmoother.EndFrame;
end;

procedure TTestXcomFlightSmoother.CheckDrawnAt(AKey: Pointer; ATrueLongitude, ATrueLatitude, AExpectedLongitude,
  AExpectedLatitude: Double);
var
  LLongitude: Double;
  LLatitude: Double;
begin
  LLongitude := ATrueLongitude;
  LLatitude := ATrueLatitude;
  FSmoother.Position(AKey, LLongitude, LLatitude);
  Assert.AreEqual(AExpectedLongitude, LLongitude, EPSILON, 'longitudine');
  Assert.AreEqual(AExpectedLatitude, LLatitude, EPSILON, 'latitudine');
end;

procedure TTestXcomFlightSmoother.UnBersaglioMaiDettoDovrebbeRestareDovE;
begin
  FSmoother.BeginFrame(0);
  CheckDrawnAt(KEY_CRAFT, 1.25, -0.5, 1.25, -0.5);
  Assert.IsFalse(FSmoother.Moving);
end;

procedure TTestXcomFlightSmoother.UnBersaglioNuovoDovrebbeEssereDisegnatoDovE;
begin
  Frame(1000, KEY_CRAFT, 1.0, 0.5);
  CheckDrawnAt(KEY_CRAFT, 1.0, 0.5, 1.0, 0.5);
  Assert.IsFalse(FSmoother.Moving);
  Assert.AreEqual(1, FSmoother.Count);
end;

procedure TTestXcomFlightSmoother.UnaMossaDovrebbeEssereDisegnataInUnPassoDalPostoDiPrima;
begin
  Frame(1000, KEY_CRAFT, 1.0, 0.5);
  Frame(1080, KEY_CRAFT, 1.08, 0.46);
  // one step late: the move starts from where the craft was drawn, and lasts a step of the time
  CheckDrawnAt(KEY_CRAFT, 1.08, 0.46, 1.0, 0.5);
  Assert.IsTrue(FSmoother.Moving);
  Frame(1080 + TXcomFlightSmoother.DEFAULT_STEP div 2, KEY_CRAFT, 1.08, 0.46);
  CheckDrawnAt(KEY_CRAFT, 1.08, 0.46, 1.04, 0.48);
  Frame(1080 + TXcomFlightSmoother.DEFAULT_STEP, KEY_CRAFT, 1.08, 0.46);
  CheckDrawnAt(KEY_CRAFT, 1.08, 0.46, 1.08, 0.46);
  Assert.IsFalse(FSmoother.Moving);
end;

procedure TTestXcomFlightSmoother.IlPassoDovrebbeDurareIlTempoTraDueMosse;
begin
  Frame(1000, KEY_CRAFT, 1.0, 0.0);
  Frame(1080, KEY_CRAFT, 1.1, 0.0);
  Frame(1180, KEY_CRAFT, 1.2, 0.0);
  // the second move came 100 ms after the first: it is drawn in 100 ms, from where the first one arrived
  CheckDrawnAt(KEY_CRAFT, 1.2, 0.0, 1.1, 0.0);
  Frame(1230, KEY_CRAFT, 1.2, 0.0);
  CheckDrawnAt(KEY_CRAFT, 1.2, 0.0, 1.15, 0.0);
  Frame(1280, KEY_CRAFT, 1.2, 0.0);
  CheckDrawnAt(KEY_CRAFT, 1.2, 0.0, 1.2, 0.0);
end;

procedure TTestXcomFlightSmoother.UnBersaglioFermoNonDovrebbeAndareOltreIlSuoPosto;
begin
  Frame(1000, KEY_CRAFT, 1.0, 0.0);
  Frame(1080, KEY_CRAFT, 1.1, 0.0);
  // the craft stopped: whatever the time, it is never drawn past where it is
  Frame(5000, KEY_CRAFT, 1.1, 0.0);
  CheckDrawnAt(KEY_CRAFT, 1.1, 0.0, 1.1, 0.0);
  Assert.IsFalse(FSmoother.Moving);
end;

procedure TTestXcomFlightSmoother.UnSaltoLungoNonDovrebbeEssereSeguito;
begin
  Frame(1000, KEY_CRAFT, 1.0, 0.0);
  Frame(1080, KEY_CRAFT, 1.0 + TXcomFlightSmoother.MAX_ANGLE + 0.1, 0.0);
  CheckDrawnAt(KEY_CRAFT, 1.6, 0.0, 1.0 + TXcomFlightSmoother.MAX_ANGLE + 0.1, 0.0);
  Assert.IsFalse(FSmoother.Moving);
  Frame(1160, KEY_CRAFT, 1.6, TXcomFlightSmoother.MAX_ANGLE + 0.1);
  CheckDrawnAt(KEY_CRAFT, 1.6, 0.6, 1.6, TXcomFlightSmoother.MAX_ANGLE + 0.1);
end;

procedure TTestXcomFlightSmoother.LaLongitudineDovrebbePassareDallaParteCorta;
var
  LLongitude: Double;
  LLatitude: Double;
begin
  Frame(1000, KEY_UFO, 2 * PI - 0.05, 0.0);
  Frame(1080, KEY_UFO, 0.05, 0.0);
  Assert.IsTrue(FSmoother.Moving, 'un passo di 0,1 radianti attraverso il meridiano zero non e'' un salto');
  FSmoother.BeginFrame(1080 + TXcomFlightSmoother.DEFAULT_STEP div 2);
  LLongitude := 0.05;
  LLatitude := 0;
  FSmoother.Position(KEY_UFO, LLongitude, LLatitude);
  Assert.AreEqual(0.0, TXcomGlobeGlide.ShortestTurn(LLongitude), 1E-9);
end;

procedure TTestXcomFlightSmoother.UnBersaglioNonPiuDettoDovrebbeEssereDimenticato;
begin
  FSmoother.BeginFrame(1000);
  FSmoother.Observe(KEY_CRAFT, 1.0, 0.0);
  FSmoother.Observe(KEY_UFO, 2.0, 0.0);
  FSmoother.EndFrame;
  Assert.AreEqual(2, FSmoother.Count);
  // the UFO left the game: the next frame does not tell it
  Frame(1016, KEY_CRAFT, 1.0, 0.0);
  Assert.AreEqual(1, FSmoother.Count);
  CheckDrawnAt(KEY_UFO, 2.5, 0.1, 2.5, 0.1);
end;

procedure TTestXcomFlightSmoother.DueBersagliDovrebberoMuoversiOgnunoPerConto;
begin
  FSmoother.BeginFrame(1000);
  FSmoother.Observe(KEY_CRAFT, 1.0, 0.0);
  FSmoother.Observe(KEY_UFO, 2.0, 0.0);
  FSmoother.EndFrame;
  FSmoother.BeginFrame(1080);
  FSmoother.Observe(KEY_CRAFT, 1.1, 0.0);
  FSmoother.Observe(KEY_UFO, 2.0, 0.0);
  FSmoother.EndFrame;
  FSmoother.BeginFrame(1120);
  FSmoother.Observe(KEY_CRAFT, 1.1, 0.0);
  FSmoother.Observe(KEY_UFO, 2.0, 0.0);
  FSmoother.EndFrame;
  CheckDrawnAt(KEY_CRAFT, 1.1, 0.0, 1.05, 0.0);
  CheckDrawnAt(KEY_UFO, 2.0, 0.0, 2.0, 0.0);
end;

procedure TTestXcomFlightSmoother.MossoDovrebbeValereAncheDopoUnSaltoESoloPerIlSuoFotogramma;
begin
  Frame(1000, KEY_CRAFT, 1.0, 0.0);
  Assert.IsFalse(FSmoother.Moved, 'un bersaglio nuovo non si e'' mosso');
  Frame(1080, KEY_CRAFT, 1.0 + TXcomFlightSmoother.MAX_ANGLE + 0.1, 0.0);
  Assert.IsTrue(FSmoother.Moved, 'il salto');
  Assert.IsFalse(FSmoother.Moving);
  Frame(1096, KEY_CRAFT, 1.0 + TXcomFlightSmoother.MAX_ANGLE + 0.1, 0.0);
  Assert.IsFalse(FSmoother.Moved, 'al fotogramma dopo');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomFlightSmoother);

end.
