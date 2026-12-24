{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the optional interfaces of the display selector   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.GameHost.VideoDeviceSelectorOptional;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.GameHost.Types,
  DelphiDoom.GameHost.Video.Intf, DelphiDoom.GameHost.TrueColor.Intf, DelphiDoom.GameHost.VideoDeviceSelector,
  DelphiDoom.Tests.GameHost.FakeColorDisplay;

type
  [TestFixture]
  [Category('GameHost')]
  TTestGameHostVideoDeviceSelectorOptional = class
  strict private
    FJournal: TStringList;
    FSelector: TGameHostVideoDeviceSelector;
    FDevice: IGameHostVideoDevice;
    procedure SetMode;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareLaPosizioneAlDispositivoAlModo;
    [Test]
    procedure NonDovrebbeDareLImmagineAColoriPrimaDelModo;
    [Test]
    procedure DovrebbeInoltrareLImmagineAColoriAlDispositivo;
    [Test]
    procedure DovrebbeInoltrareLImmagineConTavolozzaAlDispositivo;
  end;

implementation

procedure TTestGameHostVideoDeviceSelectorOptional.Setup;
begin
  FJournal := TStringList.Create;
  FSelector := TGameHostVideoDeviceSelector.Create(
    function: IGameHostVideoDevice
    begin
      Result := TFakeColorDisplay.Create(FJournal);
    end, nil);
  FDevice := FSelector;
end;

procedure TTestGameHostVideoDeviceSelectorOptional.TearDown;
begin
  FSelector := nil;
  FDevice := nil;
  FreeAndNil(FJournal);
end;

procedure TTestGameHostVideoDeviceSelectorOptional.SetMode;
var
  LWidth: Integer;
  LHeight: Integer;
begin
  LWidth := 640;
  LHeight := 400;
  FSelector.SetMode(LWidth, LHeight, False);
end;

procedure TTestGameHostVideoDeviceSelectorOptional.DovrebbeDareLaPosizioneAlDispositivoAlModo;
begin
  FSelector.SetWindowPlacement(True, 3, 4, False);
  Assert.AreEqual(0, Integer(FJournal.Count), 'la posizione si da'' solo al modo');
  SetMode;
  Assert.AreEqual('place:True:3,4:False', FJournal[0]);
  Assert.AreEqual('mode', FJournal[1]);
end;

procedure TTestGameHostVideoDeviceSelectorOptional.NonDovrebbeDareLImmagineAColoriPrimaDelModo;
var
  LColors: TGameHostTrueColorPixels;
begin
  SetLength(LColors, 4);
  Assert.IsFalse(FSelector.PresentTrueColor(LColors, 2, 2));
  Assert.AreEqual(0, Integer(FJournal.Count));
end;

procedure TTestGameHostVideoDeviceSelectorOptional.DovrebbeInoltrareLImmagineAColoriAlDispositivo;
var
  LColors: TGameHostTrueColorPixels;
begin
  SetLength(LColors, 4);
  SetMode;
  Assert.IsTrue(FSelector.PresentTrueColor(LColors, 2, 2));
  Assert.AreEqual('colors:2x2', FJournal[FJournal.Count - 1]);
end;

procedure TTestGameHostVideoDeviceSelectorOptional.DovrebbeInoltrareLImmagineConTavolozzaAlDispositivo;
var
  LPixels: TBytes;
  LPalette: TGameHostPalette;
begin
  SetLength(LPixels, 4);
  FillChar(LPalette, SizeOf(LPalette), 0);
  SetMode;
  FSelector.Present(LPixels, 2, 2, LPalette);
  Assert.AreEqual('present:2x2', FJournal[FJournal.Count - 1]);
end;

end.
