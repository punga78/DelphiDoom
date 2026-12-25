{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the mode and the ramp of a     }
{  screen that is a fake                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.VideoOutput;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Quake3.Screen.Intf,
  DelphiDoom.Quake3.Video.Intf, DelphiDoom.Tests.Quake3.ModeScreenFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3VideoOutput = class
  strict private
    FCVars: IQ3CVarSystem;
    FScreen: TQ3FakeModeScreen;
    FScreenKeeper: IQ3Screen;
    FVideo: IQ3VideoOutput;
    function Apply: TQ3RenderStartup;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure InFinestraNonDovrebbeToccareLaRampa;
    [Test]
    procedure ASchermoInteroDovrebbeDareLeMisureDelMonitorEMettereLaRampa;
    [Test]
    procedure ConRIgnoreHwGammaNonDovrebbeToccareLaRampa;
    [Test]
    procedure TornandoInFinestraDovrebbeRimettereLaRampa;
    [Test]
    procedure UnoSchermoSenzaModiDovrebbeRestareA640;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.Q3.CVarSystem, DelphiDoom.Quake3.Video.Mode, DelphiDoom.Quake3.Video.Output,
  DelphiDoom.Tests.Quake3.ScreenFake;

procedure TTestQ3VideoOutput.Setup;
begin
  FCVars := TQ3CVarSystem.Create;
  FCVars.Init;
  TQ3VideoMode.Register(FCVars);
  FScreen := TQ3FakeModeScreen.Create(nil);
  FScreenKeeper := FScreen;
  FVideo := TQ3VideoOutput.Create(FScreenKeeper, FCVars, nil);
end;

procedure TTestQ3VideoOutput.TearDown;
begin
  FVideo := nil;
  FScreenKeeper := nil;
  FCVars := nil;
end;

function TTestQ3VideoOutput.Apply: TQ3RenderStartup;
begin
  Result := TQ3RenderStartup.Defaults;
  FVideo.Apply(Result);
end;

procedure TTestQ3VideoOutput.InFinestraNonDovrebbeToccareLaRampa;
var
  LStartup: TQ3RenderStartup;
begin
  FCVars.Set2('r_mode', '4', True);
  LStartup := Apply;
  Assert.AreEqual('800x600 W', FScreen.Modes.Text.Trim);
  Assert.AreEqual(800, LStartup.VidWidth);
  Assert.AreEqual(600, FVideo.Height);
  Assert.IsFalse(LStartup.ColorMappings.Fullscreen);
  Assert.IsFalse(LStartup.ColorMappings.DeviceSupportsGamma);
  Assert.AreEqual(0, FScreen.RampWrites);
end;

procedure TTestQ3VideoOutput.ASchermoInteroDovrebbeDareLeMisureDelMonitorEMettereLaRampa;
var
  LStartup: TQ3RenderStartup;
begin
  FCVars.Set2('r_fullscreen', '1', True);
  LStartup := Apply;
  Assert.AreEqual(1920, LStartup.VidWidth);
  Assert.AreEqual(1080, LStartup.VidHeight);
  Assert.IsTrue(LStartup.ColorMappings.Fullscreen);
  Assert.IsTrue(LStartup.ColorMappings.DeviceSupportsGamma);
  Assert.AreEqual(1, FScreen.RampWrites);
  // one overbright bit: the ramp doubles the light
  Assert.AreEqual<Integer>($1414, FScreen.RampWord(0, 10));
end;

procedure TTestQ3VideoOutput.ConRIgnoreHwGammaNonDovrebbeToccareLaRampa;
begin
  FCVars.Set2('r_fullscreen', '1', True);
  FCVars.Set2('r_ignorehwgamma', '1', True);
  Assert.IsFalse(Apply.ColorMappings.DeviceSupportsGamma);
  Assert.AreEqual(0, FScreen.RampWrites);
end;

procedure TTestQ3VideoOutput.TornandoInFinestraDovrebbeRimettereLaRampa;
begin
  FCVars.Set2('r_fullscreen', '1', True);
  Apply;
  FCVars.Set2('r_fullscreen', '0', True);
  Apply;
  Assert.AreEqual(2, FScreen.RampWrites);
  Assert.AreEqual<Integer>($0A0A, FScreen.RampWord(0, 10));
end;

procedure TTestQ3VideoOutput.UnoSchermoSenzaModiDovrebbeRestareA640;
var
  LStartup: TQ3RenderStartup;
begin
  FVideo := TQ3VideoOutput.Create(TQ3FakeScreen.Create(nil), FCVars, nil);
  FCVars.Set2('r_mode', '6', True);
  FCVars.Set2('r_fullscreen', '1', True);
  LStartup := Apply;
  Assert.AreEqual(640, LStartup.VidWidth);
  Assert.AreEqual(480, LStartup.VidHeight);
  Assert.IsFalse(LStartup.ColorMappings.Fullscreen);
end;

end.
