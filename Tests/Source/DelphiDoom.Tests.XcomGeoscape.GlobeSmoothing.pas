{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the globe that turns to the place it centers on   }
{  and of the flights drawn between two steps (issue 208): off by default and  }
{  then the frame is the one of before; on, the saved game has the new center  }
{  at once and only the picture turns                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeSmoothing;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.Xcom.Types,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.Options,
  DelphiDoom.XcomEngine.Screen, DelphiDoom.XcomEngine.TrueColor.Intf, DelphiDoom.XcomEngine.TrueColorComposer,
  DelphiDoom.XcomEngine.MemoryTrueColorVideoDevice, DelphiDoom.XcomSave.SavedGame,
  DelphiDoom.XcomSave.RulesetRules, DelphiDoom.XcomGeoscape.Globe, DelphiDoom.Tests.XcomGeoscape.World,
  DelphiDoom.Tests.XcomGeoscape.OptionsHost;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeSmoothing = class
  strict private
    const
      GLOBE_WIDTH = 256;
      GLOBE_HEIGHT = 200;
      /// <summary>How far the tests center the globe from where the new game has it (radians)</summary>
      MOVE_LONGITUDE = 0.5;
      MOVE_LATITUDE = 0.2;
    var
      FWorld: TXcomGeoWorld;
      FRules: TXcomRulesetRules;
      FSave: TXcomSavedGame;
      FHost: TXcomOptionsHost;
      FOptions: TXcomOptions;
      FDevice: TXcomMemoryTrueColorVideoDevice;
      FDeviceRef: IXcomVideoDevice;
      FComposer: IXcomFrameComposer;
      FScreen: TXcomScreen;
      FGlobe: TXcomGlobe;
      FColors: TXcomColors;
      FScale: Integer;
      FTrueColor: Boolean;
    procedure NeedData;
    procedure Make;
    procedure Release;
    /// <summary>A frame of the game: the picture of the screen, or the frame in true color as bytes</summary>
    function Frame: TBytes;
    procedure TurnOn(const AId: string);
    /// <summary>The frame of a globe that jumped to the new center, without the options</summary>
    function JumpedFrame: TBytes;
    procedure CheckSame(const AExpected, AActual: TBytes; const AWhat: string);
    function Differs(const ALeft, ARight: TBytes): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ConLeOpzioniSpenteLaCentraturaDovrebbeSaltareSubito;
    [Test]
    procedure IlSalvataggioDovrebbeAvereSubitoIlCentroNuovo;
    [Test]
    [TestCase('otto bit', '1,0')]
    [TestCase('colori a 2x', '2,1')]
    procedure IlGloboDovrebbeGirareVersoIlCentroNuovo(AScale, ATrueColor: Integer);
    [Test]
    procedure ITastiDovrebberoRipartireDaDoveSiVede;
    [Test]
    procedure SenzaVoliInMovimentoIVoliFluidiNonDovrebberoCambiareIlFotogramma;
  end;

implementation

uses
  DelphiDoom.Xcom.Palette, DelphiDoom.XcomMod.Random, DelphiDoom.XcomSave.NewGame,
  DelphiDoom.XcomSave.DefaultSettings, DelphiDoom.XcomSave.Settings.Intf, DelphiDoom.XcomEngine.SmoothingOptions,
  DelphiDoom.XcomGeoscape.GlobeGlide;

procedure TTestXcomGlobeSmoothing.Setup;
begin
  FWorld := TXcomGeoWorld.Create;
  FOptions := TXcomOptions.Create;
  FHost := TXcomOptionsHost.Create;
  FHost.TheOptions := FOptions;
  FDevice := TXcomMemoryTrueColorVideoDevice.Create;
  FDeviceRef := FDevice;
  FScale := 1;
  FTrueColor := False;
end;

procedure TTestXcomGlobeSmoothing.TearDown;
begin
  Release;
  FDeviceRef := nil;
  FHost.Free;
  FOptions.Free;
  FWorld.Free;
end;

procedure TTestXcomGlobeSmoothing.NeedData;
begin
  if not FWorld.HasData then
    TTestSkip.Ignore('the data of the game is not on this machine');
end;

procedure TTestXcomGlobeSmoothing.Release;
begin
  FGlobe.Free;
  FGlobe := nil;
  FScreen.Free;
  FScreen := nil;
  FComposer := nil;
  FSave.Free;
  FSave := nil;
  FRules.Free;
  FRules := nil;
end;

procedure TTestXcomGlobeSmoothing.Make;
var
  LPalette: TXcomPalette;
  LIndex: Integer;
  LSettings: IXcomSaveSettings;
  LRandom: IXcomRandom;
  LNewGame: TXcomNewGame;
begin
  LPalette := FWorld.GeoscapePalette;
  for LIndex := 0 to 255 do
    FColors[LIndex] := LPalette.Colors[LIndex];
  FOptions.DisplayWidth := 320 * FScale;
  FOptions.DisplayHeight := 200 * FScale;
  FOptions.BaseXResolution := 320;
  FOptions.BaseYResolution := 200;
  FComposer := nil;
  if FTrueColor then
    FComposer := TXcomTrueColorComposer.Create(FDevice);
  FScreen := TXcomScreen.Create(FOptions, FDeviceRef, FComposer);
  FScreen.SetPalette(@FColors[0], 0, 256);
  FHost.TheScreen := FScreen;
  FRules := TXcomRulesetRules.Create(FWorld.Rules.Ruleset);
  // in variables: an object made inside the argument of a const interface parameter is not counted
  LSettings := TXcomDefaultSaveSettings.Create;
  LRandom := TXcomRandom.Create(1);
  LNewGame := TXcomNewGame.Create(FWorld.Rules.Ruleset, FRules, LSettings, LRandom);
  try
    FSave := LNewGame.NewSave;
  finally
    LNewGame.Free;
  end;
  FGlobe := TXcomGlobe.Create(FHost, FSave, FWorld.Rules.Ruleset, FWorld.Rules.GetSurfaceSet('TEXTURE.DAT'),
    FWorld.Rules.GetSurfaceSet('GlobeMarkers'), GLOBE_WIDTH div 2, GLOBE_HEIGHT div 2, GLOBE_WIDTH, GLOBE_HEIGHT,
    0, 0);
  FGlobe.SetPalette(@FColors[0], 0, 256);
end;

function TTestXcomGlobeSmoothing.Frame: TBytes;
var
  LPixels: TXcomTrueColorPixels;
begin
  FScreen.Clear;
  FGlobe.Blit(FScreen.GetSurface);
  FScreen.Flip;
  if not FTrueColor then
    Exit(Copy(FScreen.GetSurface.Pixels));
  LPixels := FDevice.TrueColorPixels;
  SetLength(Result, Length(LPixels) * SizeOf(Cardinal));
  if Length(LPixels) > 0 then
    Move(LPixels[0], Result[0], Length(Result));
end;

procedure TTestXcomGlobeSmoothing.TurnOn(const AId: string);
begin
  FOptions.UnknownOptions.AddOrSetValue(AId, 'true');
end;

function TTestXcomGlobeSmoothing.JumpedFrame: TBytes;
begin
  Release;
  Make;
  FGlobe.Center(FGlobe.CenterLongitude + MOVE_LONGITUDE, FGlobe.CenterLatitude + MOVE_LATITUDE);
  Result := Frame;
  Release;
end;

function TTestXcomGlobeSmoothing.Differs(const ALeft, ARight: TBytes): Boolean;
begin
  Result := (Length(ALeft) <> Length(ARight)) or ((Length(ALeft) > 0)
    and not CompareMem(@ALeft[0], @ARight[0], Length(ALeft)));
end;

procedure TTestXcomGlobeSmoothing.CheckSame(const AExpected, AActual: TBytes; const AWhat: string);
var
  LIndex: Integer;
begin
  Assert.AreEqual(Length(AExpected), Length(AActual), AWhat);
  for LIndex := 0 to High(AExpected) do
    if AExpected[LIndex] <> AActual[LIndex] then
      Assert.Fail(Format('%s: byte %d', [AWhat, LIndex]));
end;

procedure TTestXcomGlobeSmoothing.ConLeOpzioniSpenteLaCentraturaDovrebbeSaltareSubito;
var
  LJumped: TBytes;
  LBefore: TBytes;
begin
  NeedData;
  LJumped := JumpedFrame;
  Make;
  LBefore := Frame;
  FGlobe.Center(FGlobe.CenterLongitude + MOVE_LONGITUDE, FGlobe.CenterLatitude + MOVE_LATITUDE);
  CheckSame(LJumped, Frame, 'subito dopo la centratura');
  Assert.IsTrue(Differs(LBefore, LJumped), 'la centratura non ha mosso il globo');
end;

procedure TTestXcomGlobeSmoothing.IlSalvataggioDovrebbeAvereSubitoIlCentroNuovo;
var
  LLongitude: Double;
  LLatitude: Double;
begin
  NeedData;
  TurnOn(TXcomSmoothingOptions.SMOOTH_GLOBE_ID);
  Make;
  Frame;
  LLongitude := FGlobe.CenterLongitude + MOVE_LONGITUDE;
  LLatitude := FGlobe.CenterLatitude + MOVE_LATITUDE;
  FGlobe.Center(LLongitude, LLatitude);
  Frame;
  Assert.AreEqual(LLongitude, FSave.GlobeLongitude, 0.0);
  Assert.AreEqual(LLatitude, FSave.GlobeLatitude, 0.0);
  Assert.AreEqual(LLongitude, FGlobe.CenterLongitude, 0.0);
  Assert.AreEqual(LLatitude, FGlobe.CenterLatitude, 0.0);
end;

procedure TTestXcomGlobeSmoothing.IlGloboDovrebbeGirareVersoIlCentroNuovo(AScale, ATrueColor: Integer);
var
  LJumped: TBytes;
  LBefore: TBytes;
  LHalfway: TBytes;
begin
  NeedData;
  FScale := AScale;
  FTrueColor := ATrueColor <> 0;
  LJumped := JumpedFrame;
  TurnOn(TXcomSmoothingOptions.SMOOTH_GLOBE_ID);
  Make;
  LBefore := Frame;
  FGlobe.Center(FGlobe.CenterLongitude + MOVE_LONGITUDE, FGlobe.CenterLatitude + MOVE_LATITUDE);
  // the first frame after the jump: the picture (and the finer globe) is still where it was
  CheckSame(LBefore, Frame, 'primo fotogramma');
  FHost.Advance(TXcomGlobeGlide.DURATION div 2);
  LHalfway := Frame;
  Assert.IsTrue(Differs(LHalfway, LBefore), 'a meta'' il globo non si e'' mosso');
  Assert.IsTrue(Differs(LHalfway, LJumped), 'a meta'' il globo e'' gia'' arrivato');
  FHost.Advance(TXcomGlobeGlide.DURATION div 2);
  CheckSame(LJumped, Frame, 'alla fine');
  // and it stays there
  FHost.Advance(100);
  CheckSame(LJumped, Frame, 'dopo la fine');
end;

procedure TTestXcomGlobeSmoothing.ITastiDovrebberoRipartireDaDoveSiVede;
var
  LOldLongitude: Double;
  LNewLongitude: Double;
begin
  NeedData;
  TurnOn(TXcomSmoothingOptions.SMOOTH_GLOBE_ID);
  Make;
  Frame;
  LOldLongitude := FGlobe.CenterLongitude;
  LNewLongitude := LOldLongitude + MOVE_LONGITUDE;
  FGlobe.Center(LNewLongitude, FGlobe.CenterLatitude + MOVE_LATITUDE);
  Frame;
  FHost.Advance(TXcomGlobeGlide.DURATION div 3);
  Frame;
  // a third of the time: two thirds of the time are left, four ninths of the turn
  FGlobe.RotateRight;
  FHost.Advance(10);
  FGlobe.Think;
  FGlobe.RotateStop;
  Assert.IsTrue(FSave.GlobeLongitude > LOldLongitude, 'la rotazione e'' partita da prima del salto');
  Assert.IsTrue(FSave.GlobeLongitude < LNewLongitude - 0.1, 'la rotazione e'' partita dal centro nuovo');
  Assert.AreEqual(FSave.GlobeLongitude, FGlobe.CenterLongitude, 0.0);
end;

procedure TTestXcomGlobeSmoothing.SenzaVoliInMovimentoIVoliFluidiNonDovrebberoCambiareIlFotogramma;
var
  LOff: TBytes;
begin
  NeedData;
  Make;
  LOff := Frame;
  Release;
  TurnOn(TXcomSmoothingOptions.SMOOTH_FLIGHTS_ID);
  Make;
  CheckSame(LOff, Frame, 'primo fotogramma');
  FHost.Advance(100);
  CheckSame(LOff, Frame, 'secondo fotogramma');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomGlobeSmoothing);

end.
