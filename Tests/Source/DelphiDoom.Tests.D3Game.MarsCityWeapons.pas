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
{  button and then lets it go (the grenade and the bfg fire on the release);   }
{  the chainsaw strikes, the soul cube fires its souls and leaves the hand.    }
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
  ///   models: shotgun, machine gun, chain gun, hand grenade, plasma gun, rocket launcher, bfg, chainsaw, soul cube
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
  System.SysUtils, System.IOUtils, System.Math, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.D3Game.Weapon, DelphiDoom.D3Game.SysCmds.Give, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Projectile.Bfg,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Scenes.Intf, DelphiDoom.D3Render.ScreenRect, DelphiDoom.Tests.D3Game.MarsCityIntro;

type
  TWeaponCase = record
    Name: AnsiString;
    Slot: Integer;
    AmmoType: Integer;
    // projectiles a shot (SHOTGUN_NUMPROJECTILES of weapon_shotgun.script); 0: a melee weapon, no projectiles
    PerShot: Integer;
    // powerAmmo: the bfg takes the power of its charge from the clip, not one a shot
    PowerAmmo: Boolean;
    // ammoRequired of the weapon def: the soul cube takes its 5 souls a shot
    AmmoPerShot: Integer;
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
  // the slots of player_doommarine and the kinds of ammo_types (ammo_none 0, ammo_souls 6)
  WEAPONS: array[0..8] of TWeaponCase = (
    (Name: 'weapon_shotgun'; Slot: 2; AmmoType: 1; PerShot: 13; PowerAmmo: False; AmmoPerShot: 1),
    (Name: 'weapon_machinegun'; Slot: 3; AmmoType: 8; PerShot: 1; PowerAmmo: False; AmmoPerShot: 1),
    (Name: 'weapon_chaingun'; Slot: 4; AmmoType: 9; PerShot: 1; PowerAmmo: False; AmmoPerShot: 1),
    (Name: 'weapon_handgrenade'; Slot: 5; AmmoType: 5; PerShot: 1; PowerAmmo: False; AmmoPerShot: 1),
    (Name: 'weapon_plasmagun'; Slot: 6; AmmoType: 4; PerShot: 1; PowerAmmo: False; AmmoPerShot: 1),
    (Name: 'weapon_rocketlauncher'; Slot: 7; AmmoType: 3; PerShot: 1; PowerAmmo: False; AmmoPerShot: 1),
    (Name: 'weapon_bfg'; Slot: 8; AmmoType: 7; PerShot: 1; PowerAmmo: True; AmmoPerShot: 1),
    (Name: 'weapon_chainsaw'; Slot: 10; AmmoType: 0; PerShot: 0; PowerAmmo: False; AmmoPerShot: 0),
    // last: after its shot the cube leaves the hand (weaponHolstered of weapon_soulcube.script)
    (Name: 'weapon_soulcube'; Slot: 9; AmmoType: 6; PerShot: 1; PowerAmmo: False; AmmoPerShot: 5));

// the WARNING lines of the output but those of a victim of the shots: the beams of the bfg kill a soldier of the
// map, who drops his items (the pda joint his model has not, as in the original) and gibs (the smoke trail of the
// pieces is not ported)
function ScriptWarnings(const AOutput: string): string;
const
  SVictimWarnings: array[0..1] of string = ('dropDeathItemJoint refers to invalid joint',
    'the smoke trail ''gibwound.prt'' is not ported');
var
  LLine, LVictim: string;
  LOfVictim: Boolean;
