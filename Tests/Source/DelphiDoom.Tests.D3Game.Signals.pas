{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the signals of the entities  }
{                                                                              }
{  The scripts that wait for a signal of a door (sys.onSignal, idEntity::      }
{  Signal). Expected values worked out by hand from Entity.cpp, Mover.cpp and  }
{  Script_Thread.cpp: no C++ parity.                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Signals;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSignals = class
  strict private
    FRig: TD3SavePlayerRig;
    class function CreateRig(const AMain: AnsiString): TD3SavePlayerRig; static;
    class procedure SaveTo(const ARig: TD3SavePlayerRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3SavePlayerRig; const AStream: TStream); static;
    class function Count(const ARig: TD3SavePlayerRig; const AText: string): Integer; static;
    procedure Load(const AMain: AnsiString);
    function Door: TD3Entity;
    function Printed(const AText: string): Integer;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeEseguireLaFunzioneUnaVoltaEAbbandonareIlResto;
    [Test]
    procedure NonDovrebbeEseguireNullaDopoClearSignalThread;
    [Test]
    procedure LoStessoThreadDovrebbeCambiareFunzione;
    [Test]
    procedure ChiRichiedeIlSegnaleNellaFunzioneNonDovrebbeRipartireSubito;
    [Test]
    procedure UnThreadFinitoNonDovrebbeEseguireNulla;
    [Test]
    procedure IlMoverDovrebbeDareIlSuoSegnaleQuandoArriva;

    [Test]
    procedure LaRimozioneDovrebbeDareIlSegnale;
    [Test]
    procedure IlGiocatoreCheUrtaDovrebbeDareIlSegnaleDelTocco;
    [Test]
    procedure IlSegnaleDovrebbeAttraversareIlSalvataggio;
  end;

implementation

uses
  DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Player, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.ScriptWorld,
  DelphiDoom.D3Game.LogPrinter, DelphiDoom.Tests.D3Game.MapRig;

const
  SFired = 'handler ran';
  SNever = 'main went on';
  SHandlers = 'void handler() { sys.println( "handler ran" ); }'#10 +
    'void other() { sys.println( "other ran" ); }'#10 +
    'void again() { sys.println( "again ran" ); sys.onSignal( 2, $door1, "again" ); sys.wait( 1000 ); }'#10;
  START_FRAMES = 4;

class function TTestD3GameSignals.CreateRig(const AMain: AnsiString): TD3SavePlayerRig;
begin
  Result := TD3SavePlayerRig.Create(TD3MapRig.MapText(True), SHandlers + 'void main() {'#10 + AMain + #10'}'#10);
end;

class procedure TTestD3GameSignals.SaveTo(const ARig: TD3SavePlayerRig; const AStream: TStream);
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LSaver: TD3GameSaveGame;
begin
  LTable := TD3SaveClassTable.Create(ARig.Rig.Classes);
  LClasses := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  LTable.RegisterClass('idPlainStart', nil, nil);
  LSaver := TD3GameSaveGame.Create(ARig.Rig.Game, LClasses, ARig.Rig.Scripts.Machine);
  try
    LSaver.Save(AStream);
  finally
    LSaver.Free;
  end;
end;

class procedure TTestD3GameSignals.RestoreFrom(const ARig: TD3SavePlayerRig; const AStream: TStream);
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LCatalog: ICollisionMaterialCatalog;
  LSaver: TD3GameSaveGame;
begin
  LTable := TD3SaveClassTable.Create(ARig.Rig.Classes);
  LClasses := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  LTable.RegisterClass('idPlainStart', nil, nil);
  LCatalog := ARig.Rig.Catalog;
  LSaver := TD3GameSaveGame.Create(ARig.Rig.Game, LClasses, ARig.Rig.Scripts.Machine,
    function(const AName: AnsiString): TCollisionMaterial
    begin
      Result := LCatalog.FindMaterial(string(AName));
    end);
  try
    AStream.Position := 0;
    LSaver.Restore(AStream);
  finally
    LSaver.Free;
  end;
end;

class function TTestD3GameSignals.Count(const ARig: TD3SavePlayerRig; const AText: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in ARig.Rig.Scripts.Log.Entries do
    if LLine.Contains(AText) then
      Inc(Result);
end;

procedure TTestD3GameSignals.Load(const AMain: AnsiString);
var
  LWorld: TD3ScriptWorld;
begin
  FRig := CreateRig(AMain);
  // the signals of the scripts go to the entities of the game
  LWorld := TD3ScriptWorld.Create(TD3GameLogPrinter.Create(FRig.Rig.Scripts.Log));
  FRig.Rig.Scripts.Host.SignalWorld := LWorld;
  LWorld.Attach(FRig.Rig.Game);
  FRig.Frames(START_FRAMES);
end;

procedure TTestD3GameSignals.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameSignals.Door: TD3Entity;
begin
  Result := FRig.Rig.Game.FindEntity('door1');
end;

function TTestD3GameSignals.Printed(const AText: string): Integer;
begin
  Result := Count(FRig, AText);
end;

procedure TTestD3GameSignals.DovrebbeEseguireLaFunzioneUnaVoltaEAbbandonareIlResto;
begin
  Load('sys.onSignal( 2, $door1, "handler" ); sys.wait( 1 ); sys.println( "main went on" );');
  Assert.IsTrue(Door.HasSignal(D3_SIG_TRIGGER));
  Door.Signal(D3_SIG_BLOCKED);
  Assert.AreEqual(0, Printed(SFired), 'another signal');
  Door.Signal(D3_SIG_TRIGGER);
  Assert.AreEqual(1, Printed(SFired));
  Assert.IsFalse(Door.HasSignal(D3_SIG_TRIGGER), 'nobody waits any more');
  Door.Signal(D3_SIG_TRIGGER);
  FRig.Frames(120);
  Assert.AreEqual(1, Printed(SFired));
  Assert.AreEqual(0, Printed(SNever), 'the function takes the place of what the thread did');
end;

procedure TTestD3GameSignals.NonDovrebbeEseguireNullaDopoClearSignalThread;
begin
  Load('sys.onSignal( 2, $door1, "handler" ); sys.clearSignalThread( 2, $door1 ); sys.wait( 1 ); ' +
    'sys.println( "main went on" );');
  Assert.IsFalse(Door.HasSignal(D3_SIG_TRIGGER));
  Door.Signal(D3_SIG_TRIGGER);
  FRig.Frames(120);
  Assert.AreEqual(0, Printed(SFired));
  Assert.AreEqual(1, Printed(SNever));
end;

procedure TTestD3GameSignals.LoStessoThreadDovrebbeCambiareFunzione;
begin
  Load('sys.onSignal( 2, $door1, "handler" ); sys.onSignal( 2, $door1, "other" ); sys.wait( 1 );');
  Door.Signal(D3_SIG_TRIGGER);
  Assert.AreEqual(0, Printed(SFired));
  Assert.AreEqual(1, Printed('other ran'));
end;

procedure TTestD3GameSignals.ChiRichiedeIlSegnaleNellaFunzioneNonDovrebbeRipartireSubito;
begin
  Load('sys.onSignal( 2, $door1, "again" ); sys.wait( 1 );');
  Door.Signal(D3_SIG_TRIGGER);
  Assert.AreEqual(1, Printed('again ran'));
  Assert.IsTrue(Door.HasSignal(D3_SIG_TRIGGER), 'it waits again');
  Door.Signal(D3_SIG_TRIGGER);
  Assert.AreEqual(2, Printed('again ran'));
end;

procedure TTestD3GameSignals.UnThreadFinitoNonDovrebbeEseguireNulla;
begin
  Load('sys.onSignal( 2, $door1, "handler" );');
  Door.Signal(D3_SIG_TRIGGER);
  Assert.AreEqual(0, Printed(SFired));
end;

procedure TTestD3GameSignals.IlMoverDovrebbeDareIlSuoSegnaleQuandoArriva;
begin
  // the door opens for the player next to it
  Load('sys.onSignal( 7, $door1, "handler" ); sys.wait( 20 ); sys.println( "main went on" );');
  Assert.IsTrue(Door.HasSignal(D3_SIG_MOVER_POS2));
  Assert.AreEqual(0, Printed(SFired), 'still on the way');
  FRig.Frames(200);
  Assert.AreEqual(1, Printed(SFired));
  Assert.IsFalse(Door.HasSignal(D3_SIG_MOVER_POS2));
end;


procedure TTestD3GameSignals.LaRimozioneDovrebbeDareIlSegnale;
begin
  Load('sys.onSignal( 3, $door1, "handler" ); sys.wait( 1 );');
  Door.ProcessEntityEvent(FRig.Rig.Game.GetEvents.Remove, nil);
  Assert.AreEqual(1, Printed(SFired));
end;

procedure TTestD3GameSignals.IlGiocatoreCheUrtaDovrebbeDareIlSegnaleDelTocco;
var
  LTrace: TCollisionTrace;
begin
  Load('sys.onSignal( 0, $door1, "again" ); sys.wait( 1 );');
  LTrace := Default(TCollisionTrace);
  LTrace.C.EntityNum := Door.EntityNumber;
  Assert.IsFalse((FRig.Rig.Game.GetLocalPlayer as TD3Player).Collide(LTrace, TIdVec3.Create(0, 0, 0)));
  Assert.AreEqual(1, Printed('again ran'));
end;

procedure TTestD3GameSignals.IlSegnaleDovrebbeAttraversareIlSalvataggio;
const
  MAIN: AnsiString = 'sys.onSignal( 2, $door1, "handler" ); sys.wait( 20 ); sys.println( "main went on" );';
var
  LStream: TMemoryStream;
  LRestored: TD3SavePlayerRig;
  LDoor: TD3Entity;
begin
  Load(MAIN);
  LStream := TMemoryStream.Create;
  LRestored := nil;
  try
    SaveTo(FRig, LStream);
    // its script has not run: the signal can only come from the save
    LRestored := CreateRig(MAIN);
    Assert.IsFalse(LRestored.Rig.Game.FindEntity('door1').HasSignal(D3_SIG_TRIGGER));
    RestoreFrom(LRestored, LStream);
    LRestored.Frame := START_FRAMES;
    LDoor := LRestored.Rig.Game.FindEntity('door1');
    Assert.IsTrue(LDoor.HasSignal(D3_SIG_TRIGGER), 'the signal is back');
    LDoor.Signal(D3_SIG_TRIGGER);
    Assert.AreEqual(1, Count(LRestored, SFired));
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSignals);

end.
