{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of what an AI of Doom 3 does to what stops it while  }
{  it moves: the damage of an attack begun and the kick of a moveable          }
{                                                                              }

{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIMoveAttack;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.AI,
  DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIMoveAttack = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    FFrame: Integer;
    procedure SetDataFile(const AName, AFile: string);
    procedure Frames(const ACount: Integer);
    function AI(const AName: AnsiString): TD3AI;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>attackBegin and the enemy within the melee range: the damage of the def, then the attack is over</summary>
    [Test]
    procedure UnAttaccoIniziatoDovrebbeFerireIlNemicoVicino;
    /// <summary>af_push_moveables: the figure hits what it touches, not idAI::StaticMove</summary>
    [Test]
    procedure ConAfPushMoveablesNonDovrebbeFerire;
    /// <summary>
    ///   kick_force of the def (60 in monster_default), 4096 without it; a constant of 2048 threw the boxes at the
    ///   player fast enough to kill him (the library of game/admin)
    /// </summary>
    [Test]
    procedure LaForzaDelCalcioDovrebbeEssereQuellaDellaDef;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Game.Entity, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_leaper { "spawnclass" "idAI" "model" "test_cube" "health" "100" "size" "16 16 32" ' +
    '"melee_range" "64" "kick_force" "60" }'#10 +
    'entityDef ai_pusher { "spawnclass" "idAI" "model" "test_cube" "health" "100" "size" "16 16 32" ' +
    '"melee_range" "64" "af_push_moveables" "1" }'#10 +
    'entityDef ai_victim { "spawnclass" "idAI" "model" "test_cube" "health" "100" "size" "16 16 32" "team" "0" }'#10 +
    'entityDef melee_leap_test { "damage" "15" }'#10;
  SEntities =
    '// entity 3'#10 +
    '{'#10 +
    '"classname" "ai_leaper"'#10 +
    '"name" "leaper1"'#10 +
    '"origin" "0 200 2"'#10 +
    '}'#10 +
    '// entity 4'#10 +
    '{'#10 +
    '"classname" "ai_victim"'#10 +
    '"name" "victim1"'#10 +
    '"origin" "0 160 2"'#10 +
    '}'#10 +
    '// entity 5'#10 +
    '{'#10 +
    '"classname" "ai_pusher"'#10 +
    '"name" "pusher1"'#10 +
    '"origin" "0 120 2"'#10 +
    '}'#10;
  SAttack = 'melee_leap_test';
  FULL_HEALTH = 100;
  ATTACK_DAMAGE = 15;

procedure TTestD3GameAIMoveAttack.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameAIMoveAttack.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/anims.def', SModels);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  FFrame := 0;
  Frames(3);
end;

procedure TTestD3GameAIMoveAttack.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameAIMoveAttack.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameAIMoveAttack.AI(const AName: AnsiString): TD3AI;
var
  LEntity: TD3Entity;
begin
  LEntity := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(LEntity, string(AName) + ' ' + FLog.Entries.Text);
  Result := LEntity as TD3AI;
end;

procedure TTestD3GameAIMoveAttack.UnAttaccoIniziatoDovrebbeFerireIlNemicoVicino;
var
  LLeaper, LVictim: TD3AI;
begin
  LLeaper := AI('leaper1');
  LVictim := AI('victim1');
  LLeaper.Enemy.SetEnemy(LVictim);
  Frames(1);
  Assert.AreEqual(FULL_HEALTH, LVictim.Health, 'no attack, no damage');
  LLeaper.Enemy.SetEnemy(LVictim);
  LLeaper.Missile.BeginAttack(SAttack);
  Frames(2);
  Assert.AreEqual(FULL_HEALTH - ATTACK_DAMAGE, LVictim.Health, 'once: ' + FLog.Entries.Text);
  Assert.AreEqual('', string(LLeaper.Missile.Attack), 'the attack is over');
end;

procedure TTestD3GameAIMoveAttack.ConAfPushMoveablesNonDovrebbeFerire;
var
  LPusher, LVictim: TD3AI;
begin
  LPusher := AI('pusher1');
  LVictim := AI('victim1');
  LPusher.Enemy.SetEnemy(LVictim);
  LPusher.Missile.BeginAttack(SAttack);
  Frames(2);
  Assert.AreEqual(FULL_HEALTH, LVictim.Health);
  Assert.AreEqual(SAttack, string(LPusher.Missile.Attack), 'the attack goes on');
end;

procedure TTestD3GameAIMoveAttack.LaForzaDelCalcioDovrebbeEssereQuellaDellaDef;
begin
  Assert.AreEqual(60.0, Double(AI('leaper1').KickForce), 0.0);
  Assert.AreEqual(4096.0, Double(AI('pusher1').KickForce), 0.0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAIMoveAttack);

end.
