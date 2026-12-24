{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the keyboard and the mouse of     }
{  Windows as a source of input events, on fake devices                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.WindowsInputFeed;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Input.Intf, DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.Tests.Doom3.FakeWindowsDevices;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3WindowsInputFeed = class
  strict private
    FDevices: TFakeWindowsDevices;
    FDevicesRef: IInterface;
    FFeed: ID3InputFeed;
    function PollText: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareITastiCheCambiano;
    [Test]
    procedure DovrebbeDareLoSpostamentoDalCentroERiportareIlCursore;
    [Test]
    procedure DovrebbeSoloCentrareIlCursoreAllaPrimaLettura;
    [Test]
    procedure DovrebbeDareIPulsantiDelMouse;
    [Test]
    procedure DovrebbeRilasciareTuttoQuandoLInputNonEPermesso;
    [Test]
    procedure DovrebbeTenereITastiQuandoLaTastieraNonSiLegge;
  end;

implementation

uses
  System.SysUtils, Winapi.Windows, DelphiDoom.Input.Types, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.Doom3.WindowsInputFeed;

procedure TTestDoom3WindowsInputFeed.Setup;
begin
  FDevices := TFakeWindowsDevices.Create;
  FDevicesRef := FDevices as IKeyboardDevice;
  FFeed := TD3WindowsInputFeed.Create(FDevices, FDevices, FDevices, FDevices);
end;

procedure TTestDoom3WindowsInputFeed.TearDown;
begin
  FFeed := nil;
  FDevicesRef := nil;
end;

function TTestDoom3WindowsInputFeed.PollText: string;
var
  LEvent: TD3InputEvent;
begin
  Result := '';
  for LEvent in FFeed.Poll(7) do
    Result := Result + Format('%d:%d:%d ', [Ord(LEvent.Kind), LEvent.Value, LEvent.Value2]);
  Result := Trim(Result);
end;

procedure TTestDoom3WindowsInputFeed.DovrebbeDareITastiCheCambiano;
begin
  FDevices.SetKey(Ord('W'), True);
  FDevices.SetKey(VK_SHIFT, True);
  // the left shift of the table would give the key twice: only the generic one counts
  FDevices.SetKey(VK_LSHIFT, True);
  Assert.AreEqual(Format('0:%d:1 0:119:1', [K_SHIFT]), PollText);
  Assert.AreEqual('', PollText);
  FDevices.SetKey(Ord('W'), False);
  Assert.AreEqual('0:119:0', PollText);
end;

procedure TTestDoom3WindowsInputFeed.DovrebbeDareLoSpostamentoDalCentroERiportareIlCursore;
begin
  PollText;
  FDevices.X := 330;
  FDevices.Y := 235;
  Assert.AreEqual('2:10:-5', PollText);
  Assert.AreEqual(320, FDevices.X);
  Assert.AreEqual(240, FDevices.Y);
  Assert.AreEqual('', PollText);
end;

procedure TTestDoom3WindowsInputFeed.DovrebbeSoloCentrareIlCursoreAllaPrimaLettura;
begin
  FDevices.X := 10;
  FDevices.Y := 10;
  Assert.AreEqual('', PollText);
  Assert.AreEqual(320, FDevices.X);
end;

procedure TTestDoom3WindowsInputFeed.DovrebbeDareIPulsantiDelMouse;
begin
  FDevices.SetButton(TMouseButton.Right, True);
  Assert.AreEqual('3:2:1', PollText);
  FDevices.SetButton(TMouseButton.Right, False);
  Assert.AreEqual('3:2:0', PollText);
end;

procedure TTestDoom3WindowsInputFeed.DovrebbeRilasciareTuttoQuandoLInputNonEPermesso;
begin
  FDevices.SetKey(Ord('A'), True);
  FDevices.SetButton(TMouseButton.Left, True);
  Assert.AreEqual('0:97:1 3:1:1', PollText);
  FDevices.Allowed := False;
  FDevices.X := 400;
  Assert.AreEqual('0:97:0 3:1:0', PollText);
  Assert.AreEqual('', PollText);
  // back in the foreground the held key goes down again and the cursor is only centred
  FDevices.Allowed := True;
  Assert.AreEqual('0:97:1 3:1:1', PollText);
end;

procedure TTestDoom3WindowsInputFeed.DovrebbeTenereITastiQuandoLaTastieraNonSiLegge;
begin
  FDevices.SetKey(Ord('A'), True);
  Assert.AreEqual('0:97:1', PollText);
  FDevices.Readable := False;
  FDevices.SetKey(Ord('A'), False);
  Assert.AreEqual('', PollText);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3WindowsInputFeed);

end.
