{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the player of mars_city1     }
{  takes the other weapons and shoots (the real data)                          }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. The intro is          }
{  cancelled; give weapon_<name> and give ammo give each weapon of             }
{  player_doommarine after the pistol, the synthetic usercmd holds the attack  }
{  button and then lets it go (the grenade and the bfg fire on the release).   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityWeapons;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   The weapons of the player after the fists and the pistol on the real map, with their real scripts and view
  ///   models: shotgun, machine gun, chain gun, hand grenade, plasma gun, rocket launcher, bfg
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityWeapons = class
  strict private
    class function Base: string; static;
  public
    /// <summary>
    ///   Every weapon is given, raised as the current one and fired: projectiles are launched (13 a shot for the
    ///   shotgun), the ammo of its kind goes down by the projectiles fired, and no warning comes out of the scripts
    /// </summary>
    [Test]
    procedure OgniArmaDovrebbeAlzarsiESparareISuoiProiettili;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.D3Game.Weapon, DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine, DelphiDoom.Tests.D3Game.MarsCityIntro;

type
  TWeaponCase = record
    Name: AnsiString;
    Slot: Integer;
    AmmoType: Integer;
    // projectiles a shot (SHOTGUN_NUMPROJECTILES of weapon_shotgun.script)
    PerShot: Integer;
    // powerAmmo: the bfg takes the power of its charge from the clip, not one a shot
    PowerAmmo: Boolean;
  end;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SWarning = 'WARNING';
  // the player is spawned and the scripts of the start have run
  START_FRAMES = 100;
  // the most frames to raise a weapon (43 to 53 frames on the real data)
  RAISE_FRAMES = 240;
  // the attack button held, then let go
  HOLD_FRAMES = 120;
  RELEASE_FRAMES = 120;
  // the slots of player_doommarine and the kinds of ammo_types
  WEAPONS: array[0..6] of TWeaponCase = (
    (Name: 'weapon_shotgun'; Slot: 2; AmmoType: 1; PerShot: 13; PowerAmmo: False),
    (Name: 'weapon_machinegun'; Slot: 3; AmmoType: 8; PerShot: 1; PowerAmmo: False),
    (Name: 'weapon_chaingun'; Slot: 4; AmmoType: 9; PerShot: 1; PowerAmmo: False),
    (Name: 'weapon_handgrenade'; Slot: 5; AmmoType: 5; PerShot: 1; PowerAmmo: False),
    (Name: 'weapon_plasmagun'; Slot: 6; AmmoType: 4; PerShot: 1; PowerAmmo: False),
    (Name: 'weapon_rocketlauncher'; Slot: 7; AmmoType: 3; PerShot: 1; PowerAmmo: False),
    (Name: 'weapon_bfg'; Slot: 8; AmmoType: 7; PerShot: 1; PowerAmmo: True));

class function TTestD3GameMarsCityWeapons.Base: string;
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

procedure TTestD3GameMarsCityWeapons.OgniArmaDovrebbeAlzarsiESparareISuoiProiettili;
var
  LBase, LSave, LBefore: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex, LFrame, LLaunched, LFired, LAmmo: Integer;
  LPlayer: TD3Player;
  LWeapon: ID3PlayerWeapon;
  LArgs: TIdCmdArgs;
  LCase: TWeaponCase;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255weapons' + TPath.GetGUIDFileName);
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
      TD3MarsCityIntro.Cancel(LEngine);
      for LIndex := 1 to START_FRAMES do
        LEngine.RunFrame;
      Assert.IsNotNull(LEngine.Game, LOutput.ToString);
      Assert.IsTrue(LEngine.Game.Game.GetLocalPlayer is TD3Player, 'player');
      LPlayer := TD3Player(LEngine.Game.Game.GetLocalPlayer);
      LWeapon := LPlayer.Weapons.GetWeapon;
      // the posted selectWeapon of def_weapon1 is the only thing that shows the weapon hidden by no_Weapons (as in
      // the original): without the pistol the other weapons would stay lowered
      LArgs.TokenizeString('give weapon_pistol', False);
      TD3GiveCommand.Execute(LEngine.Game.Game, LEngine.Game.Game, LEngine.Game.Machine.Events, LArgs);
      for LIndex := 1 to START_FRAMES do
        LEngine.RunFrame;
      Assert.IsFalse(LPlayer.Weapons.HiddenWeapon, 'selectWeapon of the pistol shows the weapon');
      for LCase in WEAPONS do
      begin
        LArgs.TokenizeString('give ' + LCase.Name, False);
        TD3GiveCommand.Execute(LEngine.Game.Game, LEngine.Game.Game, LEngine.Game.Machine.Events, LArgs);
        LArgs.TokenizeString('give ammo', False);
        TD3GiveCommand.Execute(LEngine.Game.Game, LEngine.Game.Game, LEngine.Game.Machine.Events, LArgs);
        // the item touches its owner with an event posted at 0 ms
        LEngine.RunFrame;
        Assert.IsTrue(LPlayer.Inventory.HasWeapon(LCase.Slot), string(LCase.Name) + ' given');
        LPlayer.Weapons.SelectWeapon(LCase.Slot, False);
        LFrame := 0;
        while (LFrame < RAISE_FRAMES) and not ((LPlayer.Weapons.CurrentWeapon = LCase.Slot) and LWeapon.IsReady) do
        begin
          LEngine.RunFrame;
          Inc(LFrame);
        end;
        Assert.AreEqual(LCase.Slot, LPlayer.Weapons.CurrentWeapon, string(LCase.Name) + ' current');
        Assert.IsTrue(LWeapon.IsReady, Format('%s raised and idle after %d frames (status %d, state %s, lowered %s)',
          [string(LCase.Name), LFrame, Ord(TD3Weapon(LWeapon.GetEntity).Status),
          string(TD3Weapon(LWeapon.GetEntity).Script.State), BoolToStr(TD3Weapon(LWeapon.GetEntity).Lowered, True)]));

        LBefore := LOutput.ToString;
        LLaunched := LEngine.Game.ProjectileStats.GetLaunched;
        LFired := LPlayer.Weapons.ProjectilesFired;
        LAmmo := LPlayer.Inventory.AmmoCount(LCase.AmmoType);
        LEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
        for LIndex := 1 to HOLD_FRAMES do
          LEngine.RunFrame;
        LEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
        for LIndex := 1 to RELEASE_FRAMES do
          LEngine.RunFrame;
        LLaunched := LEngine.Game.ProjectileStats.GetLaunched - LLaunched;
        LFired := LPlayer.Weapons.ProjectilesFired - LFired;
        System.Writeln(Format('mars_city1: %s raised in %d frames, launched %d projectiles (%d counted by the ' +
          'player), ammo %d -> %d, %d in the clip', [string(LCase.Name), LFrame, LLaunched, LFired, LAmmo,
          LPlayer.Inventory.AmmoCount(LCase.AmmoType), LWeapon.AmmoInClip]));
        Assert.IsTrue(LLaunched > 0, string(LCase.Name) + ' fires');
        Assert.AreEqual(LLaunched, LFired, string(LCase.Name) + ' AddProjectilesFired');
        Assert.AreEqual(0, LLaunched mod LCase.PerShot, string(LCase.Name) + ' projectiles a shot');
        if LCase.PowerAmmo then
          Assert.IsTrue(LPlayer.Inventory.AmmoCount(LCase.AmmoType) < LAmmo, string(LCase.Name) + ' uses its ammo')
        else
          Assert.AreEqual(LAmmo - LLaunched div LCase.PerShot, LPlayer.Inventory.AmmoCount(LCase.AmmoType),
            string(LCase.Name) + ' one ammo a shot');
        Assert.IsFalse(Copy(LOutput.ToString, Length(LBefore) + 1, MaxInt).Contains(SWarning),
          string(LCase.Name) + ': ' + Copy(LOutput.ToString, Length(LBefore) + 1, MaxInt));
      end;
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
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityWeapons);

end.
