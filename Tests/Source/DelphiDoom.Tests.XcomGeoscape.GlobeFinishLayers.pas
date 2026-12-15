{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the globe with the finish in true color (issue    }
{  212): off by default and then the frame is the one of before; on, only the  }
{  pixels of the globe change and only in true color, and the picture of the   }
{  game stays the one of the 8 bit path                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomGeoscape.GlobeFinishLayers;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.Xcom.Types,
  DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf, DelphiDoom.XcomEngine.Options,
  DelphiDoom.XcomEngine.Screen, DelphiDoom.XcomEngine.TrueColor.Intf, DelphiDoom.XcomEngine.TrueColorComposer,
  DelphiDoom.XcomEngine.MemoryTrueColorVideoDevice, DelphiDoom.XcomEngine.GlobeOptions, DelphiDoom.XcomSave.SavedGame,
  DelphiDoom.XcomSave.RulesetRules, DelphiDoom.XcomGeoscape.Globe, DelphiDoom.Tests.XcomGeoscape.World,
  DelphiDoom.Tests.XcomGeoscape.Host, DelphiDoom.Tests.XcomGeoscape.GlobeDetail,
  DelphiDoom.Tests.XcomGeoscape.OptionsHost;

type
  [TestFixture]
  [Category('XcomGeoscape')]
  TTestXcomGlobeFinishLayers = class
  strict private
    const
      GLOBE_WIDTH = 256;
      GLOBE_HEIGHT = 200;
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
    procedure NeedData;
    procedure Make(AScale: Integer; ATrueColor: Boolean);
    procedure Release;
    function Shoot(AScale: Integer; ATrueColor: Boolean; out ADisplay: TBytes): TXcomTrueColorPixels;
    procedure TurnOn(AAtmosphere, AClouds, ACityLights: Boolean);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('doppio', '2')]
    [TestCase('quadruplo', '4')]
    procedure ConLeOpzioniSpenteIlFotogrammaDovrebbeEssereQuelloDiSempre(AScale: Integer);
    [Test]
    [TestCase('atmosfera', '1,0,0')]
    [TestCase('nuvole', '0,1,0')]
    [TestCase('luci', '0,0,1')]
    [TestCase('tutti', '1,1,1')]
    procedure UnaOpzioneAccesaDovrebbeCambiareSoloIPixelDelGlobo(AAtmosphere, AClouds, ACityLights: Integer);
    [Test]
    procedure LImmagineDelGiocoNonDovrebbeCambiareConIlVelo;
    [Test]
    procedure SenzaDisegnoATrentaDueBitLeOpzioniNonDovrebberoFareNulla;
    [Test]
    procedure UnFotogrammoIdenticoNonDovrebbeRicomporreNessunaRiga;
  end;

implementation

uses
  DelphiDoom.Xcom.Palette, DelphiDoom.XcomMod.Random, DelphiDoom.XcomSave.NewGame,
  DelphiDoom.XcomSave.DefaultSettings, DelphiDoom.XcomSave.Settings.Intf, DelphiDoom.XcomEngine.ExtraOptions.Intf;

{ TTestXcomGlobeFinishLayers }

procedure TTestXcomGlobeFinishLayers.Setup;
begin
  FWorld := TXcomGeoWorld.Create;
  FOptions := TXcomOptions.Create;
  FHost := TXcomOptionsHost.Create;
  FHost.TheOptions := FOptions;
  FDevice := TXcomMemoryTrueColorVideoDevice.Create;
  FDeviceRef := FDevice;
end;

procedure TTestXcomGlobeFinishLayers.TearDown;
begin
  Release;
  FDeviceRef := nil;
  FHost.Free;
  FOptions.Free;
  FWorld.Free;
end;

procedure TTestXcomGlobeFinishLayers.NeedData;
begin
  if not FWorld.HasData then
    TTestSkip.Ignore('the data of the game is not on this machine');
end;

procedure TTestXcomGlobeFinishLayers.Release;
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

procedure TTestXcomGlobeFinishLayers.Make(AScale: Integer; ATrueColor: Boolean);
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
  FOptions.DisplayWidth := 320 * AScale;
  FOptions.DisplayHeight := 200 * AScale;
  FOptions.BaseXResolution := 320;
  FOptions.BaseYResolution := 200;
  FComposer := nil;
  if ATrueColor then
    FComposer := TXcomTrueColorComposer.Create(FDevice);
  FScreen := TXcomScreen.Create(FOptions, FDeviceRef, FComposer);
  FScreen.SetPalette(@FColors[0], 0, 256);
  FHost.TheScreen := FScreen;
  FRules := TXcomRulesetRules.Create(FWorld.Rules.Ruleset);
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

function TTestXcomGlobeFinishLayers.Shoot(AScale: Integer; ATrueColor: Boolean;
  out ADisplay: TBytes): TXcomTrueColorPixels;
