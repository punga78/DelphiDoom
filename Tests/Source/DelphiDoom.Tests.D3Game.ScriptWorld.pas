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
  DUnitX.TestFramework, DelphiDoom.DoomScript.Intf, DelphiDoom.D3Game.ScriptWorld, DelphiDoom.Tests.D3Game.WorldRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameScriptWorld = class
  strict private
    FRig: TD3WorldRig;
    FWorld: TD3ScriptWorld;
    FWorldRef: IDoomScriptWorld;
    function Spawn(const AName: AnsiString): Integer;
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
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.LogPrinter, DelphiDoom.Tests.IdLib.Fakes;

{ TTestD3GameScriptWorld }

procedure TTestD3GameScriptWorld.Setup;
begin
  FRig := TD3WorldRig.Create;
  FRig.World.AddDef('thing', ['spawnclass', 'idRecorder', 'color', 'red']);
  FWorld := TD3ScriptWorld.Create(TD3GameLogPrinter.Create(TIdLibLogRecorder.Create));
  FWorldRef := FWorld;
  FWorld.Attach(FRig.Game);
end;

procedure TTestD3GameScriptWorld.TearDown;
begin
  FWorld.Attach(nil);
  FWorldRef := nil;
  FreeAndNil(FRig);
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

end.
