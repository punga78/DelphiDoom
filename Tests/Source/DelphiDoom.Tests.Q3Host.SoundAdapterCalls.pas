{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - what the sound adapter     }
{  passes to the sound system: the sounds of the entities, their positions and  }
{  the listener (the state of the system after each call)                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.SoundAdapterCalls;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Audio.Q3.Types, DelphiDoom.Audio.Q3.Intf,
  DelphiDoom.Audio.Q3.SoundSystem, DelphiDoom.Audio.Q3.Factory, DelphiDoom.Q3Host.Client.Types,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.ClientSoundAdapter,
  DelphiDoom.Tests.Audio.Q3.Fakes;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3SoundAdapterCalls = class
  strict private
    FClock: TQ3FakeClock;
    FClockIntf: IQ3SoundClock;
    FDevice: TQ3FakeDevice;
    FDeviceIntf: IQ3SoundDevice;
    FSystem: TQ3SoundSystem;
    FAdapter: IQ3HostSound;
    FHandle: Integer;
    class function Vector(AX, AY, AZ: Single): TQ3HostVec3; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnSuonoInLoopDovrebbeRestareAttivoEMorireAlLoopSuccessivo;
    [Test]
    procedure UnSuonoInLoopVeroDovrebbeRestareFinoAllaFermata;
    [Test]
    procedure FermareUnSuonoInLoopDovrebbeSpegnerlo;
    [Test]
    procedure UnSuonoCheParteDaUnaPosizioneDovrebbeIniziareUnCanale;
    [Test]
    procedure LaPosizioneDiUnaEntitaDovrebbeArrivareAlSistema;
    [Test]
    procedure UnaEntitaFuoriDallaTabellaDovrebbeSollevareUnaEccezione;
    [Test]
    procedure RespatializeDovrebbeSpostareLAscoltatore;
  end;

implementation

class function TTestQ3SoundAdapterCalls.Vector(AX, AY, AZ: Single): TQ3HostVec3;
begin
  Result[0] := AX;
  Result[1] := AY;
  Result[2] := AZ;
end;

procedure TTestQ3SoundAdapterCalls.Setup;
var
  LSamples: TArray<SmallInt>;
  LAdapter: TQ3SoundSystemAdapter;
begin
  FClock := TQ3FakeClock.Create;
  FClockIntf := FClock;
  FDevice := TQ3FakeDevice.Create;
  FDeviceIntf := FDevice;
  FDevice.Configure(2, 8192, 16, 22050, 1024);
  FSystem := TQ3SoundSystemFactory.CreateSoundSystem(FDeviceIntf, FClockIntf, nil, nil);
  FSystem.Init;
  FSystem.BeginRegistration;
  SetLength(LSamples, 200);
  FHandle := FSystem.Registry.AddSound('sound/loop.wav', LSamples, 200);
  LAdapter := TQ3SoundSystemAdapter.Create(FSystem);
  FAdapter := LAdapter;
end;

procedure TTestQ3SoundAdapterCalls.TearDown;
begin
  FAdapter := nil;
  FSystem.Free;
  FDeviceIntf := nil;
  FClockIntf := nil;
end;

procedure TTestQ3SoundAdapterCalls.UnSuonoInLoopDovrebbeRestareAttivoEMorireAlLoopSuccessivo;
var
  LLoop: TQ3LoopSound;
begin
  FAdapter.AddLoopingSound(5, Vector(1, 2, 3), Vector(0, 0, 0), FHandle);
  LLoop := FSystem.Loops.LoopOf(5);
  Assert.IsTrue(LLoop.Active);
  Assert.IsTrue(LLoop.Kill, 'the entity adds it every frame: the next clear removes it');
  Assert.AreEqual<Single>(2, LLoop.Origin[1]);
  FAdapter.ClearLoopingSounds(False);
  Assert.IsFalse(FSystem.Loops.LoopOf(5).Active);
end;

procedure TTestQ3SoundAdapterCalls.UnSuonoInLoopVeroDovrebbeRestareFinoAllaFermata;
begin
  FAdapter.AddRealLoopingSound(6, Vector(4, 5, 6), Vector(0, 0, 0), FHandle);
  Assert.IsTrue(FSystem.Loops.LoopOf(6).Active);
  Assert.IsFalse(FSystem.Loops.LoopOf(6).Kill);
  // a clear that does not kill everything leaves it
  FAdapter.ClearLoopingSounds(False);
  Assert.IsTrue(FSystem.Loops.LoopOf(6).Active);
  FAdapter.ClearLoopingSounds(True);
  Assert.IsFalse(FSystem.Loops.LoopOf(6).Active);
end;

procedure TTestQ3SoundAdapterCalls.FermareUnSuonoInLoopDovrebbeSpegnerlo;
begin
  FAdapter.AddRealLoopingSound(7, Vector(0, 0, 0), Vector(0, 0, 0), FHandle);
  FAdapter.StopLoopingSound(7);
  Assert.IsFalse(FSystem.Loops.LoopOf(7).Active);
end;

procedure TTestQ3SoundAdapterCalls.UnSuonoCheParteDaUnaPosizioneDovrebbeIniziareUnCanale;
var
  LOrigin: TQ3HostVec3;
begin
  LOrigin := Vector(10, 20, 30);
  Assert.IsFalse(FSystem.Pool.ScanChannelStarts);
  FAdapter.StartSound(@LOrigin, 2, 1, FHandle);
  Assert.IsTrue(FSystem.Pool.ScanChannelStarts);
end;

procedure TTestQ3SoundAdapterCalls.LaPosizioneDiUnaEntitaDovrebbeArrivareAlSistema;
begin
  FAdapter.UpdateEntityPosition(9, Vector(4, 5, 6));
  Assert.AreEqual<Single>(4, FSystem.Loops.OriginOf(9)[0]);
  Assert.AreEqual<Single>(5, FSystem.Loops.OriginOf(9)[1]);
  Assert.AreEqual<Single>(6, FSystem.Loops.OriginOf(9)[2]);
end;

procedure TTestQ3SoundAdapterCalls.UnaEntitaFuoriDallaTabellaDovrebbeSollevareUnaEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      FAdapter.UpdateEntityPosition(5000, Vector(0, 0, 0));
    end, EQ3SoundException);
end;

procedure TTestQ3SoundAdapterCalls.RespatializeDovrebbeSpostareLAscoltatore;
var
  LAxis: TQ3HostAxis;
begin
  LAxis[0] := Vector(1, 0, 0);
  LAxis[1] := Vector(0, 1, 0);
  LAxis[2] := Vector(0, 0, 1);
  FAdapter.Respatialize(3, Vector(7, 8, 9), LAxis, 0);
  Assert.AreEqual(3, FSystem.Listener.Number);
  Assert.AreEqual<Single>(8, FSystem.Listener.Origin[1]);
  Assert.AreEqual<Single>(1, FSystem.Listener.Axis[0][0]);
end;

end.
