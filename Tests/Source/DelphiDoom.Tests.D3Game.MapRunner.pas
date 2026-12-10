{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - loading, running and closing }
{  maps                                                                        }
{                                                                              }
{  There is no C++ parity: the pieces have their own, the order follows        }
{  Game_local.cpp.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MapRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMapRunner = class
  strict private
    FRig: TD3MapRig;
    procedure CheckUnloaded;
    procedure CheckRunsToTheOpenDoor(const ATag: AnsiString);
    function LoadError(const AMapName: AnsiString): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbePrendereIlNomeDellaMappaDalFileLetto;
    [Test]
    procedure DovrebbePopolareIlGiocoConLaCollisioneDelMondo;
    [Test]
    procedure DovrebbeEseguireIlMainAlPrimoFotogrammaFinoAllaPortaAperta;
    [Test]
    procedure DovrebbeTogliereTuttoAllaChiusura;
    [Test]
    procedure DovrebbeFarGirareLaSecondaMappaDopoLaPrima;
    [Test]
    procedure DovrebbeRestareScaricoSeLaMappaNonEsiste;
    [Test]
    procedure DovrebbeRipulireSeLoScriptNonCompila;
    [Test]
    procedure DovrebbeIgnorareIFotogrammiSenzaMappa;
  end;

implementation

uses
  DelphiDoom.D3Game.MoverBinary;

const
  // enough frames of 16 ms for the door to travel its way
  DOOR_FRAMES = 200;

procedure TTestD3GameMapRunner.Setup;
begin
  FRig := TD3MapRig.Create;
  FRig.AddMap('a', TD3MapRig.DoorScript('A'));
  FRig.AddMap('b', TD3MapRig.DoorScript('B'));
end;

procedure TTestD3GameMapRunner.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameMapRunner.CheckUnloaded;
begin
  Assert.IsFalse(FRig.Runner.Loaded);
  Assert.IsNull(FRig.Game.FindEntity('door1'), 'entita');
  Assert.AreEqual(-1, FRig.Collision.FindModel('worldMap'), 'collisione');
  Assert.AreEqual(0, FRig.Scripts.Machine.NumThreads, 'thread');
  Assert.AreEqual(0, FRig.Scripts.Machine.Queue.Count, 'eventi');
  Assert.AreEqual('', string(FRig.Game.GetMapName));
end;

procedure TTestD3GameMapRunner.CheckRunsToTheOpenDoor(const ATag: AnsiString);
var
  LDoor: TD3MoverBinary;
begin
  FRig.Frames(DOOR_FRAMES);
  LDoor := TD3MoverBinary(FRig.Game.FindEntity('door1'));
  Assert.IsNotNull(LDoor, 'porta');
  Assert.AreEqual(Ord(msPos2), Ord(LDoor.MoverState), 'porta aperta');
  Assert.IsTrue(FRig.Scripts.Printed.Contains('door ' + string(ATag) + ' open'), FRig.Scripts.Printed);
end;

function TTestD3GameMapRunner.LoadError(const AMapName: AnsiString): string;
begin
  Result := '';
  try
    FRig.Runner.LoadMap(AMapName);
  except
    on E: Exception do
      Result := E.ClassName + ': ' + E.Message;
  end;
end;

procedure TTestD3GameMapRunner.DovrebbePrendereIlNomeDellaMappaDalFileLetto;
begin
  FRig.Runner.LoadMap('maps/a.map');
  Assert.AreEqual('maps/a', string(FRig.Game.GetMapName));
end;

procedure TTestD3GameMapRunner.DovrebbePopolareIlGiocoConLaCollisioneDelMondo;
begin
  FRig.Runner.LoadMap('maps/a');
  Assert.IsTrue(FRig.Runner.Loaded);
  Assert.IsNotNull(FRig.Game.FindEntity('door1'));
  Assert.IsTrue(FRig.Collision.FindModel('worldMap') >= 0);
  Assert.AreEqual(0, FRig.Game.Time);
end;

procedure TTestD3GameMapRunner.DovrebbeEseguireIlMainAlPrimoFotogrammaFinoAllaPortaAperta;
begin
  FRig.Runner.LoadMap('maps/a');
  Assert.IsTrue(FRig.Scripts.Printed.Contains('default function ran'), 'doom_main al caricamento');
  Assert.IsFalse(FRig.Scripts.Printed.Contains('main A'), 'il main della mappa aspetta il fotogramma');
  FRig.Frames(1);
  Assert.IsTrue(FRig.Scripts.Printed.Contains('main A'));
  Assert.IsFalse(FRig.Scripts.Printed.Contains('door A open'));
  CheckRunsToTheOpenDoor('A');
end;

procedure TTestD3GameMapRunner.DovrebbeTogliereTuttoAllaChiusura;
begin
  FRig.Runner.LoadMap('maps/a');
  FRig.Frames(3);
  FRig.Runner.UnloadMap;
  CheckUnloaded;
  // a second unload does nothing
  FRig.Runner.UnloadMap;
  CheckUnloaded;
end;

procedure TTestD3GameMapRunner.DovrebbeFarGirareLaSecondaMappaDopoLaPrima;
begin
  FRig.Runner.LoadMap('maps/a');
  FRig.Frames(5);
  // the map command with a map running: the first one is closed by the load
  FRig.Runner.LoadMap('maps/b');
  Assert.AreEqual('maps/b', string(FRig.Game.GetMapName));
  Assert.AreEqual(0, FRig.Game.Time);
  CheckRunsToTheOpenDoor('B');
  Assert.IsFalse(FRig.Scripts.Printed.Contains('door A open'), 'il thread della prima mappa e finito');
end;

procedure TTestD3GameMapRunner.DovrebbeRestareScaricoSeLaMappaNonEsiste;
begin
  Assert.AreEqual('ED3GameException: Couldn''t load maps/none', LoadError('maps/none'));
  CheckUnloaded;
  FRig.Runner.LoadMap('maps/a');
  CheckRunsToTheOpenDoor('A');
end;

procedure TTestD3GameMapRunner.DovrebbeRipulireSeLoScriptNonCompila;
begin
  FRig.AddMap('bad', 'void main() { this is not a script'#10);
  Assert.IsTrue(LoadError('maps/bad').StartsWith('EDoomScript'), 'errore di compilazione');
  CheckUnloaded;
  FRig.Runner.LoadMap('maps/a');
  CheckRunsToTheOpenDoor('A');
end;

procedure TTestD3GameMapRunner.DovrebbeIgnorareIFotogrammiSenzaMappa;
begin
  FRig.Frames(3);
  Assert.AreEqual(0, FRig.Game.FrameNum);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMapRunner);

end.
