{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the systems that are not there
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.HeadlessStubs;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Doom3.HeadlessStubs;

type
  /// <summary>What a program without window, sound, network and input answers</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestD3HeadlessStubs = class
  strict private
    FStubs: TD3HeadlessStubs;
    FReference: IInterface;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNonAvereSuonoInEsecuzione;
    [Test]
    procedure DovrebbeNonAvereRete;
    [Test]
    procedure DovrebbeNonAvereOpenGlNeSimdModificato;
    [Test]
    procedure DovrebbeRendereLIdentificatoreComeStringaTradotta;
    [Test]
    procedure DovrebbeNonTradurreITasti;
    [Test]
    procedure DovrebbeDareSoloEventiVuoti;
    [Test]
    procedure DovrebbeNonAvereEventiDiTastiera;
    [Test]
    procedure DovrebbeNonAvereEventiDelMouse;
    [Test]
    procedure DovrebbeAccettareLeOperazioniSenzaEffettoRestandoInattivo;
  end;

implementation

uses
  DelphiDoom.D3Host.Types;

procedure TTestD3HeadlessStubs.Setup;
begin
  FStubs := TD3HeadlessStubs.Create;
  FReference := FStubs;
end;

procedure TTestD3HeadlessStubs.TearDown;
begin
  FReference := nil;
end;

procedure TTestD3HeadlessStubs.DovrebbeNonAvereSuonoInEsecuzione;
begin
  Assert.IsFalse(FStubs.HasPlayingSoundWorld);
end;

procedure TTestD3HeadlessStubs.DovrebbeNonAvereRete;
begin
  Assert.IsFalse(FStubs.IsActive);
  Assert.AreEqual(0, FStubs.ServerDedicated);
end;

procedure TTestD3HeadlessStubs.DovrebbeNonAvereOpenGlNeSimdModificato;
begin
  Assert.IsFalse(FStubs.IsOpenGLRunning);
  Assert.IsFalse(FStubs.IsSIMDModified);
end;

procedure TTestD3HeadlessStubs.DovrebbeRendereLIdentificatoreComeStringaTradotta;
begin
  Assert.AreEqual('#str_100', string(FStubs.LanguageString('#str_100')));
  Assert.AreEqual('', string(FStubs.LanguageString('')));
end;

procedure TTestD3HeadlessStubs.DovrebbeNonTradurreITasti;
begin
  Assert.AreEqual(0, Integer(Ord(FStubs.MapCharForKey(65))));
end;

procedure TTestD3HeadlessStubs.DovrebbeDareSoloEventiVuoti;
var
  LEvent: TD3SysEvent;
begin
  LEvent := FStubs.GetEvent;
  Assert.IsTrue(LEvent.EvType = SE_NONE);
  Assert.AreEqual(0, Integer(LEvent.EvValue));
  Assert.AreEqual(0, Integer(LEvent.EvValue2));
end;

procedure TTestD3HeadlessStubs.DovrebbeNonAvereEventiDiTastiera;
var
  LKey: Integer;
  LState: Boolean;
begin
  LKey := 7;
  LState := True;
  Assert.AreEqual(0, FStubs.PollKeyboardEvents);
  Assert.IsFalse(FStubs.ReturnKeyboardEvent(0, LKey, LState));
  Assert.AreEqual(0, LKey);
  Assert.IsFalse(LState);
end;

procedure TTestD3HeadlessStubs.DovrebbeNonAvereEventiDelMouse;
var
  LAction: Integer;
  LValue: Integer;
begin
  LAction := 7;
  LValue := 7;
  Assert.AreEqual(0, FStubs.PollMouseEvents);
  Assert.IsFalse(FStubs.ReturnMouseEvent(0, LAction, LValue));
  Assert.AreEqual(0, LAction);
  Assert.AreEqual(0, LValue);
end;

procedure TTestD3HeadlessStubs.DovrebbeAccettareLeOperazioniSenzaEffettoRestandoInattivo;
begin
  FStubs.Init;
  FStubs.ClearNotifyLines;
  FStubs.ClearBuffer;
  FStubs.StopAllSounds;
  FStubs.AsyncUpdate(1);
  FStubs.AsyncUpdateWrite(1);
  FStubs.RunFrame;
  FStubs.InitServerPort;
  FStubs.KillServer;
  FStubs.ShutdownClient;
  FStubs.Print('text');
  FStubs.WriteConfiguration;
  FStubs.InitSIMD;
  FStubs.EndKeyboardEvents;
  FStubs.EndMouseEvents;
  FStubs.DebugPrintf('text');
  FStubs.Shutdown;
  Assert.IsFalse(FStubs.IsActive or FStubs.HasPlayingSoundWorld);
end;

end.
