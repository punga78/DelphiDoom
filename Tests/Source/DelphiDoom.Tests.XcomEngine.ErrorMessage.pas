{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the error window: the colors of the interface     }
{  "errorMessages" for the geoscape and the battlescape, the small font and    }
{  the OK button                                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomEngine.ErrorMessage;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Widget,
  DelphiDoom.XcomMenu.ErrorMessageState, DelphiDoom.Tests.XcomEngine.World;

type
  [TestFixture]
  [Category('XcomSaves')]
  TTestXcomErrorMessageState = class
  strict private
    FWorld: TTestWorld;
    /// <summary>Clicks the OK button of the 320x200 window</summary>
    procedure ClickOk(AState: TXcomErrorMessageState);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaFinestraDelGeoscapeSenzaInterfacciaDovrebbeEssereInCima;
    [Test]
    procedure LaFinestraDellaBattagliaDovrebbeEssereInCimaConLeSueRisorse;
    [Test]
    procedure DovrebbePrendereIColoriDallInterfacciaDelleFinestreDErrore;
    [Test]
    procedure IlCarattereSmallNonDovrebbeChiudereLaFinestra;
    [Test]
    procedure IlPulsanteOkChiudeLaFinestra;
    [Test]
    procedure IlTastoInvioChiudeLaFinestra;
  end;

implementation

uses
  DelphiDoom.XcomMenu.OptionsTypes, DelphiDoom.XcomUi.TextButton;

{ TTestXcomErrorMessageState }

procedure TTestXcomErrorMessageState.Setup;
begin
  FWorld := TTestWorld.Create;
  FWorld.Resources.AddSurface('TAC00.SCR', 3);
end;

procedure TTestXcomErrorMessageState.TearDown;
begin
  FWorld.Free;
end;

procedure TTestXcomErrorMessageState.ClickOk(AState: TXcomErrorMessageState);
var
  LButton: TXcomWidget;
begin
  LButton := nil;
  AState.VisitSurfaces(
    procedure(ASurface: TXcomWidget)
    begin
      if ASurface is TXcomTextButton then
        LButton := ASurface;
    end);
  Assert.IsNotNull(LButton);
  FWorld.Click(Round((LButton.X + 5) * FWorld.Game.Screen.XScale), Round((LButton.Y + 5) * FWorld.Game.Screen.YScale));
end;

procedure TTestXcomErrorMessageState.LaFinestraDelGeoscapeSenzaInterfacciaDovrebbeEssereInCima;
begin
  FWorld.Game.PushState(TXcomErrorMessageState.ForOrigin(FWorld.Game, ooGeoscape, 'Disk full', nil));
  FWorld.Wait(400);
  Assert.IsTrue(FWorld.Game.TopState is TXcomErrorMessageState);
end;

procedure TTestXcomErrorMessageState.LaFinestraDellaBattagliaDovrebbeEssereInCimaConLeSueRisorse;
begin
  FWorld.Game.PushState(TXcomErrorMessageState.ForOrigin(FWorld.Game, ooBattlescape, 'Disk full', nil));
  FWorld.Wait(400);
  Assert.IsTrue(FWorld.Game.TopState is TXcomErrorMessageState);
end;

procedure TTestXcomErrorMessageState.DovrebbePrendereIColoriDallInterfacciaDelleFinestreDErrore;
var
  LState: TXcomErrorMessageState;
  LColors: string;
begin
  FWorld.Resources.AddInterface('errorMessages',
    'elements:'#10'  - id: battlescapeColor'#10'    color: 5'#10'  - id: battlescapePalette'#10'    color: 2'#10);
  LState := TXcomErrorMessageState.ForOrigin(FWorld.Game, ooBattlescape, 'Disk full', nil);
  FWorld.Game.PushState(LState);
  FWorld.Wait(400);
  LColors := '';
  LState.VisitSurfaces(
    procedure(ASurface: TXcomWidget)
    begin
      LColors := LColors + IntToStr(ASurface.GetColor) + ' ';
    end);
  Assert.AreEqual('5 5 5 ', LColors);
end;

procedure TTestXcomErrorMessageState.IlCarattereSmallNonDovrebbeChiudereLaFinestra;
var
  LState: TXcomErrorMessageState;
begin
  LState := TXcomErrorMessageState.ForOrigin(FWorld.Game, ooGeoscape, 'A long message', nil);
  FWorld.Game.PushState(LState);
  LState.UseSmallFont;
  FWorld.Wait(400);
  Assert.IsTrue(FWorld.Game.TopState = LState);
end;

procedure TTestXcomErrorMessageState.IlPulsanteOkChiudeLaFinestra;
var
  LState: TXcomErrorMessageState;
begin
  LState := TXcomErrorMessageState.ForOrigin(FWorld.Game, ooGeoscape, 'Disk full', nil);
  FWorld.Game.PushState(LState);
  FWorld.Wait(400);
  ClickOk(LState);
  FWorld.Wait(50);
  Assert.IsFalse(FWorld.Game.TopState is TXcomErrorMessageState);
end;

procedure TTestXcomErrorMessageState.IlTastoInvioChiudeLaFinestra;
var
  LEvent: TXcomInputEvent;
begin
  FWorld.Game.PushState(TXcomErrorMessageState.ForOrigin(FWorld.Game, ooGeoscape, 'Disk full', nil));
  FWorld.Wait(400);
  LEvent := TXcomInputEvent.Make(ekKeyDown);
  LEvent.Key := XCOM_KEY_RETURN;
  FWorld.Events.Enqueue(LEvent);
  FWorld.Wait(20);
  LEvent.Kind := ekKeyUp;
  FWorld.Events.Enqueue(LEvent);
  FWorld.Wait(50);
  Assert.IsFalse(FWorld.Game.TopState is TXcomErrorMessageState);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomErrorMessageState);

end.