begin
  Result := '';
  for LLine in AOutput.Split([#10]) do
  begin
    if not LLine.Contains(SWarning) then
      Continue;
    LOfVictim := False;
    for LVictim in SVictimWarnings do
      if LLine.Contains(LVictim) then
        LOfVictim := True;
    if not LOfVictim then
      Result := Result + LLine + #10;
  end;
end;

// the most targets of the beams of a bfg projectile in the game, or ACurrent
function MaxBeamTargets(const AEngine: TD3Engine; const ACurrent: Integer): Integer;
var
  LNumber: Integer;
  LEntity: TD3Entity;
begin
  Result := ACurrent;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := AEngine.Game.Game.Entities[LNumber];
    if (LEntity is TD3BFGProjectile) and (Length(TD3BFGProjectile(LEntity).BeamTargets) > Result) then
      Result := Length(TD3BFGProjectile(LEntity).BeamTargets);
  end;
end;

// the draw surfaces of the beams of a bfg projectile in a view of the render world of the game, 64 units behind the
// projectile and looking at the target of its first beam; -1 without a bfg with a beam drawn. AMaterial is the
// material of the first one (the skin of skin_beam over _default)
function BeamDrawSurfaces(const AEngine: TD3Engine; out AMaterial: string): Integer;
var
  LNumber, LIndex: Integer;
  LEntity, LTarget: TD3Entity;
  LProjectile: TD3BFGProjectile;
  LScenes: ID3RenderScenes;
  LView: TD3RenderView;
  LDir: TIdVec3;
  LYaw, LSin, LCos: Single;
  LScene: TD3SceneResult;
  LSurface: TD3DrawSurf;
begin
  Result := -1;
  AMaterial := '';
  if not Supports(AEngine.Game.Game.RenderWorld, ID3RenderScenes, LScenes) then
    Exit;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := AEngine.Game.Game.Entities[LNumber];
    if not (LEntity is TD3BFGProjectile) then
      Continue;
    LProjectile := TD3BFGProjectile(LEntity);
    if (LProjectile.Beams.Count = 0) or (LProjectile.Beams[0].Handle < 0) then
      Continue;
    LTarget := LProjectile.Beams[0].Target.GetEntity(AEngine.Game.Game);
    if not Assigned(LTarget) then
      Continue;
    LDir := (LTarget.GetPhysics.GetAbsBoundsMin + LTarget.GetPhysics.GetAbsBoundsMax) * 0.5 -
      LProjectile.GetPhysics.GetOrigin;
    LDir.Normalize;
    LYaw := DegToRad(LDir.ToYaw);
    LSin := Sin(LYaw);
    LCos := Cos(LYaw);
    LView := Default(TD3RenderView);
    LView.ViewOrigin := LProjectile.GetPhysics.GetOrigin - LDir * 64;
    LView.InitialViewAreaOrigin := LView.ViewOrigin;
    LView.ViewAxis := TIdMat3.Create(LCos, LSin, 0, -LSin, LCos, 0, 0, 0, 1);
    LView.FovX := 90;
    LView.FovY := 90;
    LView.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
    LView.ZNear := D3_DEFAULT_ZNEAR;
    LView.Time := AEngine.Game.Game.Time;
    LScene := LScenes.RenderScene(LView);
    Result := 0;
    for LSurface in LScene.DrawSurfs do
      for LIndex := 0 to LProjectile.Beams.Count - 1 do
        if LSurface.EntityHandle = LProjectile.Beams[LIndex].Handle then
        begin
          if Result = 0 then
            AMaterial := string(LSurface.MaterialName);
          Inc(Result);
        end;
    Exit;
  end;
end;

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
  LBase, LSave, LBefore, LWarnings: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex, LFrame, LLaunched, LFired, LAmmo, LSwings, LBeams, LLaunchedBefore, LFiredBefore: Integer;
  LInHand: Boolean;
  LBeamDraws: Integer;
  LBeamMaterial: string;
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
        // the soul cube taken is already the ideal weapon (the auto switch of idInventory::Give): weapon9_toggle
        // would take the one before it again (as in the original)
        if LPlayer.Weapons.IdealWeapon <> LCase.Slot then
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
        LLaunched := 0;
        LFired := 0;
        LAmmo := LPlayer.Inventory.AmmoCount(LCase.AmmoType);
        LSwings := TD3Weapon(LWeapon.GetEntity).Melee.Swings;
        LBeams := -1;
        LBeamDraws := -1;
        LBeamMaterial := '';
        LEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, True);
        for LIndex := 1 to HOLD_FRAMES + RELEASE_FRAMES do
        begin
          if LIndex = HOLD_FRAMES + 1 then
            LEngine.Game.TestUsercmds.SetButtons(BUTTON_ATTACK, False);
          // only the frames of this weapon: with no souls left the player takes the next best weapon (NextBestWeapon
          // of idPlayer::Weapon_Combat), which fires while the attack is held
          LInHand := LPlayer.Weapons.CurrentWeapon = LCase.Slot;
          LLaunchedBefore := LEngine.Game.ProjectileStats.GetLaunched;
          LFiredBefore := LPlayer.Weapons.ProjectilesFired;
          LEngine.RunFrame;
          if LInHand then
          begin
            Inc(LLaunched, LEngine.Game.ProjectileStats.GetLaunched - LLaunchedBefore);
            Inc(LFired, LPlayer.Weapons.ProjectilesFired - LFiredBefore);
          end;
          LBeams := MaxBeamTargets(LEngine, LBeams);
          // the first frame with a beam drawn: its surface in a view of the render world
          if LCase.PowerAmmo and (LBeamDraws <= 0) then
            LBeamDraws := BeamDrawSurfaces(LEngine, LBeamMaterial);
        end;
        if LCase.PowerAmmo then
        begin
          System.Writeln(Format('mars_city1: %d draw surfaces of the beams of the bfg, material %s',
            [LBeamDraws, LBeamMaterial]));
          Assert.IsTrue(LBeamDraws > 0, 'the beams of the bfg are drawn');
        end;
        LSwings := TD3Weapon(LWeapon.GetEntity).Melee.Swings - LSwings;
        System.Writeln(Format('mars_city1: %s raised in %d frames, launched %d projectiles (%d counted by the ' +
          'player), %d melee calls, ammo %d -> %d, %d in the clip, beam targets %d', [string(LCase.Name), LFrame,
          LLaunched, LFired, LSwings, LAmmo, LPlayer.Inventory.AmmoCount(LCase.AmmoType), LWeapon.AmmoInClip,
          LBeams]));
        if LCase.PerShot = 0 then
        begin
          // the chainsaw: melee() of weapon_chainsaw.script while the attack is held, no projectile
          Assert.IsTrue(LSwings > 0, string(LCase.Name) + ' melee');
          Assert.AreEqual(0, LLaunched, string(LCase.Name) + ' no projectiles');
        end
        else
        begin
          Assert.IsTrue(LLaunched > 0, string(LCase.Name) + ' fires');
          Assert.AreEqual(LLaunched, LFired, string(LCase.Name) + ' AddProjectilesFired');
          Assert.AreEqual(0, LLaunched mod LCase.PerShot, string(LCase.Name) + ' projectiles a shot');
          if LCase.PowerAmmo then
          begin
            Assert.IsTrue(LPlayer.Inventory.AmmoCount(LCase.AmmoType) < LAmmo, string(LCase.Name) + ' uses its ammo');
            // a soldier of the map is within 512 units of the bfg: it becomes the target of a beam
            Assert.IsTrue(LBeams > 0, string(LCase.Name) + ' beam targets');
          end
          else
            Assert.AreEqual(LAmmo - LCase.AmmoPerShot * (LLaunched div LCase.PerShot),
              LPlayer.Inventory.AmmoCount(LCase.AmmoType), string(LCase.Name) + ' its ammo a shot');
          // the cube flew away with the 5 souls: the hand holds another weapon
          if LCase.AmmoPerShot > 1 then
            Assert.AreNotEqual(LCase.Slot, LPlayer.Weapons.CurrentWeapon, string(LCase.Name) + ' left the hand');
        end;
        LWarnings := ScriptWarnings(Copy(LOutput.ToString, Length(LBefore) + 1, MaxInt));
        Assert.AreEqual('', LWarnings, string(LCase.Name));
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
