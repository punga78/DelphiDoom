{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the window, the GDI display and the PCM output     }
{  of the game host before they have a handle or a sound device: no window is   }
{  made and no sound is opened                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.GameHost.Windowless;
{$I DelphiDoom.Tests.inc}

interface

uses
  Winapi.Windows, System.SysUtils, System.Types, DUnitX.TestFramework, DelphiDoom.GameHost.Types,
  DelphiDoom.GameHost.Events.Intf, DelphiDoom.GameHost.Video.Intf, DelphiDoom.GameHost.TrueColor.Intf,
  DelphiDoom.GameHost.Audio.Intf, DelphiDoom.GameHost.Win.Window, DelphiDoom.GameHost.Factory,
  DelphiDoom.GameHost.Win.GdiVideoDevice, DelphiDoom.Tests.GameHost.Fakes;

type
  [TestFixture]
  [Category('GameHost')]
  TTestGameHostWindowless = class
  strict private
    FSink: IGameHostEventSink;
    FWindow: TGameHostWinWindow;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure NonDovrebbeAvereUnHandlePrimaDelModo;
    [Test]
    procedure DovrebbeRifiutareUnTraduttoreNil;
    [Test]
    procedure DovrebbeRicordareLoStileSenzaCreareLaFinestra;
    [Test]
    procedure NonDovrebbeAvereUnRettangoloDellImmagineInFinestra;
    [Test]
    procedure DovrebbeIgnorareLaDistruzioneDiUnaFinestraMaiCreata;
    [Test]
    procedure PompaSenzaMessaggiDovrebbeDareVero;
    [Test]
    procedure PompaDovrebbeDareFalsoDopoLaRichiestaDiUscita;
    [Test]
    procedure DovrebbeRifiutareUnDispositivoSenzaFinestra;
    [Test]
    procedure IlDispositivoDovrebbePassareStileEPosizioneAllaFinestra;
    [Test]
    procedure NonDovrebbeDisegnareSenzaFinestra;
    [Test]
    procedure LUscitaPcmNuovaDovrebbeEssereChiusa;
    [Test]
    procedure LaChiusuraDiUnUscitaMaiApertaNonDovrebbeFareNulla;
    [Test]
    procedure LAreaDelCursoreSenzaFinestraDovrebbeEssereVuota;
  end;

implementation

procedure TTestGameHostWindowless.Setup;
begin
  FSink := TFakeEventSink.Create;
  FWindow := TGameHostFactory.CreateWindow('prova', FSink, True);
end;

procedure TTestGameHostWindowless.TearDown;
begin
  FreeAndNil(FWindow);
  FSink := nil;
end;

procedure TTestGameHostWindowless.NonDovrebbeAvereUnHandlePrimaDelModo;
begin
  Assert.IsTrue(FWindow.Handle = 0);
  Assert.IsNotNull(FWindow.Translator);
end;

procedure TTestGameHostWindowless.DovrebbeRifiutareUnTraduttoreNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TGameHostWinWindow.Create('prova', nil, False);
    end, EArgumentNilException);
end;

procedure TTestGameHostWindowless.DovrebbeRicordareLoStileSenzaCreareLaFinestra;
var
  LState: TGameHostWindowState;
begin
  FWindow.SetStyle(True, True);
  FWindow.SetPlacement(True, 10, 20, False);
  FWindow.SetTitle('altro');
  LState := FWindow.State;
  Assert.IsTrue(LState.Resizable);
  Assert.IsFalse(LState.Fullscreen);
  Assert.IsFalse(LState.SettingMode);
  Assert.AreEqual(0, LState.ClientWidth);
  Assert.IsTrue(FWindow.Handle = 0);
end;

procedure TTestGameHostWindowless.NonDovrebbeAvereUnRettangoloDellImmagineInFinestra;
var
  LRect: TRect;
begin
  Assert.IsFalse(FWindow.PictureRect(LRect));
  Assert.AreEqual(0, Integer(FWindow.OutputRect.Width));
end;

