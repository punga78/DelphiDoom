{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the keyboard and the mouse of     }
{  the window of -glwindow, on a window, a keyboard and a cursor that are not  }
{  real (no window is opened, the mouse is not captured)                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.GlWindowInput;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Input.Intf, DelphiDoom.GameHost.Types, DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.Doom3.GlWindowInput.Intf, DelphiDoom.Tests.Doom3.FakeSystemDevices, DelphiDoom.Tests.Doom3.FakeGlWindow;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3GlWindowInput = class
  strict private
    FDevices: TFakeSystemDevices;
    FDevicesRef: IKeyboardDevice;
    FWindow: TFakeGlWindow;
    FWindowRef: ID3GlWindowInput;
    FInput: ID3InputFeed;
    function PollText: string;
    procedure PostButton(const AKind: TGameHostEventKind; const AButton: TGameHostMouseButton);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAvviareEFermareTastieraECursore;
    [Test]
    procedure DovrebbeMisurareIlMouseDalCentroDellAreaClient;
    [Test]
    procedure DovrebbeDareTastiPulsantiECaratteriNellOrdine;
    [Test]
    procedure DovrebbeRilasciareMouseETastiQuandoPerdeIlFuoco;
    [Test]
    procedure DovrebbeRifiutareDipendenzeNil;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.Doom3.GlWindowInput;

const
  // the middle of the client area, in pixels of the screen
  CENTRE_X = TFakeGlWindow.ORIGIN_X + TFakeGlWindow.WIDTH div 2;
  CENTRE_Y = TFakeGlWindow.ORIGIN_Y + TFakeGlWindow.HEIGHT div 2;

{ TTestDoom3GlWindowInput }

procedure TTestDoom3GlWindowInput.Setup;
begin
  FDevices := TFakeSystemDevices.Create;
  FDevicesRef := FDevices;
  FWindow := TFakeGlWindow.Create;
  FWindowRef := FWindow;
  FInput := TD3GlWindowInput.Create(FDevicesRef, FDevicesRef as IMouseDevice, FWindowRef);
end;

procedure TTestDoom3GlWindowInput.TearDown;
begin
  FInput := nil;
  FWindowRef := nil;
  FDevicesRef := nil;
end;

function TTestDoom3GlWindowInput.PollText: string;
var
  LEvent: TD3InputEvent;
begin
  Result := '';
  for LEvent in FInput.Poll(3) do
    Result := Result + Format('%d:%d:%d ', [Ord(LEvent.Kind), LEvent.Value, LEvent.Value2]);
  Result := Trim(Result);
end;

procedure TTestDoom3GlWindowInput.PostButton(const AKind: TGameHostEventKind; const AButton: TGameHostMouseButton);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.Button := AButton;
  FWindow.Post(LEvent);
end;

procedure TTestDoom3GlWindowInput.DovrebbeAvviareEFermareTastieraECursore;
begin
  // keyboard and cursor are the same fake: one start each
  Assert.AreEqual(2, FDevices.Starts);
  Assert.AreEqual(0, FDevices.Stops);
  FInput := nil;
  Assert.AreEqual(2, FDevices.Stops, 'stopped when the window input goes');
end;

procedure TTestDoom3GlWindowInput.DovrebbeMisurareIlMouseDalCentroDellAreaClient;
begin
  FDevices.X := 5;
  FDevices.Y := 5;
  // the first read only brings the cursor to the middle of the window
  Assert.AreEqual('', PollText);
  Assert.AreEqual(CENTRE_X, FDevices.X);
  Assert.AreEqual(CENTRE_Y, FDevices.Y);
  FDevices.X := CENTRE_X + 12;
  FDevices.Y := CENTRE_Y - 7;
  Assert.AreEqual('2:12:-7', PollText);
  Assert.AreEqual(CENTRE_X, FDevices.X, 'held: back to the middle');
  Assert.AreEqual('', PollText);
end;

procedure TTestDoom3GlWindowInput.DovrebbeDareTastiPulsantiECaratteriNellOrdine;
var
  LEvent: TGameHostEvent;
begin
  PollText;
  FDevices.SetKey(Ord('W'), True);
  PostButton(hekMouseDown, hmbLeft);
  LEvent := TGameHostEvent.Make(hekKeyDown);
  LEvent.VirtualKey := Ord('W');
  LEvent.Character := Ord('w');
  FWindow.Post(LEvent);
  LEvent := TGameHostEvent.Make(hekMouseWheel);
  LEvent.WheelDelta := -120;
  FWindow.Post(LEvent);
  // the keys, the buttons, then the characters and the wheel of the window
  Assert.AreEqual('0:119:1 3:1:1 1:119:0 4:-1:0', PollText);
  PostButton(hekMouseUp, hmbLeft);
  Assert.AreEqual('3:1:0', PollText);
end;

procedure TTestDoom3GlWindowInput.DovrebbeRilasciareMouseETastiQuandoPerdeIlFuoco;
var
  LEvent: TGameHostEvent;
begin
  PollText;
  FDevices.SetKey(Ord('W'), True);
  PostButton(hekMouseDown, hmbRight);
  Assert.AreEqual('0:119:1 3:2:1', PollText);
  // alt-tab: the window is no longer in the foreground and says so (WM_ACTIVATE)
  FWindow.Foreground := False;
  LEvent := TGameHostEvent.Make(hekActive);
  LEvent.Focused := False;
  FWindow.Post(LEvent);
  FDevices.X := 3;
  FDevices.Y := 4;
  Assert.AreEqual('0:119:0 3:2:0', PollText);
  Assert.AreEqual(3, FDevices.X, 'the cursor is free');
  Assert.AreEqual('', PollText);
  // back: the held key goes down again, the button is up, the cursor is only brought to the middle
  FWindow.Foreground := True;
  Assert.AreEqual('0:119:1', PollText);
  Assert.AreEqual(CENTRE_X, FDevices.X);
end;

procedure TTestDoom3GlWindowInput.DovrebbeRifiutareDipendenzeNil;
begin
  Assert.WillRaise(
    procedure
    var
      LInput: ID3InputFeed;
    begin
      LInput := TD3GlWindowInput.Create(nil, FDevicesRef as IMouseDevice, FWindowRef);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    var
      LInput: ID3InputFeed;
    begin
      LInput := TD3GlWindowInput.Create(FDevicesRef, nil, FWindowRef);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    var
      LInput: ID3InputFeed;
    begin
      LInput := TD3GlWindowInput.Create(FDevicesRef, FDevicesRef as IMouseDevice, nil);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3GlWindowInput);

end.
