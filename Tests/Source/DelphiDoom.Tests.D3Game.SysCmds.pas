{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the console commands of the Doom 3 game - damage,      }
{  give and script - on a game of the composition root (synthetic data)        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SysCmds;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.SysCmds.Script, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>The console commands of SysCmds.cpp; expected values read from it</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSysCmds = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    FScript: TD3ScriptCommand;
    function LocalPlayer: TD3Player;
    function Logged(const AText: string): Boolean;
    procedure RunDamage(const ALine: AnsiString);
    procedure RunGive(const ALine: AnsiString);
    procedure RunScript(const ALine: AnsiString);
    procedure RunNotarget;
    procedure RunTrigger(const ALine: AnsiString);
    procedure RunFrames;
  public
    /// <summary>A map with a player, loaded</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the game and the fakes</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DamageDovrebbeTogliereSaluteAllEntitaNominata;
    [Test]
    procedure DamageDovrebbeStampareLUsoELEntitaMancante;
    [Test]
    procedure GiveHealthEArmorDovrebberoRiempire;
    [Test]
    procedure GiveAllDovrebbeDareArmiEMunizioniETogliereNoWeapons;
    [Test]
    procedure GiveDovrebbeDireCosaNonSaDare;
    [Test]
    procedure GiveDovrebbeRifiutareUnGiocatoreMorto;
    [Test]
    procedure ScriptDovrebbeEseguireIlTestoInUnaFunzioneNumerata;
    [Test]
    procedure ScriptConUnErroreNonDovrebbeEseguireNulla;
    [Test]
    procedure NotargetDovrebbeAccendereESpegnereIlFlagDelGiocatore;
    [Test]
    procedure NotargetDovrebbeRifiutareUnGiocatoreMorto;
    [Test]
    procedure TriggerDovrebbeAttivareLEntitaNominata;
    [Test]
    procedure TriggerDovrebbeStampareLUsoELEntitaMancante;
    [Test]
    procedure ConNotargetIlGiocatoreNonDovrebbeEssereAttaccatoAVista;
    [Test]
    procedure FadeOutDiSysDovrebbeSfumareLaVistaVersoIlColore;
    [Test]
    procedure FadeInEFadeToDiSysDovrebberoSfumareVersoLAlfaDelComando;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Game.SysCmds.Damage, DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.D3Game.SysCmds.Notarget,
  DelphiDoom.D3Game.SysCmds.Trigger, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.D3Game.AI.Sight, DelphiDoom.D3Game.AI.SightWorld,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SMap = 'maps/a';
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" "max_ammo_bullets" "200" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10 +
    'entityDef damage_moverCrush { "damage" "10" }'#10;
  SETTLE_FRAMES = 10;
  // the declarations of the three fades of sys (doom_events.script)
  SFadeEvents: AnsiString =
    'scriptEvent void fadeIn( vector color, float time );'#10 +
    'scriptEvent void fadeOut( vector color, float time );'#10 +
    'scriptEvent void fadeTo( vector color, float alpha, float time );'#10;

procedure TTestD3GameSysCmds.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
  LIndex: Integer;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS + SFadeEvents);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile(SMap + '.map', TD3MapRig.MapText(True));
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', SDecls);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FScript := TD3ScriptCommand.Create;
  FComposition.Loader.LoadMap(SMap);
  for LIndex := 1 to SETTLE_FRAMES do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameSysCmds.TearDown;
begin
  FreeAndNil(FScript);
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

function TTestD3GameSysCmds.LocalPlayer: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

function TTestD3GameSysCmds.Logged(const AText: string): Boolean;
begin
  Result := Pos(AText, FLog.Entries.Text) > 0;
end;

