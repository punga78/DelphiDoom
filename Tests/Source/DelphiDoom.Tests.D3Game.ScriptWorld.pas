{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the world of the script machine}
{                                                                              }
{  The game is the one of the world rig; the machine has the files and the log }
{  of the fakes. No game data.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ScriptWorld;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.DoomScript.Intf, DelphiDoom.D3Game.ScriptWorld,
  DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.Tests.D3Game.WorldRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameScriptWorld = class
  strict private
    FRig: TD3WorldRig;
    FWorld: TD3ScriptWorld;
    FWorldRef: IDoomScriptWorld;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    function Spawn(const AName: AnsiString): Integer;
    function SpawnThing: TD3Entity;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnaEntitaGenerataDovrebbeEsserePoiTrovataPerNome;
    [Test]
    procedure UnNomeSconosciutoDovrebbeDareMenoUno;
    [Test]
    procedure LeChiaviDellEntitaDovrebberoEssereCopiate;
    [Test]
    procedure CopiareDaNessunaEntitaNonDovrebbeCambiareNulla;
    [Test]
    procedure CopiareDaUnNumeroOltreLaTabellaDovrebbeAvvisareENonCambiareNulla;
    [Test]
    procedure UnSegnaleDovrebbeAndareAllEntita;
    [Test]
    procedure TogliereUnSegnaleDovrebbeTogliereQuelloDelThread;
    [Test]
    procedure TroppiThreadSulloStessoSegnaleDovrebberoDareErrore;
    [Test]
    procedure SenzaGiocoUnaRicercaDovrebbeSollevareEccezione;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.LogPrinter;

{ TTestD3GameScriptWorld }

procedure TTestD3GameScriptWorld.Setup;
begin
  FRig := TD3WorldRig.Create;
  FRig.World.AddDef('thing', ['spawnclass', 'idRecorder', 'color', 'red']);
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  FWorld := TD3ScriptWorld.Create(TD3GameLogPrinter.Create(FLogRef));
  FWorldRef := FWorld;
  FWorld.Attach(FRig.Game);
end;

procedure TTestD3GameScriptWorld.TearDown;
begin
  FWorld.Attach(nil);
  FWorldRef := nil;
  FLogRef := nil;
  FreeAndNil(FRig);
end;

function TTestD3GameScriptWorld.SpawnThing: TD3Entity;
begin
  Result := FRig.Game.GetEntityByNumber(Spawn('thing1'));
end;

function TTestD3GameScriptWorld.Spawn(const AName: AnsiString): Integer;
var
  LArgs: TIdDict;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'thing');
    LArgs.SetValue('name', AName);
    Result := FWorldRef.SpawnEntity(LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameScriptWorld.UnaEntitaGenerataDovrebbeEsserePoiTrovataPerNome;
var
  LNumber: Integer;
begin
  LNumber := Spawn('thing1');
  Assert.IsTrue(LNumber >= 0);
  Assert.AreEqual(LNumber, FWorldRef.FindEntity('thing1'));
end;

procedure TTestD3GameScriptWorld.UnNomeSconosciutoDovrebbeDareMenoUno;
begin
  Assert.AreEqual(-1, FWorldRef.FindEntity('nobody'));
end;

procedure TTestD3GameScriptWorld.LeChiaviDellEntitaDovrebberoEssereCopiate;
var
  LTarget: TIdDict;
begin
  LTarget := TIdDict.Create;
  try
    LTarget.SetValue('own', 'kept');
    FWorldRef.CopyEntitySpawnArgs(Spawn('thing1'), LTarget);
    Assert.AreEqual('red', string(LTarget.GetString('color')));
    Assert.AreEqual('kept', string(LTarget.GetString('own')));
  finally
    LTarget.Free;
  end;
end;

procedure TTestD3GameScriptWorld.CopiareDaNessunaEntitaNonDovrebbeCambiareNulla;
var
  LTarget: TIdDict;
begin
  LTarget := TIdDict.Create;
  try
    FWorldRef.CopyEntitySpawnArgs(-1, LTarget);
    Assert.AreEqual(0, LTarget.GetNumKeyVals);
  finally
    LTarget.Free;
  end;
end;

procedure TTestD3GameScriptWorld.CopiareDaUnNumeroOltreLaTabellaDovrebbeAvvisareENonCambiareNulla;
var
  LTarget: TIdDict;
begin
  LTarget := TIdDict.Create;
  try
    FWorldRef.CopyEntitySpawnArgs(D3_MAX_GENTITIES, LTarget);
    Assert.AreEqual(0, LTarget.GetNumKeyVals);
    Assert.AreEqual(1, FLog.Entries.Count);
    Assert.IsTrue(Copy(FLog.Entries[0], 1, 2) = 'W:');
  finally
    LTarget.Free;
  end;
end;

procedure TTestD3GameScriptWorld.UnSegnaleDovrebbeAndareAllEntita;
var
  LEntity: TD3Entity;
begin
  LEntity := SpawnThing;
  FWorldRef.SetSignal(LEntity.EntityNumber, D3_SIG_BLOCKED, 1, 'func');
  Assert.IsTrue(LEntity.HasSignal(D3_SIG_BLOCKED));
  Assert.IsFalse(LEntity.HasSignal(D3_SIG_TOUCH), 'only the signal asked for');
  // a number with no entity: nothing
  FWorldRef.SetSignal(LEntity.EntityNumber + 1, D3_SIG_BLOCKED, 1, 'func');
  Assert.AreEqual(0, FLog.Entries.Count);
end;

procedure TTestD3GameScriptWorld.TogliereUnSegnaleDovrebbeTogliereQuelloDelThread;
var
  LEntity: TD3Entity;
begin
  LEntity := SpawnThing;
  // nobody asked for a signal yet
  FWorldRef.ClearSignalThread(LEntity.EntityNumber, D3_SIG_BLOCKED, 1);
  FWorldRef.SetSignal(LEntity.EntityNumber, D3_SIG_BLOCKED, 1, 'func');
  FWorldRef.ClearSignalThread(LEntity.EntityNumber, D3_SIG_BLOCKED, 2);
  Assert.IsTrue(LEntity.HasSignal(D3_SIG_BLOCKED), 'another thread');
  FWorldRef.ClearSignalThread(LEntity.EntityNumber, D3_SIG_BLOCKED, 1);
  Assert.IsFalse(LEntity.HasSignal(D3_SIG_BLOCKED));
end;

procedure TTestD3GameScriptWorld.TroppiThreadSulloStessoSegnaleDovrebberoDareErrore;
var
  LEntity: TD3Entity;
  LThread: Integer;
begin
  LEntity := SpawnThing;
  for LThread := 1 to D3_MAX_SIGNAL_THREADS do
    FWorldRef.SetSignal(LEntity.EntityNumber, D3_SIG_BLOCKED, LThread, 'func');
  // the same thread takes no more room
  FWorldRef.SetSignal(LEntity.EntityNumber, D3_SIG_BLOCKED, 1, 'other');
  Assert.WillRaise(
    procedure
    begin
      FWorldRef.SetSignal(LEntity.EntityNumber, D3_SIG_BLOCKED, D3_MAX_SIGNAL_THREADS + 1, 'func');
    end, ED3GameException);
end;

procedure TTestD3GameScriptWorld.SenzaGiocoUnaRicercaDovrebbeSollevareEccezione;
begin
  FWorld.Attach(nil);
  Assert.WillRaise(
    procedure
    begin
      FWorldRef.FindEntity('thing1');
    end, ED3GameException);
end;

end.
