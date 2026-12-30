{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineRendererMenuPages                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.RendererMenu.Pages;

{$I Doom32.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.Engine.Renderer.MenuPages.Intf;

type
  /// <summary>
  ///   The values of the page of the light effects, as M_ChangeLightmap* and M_DrawOptionsLightmap of the old m_menu;
  ///   the tables are in TTestRendererMenuGolden
  /// </summary>
  [TestFixture]
  [Category('renderermenu')]
  TTestRendererMenuPages = class(TObject)
  strict private
    FPages: IEngineRendererMenuPages;
    function IdOf(const AName: string): Integer;
    procedure Change(const AName: string; const AChoice: Integer);
    function Text(const AName: string): string;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeGirareTraLePrecisioniDeiVoxel;
    [Test]
    [TestCase('sotto', '-4,LOW,0')]
    [TestCase('sopra', '9,HIGH,2')]
    procedure DovrebbeRiportareNeiLimitiLaPrecisione(const AValue: Integer; const AText: string;
      const AExpected: Integer);
    [Test]
    procedure DovrebbeGirareTraLeCinqueDissolvenze;
    [Test]
    [TestCase('sotto', '-1,LINEAR,0')]
    [TestCase('sopra', '5,SIGMOID,4')]
    procedure DovrebbeRiportareNeiLimitiLaDissolvenza(const AValue: Integer; const AText: string;
      const AExpected: Integer);
    [Test]
    procedure DovrebbeMuovereLIntensitaDiOttoTraILimiti;
    [Test]
    procedure DovrebbePartireDallIntensitaMostrata;
    [Test]
    procedure DovrebbePartireDalValorePredefinitoSeLaPaginaNonEDisegnata;
    [Test]
    procedure DovrebbeFermareLaDistanzaAiLimiti;
    [Test]
    procedure DovrebbeRipristinareIValoriPredefiniti;
  end;

implementation

uses
  System.SysUtils,
  r_softlights,
  r_voxels,
  DelphiDoom.Engine.Renderer.MenuPages,
  DelphiDoom.Engine.Renderer.MenuPages.Types,
  DelphiDoom.Engine.Renderer.MenuProfiles;

const
  ACCURACY = '!Voxel illumination accuracy';
  FADEOUT = '!Fadeout function';
  INTENSITY = '!Color intensity';
  DISTANCE = '!Distance from source';
  RESET = '!Reset to default...';

{ TTestRendererMenuPages }

procedure TTestRendererMenuPages.Setup;
begin
  FPages := TEngineRendererMenuPages.Create(TRendererMenuProfiles.Doom);
  Change(RESET, 0);
end;

function TTestRendererMenuPages.IdOf(const AName: string): Integer;
var
  LItem: TRendererMenuItem;
begin
  for LItem in FPages.Pages[0].Items do
    if LItem.Name = AName then
      Exit(LItem.Id);
  raise EArgumentException.Create(AName);
end;

procedure TTestRendererMenuPages.Change(const AName: string; const AChoice: Integer);
begin
  FPages.Change(IdOf(AName), AChoice);
end;

function TTestRendererMenuPages.Text(const AName: string): string;
begin
  Result := FPages.ValueText(IdOf(AName));
end;

procedure TTestRendererMenuPages.DovrebbeGirareTraLePrecisioniDeiVoxel;
begin
  Assert.AreEqual('NORMAL', Text(ACCURACY));
  Change(ACCURACY, 3);
  Assert.AreEqual('HIGH', Text(ACCURACY));
  Change(ACCURACY, 3);
  Assert.AreEqual('LOW', Text(ACCURACY));
  TRendererVoxels.r_voxellightmapaccuracy := -8;
  Change(ACCURACY, 3);
  Assert.AreEqual(2, TRendererVoxels.r_voxellightmapaccuracy);
end;

procedure TTestRendererMenuPages.DovrebbeRiportareNeiLimitiLaPrecisione(const AValue: Integer; const AText: string;
  const AExpected: Integer);
begin
  TRendererVoxels.r_voxellightmapaccuracy := AValue;
  Assert.AreEqual(AText, Text(ACCURACY));
  Assert.AreEqual(AExpected, TRendererVoxels.r_voxellightmapaccuracy);
end;

procedure TTestRendererMenuPages.DovrebbeGirareTraLeCinqueDissolvenze;
var
  LText: string;
begin
  for LText in TArray<string>.Create('LINEAR', 'CURVED', 'PERSIST', 'COSINE', 'SIGMOID', 'LINEAR') do
  begin
    Assert.AreEqual(LText, Text(FADEOUT));
    Change(FADEOUT, 4);
  end;
end;

procedure TTestRendererMenuPages.DovrebbeRiportareNeiLimitiLaDissolvenza(const AValue: Integer; const AText: string;
  const AExpected: Integer);
begin
  TRendererSoftLights.r_lightmapfadeoutfunc := AValue;
  Assert.AreEqual(AText, Text(FADEOUT));
  Assert.AreEqual(AExpected, TRendererSoftLights.r_lightmapfadeoutfunc);
end;

procedure TTestRendererMenuPages.DovrebbeMuovereLIntensitaDiOttoTraILimiti;
var
  LCount: Integer;
  LSlider: TRendererMenuSlider;
begin
  LSlider := FPages.Slider(IdOf(INTENSITY));
  Assert.AreEqual(21, LSlider.Width);
  Assert.AreEqual(12, LSlider.Position);
  Assert.AreEqual(29, LSlider.Count);
  Change(INTENSITY, 1);
  Assert.AreEqual(136, TRendererSoftLights.lightmapcolorintensity);
  Assert.AreEqual('106%', Text(INTENSITY));
  for LCount := 1 to 40 do
    Change(INTENSITY, 1);
  Assert.AreEqual(256, TRendererSoftLights.lightmapcolorintensity);
  Assert.AreEqual(28, FPages.Slider(IdOf(INTENSITY)).Position);
  for LCount := 1 to 40 do
    Change(INTENSITY, 0);
  Assert.AreEqual(32, TRendererSoftLights.lightmapcolorintensity);
  Assert.AreEqual('25%', Text(INTENSITY));
end;

procedure TTestRendererMenuPages.DovrebbePartireDallIntensitaMostrata;
begin
  TRendererSoftLights.lightmapcolorintensity := 100;
  Assert.AreEqual(8, FPages.Slider(IdOf(INTENSITY)).Position);
  Change(INTENSITY, 1);
  Assert.AreEqual(104, TRendererSoftLights.lightmapcolorintensity);
end;

procedure TTestRendererMenuPages.DovrebbePartireDalValorePredefinitoSeLaPaginaNonEDisegnata;
begin
  // the old m_menu started from DEFLMCOLORSENSITIVITY div 8 = 16, not from the step of the default (12): kept
  TRendererSoftLights.lightmapcolorintensity := 40;
  Change(INTENSITY, 1);
  Assert.AreEqual(32 + 17 * 8, TRendererSoftLights.lightmapcolorintensity);
end;

procedure TTestRendererMenuPages.DovrebbeFermareLaDistanzaAiLimiti;
var
  LCount: Integer;
begin
  Assert.AreEqual('100%', Text(DISTANCE));
  for LCount := 1 to 20 do
    Change(DISTANCE, 1);
  Assert.AreEqual('200%', Text(DISTANCE));
  Assert.AreEqual(10, FPages.Slider(IdOf(DISTANCE)).Position);
  Assert.AreEqual(11, FPages.Slider(IdOf(DISTANCE)).Count);
  for LCount := 1 to 20 do
    Change(DISTANCE, 0);
  Assert.AreEqual(0, TRendererSoftLights.lightwidthfactor);
end;

procedure TTestRendererMenuPages.DovrebbeRipristinareIValoriPredefiniti;
begin
  TRendererSoftLights.lightmapcolorintensity := 40;
  TRendererSoftLights.lightwidthfactor := 1;
  TRendererSoftLights.r_lightmaponmasked := False;
  TRendererSoftLights.r_lightmaponemitters := True;
  TRendererSoftLights.r_lightmapfadeoutfunc := 3;
  TRendererSoftLights.r_uselightmaps := False;
  TRendererVoxels.r_voxellightmapaccuracy := 0;
  Change(RESET, 0);
  Assert.AreEqual(128, TRendererSoftLights.lightmapcolorintensity);
  Assert.AreEqual(5, TRendererSoftLights.lightwidthfactor);
  Assert.IsTrue(TRendererSoftLights.r_lightmaponmasked);
  Assert.IsFalse(TRendererSoftLights.r_lightmaponemitters);
  Assert.AreEqual(0, TRendererSoftLights.r_lightmapfadeoutfunc);
  Assert.AreEqual(1, TRendererVoxels.r_voxellightmapaccuracy);
  // the switch of the light effects is not one of the defaults
  Assert.IsFalse(TRendererSoftLights.r_uselightmaps);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestRendererMenuPages);

end.