begin
  Release;
  Make(AScale, ATrueColor);
  FScreen.Clear;
  FGlobe.Blit(FScreen.GetSurface);
  FScreen.Flip;
  ADisplay := Copy(FScreen.DisplayPixels);
  Result := Copy(FDevice.TrueColorPixels);
end;

procedure TTestXcomGlobeFinishLayers.TurnOn(AAtmosphere, AClouds, ACityLights: Boolean);
var
  LRows: IXcomExtraOptions;
begin
  LRows := TXcomGlobeOptions.Create(FOptions);
  LRows.SetOn(0, AAtmosphere);
  LRows.SetOn(1, AClouds);
  LRows.SetOn(2, ACityLights);
end;

procedure TTestXcomGlobeFinishLayers.ConLeOpzioniSpenteIlFotogrammaDovrebbeEssereQuelloDiSempre(AScale: Integer);
var
  LDisplay: TBytes;
  LFirst: TXcomTrueColorPixels;
  LSecond: TXcomTrueColorPixels;
  LIndex: Integer;
begin
  NeedData;
  LFirst := Shoot(AScale, True, LDisplay);
  TurnOn(False, False, False);
  LSecond := Shoot(AScale, True, LDisplay);
  Assert.AreEqual(Length(LFirst), Length(LSecond));
  for LIndex := 0 to High(LFirst) do
    if LFirst[LIndex] <> LSecond[LIndex] then
      Assert.Fail(Format('pixel %d', [LIndex]));
end;

procedure TTestXcomGlobeFinishLayers.UnaOpzioneAccesaDovrebbeCambiareSoloIPixelDelGlobo(AAtmosphere, AClouds,
  ACityLights: Integer);
var
  LDisplay: TBytes;
  LOff: TXcomTrueColorPixels;
  LOn: TXcomTrueColorPixels;
  LIndex: Integer;
  LChanged: Integer;
begin
  NeedData;
  LOff := Shoot(2, True, LDisplay);
  TurnOn(AAtmosphere <> 0, AClouds <> 0, ACityLights <> 0);
  LOn := Shoot(2, True, LDisplay);
  LChanged := 0;
  for LIndex := 0 to High(LOff) do
    if LOff[LIndex] <> LOn[LIndex] then
    begin
      Inc(LChanged);
      // the globe is the rectangle of 256 x 200 pixels of the game at the top left corner
      Assert.IsTrue(((LIndex mod 640) < GLOBE_WIDTH * 2) and ((LIndex div 640) < GLOBE_HEIGHT * 2),
        Format('pixel %d fuori dal globo', [LIndex]));
    end;
  // the lights can be all on the day side at this hour: the other effects always show
  if ACityLights = 0 then
    Assert.IsTrue(LChanged > 100, Format('pixel cambiati: %d', [LChanged]));
end;

procedure TTestXcomGlobeFinishLayers.LImmagineDelGiocoNonDovrebbeCambiareConIlVelo;
var
  LDisplayOff: TBytes;
  LDisplayOn: TBytes;
  LIndex: Integer;
begin
  NeedData;
  Shoot(2, True, LDisplayOff);
  TurnOn(True, True, True);
  Shoot(2, True, LDisplayOn);
  Assert.AreEqual(Length(LDisplayOff), Length(LDisplayOn));
  for LIndex := 0 to High(LDisplayOff) do
    if LDisplayOff[LIndex] <> LDisplayOn[LIndex] then
      Assert.Fail(Format('pixel %d dello schermo a indici', [LIndex]));
end;

procedure TTestXcomGlobeFinishLayers.SenzaDisegnoATrentaDueBitLeOpzioniNonDovrebberoFareNulla;
var
  LDisplayOff: TBytes;
  LDisplayOn: TBytes;
  LIndex: Integer;
begin
  NeedData;
  Shoot(2, False, LDisplayOff);
  TurnOn(True, True, True);
  Shoot(2, False, LDisplayOn);
  Assert.AreEqual(Length(LDisplayOff), Length(LDisplayOn));
  for LIndex := 0 to High(LDisplayOff) do
    if LDisplayOff[LIndex] <> LDisplayOn[LIndex] then
      Assert.Fail(Format('pixel %d dello schermo a indici', [LIndex]));
end;

procedure TTestXcomGlobeFinishLayers.UnFotogrammoIdenticoNonDovrebbeRicomporreNessunaRiga;
begin
  NeedData;
  Release;
  TurnOn(True, True, True);
  Make(2, True);
  FScreen.Clear;
  FGlobe.Blit(FScreen.GetSurface);
  FScreen.Flip;
  FScreen.Clear;
  FGlobe.Blit(FScreen.GetSurface);
  FScreen.Flip;
  Assert.AreEqual(0, (FComposer as TXcomTrueColorComposer).ComposedRows);
end;

end.