procedure TTestD3GameSysCmds.RunDamage(const ALine: AnsiString);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ALine, False);
    TD3DamageCommand.Execute(FComposition.Game, LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameSysCmds.RunGive(const ALine: AnsiString);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ALine, False);
    TD3GiveCommand.Execute(FComposition.Game, FComposition.Game, FComposition.Machine.Events, LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameSysCmds.RunScript(const ALine: AnsiString);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.AppendArg('script');
    // idCmdArgs strips the quotes: the text of the script is given as one argument
    LArgs.AppendArg(ALine);
    FScript.Execute(FComposition.Game, FComposition.Game, FComposition.Machine, LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameSysCmds.DamageDovrebbeTogliereSaluteAllEntitaNominata;
var
  LBefore: Integer;
begin
  LBefore := LocalPlayer.Health;
  // the number scales damage_moverCrush
  RunDamage('damage ' + LocalPlayer.GetName + ' 2');
  Assert.IsTrue(LocalPlayer.Health < LBefore, 'damaged');
end;

procedure TTestD3GameSysCmds.DamageDovrebbeStampareLUsoELEntitaMancante;
var
  LBefore: Integer;
begin
  LBefore := LocalPlayer.Health;
  RunDamage('damage onlyname');
  Assert.IsTrue(Logged('usage: damage'), 'usage');
  RunDamage('damage nobody 3');
  Assert.IsTrue(Logged('entity not found'), 'not found');
  Assert.AreEqual(LBefore, LocalPlayer.Health);
end;

procedure TTestD3GameSysCmds.GiveHealthEArmorDovrebberoRiempire;
begin
  RunDamage('damage ' + LocalPlayer.GetName + ' 2');
  Assert.IsTrue(LocalPlayer.Health < 100, 'damaged');
  RunGive('give health');
  Assert.AreEqual(100, LocalPlayer.Health, 'health');
  RunGive('give armor');
  Assert.IsTrue(LocalPlayer.Armor > 0, 'armor');
end;

procedure TTestD3GameSysCmds.GiveAllDovrebbeDareArmiEMunizioniETogliereNoWeapons;
var
  LAmmo: Integer;
begin
  FComposition.Game.GetWorldEntity.SpawnArgs.SetBool('no_Weapons', True);
  RunGive('give all');
  Assert.IsFalse(FComposition.Game.GetWorldEntity.SpawnArgs.GetBool('no_Weapons'), 'no_Weapons');
  Assert.IsTrue(LocalPlayer.Inventory.Weapons > 1, 'weapons');
  LAmmo := LocalPlayer.Inventory.AmmoIndex('ammo_bullets');
  Assert.AreEqual(200, LocalPlayer.Inventory.AmmoCount(LAmmo), 'ammo');
end;

procedure TTestD3GameSysCmds.GiveDovrebbeDireCosaNonSaDare;
begin
  RunGive('give berserk');
  Assert.IsTrue(Logged('give berserk: not ported'), 'not ported');
  RunGive('give nothing');
  Assert.IsTrue(Logged('unknown item'), 'unknown');
end;

procedure TTestD3GameSysCmds.GiveDovrebbeRifiutareUnGiocatoreMorto;
begin
  RunDamage('damage ' + LocalPlayer.GetName + ' 1000');
  Assert.IsTrue(LocalPlayer.Health <= 0, 'dead');
  RunGive('give health');
  Assert.IsTrue(Logged('You must be alive'), 'message');
  Assert.IsTrue(LocalPlayer.Health <= 0, 'still dead');
end;

procedure TTestD3GameSysCmds.ScriptDovrebbeEseguireIlTestoInUnaFunzioneNumerata;
var
  LIndex: Integer;
begin
  RunScript('sys.println( "first command" )');
  RunScript('sys.println( "second command" )');
  for LIndex := SETTLE_FRAMES + 1 to 2 * SETTLE_FRAMES do
    FComposition.Runner.RunFrame(LIndex);
  Assert.IsTrue(Logged('first command'), 'first');
  Assert.IsTrue(Logged('second command'), 'second');
  Assert.IsNotNull(FComposition.Machine.ScriptProgram.FindFunction('ConsoleFunction_1'), 'numbered');
end;

procedure TTestD3GameSysCmds.ScriptConUnErroreNonDovrebbeEseguireNulla;
var
  LIndex: Integer;
begin
  RunScript('sys.println( "broken command" ); nonsense(');
  for LIndex := SETTLE_FRAMES + 1 to 2 * SETTLE_FRAMES do
    FComposition.Runner.RunFrame(LIndex);
  Assert.IsFalse(Logged('broken command' + sLineBreak));
  Assert.IsFalse(Logged('sys.println: broken command'));
end;

procedure TTestD3GameSysCmds.RunNotarget;
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString('notarget', False);
    TD3NotargetCommand.Execute(FComposition.Game, LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameSysCmds.RunFrames;
var
  LIndex: Integer;
begin
  for LIndex := SETTLE_FRAMES + 1 to 2 * SETTLE_FRAMES do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameSysCmds.NotargetDovrebbeAccendereESpegnereIlFlagDelGiocatore;
begin
  Assert.IsFalse(LocalPlayer.NoTarget);
  RunNotarget;
  Assert.IsTrue(LocalPlayer.NoTarget);
  Assert.IsTrue(Logged('notarget ON'), 'on');
  RunNotarget;
  Assert.IsFalse(LocalPlayer.NoTarget);
  Assert.IsTrue(Logged('notarget OFF'), 'off');
end;

procedure TTestD3GameSysCmds.NotargetDovrebbeRifiutareUnGiocatoreMorto;
begin
  RunDamage('damage ' + LocalPlayer.GetName + ' 1000');
  RunNotarget;
  Assert.IsTrue(Logged('You must be alive'), 'message');
  Assert.IsFalse(LocalPlayer.NoTarget);
end;

procedure TTestD3GameSysCmds.RunTrigger(const ALine: AnsiString);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(ALine, False);
    TD3TriggerCommand.Execute(FComposition.Game, LArgs);
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameSysCmds.TriggerDovrebbeAttivareLEntitaNominata;
var
  LStart: TIdVec3;
  LMoved: TIdVec3;
begin
  RunFrames;
  LStart := FComposition.Game.FindEntity('door1').GetPhysics.GetOrigin;
  RunTrigger('trigger door1');
  RunFrames;
  LMoved := FComposition.Game.FindEntity('door1').GetPhysics.GetOrigin - LStart;
  Assert.IsTrue(LMoved.Length > 1, 'the door opens');
end;

procedure TTestD3GameSysCmds.TriggerDovrebbeStampareLUsoELEntitaMancante;
begin
  RunTrigger('trigger');
  Assert.IsTrue(Logged('usage: trigger <name of entity to trigger>'), 'usage');
  RunTrigger('trigger nobody');
  Assert.IsTrue(Logged('entity not found'), 'missing');
end;

procedure TTestD3GameSysCmds.ConNotargetIlGiocatoreNonDovrebbeEssereAttaccatoAVista;
var
  LSight: ID3SightWorld;
  LEye: TD3SightEye;
begin
  LSight := TD3GameSightWorld.Create(FComposition.Game, FComposition.Game);
  // an AI of another team (the player is of the team 0)
  LEye := Default(TD3SightEye);
  LEye.Team := 1;
  Assert.AreEqual(D3_ATTACK_ON_SIGHT or D3_ATTACK_ON_DAMAGE or D3_ATTACK_ON_ACTIVATE,
    TD3AISight.ReactionTo(LEye, LSight.Describe(LocalPlayer)));
  RunNotarget;
  // don't attack on sight when attacker is notargeted
  Assert.AreEqual(D3_ATTACK_ON_DAMAGE or D3_ATTACK_ON_ACTIVATE,
    TD3AISight.ReactionTo(LEye, LSight.Describe(LocalPlayer)));
end;

procedure TTestD3GameSysCmds.FadeOutDiSysDovrebbeSfumareLaVistaVersoIlColore;
var
  LTime: Integer;
begin
  RunScript('sys.fadeOut( ''1 0.5 0'', 2 );');
  LTime := FComposition.Game.Time;
  RunFrames;
  Assert.AreEqual(Single(1), LocalPlayer.View.Fading.FadeToColor.X);
  Assert.AreEqual(Single(0.5), LocalPlayer.View.Fading.FadeToColor.Y);
  Assert.AreEqual(Single(1), LocalPlayer.View.Fading.FadeToColor.W, 'fadeOut: alpha 1');
  Assert.AreEqual(1, LocalPlayer.View.Fading.Fades);
  // SEC2MS( 2 ) after the frame of the call (the script runs in the first of the frames)
  Assert.IsTrue(Abs(LocalPlayer.View.Fading.FadeTime - (LTime + 2000)) <= 16 * 2,
    Format('fadeTime %d', [LocalPlayer.View.Fading.FadeTime]));
  Assert.IsTrue(LocalPlayer.View.Fading.CoveredViews > 0, 'the views drawn since are covered');
end;

procedure TTestD3GameSysCmds.FadeInEFadeToDiSysDovrebberoSfumareVersoLAlfaDelComando;
begin
  RunScript('sys.fadeIn( ''0 0 0'', 1 );');
  RunFrames;
  Assert.AreEqual(Single(0), LocalPlayer.View.Fading.FadeToColor.W, 'fadeIn: alpha 0');
  RunScript('sys.fadeTo( ''0 0 1'', 0.25, 0 );');
  RunFrames;
  Assert.AreEqual(Single(0.25), LocalPlayer.View.Fading.FadeToColor.W, 'fadeTo: the alpha given');
  Assert.AreEqual(Single(0.25), LocalPlayer.View.Fading.FadeColor.W, 'a time of 0: the colour at once');
  Assert.AreEqual(2, LocalPlayer.View.Fading.Fades);
end;

end.
