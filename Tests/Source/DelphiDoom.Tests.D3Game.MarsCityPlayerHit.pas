{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the turret of mars_city1     }
{  that hits and kills the player (the real data)                              }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1 with g_playerScript 1 (the }
{  player has the model of its animations, so it is presented and its combat  }
{  model is linked), read only if the data is there (DELPHIDOOM_DOOM3_BASE or  }
{  Reference\_dati\doom3, the folder that has base\pak000.pk4); the data are   }
{  not in the repository. A monster_turret (team 1) is spawned in front of the }
{  player with the console command spawn and shoots by itself.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityPlayerHit;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Doom3.Engine;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityPlayerHit = class
  strict private
    FBase: string;
    FSave: string;
    FOutput: TStringBuilder;
    FEngine: TD3Engine;
    class function Base: string; static;
    procedure StartWithTurret;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The bullets of the turret hit the combat model of the player: the damage counts of the game rise, the health
    ///   of the player goes down by what they count, and the last damage is the one of the turret
    /// </summary>
    [Test]
    procedure IProiettiliDellaTorrettaDovrebberoColpireIlGiocatore;
    /// <summary>
    ///   The turret kills the player: AI_DEAD, the respawn times of Killed, and the session told <c>died</c> after the
    ///   maximum time
    /// </summary>
    [Test]
    procedure LaTorrettaDovrebbeUccidereIlGiocatoreELaSessioneSaperlo;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.SysCmds.Spawn, DelphiDoom.Doom3.Types, DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  STurret = 'q4_turret';
  STurretDamage = 'damage_bullet_turret';
  SDied = 'died';
  START_FRAMES = 100;
  // 5 s at 16 ms a frame
  WATCH_FRAMES = 312;
  // the turret needs about 10 s; then 11.7 s (respawn_delay and MAX_RESPAWN_TIME) before the session hears of it
  DEATH_FRAMES = 1200;
  RESPAWN_FRAMES = 800;

class function TTestD3GameMarsCityPlayerHit.Base: string;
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

procedure TTestD3GameMarsCityPlayerHit.Setup;
begin
  FBase := Base;
  FEngine := nil;
  FOutput := nil;
  FSave := '';
end;

procedure TTestD3GameMarsCityPlayerHit.TearDown;
begin
  FreeAndNil(FEngine);
  FreeAndNil(FOutput);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
end;

procedure TTestD3GameMarsCityPlayerHit.StartWithTurret;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
  LArgs: TIdCmdArgs;
  LIndex: Integer;
begin
  FSave := TPath.Combine(TPath.GetTempPath, 'dd255playerhit' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(FSave);
  FOutput := TStringBuilder.Create;
  LOutput := FOutput;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  LEnvironment.BasePath := FBase;
  LEnvironment.SavePath := FSave;
  FEngine := TD3Engine.Create(LEnvironment);
  // g_playerScript before the map: the player is spawned with the model of its animations
  FEngine.Init(['+set', 'fs_basepath', AnsiString(FBase), '+set', 'fs_savepath', AnsiString(FSave), '+set',
    'g_playerScript', '1', '+map', SMap]);
  TD3MarsCityIntro.Cancel(FEngine);
  for LIndex := 1 to START_FRAMES do
    FEngine.RunFrame;
  Assert.IsNotNull(FEngine.Game, FOutput.ToString);
  Assert.AreEqual(0, FEngine.Game.DamageStats.GetHits, 'no hit before the turret');
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString('spawn monster_turret name ' + STurret, False);
    TD3SpawnCommand.Execute(FEngine.Game.Game, LArgs);
  finally
    LArgs.Free;
  end;
  Assert.IsTrue(FEngine.Game.Game.FindEntity(STurret) is TD3AI, STurret);
end;

procedure TTestD3GameMarsCityPlayerHit.IProiettiliDellaTorrettaDovrebberoColpireIlGiocatore;
var
  LPlayer: TD3Player;
  LIndex, LFirstHitFrame, LStartHealth, LStartArmor: Integer;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  StartWithTurret;
  LPlayer := FEngine.Game.Game.GetLocalPlayer as TD3Player;
  Assert.IsNotNull(LPlayer.Animation, 'the player has its animations (g_playerScript 1)');
  Assert.IsNotNull(LPlayer.CombatModel, 'the combat model of the player');
  LStartHealth := LPlayer.Health;
  LStartArmor := LPlayer.Armor;
  LFirstHitFrame := -1;
  for LIndex := 1 to WATCH_FRAMES do
  begin
    FEngine.RunFrame;
    if (LFirstHitFrame < 0) and (FEngine.Game.DamageStats.GetHits > 0) then
      LFirstHitFrame := LIndex;
  end;
  System.Writeln(Format('mars_city1: the turret: %d launched, %d hits from frame %d, %d health taken; the player ' +
    'from %d to %d (armor %d to %d), last damage %s', [FEngine.Game.ProjectileStats.GetLaunched,
    FEngine.Game.DamageStats.GetHits, LFirstHitFrame, FEngine.Game.DamageStats.GetHealth, LStartHealth, LPlayer.Health,
    LStartArmor, LPlayer.Armor, string(LPlayer.DamageRules.LastDamageDef)]));
  Assert.IsTrue(LFirstHitFrame > 0, 'a hit');
  Assert.IsTrue(LPlayer.Health < LStartHealth, 'the health goes down');
  Assert.AreEqual(LStartHealth - LPlayer.Health, FEngine.Game.DamageStats.GetHealth,
    'the health lost is the one counted');
  Assert.AreEqual(STurretDamage, string(LPlayer.DamageRules.LastDamageDef));
end;

procedure TTestD3GameMarsCityPlayerHit.LaTorrettaDovrebbeUccidereIlGiocatoreELaSessioneSaperlo;
var
  LPlayer: TD3Player;
  LIndex, LDeathTime, LDiedTime, LMinRespawn, LMaxRespawn, LHealth: Integer;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  StartWithTurret;
  LPlayer := FEngine.Game.Game.GetLocalPlayer as TD3Player;
  LDeathTime := -1;
  for LIndex := 1 to DEATH_FRAMES do
  begin
    FEngine.RunFrame;
    if LPlayer.Health <= 0 then
    begin
      LDeathTime := FEngine.Game.Game.Time;
      Break;
    end;
  end;
  Assert.IsTrue(LDeathTime > 0, 'the player dies');
  Assert.IsTrue(LPlayer.DamageRules.Dead, 'AI_DEAD');
  Assert.AreEqual(1, FEngine.Game.DamageStats.GetKilled, 'one kill: the player');
  // read now: the session that hears died unloads the map, and the player with it
  LMinRespawn := LPlayer.DamageRules.MinRespawnTime;
  LMaxRespawn := LPlayer.DamageRules.MaxRespawnTime;
  LHealth := LPlayer.Health;
  Assert.IsTrue(LMaxRespawn > LMinRespawn, 'the respawn times');
  LDiedTime := -1;
  for LIndex := 1 to RESPAWN_FRAMES do
  begin
    if FEngine.Game.Game.SessionCommand = SDied then
    begin
      LDiedTime := FEngine.Game.Game.Time;
      Break;
    end;
    FEngine.RunFrame;
  end;
  System.Writeln(Format('mars_city1: the player died at %d ms (health %d), the session heard of it at %d ms ' +
    '(respawn from %d to %d ms)', [LDeathTime, LHealth, LDiedTime, LMinRespawn, LMaxRespawn]));
  Assert.AreEqual(SDied, string(FEngine.Game.Game.SessionCommand), 'the session command');
  Assert.IsTrue(LDiedTime > LMaxRespawn, 'after the maximum time');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityPlayerHit);

end.
