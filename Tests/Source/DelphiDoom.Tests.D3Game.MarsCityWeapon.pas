{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the player of mars_city1     }
{  takes the pistol and shoots (the real data)                                 }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. The map has           }
{  no_Weapons 1: the player starts with the fists, lowered. The command        }
{  give weapon_pistol takes the rule away as the original does, and the        }
{  synthetic usercmd holds the attack button.                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityWeapon;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>The weapon of the player on the real map, with the real weapon scripts and view models</summary>
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityWeapon = class
  strict private
    class function Base: string; static;
  public
    /// <summary>
    ///   The fists are the first weapon, linked to their script; after give weapon_pistol the pistol is raised, and
    ///   with the attack button held it fires its clip: the projectiles are counted and the ammo goes down
    /// </summary>
    [Test]
    procedure IlGiocatoreDovrebbeImpugnareLaPistolaESparare;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Engine,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  // the player is spawned and the scripts of the start have run
  START_FRAMES = 100;
  // the fists go down, the pistol comes up (the posted selectWeapon is half a second later)
  SWITCH_FRAMES = 120;
  // 6 s of fire at 16 ms a frame
  FIRE_FRAMES = 375;
  // the slots of player_doommarine
  FISTS_SLOT = 0;
  PISTOL_SLOT = 1;
  // ammo_bullets of ammo_types
  BULLETS = 2;

class function TTestD3GameMarsCityWeapon.Base: string;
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

procedure TTestD3GameMarsCityWeapon.IlGiocatoreDovrebbeImpugnareLaPistolaESparare;
var
  LBase, LSave: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex, LBullets, LLaunched: Integer;
  LPlayer: TD3Player;
  LWeapon: ID3PlayerWeapon;
  LArgs: TIdCmdArgs;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255weapon' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LArgs := TIdCmdArgs.Create;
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
      // the player has its box: it would start the intro cinematic and stay frozen in it
      TD3MarsCityIntro.Cancel(LEngine);
      for LIndex := 1 to START_FRAMES do
        LEngine.RunFrame;
      Assert.IsNotNull(LEngine.Game, LOutput.ToString);
      Assert.IsTrue(LEngine.Game.Game.GetLocalPlayer is TD3Player, 'player');
      LPlayer := TD3Player(LEngine.Game.Game.GetLocalPlayer);
      LWeapon := LPlayer.Weapons.GetWeapon;
      Assert.IsNotNull(LWeapon, 'the weapon entity');
      Assert.AreEqual('player1_weapon', string(LWeapon.GetEntity.GetName));
      // no_Weapons: the fists, linked to weapon_fists.script, and hidden
      Assert.AreEqual(FISTS_SLOT, LPlayer.Weapons.CurrentWeapon);
      Assert.IsTrue(LWeapon.IsLinked, 'linked');
      Assert.IsTrue(LPlayer.Weapons.HiddenWeapon, 'no_Weapons hides the weapon');
      Assert.IsFalse(LPlayer.Inventory.HasWeapon(PISTOL_SLOT), 'only the fists with no_Weapons');
      Assert.AreEqual(48, LPlayer.Inventory.AmmoCount(BULLETS), 'ammo_bullets of player_doommarine');

      LArgs.TokenizeString('give weapon_pistol', False);
      TD3GiveCommand.Execute(LEngine.Game.Game, LEngine.Game.Game, LEngine.Game.Machine.Events, LArgs);
      // the item touches its owner with an event posted at 0 ms: the next frame
      LEngine.RunFrame;
      Assert.IsTrue(LPlayer.Inventory.HasWeapon(PISTOL_SLOT), 'the pistol is given');
      Assert.AreEqual(60, LPlayer.Inventory.AmmoCount(BULLETS), 'and its 12 bullets');
      for LIndex := 2 to SWITCH_FRAMES do
        LEngine.RunFrame;
      Assert.AreEqual(PISTOL_SLOT, LPlayer.Weapons.CurrentWeapon, 'the pistol is the current weapon');
      Assert.IsFalse(LPlayer.Weapons.HiddenWeapon, 'selectWeapon shows it');
      Assert.IsTrue(LWeapon.IsReady, 'raised and idle');
      Assert.AreEqual(12, LWeapon.AmmoInClip, 'a full clip');

      LEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
      for LIndex := 1 to FIRE_FRAMES do
        LEngine.RunFrame;
      LLaunched := LEngine.Game.ProjectileStats.GetLaunched;
      LBullets := LPlayer.Inventory.AmmoCount(BULLETS);
      System.Writeln(Format('mars_city1: the pistol launched %d projectiles, %d exploded; %d bullets left, %d in the clip',
        [LLaunched, LEngine.Game.ProjectileStats.GetExploded, LBullets, LWeapon.AmmoInClip]));
      Assert.IsTrue(LLaunched > 0, 'the pistol fires');
      Assert.AreEqual(60 - LLaunched, LBullets, 'one bullet a shot');
      Assert.AreEqual(LLaunched, LPlayer.Weapons.ProjectilesFired, 'AddProjectilesFired');
    finally
      LWeapon := nil;
      LEngine.Free;
    end;
  finally
    LArgs.Free;
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityWeapon);

end.
