{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a sentry of mars_city1 that  }
{  shoots the player (the real data)                                           }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. The map gives no     }
{  occasion to shoot (no enemies, no_Weapons 1), so the test makes the        }
{  sentry tim_char_sentry_1 fire from the joint Barrel of its md5 model at     }
{  the player, as fireMissileAtTarget does.                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityCombat;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityCombat = class
  strict private
    class function Base: string; static;
    class function OriginOf(const AEntity: TObject): TIdVec3; static;
  public
    /// <summary>
    ///   The sentry shoots the player from its barrel: one projectile launched from the joint, which explodes and
    ///   projects its decal within two seconds
    /// </summary>
    [Test]
    procedure LaSentinellaDovrebbeSparareAlGiocatoreDallaCanna;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AI,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.Doom3.Types, DelphiDoom.Doom3.Engine,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SSentry = 'tim_char_sentry_1';
  SJoint = 'Barrel';
  // the player is spawned and the scripts of the start have run
  START_FRAMES = 100;
  // 2 s at 16 ms a frame
  FLIGHT_FRAMES = 125;
  // the barrel is on the body of the sentry
  MAX_MUZZLE_DISTANCE = 100.0;

class function TTestD3GameMarsCityCombat.Base: string;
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
class function TTestD3GameMarsCityCombat.OriginOf(const AEntity: TObject): TIdVec3;
begin
  Result := TD3Entity(AEntity).GetPhysics.GetOrigin;
end;

procedure TTestD3GameMarsCityCombat.LaSentinellaDovrebbeSparareAlGiocatoreDallaCanna;
var
  LBase, LSave: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LIndex, LDecals: Integer;
  LEntity: TD3Entity;
  LSentry: TD3AI;
  LPlayer: TD3Entity;
  LProjectile: ID3MissileProjectile;
  LStart, LOrigin: TIdVec3;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255combat' + TPath.GetGUIDFileName);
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
      // the player has its box: it would start the intro cinematic and stay frozen in it
      TD3MarsCityIntro.Cancel(LEngine);
      for LIndex := 1 to START_FRAMES do
        LEngine.RunFrame;
      Assert.IsNotNull(LEngine.Game, LOutput.ToString);
      LEntity := LEngine.Game.Game.FindEntity(SSentry);
      Assert.IsTrue(LEntity is TD3AI, SSentry);
      LSentry := TD3AI(LEntity);
      LPlayer := LEngine.Game.Game.GetLocalPlayer;
      Assert.IsNotNull(LPlayer, 'player');
      Assert.AreEqual('projectile_sentry_bullet', string(LSentry.Missile.ProjectileDefName));
      LDecals := LEngine.Game.Game.ProjectedDecals;

      // Event_FireMissileAtTarget( "Barrel", player name )
      LProjectile := LSentry.Missile.LaunchProjectile(SJoint, LPlayer, False);
      Assert.IsNotNull(LProjectile);
      Assert.IsTrue(LProjectile.GetEntity is TD3Projectile);
      LStart := OriginOf(LProjectile.GetEntity);
      LOrigin := OriginOf(LSentry);
      System.Writeln(Format('mars_city1: the sentry fired from %.2f %.2f %.2f (sentry at %.2f %.2f %.2f)',
        [LStart.X, LStart.Y, LStart.Z, LOrigin.X, LOrigin.Y, LOrigin.Z], TFormatSettings.Invariant));
      Assert.IsTrue((LStart - LOrigin).Length < MAX_MUZZLE_DISTANCE, 'from the barrel');
      Assert.AreEqual(1, LEngine.Game.ProjectileStats.GetLaunched);

      for LIndex := 1 to FLIGHT_FRAMES do
        LEngine.RunFrame;
      System.Writeln(Format('mars_city1: %d launched, %d exploded, %d fizzled, %d decals',
        [LEngine.Game.ProjectileStats.GetLaunched, LEngine.Game.ProjectileStats.GetExploded,
        LEngine.Game.ProjectileStats.GetFizzled, LEngine.Game.Game.ProjectedDecals - LDecals]));
      Assert.AreEqual(1, LEngine.Game.ProjectileStats.GetExploded, 'exploded');
      Assert.IsTrue(LEngine.Game.Game.ProjectedDecals > LDecals, 'the decal of the impact');
    finally
      // the handle holds the game, which the engine frees
      LProjectile := nil;
      LEngine.Free;
    end;
  finally
    LOutput.Free;
    TDirectory.Delete(LSave, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityCombat);

end.