procedure TTestGameHostWindowless.DovrebbeIgnorareLaDistruzioneDiUnaFinestraMaiCreata;
begin
  FWindow.DestroyHandle;
  Assert.IsTrue(FWindow.Handle = 0);
end;

procedure TTestGameHostWindowless.PompaSenzaMessaggiDovrebbeDareVero;
begin
  Assert.IsTrue(FWindow.Pump);
end;

procedure TTestGameHostWindowless.PompaDovrebbeDareFalsoDopoLaRichiestaDiUscita;
begin
  // il messaggio di uscita va nella coda del thread del test: la pompa lo consuma
  PostQuitMessage(0);
  Assert.IsFalse(FWindow.Pump);
  Assert.IsFalse(FWindow.Pump, 'chiusa resta chiusa');
end;

procedure TTestGameHostWindowless.DovrebbeRifiutareUnDispositivoSenzaFinestra;
begin
  Assert.WillRaise(
    procedure
    begin
      TGameHostWinGdiVideoDevice.Create(nil);
    end, EArgumentNilException);
end;

procedure TTestGameHostWindowless.IlDispositivoDovrebbePassareStileEPosizioneAllaFinestra;
var
  LDevice: IGameHostVideoDevice;
  LStyle: IGameHostWindowStyle;
  LPlacement: IGameHostWindowPlacement;
begin
  LDevice := TGameHostFactory.CreateGdiDevice(FWindow);
  Assert.IsTrue(Supports(LDevice, IGameHostWindowStyle, LStyle));
  Assert.IsTrue(Supports(LDevice, IGameHostWindowPlacement, LPlacement));
  LStyle.SetWindowStyle(False, True);
  LPlacement.SetWindowPlacement(False, 0, 0, True);
  LDevice.SetTitle('titolo');
  Assert.IsTrue(FWindow.State.Resizable);
  Assert.IsTrue(FWindow.Handle = 0);
end;

procedure TTestGameHostWindowless.NonDovrebbeDisegnareSenzaFinestra;
var
  LDevice: IGameHostVideoDevice;
  LTrueColor: IGameHostTrueColorDisplay;
  LPixels: TBytes;
  LColors: TGameHostTrueColorPixels;
  LPalette: TGameHostPalette;
begin
  SetLength(LPixels, 4);
  SetLength(LColors, 4);
  FillChar(LPalette, SizeOf(LPalette), 0);
  LDevice := TGameHostFactory.CreateGdiDevice(FWindow);
  LDevice.Present(LPixels, 2, 2, LPalette);
  Assert.IsTrue(Supports(LDevice, IGameHostTrueColorDisplay, LTrueColor));
  Assert.IsFalse(LTrueColor.PresentTrueColor(LColors, 2, 2));
  Assert.IsTrue(FWindow.Handle = 0);
end;

procedure TTestGameHostWindowless.LUscitaPcmNuovaDovrebbeEssereChiusa;
var
  LOutput: IGameHostPcmOutput;
begin
  LOutput := TGameHostFactory.CreatePcmOutput;
  Assert.IsFalse(LOutput.IsOpen);
  Assert.AreEqual(0, LOutput.CompletedBuffers);
end;

procedure TTestGameHostWindowless.LaChiusuraDiUnUscitaMaiApertaNonDovrebbeFareNulla;
var
  LOutput: IGameHostPcmOutput;
begin
  LOutput := TGameHostFactory.CreatePcmOutput;
  LOutput.Close;
  Assert.IsFalse(LOutput.IsOpen);
end;

procedure TTestGameHostWindowless.LAreaDelCursoreSenzaFinestraDovrebbeEssereVuota;
var
  LArea: IGameHostCursorArea;
  LX: Integer;
  LY: Integer;
begin
  LArea := TGameHostFactory.CreateCursorArea(FWindow);
  Assert.IsFalse(LArea.ClientOrigin(LX, LY));
  Assert.AreEqual(0, LArea.ClientWidth);
  Assert.AreEqual(0, LArea.ClientHeight);
end;

end.
