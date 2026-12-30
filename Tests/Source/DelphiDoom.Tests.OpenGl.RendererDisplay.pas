{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineGlRendererDisplay - the start and the end of a  }
{  frame of D_Display with the OpenGL renderer                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.RendererDisplay;

{$I Doom32.inc}

interface

uses
  System.Classes,
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Engine.Renderer.Display.Intf;

type
  /// <summary>
  ///   The class only calls the routines of the engine: the shims write their names in EventLog and the
  ///   test reads the order, the one of the old D_Display of the d_main.pas with OPENGL (issue #252)
  /// </summary>
  [TestFixture]
  [Category('opengl')]
  TTestOpenGlRendererDisplay = class(TObject)
  strict private const
    SCREEN_WIDTH = 4;
    SCREEN_HEIGHT = 3;
    GUARD_PIXEL = $11223344;
  strict private
    FEvents: TStringList;
    FScreen: TArray<Cardinal>;
    FHiddenCount: Integer;
    FDisplay: IEngineRendererDisplay;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereLoSchermoDelWipePrimaDiContareIlFotogramma;
    [Test]
    procedure DovrebbeAzzerareSoloLoSchermoAlPrimoFotogrammaDelTic;
    [Test]
    procedure DovrebbeLasciareLoSchermoNeiFotogrammiInterpolatiDopoIlPrimo;
    [Test]
    procedure DovrebbeDisegnarePrimaLaVistaEFareIlWipeDaSe;
    [Test]
    procedure DovrebbeNascondereLIconaDelDiscoSoloConLaProcedura;
    [Test]
    procedure DovrebbeChiudereIlFotogrammaConIFinishUpdate;
  end;

implementation

uses
  d_delphi,
  d_net,
  v_data,
  v_video,
  DelphiDoom.Engine.GlRendererDisplay;

{ TTestOpenGlRendererDisplay }

procedure TTestOpenGlRendererDisplay.Setup;
var
  LIndex: Integer;
begin
  FEvents := TStringList.Create;
  FEvents.LineBreak := ' ';
  d_delphi.EventLog := FEvents;
  FHiddenCount := 0;
  SetLength(FScreen, SCREEN_WIDTH * SCREEN_HEIGHT + 1);
  for LIndex := 0 to High(FScreen) do
    FScreen[LIndex] := GUARD_PIXEL;
  TVideoDataRoutines.screen32 := @FScreen[0];
  TVideoRoutines.ScreenWidth := SCREEN_WIDTH;
  TVideoRoutines.ScreenHeight := SCREEN_HEIGHT;
  TNetLoopState.firstinterpolation := False;
  FDisplay := TEngineGlRendererDisplay.Create(
    procedure
    begin
      Inc(FHiddenCount);
    end);
end;

procedure TTestOpenGlRendererDisplay.TearDown;
begin
  FDisplay := nil;
  d_delphi.EventLog := nil;
  TVideoDataRoutines.screen32 := nil;
  FEvents.Free;
end;

procedure TTestOpenGlRendererDisplay.DovrebbeLeggereLoSchermoDelWipePrimaDiContareIlFotogramma;
begin
  TNetLoopState.firstinterpolation := True;

  FDisplay.StartFrame;

  Assert.AreEqual('I_StartUpdate HU_DoFPSStuff MT_ZeroMemory', Trim(FEvents.Text));
end;

procedure TTestOpenGlRendererDisplay.DovrebbeAzzerareSoloLoSchermoAlPrimoFotogrammaDelTic;
var
  LIndex: Integer;
begin
  TNetLoopState.firstinterpolation := True;

  FDisplay.StartFrame;

  for LIndex := 0 to SCREEN_WIDTH * SCREEN_HEIGHT - 1 do
    Assert.AreEqual<Cardinal>(0, FScreen[LIndex]);
  Assert.AreEqual<Cardinal>(GUARD_PIXEL, FScreen[SCREEN_WIDTH * SCREEN_HEIGHT]);
end;

procedure TTestOpenGlRendererDisplay.DovrebbeLasciareLoSchermoNeiFotogrammiInterpolatiDopoIlPrimo;
begin
  FDisplay.StartFrame;

  Assert.AreEqual('I_StartUpdate HU_DoFPSStuff', Trim(FEvents.Text));
  Assert.AreEqual<Cardinal>(GUARD_PIXEL, FScreen[0]);
end;

procedure TTestOpenGlRendererDisplay.DovrebbeDisegnarePrimaLaVistaEFareIlWipeDaSe;
begin
  Assert.IsTrue(FDisplay.DrawsViewFirst);
  Assert.IsTrue(FDisplay.WipesInUpdate);
  Assert.AreEqual(0, FEvents.Count);
end;

procedure TTestOpenGlRendererDisplay.DovrebbeNascondereLIconaDelDiscoSoloConLaProcedura;
var
  LWithoutIcon: IEngineRendererDisplay;
begin
  FDisplay.HideDiskBusy;
  LWithoutIcon := TEngineGlRendererDisplay.Create(nil);
  LWithoutIcon.HideDiskBusy;

  Assert.AreEqual(1, FHiddenCount);
end;

procedure TTestOpenGlRendererDisplay.DovrebbeChiudereIlFotogrammaConIFinishUpdate;
begin
  FDisplay.BeforeFrame;
  FDisplay.FinishUpdate;

  Assert.AreEqual('I_FinishUpdate', Trim(FEvents.Text));
end;

end.
