{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the characters and the wheel of   }
{  the window, from events posted by the test                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.WindowEvents;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.D3Host.InputFeed.Intf;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3WindowEvents = class
  strict private
    FSink: IGameHostEventSink;
    FFeed: ID3InputFeed;
    procedure PostKey(const AVirtualKey: Integer; const ACharacter: Cardinal);
    procedure PostWheel(const ADelta: Integer);
    function PollText: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareICaratteriDeiTastiCheScendono;
    [Test]
    [TestCase('backspace', '8,8')]
    [TestCase('tab', '9,9')]
    [TestCase('invio', '13,13')]
    [TestCase('escape', '27,27')]
    procedure DovrebbeDareICaratteriDiControlloComeWmChar(const AVirtualKey, ACharacter: Integer);
    [Test]
    procedure DovrebbeIgnorareICaratteriOltre255EITastiSenzaCarattere;
    [Test]
    procedure DovrebbeDareLaRotellaInScatti;
    [Test]
    procedure DovrebbeIgnorareGliAltriEventiESvuotareLaCoda;
  end;

implementation

uses
  System.SysUtils, Winapi.Windows, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.Doom3.WindowEvents;

procedure TTestDoom3WindowEvents.Setup;
var
  LEvents: TD3WindowEvents;
begin
  LEvents := TD3WindowEvents.Create;
  FFeed := LEvents;
  FSink := FFeed as IGameHostEventSink;
end;

procedure TTestDoom3WindowEvents.TearDown;
begin
  FSink := nil;
  FFeed := nil;
end;

procedure TTestDoom3WindowEvents.PostKey(const AVirtualKey: Integer; const ACharacter: Cardinal);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(hekKeyDown);
  LEvent.VirtualKey := AVirtualKey;
  LEvent.Character := ACharacter;
  FSink.Post(LEvent);
end;

procedure TTestDoom3WindowEvents.PostWheel(const ADelta: Integer);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(hekMouseWheel);
  LEvent.WheelDelta := ADelta;
  FSink.Post(LEvent);
end;

function TTestDoom3WindowEvents.PollText: string;
var
  LEvent: TD3InputEvent;
begin
  Result := '';
  for LEvent in FFeed.Poll(9) do
    Result := Result + Format('%d:%d:%d:%d ', [LEvent.Frame, Ord(LEvent.Kind), LEvent.Value, LEvent.Value2]);
  Result := Trim(Result);
end;

procedure TTestDoom3WindowEvents.DovrebbeDareICaratteriDeiTastiCheScendono;
begin
  PostKey(Ord('A'), Ord('a'));
  // the repeat of a held key types again, as WM_CHAR
  PostKey(Ord('A'), Ord('a'));
  PostKey(VK_SPACE, Ord(' '));
  Assert.AreEqual('9:1:97:0 9:1:97:0 9:1:32:0', PollText);
end;

procedure TTestDoom3WindowEvents.DovrebbeDareICaratteriDiControlloComeWmChar(const AVirtualKey, ACharacter: Integer);
begin
  PostKey(AVirtualKey, 0);
  Assert.AreEqual(Format('9:1:%d:0', [ACharacter]), PollText);
end;

procedure TTestDoom3WindowEvents.DovrebbeIgnorareICaratteriOltre255EITastiSenzaCarattere;
begin
  // the euro sign and a shift alone
  PostKey(Ord('E'), $20AC);
  PostKey(VK_SHIFT, 0);
  PostKey(Ord('E'), $E9);
  Assert.AreEqual('9:1:233:0', PollText);
end;

procedure TTestDoom3WindowEvents.DovrebbeDareLaRotellaInScatti;
begin
  PostWheel(240);
  PostWheel(-120);
  // less than a notch is lost, as GET_WHEEL_DELTA_WPARAM / WHEEL_DELTA
  PostWheel(60);
  Assert.AreEqual('9:4:2:0 9:4:-1:0', PollText);
end;

procedure TTestDoom3WindowEvents.DovrebbeIgnorareGliAltriEventiESvuotareLaCoda;
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(hekKeyUp);
  LEvent.VirtualKey := Ord('A');
  LEvent.Character := Ord('a');
  FSink.Post(LEvent);
  FSink.Post(TGameHostEvent.Make(hekMouseDown));
  FSink.Post(TGameHostEvent.Make(hekActive));
  Assert.AreEqual('', PollText);
  PostKey(Ord('B'), Ord('b'));
  Assert.AreEqual('9:1:98:0', PollText);
  Assert.AreEqual('', PollText);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3WindowEvents);

end.
