{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a zombie of mars_city1 that  }
{  walks to the player on the navigation of the map (the real data)           }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. A                     }
{  monster_zombie_jumpsuit (team 1, use_aas aas48) is spawned 340 units away:  }
{  player: it takes him as its enemy, goes to state_Combat and combat_chase    }
{  calls moveToEnemy, which walks it on maps/game/mars_city1.aas48; close to    }
{  the player it hits him in melee (testMeleeAttack, the frame command melee).  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityZombie;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityZombie = class
  strict private
    class function Base: string; static;
  public
    /// <summary>
    ///   The zombie sees the player, goes to state_Combat and moves to him with moveToEnemy: the move is
    ///   MOVE_TO_ENEMY with an area of the navigation and the distance to the player gets shorter
    /// </summary>
    [Test]
    procedure LoZombieDovrebbeAndareVersoIlGiocatore;
    /// <summary>
    ///   The zombie that reaches the player hits him in melee: testMeleeAttack is true, the frame commands
    ///   <c>melee</c> of <c>melee_attack</c> call attackMelee and the player loses health with the damage of
    ///   <c>melee_zombie_maint_*</c> (15, times the dynamic protection of the player); no warning of the melee events
    /// </summary>
    [Test]
    procedure LoZombieDovrebbeColpireIlGiocatoreInCorpoACorpo;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Math, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.AI.Move.Types, DelphiDoom.D3Game.SysCmds.Spawn, DelphiDoom.D3Game.Player, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SZombie = 't4_zombie';
  SStateCombat = 'state_Combat';
  // the player is spawned and the scripts of the start have run
  START_FRAMES = 100;
  // 10 s at 16 ms a frame
  WATCH_FRAMES = 625;
  // 30 s: the zombie reaches the player after about 10 s, a swing hits after about 0.6 s
  MELEE_FRAMES = 1875;
  // the zombie behind the player and to his right, on the floor of the room (ahead of him the floor ends)
  ZOMBIE_BEHIND = 240.0;
  ZOMBIE_SIDE = 240.0;

class function TTestD3GameMarsCityZombie.Base: string;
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

// GetPhysics gives an interface: a temporary of the test method would outlive the engine and free the physics after it
function OriginOf(const AEntity: TD3Entity): TIdVec3;
begin
  Result := AEntity.GetPhysics.GetOrigin;
end;

function Distance2D(const AFrom, ATo: TIdVec3): Single;
begin
  Result := Sqrt(Sqr(ATo.X - AFrom.X) + Sqr(ATo.Y - AFrom.Y));
end;

// mars_city1 without the intro, after the frames of the start, with the zombie spawned behind the player
function StartWithZombie(const ABase, ASave: string; const AOutput: TStringBuilder; out AZombie: TD3AI;
  out APlayer: TD3Entity): TD3Engine;
var
  LEnvironment: TD3EngineEnvironment;
  LIndex: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LOutput: TStringBuilder;
begin
  LOutput := AOutput;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  LEnvironment.BasePath := ABase;
  LEnvironment.SavePath := ASave;
  Result := TD3Engine.Create(LEnvironment);
  try
    Result.Init(['+set', 'fs_basepath', AnsiString(ABase), '+set', 'fs_savepath', AnsiString(ASave), '+map', SMap]);
    // the player has its box: it would start the intro cinematic and stay frozen (and hidden) in it
    TD3MarsCityIntro.Cancel(Result);
    for LIndex := 1 to START_FRAMES do
      Result.RunFrame;
    Assert.IsNotNull(Result.Game, LOutput.ToString);
    APlayer := Result.Game.Game.GetLocalPlayer;
    Assert.IsNotNull(APlayer, 'player');

    LOrigin := OriginOf(APlayer);
    // turned toward the player (spawn turns it the way the player looks): it finds him with its field of view
    SpawnEntity(Result, Format('spawn monster_zombie_jumpsuit name %s origin "%.2f %.2f %.2f" angle %.2f',
      [SZombie, LOrigin.X - ZOMBIE_BEHIND, LOrigin.Y - ZOMBIE_SIDE, LOrigin.Z + 1,
      RadToDeg(ArcTan2(ZOMBIE_SIDE, ZOMBIE_BEHIND))], TFormatSettings.Invariant));
    LEntity := Result.Game.Game.FindEntity(SZombie);
    Assert.IsTrue(LEntity is TD3AI, SZombie);
    AZombie := TD3AI(LEntity);
    Assert.IsNotNull(AZombie.Movement.Aas, 'the zombie has the navigation of aas48');
  except
    Result.Free;
    raise;
  end;
end;

procedure TTestD3GameMarsCityZombie.LoZombieDovrebbeAndareVersoIlGiocatore;
var
  LBase, LSave: string;
  LOutput, LStates: TStringBuilder;
  LEngine: TD3Engine;
  LIndex, LEnemyFrame, LChaseFrame, LToAreaNum: Integer;
  LPlayer: TD3Entity;
  LZombie: TD3AI;
  LStart: TIdVec3;
  LStartDistance, LNearest, LDistance: Single;
  LLastState: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255zombie' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LStates := TStringBuilder.Create;
  try
    LEngine := StartWithZombie(LBase, LSave, LOutput, LZombie, LPlayer);
    try
      LEngine.RunFrame;
      LStart := OriginOf(LZombie);
      LStartDistance := Distance2D(LStart, OriginOf(LPlayer));
      LNearest := LStartDistance;
      LEnemyFrame := -1;
      LChaseFrame := -1;
      LToAreaNum := 0;
      LLastState := '';
      for LIndex := 1 to WATCH_FRAMES do
      begin
        LEngine.RunFrame;
        if string(LZombie.ScriptState) <> LLastState then
        begin
          LLastState := string(LZombie.ScriptState);
          LStates.Append(Format(' %d:%s', [LIndex, LLastState]));
        end;
        if (LEnemyFrame < 0) and (LZombie.Enemy.GetEnemy = LPlayer) then
          LEnemyFrame := LIndex;
        if (LChaseFrame < 0) and (LZombie.Movement.State.Command = TD3MoveCommand.ToEnemy) then
        begin
          LChaseFrame := LIndex;
          LToAreaNum := LZombie.Movement.State.ToAreaNum;
        end;
        LDistance := Distance2D(OriginOf(LZombie), OriginOf(LPlayer));
        if LDistance < LNearest then
          LNearest := LDistance;
      end;
      System.Writeln(Format('mars_city1: the zombie from (%.2f %.2f %.2f), %.2f from the player; enemy at frame %d, ' +
        'moveToEnemy at frame %d (area %d), states%s; at the end (%.2f %.2f %.2f), %.2f from the player, the nearest ' +
        '%.2f, move %d status %d',
        [LStart.X, LStart.Y, LStart.Z, LStartDistance, LEnemyFrame, LChaseFrame, LToAreaNum, LStates.ToString,
        OriginOf(LZombie).X, OriginOf(LZombie).Y, OriginOf(LZombie).Z,
        Distance2D(OriginOf(LZombie), OriginOf(LPlayer)), LNearest,
        Ord(LZombie.Movement.State.Command), Ord(LZombie.Movement.State.Status)], TFormatSettings.Invariant));
      Assert.IsTrue(LEnemyFrame > 0, 'the zombie takes the player as its enemy');
      Assert.IsTrue(LStates.ToString.Contains(SStateCombat), 'the zombie goes to state_Combat: ' + LStates.ToString);
      Assert.IsTrue(LChaseFrame > 0, 'the zombie moves to its enemy');
      Assert.IsTrue(LToAreaNum > 0, 'on the navigation of the map');
      Assert.IsTrue(LNearest < LStartDistance - 64, 'the zombie walks toward the player');
    finally
      LEngine.Free;
    end;
  finally
    LStates.Free;
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

procedure TTestD3GameMarsCityZombie.LoZombieDovrebbeColpireIlGiocatoreInCorpoACorpo;
var
  LBase, LSave: string;
  LOutput, LHits: TStringBuilder;
  LEngine: TD3Engine;
  LIndex, LHealth, LStartHealth, LFirstHitFrame, LFirstHit, LHitCount, LMeleeFrames: Integer;
  LPlayer: TD3Entity;
  LZombie: TD3AI;
  LDamageDef: AnsiString;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255zombie' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LHits := TStringBuilder.Create;
  try
    LEngine := StartWithZombie(LBase, LSave, LOutput, LZombie, LPlayer);
    try
      LStartHealth := LPlayer.Health;
      LHealth := LStartHealth;
      LFirstHitFrame := -1;
      LFirstHit := 0;
      LHitCount := 0;
      LMeleeFrames := 0;
      LDamageDef := '';
      for LIndex := 1 to MELEE_FRAMES do
      begin
        LEngine.RunFrame;
        if LZombie.TestMelee then
          Inc(LMeleeFrames);
        if LPlayer.Health < LHealth then
        begin
          Inc(LHitCount);
          LHits.Append(Format(' %d:%d', [LIndex, LHealth - LPlayer.Health]));
          if LFirstHitFrame < 0 then
          begin
            LFirstHitFrame := LIndex;
            LFirstHit := LHealth - LPlayer.Health;
            LDamageDef := (LPlayer as TD3Player).DamageRules.LastDamageDef;
          end;
        end;
        LHealth := LPlayer.Health;
        if LHealth <= 0 then
          Break;
      end;
      System.Writeln(Format('mars_city1: the zombie in melee range for %d frames; the player from %d to %d health ' +
        'in %d hits (frame:damage%s), the first with %s; %d saving throws',
        [LMeleeFrames, LStartHealth, LPlayer.Health, LHitCount, LHits.ToString, string(LDamageDef),
        Length(LOutput.ToString.Split(['Saving throw.'])) - 1],
        TFormatSettings.Invariant));
      Assert.IsTrue(LMeleeFrames > 0, 'the zombie gets in melee range of the player');
      Assert.IsTrue(LFirstHitFrame > 0, 'the zombie hits the player: ' + LOutput.ToString);
      Assert.IsTrue(string(LDamageDef).StartsWith('melee_zombie_maint_'), 'the damage of the melee: ' +
        string(LDamageDef));
      // 15 of melee_zombie_maint_*, times the dynamic protection of skill 1 (g_damageScale goes down by 0.05)
      Assert.IsTrue((LFirstHit >= 14) and (LFirstHit <= 15), 'the first hit: ' + IntToStr(LFirstHit));
      Assert.IsFalse(LOutput.ToString.Contains('''testMeleeAttack'' is not supported'), 'testMeleeAttack');
      Assert.IsFalse(LOutput.ToString.Contains('''attackMelee'' is not supported'), 'attackMelee');
    finally
      LEngine.Free;
    end;
  finally
    LHits.Free;
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityZombie);

end.
