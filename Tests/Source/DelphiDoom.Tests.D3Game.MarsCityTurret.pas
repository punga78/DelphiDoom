{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a turret that sees the       }
{  player of mars_city1, takes him as its enemy and shoots by itself (the     }
{  real data)                                                                  }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. Every idAI of the     }
{  map is of the team of the player, so none takes him as an enemy (as in the  }
{  original): the test spawns a monster_turret (team 1) in front of him with   }
{  the console command spawn and lets its script decide.                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityTurret;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityTurret = class
  strict private
    class function Base: string; static;
    class function OriginOf(const AEntity: TObject): TIdVec3; static;
  public
    /// <summary>
    ///   The turret spawned in front of the player finds him with findEnemy, takes him as its enemy, sees him
    ///   (AI_ENEMY_VISIBLE, his last visible position), goes to state_Combat and launches its bullets with no
    ///   other command, until it has killed him (the player has his combat model: g_playerScript is 1) and goes
    ///   back to state_Idle with no enemy; no idAI of the map takes him as an enemy
    /// </summary>
    [Test]
    procedure LaTorrettaDovrebbeVedereIlGiocatoreESparareDaSola;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.SysCmds.Spawn, DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Engine,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  STurret = 'q4_turret';
  SStateCombat = 'state_Combat';
  // the player is spawned and the scripts of the start have run
  START_FRAMES = 100;
  // 5 s at 16 ms a frame
  WATCH_FRAMES = 312;

class function TTestD3GameMarsCityTurret.Base: string;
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

// the physics is an interface: read in a function of its own, the reference goes before the engine frees the entity
class function TTestD3GameMarsCityTurret.OriginOf(const AEntity: TObject): TIdVec3;
begin
  Result := TD3Entity(AEntity).GetPhysics.GetOrigin;
end;

procedure TTestD3GameMarsCityTurret.LaTorrettaDovrebbeVedereIlGiocatoreESparareDaSola;
var
  LBase, LSave: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LArgs: TIdCmdArgs;
  LIndex, LEnemyFrame, LFirstShotFrame, LOthers: Integer;
  LEntity, LPlayer: TD3Entity;
  LEnemy: TObject;
  LTurret: TD3AI;
  LSeen: TIdVec3;
  LSeenDistance: Single;
  LCombat: Boolean;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255turret' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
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

      // the actors of the map are of the team of the player: none has an enemy
      LOthers := 0;
      LEntity := LEngine.Game.Game.GetSpawnedEntities.Next;
      while Assigned(LEntity) do
      begin
        if (LEntity is TD3AI) and Assigned(TD3AI(LEntity).Enemy) then
        begin
          LEnemy := TD3AI(LEntity).Enemy.GetEnemy;
          if Assigned(LEnemy) then
            Inc(LOthers);
        end;
        LEntity := LEntity.SpawnNode.Next;
      end;
      Assert.AreEqual(0, LOthers, 'an idAI of the map with an enemy');
      Assert.AreEqual(0, LEngine.Game.ProjectileStats.GetLaunched, 'launched before the turret');

      LArgs := TIdCmdArgs.Create;
      try
        LArgs.TokenizeString('spawn monster_turret name ' + STurret, False);
        TD3SpawnCommand.Execute(LEngine.Game.Game, LArgs);
      finally
        LArgs.Free;
      end;
      LEntity := LEngine.Game.Game.FindEntity(STurret);
      Assert.IsTrue(LEntity is TD3AI, STurret);
      LTurret := TD3AI(LEntity);

      LEnemyFrame := -1;
      LFirstShotFrame := -1;
      LSeenDistance := -1;
      LCombat := False;
      for LIndex := 1 to WATCH_FRAMES do
      begin
        LEngine.RunFrame;
        if (LEnemyFrame < 0) and (LTurret.Enemy.GetEnemy = LPlayer) then
          LEnemyFrame := LIndex;
        if (LTurret.Enemy.GetEnemy = LPlayer) and (string(LTurret.ScriptState) = SStateCombat) then
          LCombat := True;
        if (LFirstShotFrame < 0) and (LEngine.Game.ProjectileStats.GetLaunched > 0) then
        begin
          LFirstShotFrame := LIndex;
          // measured while he is alive: the dead player falls away from where he was seen
          LSeenDistance := (LTurret.Enemy.LastVisibleEnemyPos - OriginOf(LPlayer)).Length;
        end;
      end;
      LSeen := LTurret.Enemy.LastVisibleEnemyPos;
      System.Writeln(Format('mars_city1: the turret took the player as enemy at frame %d, shot first at frame %d, ' +
        '%d launched, %d exploded, state %s; last seen at %.2f %.2f %.2f',
        [LEnemyFrame, LFirstShotFrame, LEngine.Game.ProjectileStats.GetLaunched,
        LEngine.Game.ProjectileStats.GetExploded, string(LTurret.ScriptState), LSeen.X, LSeen.Y, LSeen.Z],
        TFormatSettings.Invariant));
      Assert.IsTrue(LEnemyFrame > 0, 'the player as enemy');
      Assert.IsTrue(LCombat, 'state_Combat against the player');
      Assert.IsTrue(LFirstShotFrame > LEnemyFrame, 'the shots come after the enemy');
      Assert.IsTrue(LEngine.Game.ProjectileStats.GetLaunched > 1, 'launched');
      Assert.IsTrue((LSeenDistance >= 0) and (LSeenDistance < 1), 'the last visible position is the player''s');
      Assert.IsTrue(LPlayer.Health <= 0, 'the turret kills the player');
      Assert.IsNull(LTurret.Enemy.GetEnemy, 'the dead player is no longer the enemy');
      Assert.AreEqual('state_Idle', string(LTurret.ScriptState));
    finally
      LEngine.Free;
    end;
  finally
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityTurret);

end.
