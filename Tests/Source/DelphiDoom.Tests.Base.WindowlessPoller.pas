{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineWindowlessInputPoller (-nowindow, issue #47)    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.WindowlessPoller;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework,
  DelphiDoom.Input.Intf;

type
  /// <summary>
  ///   The poller of a run without a window: started and stopped as the real one (I_Init and I_Destroy ask
  ///   IsInitialized), with no keyboard, mouse or joystick
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseWindowlessPoller = class
  strict private
    FPoller: IInputPoller;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNonEssereAvviatoAllaCreazione;
    [Test]
    procedure DovrebbeEssereAvviatoDopoInitialize;
    [Test]
    procedure DovrebbeEssereFermoDopoShutdown;
    [Test]
    procedure DovrebbeDareSempreBloccoMaiuscoleSpento;
    [Test]
    procedure DovrebbeAccettareLeChiamateDelCicloSenzaEffetti;
  end;

implementation

uses
  DelphiDoom.Engine.Input.WindowlessPoller;

{ TTestBaseWindowlessPoller }

procedure TTestBaseWindowlessPoller.Setup;
begin
  FPoller := TEngineWindowlessInputPoller.Create;
end;

procedure TTestBaseWindowlessPoller.TearDown;
begin
  FPoller := nil;
end;

procedure TTestBaseWindowlessPoller.DovrebbeNonEssereAvviatoAllaCreazione;
begin
  Assert.IsFalse(FPoller.IsInitialized);
end;

procedure TTestBaseWindowlessPoller.DovrebbeEssereAvviatoDopoInitialize;
begin
  FPoller.Initialize;
  Assert.IsTrue(FPoller.IsInitialized);
end;

procedure TTestBaseWindowlessPoller.DovrebbeEssereFermoDopoShutdown;
begin
  FPoller.Initialize;
  FPoller.Shutdown;
  Assert.IsFalse(FPoller.IsInitialized);
end;

procedure TTestBaseWindowlessPoller.DovrebbeDareSempreBloccoMaiuscoleSpento;
begin
  // with autorunmode = 2 the caps lock is the run: without a keyboard the player never runs by it
  FPoller.Initialize;
  Assert.IsFalse(FPoller.IsCapsLockOn);
end;

procedure TTestBaseWindowlessPoller.DovrebbeAccettareLeChiamateDelCicloSenzaEffetti;
begin
  FPoller.Initialize;
  FPoller.Synchronize(True);
  FPoller.SetMouseClicks(2);
  FPoller.Process;
  FPoller.Synchronize(False);
  Assert.IsTrue(FPoller.IsInitialized);
  Assert.IsFalse(FPoller.IsCapsLockOn);
end;

end.
