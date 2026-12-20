{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the heads of the actors of   }
{  mars_city1 (the real data)                                                  }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. The head of the       }
{  soldier marscity_soldier_young_pda_1 (def_head, an idAFAttachment) is       }
{  presented and has its combat model; a bullet created in front of it hits   }
{  the head and the body takes the damage.                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityHeads;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.Engine, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.AFAttachment;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityHeads = class
  strict private
    FSave: string;
    FEngine: TD3Engine;
    class function Base: string; static;
    function StartEngine: Boolean;
    function SoldierHead(out ASoldier: TD3Actor): TD3AFAttachment;
  public
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The head of the soldier has an entity definition (its MD5 of def_head) and its combat model is linked at that
    ///   definition, with the body as owner
    /// </summary>
    [Test]
    procedure LaTestaDovrebbeEsserePresentataEColpibile;
    /// <summary>
    ///   A bullet of the sentry (projectile_sentry_bullet, the sentry as owner) created 48 units in front of the head
    ///   and launched at it hits the head: idAFAttachment::Damage passes the 5 of damage_sentry_bullet to the soldier
    /// </summary>
    [Test]
    procedure IlColpoAllaTestaDovrebbeDanneggiareIlCorpo;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Projectile,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.HeadStats.Intf, DelphiDoom.D3Game.EntityRenderModels.Intf,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SSentry = 'tim_char_sentry_1';
  SSoldier = 'marscity_soldier_young_pda_1';
  SBullet = 'projectile_sentry_bullet';
  START_FRAMES = 100;
  FLIGHT_FRAMES = 30;
  SENTRY_BULLET_DAMAGE = 5;
  // the bullet starts this far from the middle of the head, towards the sentry and level with the head
  SHOT_DISTANCE = 48;

class function TTestD3GameMarsCityHeads.Base: string;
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

function TTestD3GameMarsCityHeads.StartEngine: Boolean;
var
  LBase: string;
  LEnvironment: TD3EngineEnvironment;
  LIndex: Integer;
begin
  LBase := Base;
  if LBase = '' then
    Exit(False);
  FSave := TPath.Combine(TPath.GetTempPath, 'dd255heads' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(FSave);
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
    end;
  LEnvironment.BasePath := LBase;
  LEnvironment.SavePath := FSave;
  FEngine := TD3Engine.Create(LEnvironment);
  FEngine.Init(['+set', 'fs_basepath', AnsiString(LBase), '+set', 'fs_savepath', AnsiString(FSave), '+map', SMap]);
  // the player has its box: it would start the intro cinematic and stay frozen in it
  TD3MarsCityIntro.Cancel(FEngine);
  for LIndex := 1 to START_FRAMES do
    FEngine.RunFrame;
  Assert.IsNotNull(FEngine.Game, 'game');
  Result := True;
end;

procedure TTestD3GameMarsCityHeads.TearDown;
begin
  FreeAndNil(FEngine);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
  FSave := '';
end;

function TTestD3GameMarsCityHeads.SoldierHead(out ASoldier: TD3Actor): TD3AFAttachment;
begin
  ASoldier := FEngine.Game.Game.FindEntity(SSoldier) as TD3Actor;
  Assert.IsNotNull(ASoldier, SSoldier);
  Result := ASoldier.GetHead;
  Assert.IsNotNull(Result, 'the head of the soldier');
end;

procedure TTestD3GameMarsCityHeads.LaTestaDovrebbeEsserePresentataEColpibile;
var
  LSoldier: TD3Actor;
  LHead: TD3AFAttachment;
  LModels: ID3EntityRenderModels;
  LModel: TD3EntityRenderModel;
  LClip: TD3ClipModel;
  LStats: ID3HeadStats;
begin
  if not StartEngine then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LHead := SoldierHead(LSoldier);
  Assert.AreNotEqual('', string(LHead.ModelName), 'the model of def_head');
  Assert.IsTrue(Supports(FEngine.Game.Presenter, ID3EntityRenderModels, LModels), 'presenter');
  Assert.IsTrue(LModels.FindEntityModel(LHead.EntityNumber, LModel), 'the head is presented');
  Assert.IsTrue(LModel.Cached, 'an MD5 model');
  LClip := LHead.CombatModel.ClipModel;
  Assert.IsTrue(LClip.IsLinked, 'the combat model of the head is linked');
  Assert.AreEqual(LModel.Handle, LClip.RenderModelHandle, 'at the definition of the head');
  Assert.IsTrue(LClip.Owner = LSoldier, 'the owner is the body');
  Assert.IsTrue(Supports(FEngine.Game.DamageStats, ID3HeadStats, LStats), 'head stats');
  System.Writeln(Format('mars_city1: %d heads of shown actors, %d presented, %d linked',
    [LStats.GetHeads, LStats.GetPresented, LStats.GetLinked]));
  Assert.IsTrue(LStats.GetLinked > 0, 'linked heads');
  Assert.AreEqual(LStats.GetPresented, LStats.GetLinked, 'every presented head is linked');
end;

procedure TTestD3GameMarsCityHeads.IlColpoAllaTestaDovrebbeDanneggiareIlCorpo;
var
  LSoldier: TD3Actor;
  LHead: TD3AFAttachment;
  LSentry, LEntity: TD3Entity;
  LArgs: TIdDict;
  LBullet: TD3Projectile;
  LTarget, LStart, LDir: TIdVec3;
  LBounds: TGeoBounds;
  LStats: ID3HeadStats;
  LIndex, LHealth: Integer;
begin
  if not StartEngine then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LHead := SoldierHead(LSoldier);
  LSentry := FEngine.Game.Game.FindEntity(SSentry);
  Assert.IsTrue(Supports(FEngine.Game.DamageStats, ID3HeadStats, LStats), 'head stats');
  LHealth := LSoldier.Health;
  // the middle of the triangles of the head (the bounds of its combat model)
  LBounds := LHead.CombatModel.ClipModel.AbsBounds;
  LTarget := TIdVec3.Create((LBounds.Mins.X + LBounds.Maxs.X) * 0.5, (LBounds.Mins.Y + LBounds.Maxs.Y) * 0.5,
    (LBounds.Mins.Z + LBounds.Maxs.Z) * 0.5);
  LDir := LSentry.GetPhysics.GetOrigin - LTarget;
  LDir.Z := 0;
  LDir.Normalize;
  LStart := LTarget + LDir * SHOT_DISTANCE;
  LDir := LTarget - LStart;
  LDir.Normalize;
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', SBullet);
    Assert.IsTrue(FEngine.Game.Game.SpawnEntityDef(LArgs, LEntity), SBullet);
  finally
    LArgs.Free;
  end;
  LBullet := LEntity as TD3Projectile;
  LBullet.CreateProjectile(LSentry, LStart, LDir);
  LBullet.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
  for LIndex := 1 to FLIGHT_FRAMES do
    FEngine.RunFrame;
  System.Writeln(Format('mars_city1: the shot at the head: %d hits, %d health, %d damages passed by a head; ' +
    'the soldier from %d to %d', [FEngine.Game.DamageStats.GetHits, FEngine.Game.DamageStats.GetHealth,
    LStats.GetAttachmentDamages, LHealth, LSoldier.Health]));
  Assert.AreEqual(1, FEngine.Game.ProjectileStats.GetExploded, 'exploded');
  Assert.AreEqual(1, LStats.GetAttachmentDamages, 'the head was hit');
  Assert.AreEqual(1, FEngine.Game.DamageStats.GetHits, 'hits');
  Assert.AreEqual(LHealth - SENTRY_BULLET_DAMAGE, LSoldier.Health, 'the body took the damage');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityHeads);

end.
