{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the hud of the player on     }
{  mars_city1 (the real data)                                                  }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1 with guis/hud.gui read and }
{  drawn into the gui model after every frame, read only if the data is there  }
{  (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has        }
{  base\pak000.pk4); the data are not in the repository. The intro is          }
{  cancelled. A monster_zombie_maint is spawned with the console command spawn;}
{  its melee attack (idAI::AttackMelee) is not ported, so the test gives the   }
{  player the damage of its melee def, with the zombie as the attacker, as     }
{  AttackMelee does.                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityHud;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Doom3.Engine;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityHud = class
  strict private
    FBase: string;
    FSave: string;
    FOutput: TStringBuilder;
    FEngine: TD3Engine;
    class function Base: string; static;
    procedure Start;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   guis/hud.gui is read and drawn after the intro is cancelled: the windows draw quads and the readout of the
    ///   health says the health of the player
    /// </summary>
    [Test]
    procedure LHudDovrebbeEssereDisegnatoConLaSaluteDelGiocatore;
    /// <summary>
    ///   The melee damage of the zombie lowers the health of the player, and the next draw of the hud shows the new
    ///   health in the state and in the text of the readout
    /// </summary>
    [Test]
    procedure IlDannoDelloZombiDovrebbeCambiareLaSaluteMostrata;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.AI, DelphiDoom.D3Game.PlayerHud.Types, DelphiDoom.D3Game.SysCmds.Spawn, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.HudGuiAdapter,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SHud = 'guis/hud.gui';
  SZombie = 'q4_zombie';
  SZombieMelee = 'melee_zombie_maint_Left';
  SHealthWindow = 'MPHealth';
  START_FRAMES = 60;

class function TTestD3GameMarsCityHud.Base: string;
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

procedure TTestD3GameMarsCityHud.Setup;
begin
  FBase := Base;
  FEngine := nil;
  FOutput := nil;
  FSave := '';
end;

procedure TTestD3GameMarsCityHud.TearDown;
begin
  FreeAndNil(FEngine);
  FreeAndNil(FOutput);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
end;

procedure TTestD3GameMarsCityHud.Start;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
  LIndex: Integer;
begin
  FSave := TPath.Combine(TPath.GetTempPath, 'dd255hud' + TPath.GetGUIDFileName);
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
  FEngine.Init(['+set', 'fs_basepath', AnsiString(FBase), '+set', 'fs_savepath', AnsiString(FSave), '+map', SMap]);
  TD3MarsCityIntro.Cancel(FEngine);
  for LIndex := 1 to START_FRAMES do
    FEngine.RunFrame;
  Assert.IsNotNull(FEngine.Game, FOutput.ToString);
end;

procedure TTestD3GameMarsCityHud.LHudDovrebbeEssereDisegnatoConLaSaluteDelGiocatore;
var
  LPlayer: TD3Player;
  LAdapter: TD3HudGuiAdapter;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  Start;
  LPlayer := FEngine.Game.Game.GetLocalPlayer as TD3Player;
  Assert.IsNotNull(LPlayer.Hud, 'the hud of the player');
  Assert.AreEqual(SHud, string(LPlayer.Hud.HudName));
  Assert.IsTrue((LPlayer.Hud.Hud as TObject) is TD3HudGuiAdapter, 'a gui of the engine');
  LAdapter := TD3HudGuiAdapter(LPlayer.Hud.Hud as TObject);
  System.Writeln(Format('mars_city1: the hud drawn %d times, %d skipped under the camera; the last redraw %d quads, ' +
    '%d surfaces, %d vertexes; health %s, window %s says ''%s''', [LPlayer.Hud.Counts.Drawn,
    LPlayer.Hud.Counts.Skipped[hsCamera], LAdapter.LastQuads, LAdapter.LastSurfaces, LAdapter.LastVerts,
    string(LAdapter.GetStateString('player_health')), SHealthWindow, string(LAdapter.WindowText(SHealthWindow))]));
  Assert.IsTrue(LPlayer.Hud.Counts.Drawn >= START_FRAMES, 'drawn after every frame');
  Assert.IsTrue(LAdapter.LastQuads > 0, 'the windows draw');
  Assert.IsTrue(LAdapter.LastVerts > 0, 'into the gui model');
  Assert.AreEqual(IntToStr(LPlayer.Health), string(LAdapter.GetStateString('player_health')));
  Assert.AreEqual(IntToStr(LPlayer.Health), string(LAdapter.WindowText(SHealthWindow)));
end;

procedure TTestD3GameMarsCityHud.IlDannoDelloZombiDovrebbeCambiareLaSaluteMostrata;
var
  LPlayer: TD3Player;
  LZombie: TD3Entity;
  LAdapter: TD3HudGuiAdapter;
  LArgs: TIdCmdArgs;
  LBefore, LIndex: Integer;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  Start;
  LArgs := TIdCmdArgs.Create;
  try
    LArgs.TokenizeString('spawn monster_zombie_maint name ' + SZombie, False);
    TD3SpawnCommand.Execute(FEngine.Game.Game, LArgs);
  finally
    LArgs.Free;
  end;
  LZombie := FEngine.Game.Game.FindEntity(SZombie);
  Assert.IsTrue(LZombie is TD3AI, SZombie);
  FEngine.RunFrame;
  LPlayer := FEngine.Game.Game.GetLocalPlayer as TD3Player;
  LAdapter := TD3HudGuiAdapter(LPlayer.Hud.Hud as TObject);
  LBefore := LPlayer.Health;
  Assert.AreEqual(IntToStr(LBefore), string(LAdapter.WindowText(SHealthWindow)), 'before the damage');
  // idAI::AttackMelee: enemy->Damage( this, this, globalKickDir, meleeDefName, 1.0f, INVALID_JOINT )
  LPlayer.Damage(LZombie, LZombie, TIdVec3.Create(1, 0, 0), SZombieMelee, 1.0, -1);
  Assert.IsTrue(LPlayer.Health < LBefore, 'the zombie hurts the player');
  for LIndex := 1 to 2 do
    FEngine.RunFrame;
  System.Writeln(Format('mars_city1: the melee of the zombie: health %d -> %d, the hud shows %s, window %s says ''%s''',
    [LBefore, LPlayer.Health, string(LAdapter.GetStateString('player_health')), SHealthWindow,
    string(LAdapter.WindowText(SHealthWindow))]));
  Assert.AreEqual(IntToStr(LPlayer.Health), string(LAdapter.GetStateString('player_health')));
  Assert.AreEqual(IntToStr(LPlayer.Health), string(LAdapter.WindowText(SHealthWindow)), 'the readout drawn');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityHud);

end.
