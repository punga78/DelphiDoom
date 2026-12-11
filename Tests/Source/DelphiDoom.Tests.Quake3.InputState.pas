{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the keys of the window         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.InputState;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Quake3.Input.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3InputState = class
  strict private
    FSink: IGameHostEventSink;
    FKeys: IQ3KeyInput;
    procedure Key(AKind: TGameHostEventKind; AKey: Integer);
    procedure Button(AKind: TGameHostEventKind; AButton: TGameHostMouseButton);
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure UnTastoPremutoDovrebbeEssereTenutoERilasciato;
    [Test]
    procedure LaRipetizioneNonDovrebbeEssereUnaNuovaPressione;
    [Test]
    procedure UnTocco_DovrebbeRestareFinoAlFrameSuccessivo;
    [Test]
    procedure IPulsantiDelMouseDovrebberoEssereTasti;
    [Test]
    procedure LaPerditaDelFuocoDovrebbeLasciareTuttiITasti;
    [Test]
    procedure EscDovrebbeChiedereDiUscire;
    [Test]
    procedure LaChiusuraDellaFinestraDovrebbeChiedereDiUscire;
  end;

implementation

uses
  Winapi.Windows, DelphiDoom.Quake3.Input.State;

procedure TTestQ3InputState.Setup;
var
  LState: TQ3InputState;
begin
  LState := TQ3InputState.Create;
  FKeys := LState;
  FSink := LState;
end;

procedure TTestQ3InputState.Key(AKind: TGameHostEventKind; AKey: Integer);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.VirtualKey := AKey;
  FSink.Post(LEvent);
end;

procedure TTestQ3InputState.Button(AKind: TGameHostEventKind; AButton: TGameHostMouseButton);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.Button := AButton;
  FSink.Post(LEvent);
end;

procedure TTestQ3InputState.UnTastoPremutoDovrebbeEssereTenutoERilasciato;
begin
  Key(hekKeyDown, Ord('W'));
  Assert.IsTrue(FKeys.IsHeld(Ord('W')));
  Assert.IsTrue(FKeys.IsAnyHeld);
  Key(hekKeyUp, Ord('W'));
  Assert.IsFalse(FKeys.IsHeld(Ord('W')));
  Assert.IsFalse(FKeys.IsAnyHeld);
  Assert.IsTrue(FKeys.WasReleased(Ord('W')));
end;

procedure TTestQ3InputState.LaRipetizioneNonDovrebbeEssereUnaNuovaPressione;
begin
  Key(hekKeyDown, Ord('W'));
  FKeys.NextFrame;
  Key(hekKeyDown, Ord('W'));
  Assert.IsFalse(FKeys.WasPressed(Ord('W')));
  Assert.IsTrue(FKeys.IsHeld(Ord('W')));
end;

procedure TTestQ3InputState.UnTocco_DovrebbeRestareFinoAlFrameSuccessivo;
begin
  Key(hekKeyDown, VK_CONTROL);
  Key(hekKeyUp, VK_CONTROL);
  Assert.IsTrue(FKeys.WasPressed(VK_CONTROL));
  Assert.IsTrue(FKeys.WasReleased(VK_CONTROL));
  FKeys.NextFrame;
  Assert.IsFalse(FKeys.WasPressed(VK_CONTROL));
  Assert.IsFalse(FKeys.WasReleased(VK_CONTROL));
end;

procedure TTestQ3InputState.IPulsantiDelMouseDovrebberoEssereTasti;
begin
  Button(hekMouseDown, hmbLeft);
  Button(hekMouseDown, hmbRight);
  Assert.IsTrue(FKeys.IsHeld(VK_LBUTTON));
  Assert.IsTrue(FKeys.IsHeld(VK_RBUTTON));
  Button(hekMouseUp, hmbLeft);
  Assert.IsFalse(FKeys.IsHeld(VK_LBUTTON));
end;

procedure TTestQ3InputState.LaPerditaDelFuocoDovrebbeLasciareTuttiITasti;
var
  LEvent: TGameHostEvent;
begin
  Key(hekKeyDown, Ord('W'));
  LEvent := TGameHostEvent.Make(hekActive);
  LEvent.Focused := False;
  FSink.Post(LEvent);
  Assert.IsFalse(FKeys.IsAnyHeld);
  Assert.IsFalse(FKeys.WasPressed(Ord('W')));
end;

procedure TTestQ3InputState.EscDovrebbeChiedereDiUscire;
begin
  Assert.IsFalse(FKeys.IsQuitRequested);
  Key(hekKeyDown, VK_ESCAPE);
  Assert.IsTrue(FKeys.IsQuitRequested);
end;

procedure TTestQ3InputState.LaChiusuraDellaFinestraDovrebbeChiedereDiUscire;
begin
  FSink.Post(TGameHostEvent.Make(hekQuit));
  Assert.IsTrue(FKeys.IsQuitRequested);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3InputState);

end.
