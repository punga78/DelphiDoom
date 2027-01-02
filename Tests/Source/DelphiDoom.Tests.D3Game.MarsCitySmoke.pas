{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the smoke of mars_city1 (the }
{  real data)                                                                  }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. A rocket              }
{  (projectile_rocket, with smoke_fly) launched by the sentry emits its smoke  }
{  at every frame of its flight and the model of the smoke has its particles   }
{  for a view.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCitySmoke;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.Engine;

type
  [TestFixture]
  [Category('D3Game,RealData')]
  TTestD3GameMarsCitySmoke = class
  strict private
    FSave: string;
    FEngine: TD3Engine;
    class function Base: string; static;
    function StartEngine: Boolean;
  public
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The smoke is initialized with the map and has nothing; a rocket in flight emits its smoke (EmitSmoke at every
    ///   think), the model of the smoke has particles for a view, and once the rocket and the smoke are over the
    ///   smokes go back to the free list
    /// </summary>
    [Test]
    procedure IlRazzoDovrebbeLasciareIlFumo;
    /// <summary>
    ///   A piece of a gibbed monster (idMoveableItem with smoke_trail gibwound.prt) leaves its smoke while it lasts;
    ///   then the item stops thinking of it and the smokes go back to the free list
    /// </summary>
    [Test]
    procedure UnPezzoLanciatoDovrebbeLasciareIlSuoFumo;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Projectile,
  DelphiDoom.D3Game.Item.Moveable, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.SmokeParticles, DelphiDoom.D3Game.SmokeRunner, DelphiDoom.D3Game.SmokeRenderModel,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SSentry = 'tim_char_sentry_1';
  SRocket = 'projectile_rocket';
  SPiece = 'moveable_item_skull_pork';
  START_FRAMES = 100;
  FLIGHT_FRAMES = 4;
  END_FRAMES = 600;

class function TTestD3GameMarsCitySmoke.Base: string;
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

function TTestD3GameMarsCitySmoke.StartEngine: Boolean;
var
  LBase: string;
  LEnvironment: TD3EngineEnvironment;
  LIndex: Integer;
begin
  LBase := Base;
  if LBase = '' then
    Exit(False);
  FSave := TPath.Combine(TPath.GetTempPath, 'dd255smoke' + TPath.GetGUIDFileName);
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

procedure TTestD3GameMarsCitySmoke.TearDown;
begin
  FreeAndNil(FEngine);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
  FSave := '';
end;

procedure TTestD3GameMarsCitySmoke.IlRazzoDovrebbeLasciareIlFumo;
var
  LSentry, LEntity: TD3Entity;
  LArgs: TIdDict;
  LRocket: TD3Projectile;
  LStart, LDir: TIdVec3;
  LSmoke: TD3SmokeParticles;
  LView: TD3RenderView;
  LParms: TD3RenderEntityParms;
  LSurfaces: ID3RenderModelSurfaces;
  LIndex, LEmitted, LAlive: Integer;
begin
  if not StartEngine then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSmoke := FEngine.Game.Smoke;
  Assert.IsNotNull(LSmoke, 'the smoke of the game');
  Assert.IsTrue(LSmoke.Initialized, 'initialized with the map');
  Assert.AreEqual(0, LSmoke.TotalEmitted, 'no smoke before');
  LSentry := FEngine.Game.Game.FindEntity(SSentry);
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', SRocket);
    Assert.IsTrue(FEngine.Game.Game.SpawnEntityDef(LArgs, LEntity), SRocket);
  finally
    LArgs.Free;
  end;
  LRocket := LEntity as TD3Projectile;
  Assert.AreNotEqual('', string(LRocket.SpawnArgs.GetString('smoke_fly')), 'the rocket has a fly smoke');
  // upwards from above the sentry: a long flight
  LStart := LSentry.GetPhysics.GetOrigin + TIdVec3.Create(0, 0, 60);
  LDir := TIdVec3.Create(0, 0, 1);
  LRocket.CreateProjectile(LSentry, LStart, LDir);
  LRocket.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
  for LIndex := 1 to FLIGHT_FRAMES do
    FEngine.RunFrame;
  LEmitted := LSmoke.TotalEmitted;
  LAlive := LSmoke.NumActiveSmokes;
  Assert.IsTrue(LEmitted > 0, 'the rocket emitted its smoke');
  Assert.IsTrue(LAlive > 0, 'smokes alive');

  // a view at the time of the game, looking along x: the particles of the smoke
  LView := Default(TD3RenderView);
  LView.Time := FEngine.Game.Game.GetTime;
  LView.ViewAxis := TIdMat3.Identity;
  LParms := Default(TD3RenderEntityParms);
  Assert.IsTrue(Supports(FEngine.Game.SmokeRunner.Model.InstantiateForView(LParms, LView), ID3RenderModelSurfaces,
    LSurfaces), 'the snapshot of the smoke');
  System.Writeln(Format('mars_city1: the rocket after %d frames: %d smokes emitted, %d alive in %d stages; a view: ' +
    '%d surfaces, %d particles', [FLIGHT_FRAMES, LEmitted, LAlive, LSmoke.NumActiveStages,
    LSurfaces.NumSurfaces, FEngine.Game.SmokeRunner.Model.LastParticles]));
  Assert.IsTrue(LSurfaces.NumSurfaces > 0, 'surfaces of the smoke');
  Assert.IsTrue(FEngine.Game.SmokeRunner.Model.LastParticles > 0, 'particles of the smoke');

  for LIndex := 1 to END_FRAMES do
    FEngine.RunFrame;
  System.Writeln(Format('mars_city1: after %d frames more: %d smokes emitted, %d alive', [END_FRAMES,
    LSmoke.TotalEmitted, LSmoke.NumActiveSmokes]));
  Assert.AreEqual(1, FEngine.Game.ProjectileStats.GetExploded + FEngine.Game.ProjectileStats.GetFizzled,
    'the rocket is over');
  Assert.AreEqual(0, LSmoke.NumActiveSmokes, 'the smokes are freed');
end;

procedure TTestD3GameMarsCitySmoke.UnPezzoLanciatoDovrebbeLasciareIlSuoFumo;
var
  LEntity: TD3Entity;
  LArgs: TIdDict;
  LPiece: TD3MoveableItem;
  LStart: TIdVec3;
  LSmoke: TD3SmokeParticles;
  LIndex, LEmitted: Integer;
begin
  if not StartEngine then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSmoke := FEngine.Game.Smoke;
  Assert.AreEqual(0, LSmoke.TotalEmitted, 'no smoke before');
  LStart := FEngine.Game.Game.FindEntity(SSentry).GetPhysics.GetOrigin + TIdVec3.Create(0, 0, 60);
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', SPiece);
    LArgs.SetValue('origin', AnsiString(Format('%f %f %f', [LStart.X, LStart.Y, LStart.Z],
      TFormatSettings.Invariant)));
    Assert.IsTrue(FEngine.Game.Game.SpawnEntityDef(LArgs, LEntity), SPiece);
  finally
    LArgs.Free;
  end;
  LPiece := LEntity as TD3MoveableItem;
  Assert.AreEqual('gibwound.prt', string(LPiece.SpawnArgs.GetString('smoke_trail')));
  for LIndex := 1 to FLIGHT_FRAMES do
    FEngine.RunFrame;
  Assert.IsTrue(LSmoke.TotalEmitted > 0, 'the piece emitted its smoke');
  for LIndex := 1 to END_FRAMES do
    FEngine.RunFrame;
  LEmitted := LSmoke.TotalEmitted;
  System.Writeln(Format('mars_city1: the piece: %d smokes emitted, %d alive at the end, smokeTime %d', [LEmitted,
    LSmoke.NumActiveSmokes, LPiece.SmokeTime]));
  Assert.AreEqual(0, LPiece.SmokeTime, 'the particle is over');
  Assert.AreEqual(0, LPiece.ThinkFlags and D3_TH_UPDATEPARTICLES);
  Assert.AreEqual(0, LSmoke.NumActiveSmokes, 'the smokes are freed');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCitySmoke);

end.
