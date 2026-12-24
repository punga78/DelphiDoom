{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a sentry of mars_city1 that  }
{  takes as its enemy the monster that attacks the player (the real data)     }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. A monster_turret      }
{  (team 1) is spawned in front of the player and takes him as its enemy: it   }
{  goes into the enemy list of the player. A char_sentry with lead_player 1    }
{  (team 0) is spawned beside him and activated (its script waits for that in  }
{  state_WaitForTrigger): its checkForEnemy asks $player1.hasEnemies() and     }
{  closestReachableEnemyOfEntity / closestEnemyToPoint.                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCitySentry;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCitySentry = class
  strict private
    class function Base: string; static;
  public
    /// <summary>
    ///   The turret that attacks the player is in his enemy list; the sentry that leads the player, once activated,
    ///   takes the turret as its enemy and goes to state_Combat
    /// </summary>
    [Test]
    procedure LaSentinellaDovrebbeScegliereLaTorrettaCheAttaccaIlGiocatore;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AI, DelphiDoom.D3Game.AI.Sight.Intf, DelphiDoom.D3Game.AI.SightWorld,
  DelphiDoom.D3Game.EnemyList.Intf, DelphiDoom.D3Game.EnemyList.Rules, DelphiDoom.D3Game.SysCmds.Spawn,
  DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Engine, DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  STurret = 's5_turret';
  SSentry = 's5_sentry';
  SStateCombat = 'state_Combat';
  SStateWaitForTrigger = 'state_WaitForTrigger';
  // the frames of state_Begin of the sentry (a waitFrame, then setState)
  SETTLE_FRAMES = 5;
  // the player is spawned and the scripts of the start have run
  START_FRAMES = 100;
  // the turret takes the player as its enemy at its first frame
  TURRET_FRAMES = 10;
  // 5 s at 16 ms a frame
  WATCH_FRAMES = 312;
  // the sentry beside the player, out of the way of the turret
  SENTRY_SIDE = 80.0;

class function TTestD3GameMarsCitySentry.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure SpawnEntity(const AEngine: TD3Engine; const ACommand: string);
var
  LArgs: TIdCmdArgs;
begin
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString(AnsiString(ACommand), False);
    TD3SpawnCommand.Execute(AEngine.Game.Game, LArgs);
  finally
    LArgs.Free;
  end;
end;

// the physics is an interface: read in the test routine, its temporary would live until the end of the routine,
// after the engine, and release the physics of a player already freed
function OriginOf(const AEntity: TD3Entity): TIdVec3;
begin
  Result := AEntity.GetPhysics.GetOrigin;
end;

function NameOf(const AEntity: TObject): string;
begin
  if AEntity is TD3Entity then
    Result := string(TD3Entity(AEntity).GetName)
  else
    Result := '(none)';
end;

procedure TTestD3GameMarsCitySentry.LaSentinellaDovrebbeScegliereLaTorrettaCheAttaccaIlGiocatore;
var
  LBase, LSave: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex, LSentryEnemyFrame: Integer;
  LEntity, LPlayer: TD3Entity;
  LTurret, LSentry: TD3AI;
  LWorld: ID3SightWorld;
  LLists: ID3EnemyLists;
  LOrigin: TIdVec3;
  LEnemies: TArray<TObject>;
  LStates: TStringBuilder;
  LLastState: string;
  LArgs: TDoomScriptEventArgs;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255sentry' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LStates := TStringBuilder.Create;
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        LOutput.Append(AText);
      end;
    LEnvironment.BasePath := LBase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    try
      LEngine.Init(['+set', 'fs_basepath', AnsiString(LBase), '+set', 'fs_savepath', AnsiString(LSave), '+map', SMap]);
      // the player has its box: it would start the intro cinematic and stay frozen (and hidden) in it
      TD3MarsCityIntro.Cancel(LEngine);
      for LIndex := 1 to START_FRAMES do
        LEngine.RunFrame;
      Assert.IsNotNull(LEngine.Game, LOutput.ToString);
      LPlayer := LEngine.Game.Game.GetLocalPlayer;
      Assert.IsNotNull(LPlayer, 'player');
      LWorld := TD3GameSightWorld.Create(LEngine.Game.Game, LEngine.Game.Game);
      Assert.IsTrue(Supports(LWorld, ID3EnemyLists, LLists), 'the game has the enemy lists');
      Assert.IsFalse(TD3EnemyListRules.HasEnemies(LWorld, LLists, LPlayer), 'enemies of the player at the start');

      SpawnEntity(LEngine, 'spawn monster_turret name ' + STurret);
      LEntity := LEngine.Game.Game.FindEntity(STurret);
      Assert.IsTrue(LEntity is TD3AI, STurret);
      LTurret := TD3AI(LEntity);
      for LIndex := 1 to TURRET_FRAMES do
        LEngine.RunFrame;
      Assert.IsTrue(LTurret.Enemy.GetEnemy = LPlayer, 'the turret attacks the player');
      LEnemies := TD3EnemyListRules.Enemies(LWorld, LLists, LPlayer);
      Assert.AreEqual<Integer>(1, Length(LEnemies), 'the enemy list of the player');
      Assert.IsTrue(LEnemies[0] = LTurret, 'the turret in the enemy list of the player');
      Assert.IsTrue(TD3EnemyListRules.ClosestEnemyToPoint(LWorld, LLists, LPlayer, OriginOf(LPlayer)) =
        LTurret, 'the closest enemy of the player');

      LOrigin := OriginOf(LPlayer);
      SpawnEntity(LEngine, Format('spawn char_sentry name %s lead_player 1 origin "%.2f %.2f %.2f"',
        [SSentry, LOrigin.X, LOrigin.Y + SENTRY_SIDE, LOrigin.Z + 1], TFormatSettings.Invariant));
      LEntity := LEngine.Game.Game.FindEntity(SSentry);
      Assert.IsTrue(LEntity is TD3AI, SSentry);
      LSentry := TD3AI(LEntity);
      // state_WaitForTrigger clears AI_ACTIVATED when it starts (two frames after the spawn): activated before, the
      // sentry would wait for ever
      for LIndex := 1 to SETTLE_FRAMES do
        LEngine.RunFrame;
      Assert.AreEqual(SStateWaitForTrigger, string(LSentry.ScriptState), 'the sentry waits for its trigger');
      Assert.IsNull(LSentry.Enemy.GetEnemy, 'no enemy before the trigger');
      LArgs := Default(TDoomScriptEventArgs);
      LArgs[0] := TD3Entity.EntityArg(LPlayer);
      LSentry.ProcessEvent(LEngine.Game.Game.GetEvents.Activate, LArgs);

      LSentryEnemyFrame := -1;
      LLastState := '';
      for LIndex := 1 to WATCH_FRAMES do
      begin
        LEngine.RunFrame;
        if string(LSentry.ScriptState) <> LLastState then
        begin
          LLastState := string(LSentry.ScriptState);
          LStates.Append(Format(' %d:%s', [LIndex, LLastState]));
        end;
        if (LSentryEnemyFrame < 0) and (LSentry.Enemy.GetEnemy = LTurret) then
          LSentryEnemyFrame := LIndex;
      end;
      System.Writeln(Format('mars_city1: the turret is the enemy of %s; the sentry took %s as enemy at frame %d, ' +
        'enemy now %s, states%s; turret state %s, %d launched',
        [NameOf(LTurret.Enemy.GetEnemy), STurret, LSentryEnemyFrame, NameOf(LSentry.Enemy.GetEnemy),
        LStates.ToString, string(LTurret.ScriptState), LEngine.Game.ProjectileStats.GetLaunched],
        TFormatSettings.Invariant));
      Assert.IsTrue(LSentryEnemyFrame > 0, 'the sentry takes the turret as its enemy');
      Assert.IsTrue(LStates.ToString.Contains(SStateCombat), 'the sentry goes to state_Combat');
    finally
      // the senses hold the game by its interfaces (not counted): they go before the game
      LWorld := nil;
      LLists := nil;
      LEngine.Free;
    end;
  finally
    LStates.Free;
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCitySentry);

end.
