{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the cvars R_Init reads         }
{                                                                              }
{  The behaviour is that of R_Register, AssertCvarRange (tr_init.c) and        }
{  R_SetColorMappings (tr_image.c) of the Quake III Arena GPL Source Code      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.RendererCvars;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Intf,
  DelphiDoom.Tests.Q3Host.Support;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3RendererCvars = class
  strict private
    FCVars: IQ3CVarSystem;
    FPrinted: TQ3RecordingConsole;
    FPrint: IQ3HostConsole;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRegistrareICvarConIDefaultDiTrInit;
    [Test]
    procedure UnPicmipCambiatoDovrebbeValereSoloAlRiavvio;
    [Test]
    procedure DovrebbeTenerePicmipFraZeroESedici;
    [Test]
    procedure DovrebbeRiscrivereGammaEIntensityFuoriDaiLimiti;
    [Test]
    procedure UnaFinestraDovrebbeMettereIlGammaNeiTexel;
  end;

implementation

uses
  DelphiDoom.Console.Q3.CVarSystem, DelphiDoom.Console.Q3.Types, DelphiDoom.Q3Render.Texture.Types,
  DelphiDoom.Quake3.Renderer.Cvars;

procedure TTestQ3RendererCvars.Setup;
begin
  FCVars := TQ3CVarSystem.Create;
  FCVars.Init;
  FPrinted := TQ3RecordingConsole.Create(nil);
  FPrint := FPrinted;
end;

procedure TTestQ3RendererCvars.TearDown;
begin
  FPrint := nil;
  FCVars := nil;
end;

procedure TTestQ3RendererCvars.DovrebbeRegistrareICvarConIDefaultDiTrInit;
var
  LStartup: TQ3RenderStartup;
begin
  LStartup := TQ3RendererCvars.Read(FCVars, FPrint, False);
  Assert.AreEqual(1, LStartup.PicMip);
  Assert.AreEqual(1, LStartup.ColorMappings.OverBrightBits);
  Assert.AreEqual(Single(1), LStartup.ColorMappings.Gamma);
  Assert.AreEqual(Single(1), LStartup.ColorMappings.Intensity);
  Assert.IsTrue(LStartup.ColorMappings.Fullscreen, 'senza schermo: lo schermo intero dei golden');
  Assert.IsTrue((FCVars.Find('r_picmip').Flags and Q3_CVAR_LATCH) <> 0);
  Assert.IsTrue((FCVars.Find('r_intensity').Flags and Q3_CVAR_LATCH) <> 0, 'r_intensity e'' CVAR_LATCH');
  Assert.IsTrue((FCVars.Find('r_gamma').Flags and Q3_CVAR_ARCHIVE) <> 0);
  Assert.IsFalse(LStartup.FlaresOf().Enabled, 'r_flares 0');
  Assert.AreEqual(Single(40), LStartup.FlaresOf().Size);
  Assert.AreEqual(Single(7), LStartup.FlaresOf().Fade);
  Assert.IsTrue((FCVars.Find('r_flares').Flags and Q3_CVAR_ARCHIVE) <> 0);
  Assert.IsTrue((FCVars.Find('r_flareSize').Flags and Q3_CVAR_CHEAT) <> 0);
  Assert.IsTrue((FCVars.Find('r_flareFade').Flags and Q3_CVAR_CHEAT) <> 0);
  // read at every frame
  FCVars.Set2('r_flares', '1', True);
  Assert.IsTrue(LStartup.FlaresOf().Enabled);
  Assert.AreEqual('', FPrinted.Texts.Text);
end;

procedure TTestQ3RendererCvars.UnPicmipCambiatoDovrebbeValereSoloAlRiavvio;
begin
  TQ3RendererCvars.Register(FCVars);
  // "set r_picmip 0" from the console: a latched value
  FCVars.Set2('r_picmip', '0', False);
  Assert.AreEqual(1, FCVars.VariableIntegerValue('r_picmip'), 'fino al riavvio resta 1');
  Assert.AreEqual(0, TQ3RendererCvars.Read(FCVars, FPrint, True).PicMip, 'R_Register lo applica');
end;

procedure TTestQ3RendererCvars.DovrebbeTenerePicmipFraZeroESedici;
begin
  TQ3RendererCvars.Register(FCVars);
  FCVars.Set2('r_picmip', '20', True);
  Assert.AreEqual(16, TQ3RendererCvars.Read(FCVars, FPrint, True).PicMip);
  Assert.AreEqual('16.000000', string(FCVars.VariableString('r_picmip')));
  Assert.Contains(FPrinted.Texts.Text, 'WARNING: cvar ''r_picmip'' out of range (20.000000 > 16.000000)');
  FCVars.Set2('r_picmip', '-2', True);
  Assert.AreEqual(0, TQ3RendererCvars.Read(FCVars, FPrint, True).PicMip);
end;

procedure TTestQ3RendererCvars.DovrebbeRiscrivereGammaEIntensityFuoriDaiLimiti;
var
  LStartup: TQ3RenderStartup;
begin
  TQ3RendererCvars.Register(FCVars);
  FCVars.Set2('r_gamma', '5', True);
  FCVars.Set2('r_intensity', '0.5', True);
  LStartup := TQ3RendererCvars.Read(FCVars, FPrint, True);
  Assert.AreEqual('3.0', string(FCVars.VariableString('r_gamma')));
  Assert.AreEqual('1', string(FCVars.VariableString('r_intensity')));
  Assert.AreEqual(Single(3), LStartup.ColorMappings.Gamma);
  Assert.AreEqual(Single(1), LStartup.ColorMappings.Intensity);
  FCVars.Set2('r_gamma', '0.2', True);
  TQ3RendererCvars.Read(FCVars, FPrint, True);
  Assert.AreEqual('0.5', string(FCVars.VariableString('r_gamma')));
end;

procedure TTestQ3RendererCvars.UnaFinestraDovrebbeMettereIlGammaNeiTexel;
var
  LStartup: TQ3RenderStartup;
begin
  TQ3RendererCvars.Register(FCVars);
  FCVars.Set2('r_gamma', '1.5', True);
  LStartup := TQ3RendererCvars.Read(FCVars, FPrint, True);
  Assert.IsFalse(LStartup.ColorMappings.DeviceSupportsGamma, 'la rampa dello schermo non si tocca');
  Assert.IsFalse(LStartup.ColorMappings.Fullscreen);
  Assert.AreEqual(Single(1.5), LStartup.ColorMappings.Gamma);
  Assert.AreEqual(1, LStartup.ColorMappings.OverBrightBits, 'il cvar; R_SetColorMappings lo porta a 0 in finestra');
end;

end.
