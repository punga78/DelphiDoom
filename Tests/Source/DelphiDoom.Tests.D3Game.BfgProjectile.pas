{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idBFGProjectile in the       }
{  composed game (synthetic data: the cube md5 model, the floor of the rig)    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.BfgProjectile;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.Console.IdTech4.Factory,
  DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Projectile.Bfg,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   The beams of the BFG (attesi da idBFGProjectile di Projectile.cpp): the targets taken at the launch, the damage
  ///   while it flies and when it explodes, the save in the air. Before, an idBFGProjectile was an idProjectile with
  ///   no targets.
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameBfgProjectile = class
  strict private
    type
      /// <summary>A game of the composition with an AI that owns the projectile and three AI around it</summary>
      TGame = class
      strict private
        FFiles: TIdLibMemoryFileSystem;
        FFilesRef: IIdLibFileSystem;
        FLog: TIdLibLogRecorder;
        FLogRef: IIdLibLog;
        FManager: IDeclManager;
        FConsole: TIdTech4Console;
        FComposition: TD3GameComposition;
        FFrame: Integer;
        procedure SetDataFile(const AName, AFile: string);
      public
        constructor Create;
        destructor Destroy; override;
        procedure Frames(const ACount: Integer);
        function Find(const AName: AnsiString): TD3Entity;
        function Launch(const AClassName: AnsiString = 'projectile_bfg_test'): TD3BFGProjectile;
        procedure SaveTo(const AStream: TStream);
        procedure RestoreFrom(const AStream: TStream);
        function Digest: string;
        property Composition: TD3GameComposition read FComposition;
        property Recorder: TIdLibLogRecorder read FLog;
        property Frame: Integer read FFrame write FFrame;
      end;
    class function HasTarget(const AProjectile: TD3BFGProjectile; const AEntity: TD3Entity): Boolean; static;
  public
    /// <summary>
    ///   The actors within the radius that take damage are targets (not the owner, not the one beyond the radius);
    ///   one random number is drawn for each (the diversity of its beam)
    /// </summary>
    [Test]
    procedure DovrebbePrendereComeBersagliGliAttoriNelRaggio;
    /// <summary>
    ///   In the air every 333 ms only the first target takes def_damageFreq; at the explosion of the fuse every target
    ///   that is not the player takes def_damage
    /// </summary>
    [Test]
    procedure DovrebbeDanneggiareIBersagliInVoloEAllEsplosione;
    /// <summary>
    ///   Saved in the air (or just after the explosion, with the removal of the beams and of the projectile waiting),
    ///   the projectile comes back with its targets and the time of the damage: the restored game goes on as the run
    ///   that was not saved, and the second save has the same bytes
    /// </summary>
    [Test]
    [TestCase('InVolo', '30')]
    [TestCase('DopoLEsplosione', '66')]
    procedure DovrebbePassareDalSalvataggioConIBersagli(const ASaveFrames: Integer);
    /// <summary>
    ///   Every target has a beam on the _beam model of the render world, with beam_WidthFly, the skin and the
    ///   diversity of its random number; in the air it goes from the projectile to the centre of the target; at the
    ///   explosion the beams of the targets reached take beam_WidthExplode, 750 ms later they are freed
    /// </summary>
    [Test]
    procedure DovrebbeDisegnareUnRaggioPerBersaglio;
    /// <summary>A player within the radius sees the BFG vision until the beams are freed</summary>
    [Test]
    procedure DovrebbeAccendereLaVisioneDelGiocatoreFinoAllaFineDeiRaggi;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Random, DelphiDoom.Decl.Factory,
  DelphiDoom.Decl.Source.Memory, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Projectile,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Projectile.BfgBeams,
  DelphiDoom.D3Render.BeamModel, DelphiDoom.D3Render.EntityHandles.Intf, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData;

const
  // SHADERPARM_DIVERSITY
  D3_SHADERPARM_DIVERSITY = 5;

const
  SModels =
    'model test_cube {'#10 +
    '  mesh models/test/cube.md5mesh'#10 +
    '  anim idle models/test/cube.md5anim'#10 +
    '}'#10 +
    'entityDef ai_target { "spawnclass" "idAI" "model" "test_cube" "size" "16 16 64" "health" "1000" }'#10 +
    'entityDef projectile_bfg_test { "spawnclass" "idBFGProjectile" "size" "2 2 2" "mass" "1" ' +
    '"velocity" "100 0 0" "gravity" "0" "fuse" "1" "detonate_on_fuse" "1" "damageRadius" "512" ' +
    '"def_damageFreq" "damage_bfg_freq" "def_damage" "damage_bfg" "remove_time" "100" ' +
    '"beam_WidthFly" "24" "beam_WidthExplode" "128" "skin_beam" "skins/test_beam" }'#10 +
    'entityDef projectile_bfg_wide { "inherit" "projectile_bfg_test" "damageRadius" "2048" }'#10 +
    'entityDef damage_bfg_freq { "damage" "5" }'#10 +
    'entityDef damage_bfg { "damage" "50" }'#10;
  // the player of the rig is at 100 0 20; the far one is more than 512 units away along y
  SEntities =
    '{'#10'"classname" "ai_target"'#10'"name" "owner1"'#10'"origin" "-300 -400 40"'#10'}'#10 +
    '{'#10'"classname" "ai_target"'#10'"name" "near1"'#10'"origin" "-300 100 40"'#10'}'#10 +
    '{'#10'"classname" "ai_target"'#10'"name" "near2"'#10'"origin" "-100 -100 40"'#10'}'#10 +
    '{'#10'"classname" "ai_target"'#10'"name" "far1"'#10'"origin" "-300 500 40"'#10'}'#10;
  START_FRAMES = 3;
  // 1 s of fuse at 16 ms a frame, and a few frames more
  FUSE_FRAMES = 70;
  FULL_HEALTH = 1000;
  FREQ_DAMAGE = 5;
  EXPLODE_DAMAGE = 50;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

{ TTestD3GameBfgProjectile.TGame }

constructor TTestD3GameBfgProjectile.TGame.Create;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  inherited Create;
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  SetDataFile('models/test/cube.md5mesh', 'cube.md5mesh');
  SetDataFile('models/test/cube.md5anim', 'cube.md5anim');
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  LSource.Add('def/anims.def', SModels);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
  FComposition.Loader.LoadMap('maps/a');
  Frames(START_FRAMES);
end;

destructor TTestD3GameBfgProjectile.TGame.Destroy;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
  inherited Destroy;
end;

procedure TTestD3GameBfgProjectile.TGame.SetDataFile(const AName, AFile: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(TTestFiles.DataFile('Models\md5', AFile));
  SetString(LData, PAnsiChar(@LBytes[0]), Length(LBytes));
  FFiles.SetFile(AnsiString(AName), LData);
end;

procedure TTestD3GameBfgProjectile.TGame.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

function TTestD3GameBfgProjectile.TGame.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName) + ' ' + FLog.Entries.Text);
end;

function TTestD3GameBfgProjectile.TGame.Launch(const AClassName: AnsiString): TD3BFGProjectile;
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
  LStart, LDir: TIdVec3;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AClassName);
    Assert.IsTrue(FComposition.Game.SpawnEntityDef(LArgs, LEntity), 'spawn ' + FLog.Entries.Text);
  finally
    LArgs.Free;
  end;
  Assert.IsTrue(LEntity is TD3BFGProjectile, 'the class of the bfg');
  Result := TD3BFGProjectile(LEntity);
  // 550 units from the player along x: the player is beyond the radius
  LStart := TIdVec3.Create(-450, -100, 60);
  LDir := TIdVec3.Create(1, 0, 0);
  Result.CreateProjectile(Find('owner1'), LStart, LDir);
  Result.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
  Assert.IsTrue(Result.State = TD3ProjectileState.Launched, 'launched');
end;

procedure TTestD3GameBfgProjectile.TGame.SaveTo(const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
begin
  LSaver := FComposition.CreateSaveGame;
  try
    Assert.AreEqual(0, Integer(Length(LSaver.UnsavedClasses)), 'classes that cannot be saved');
    LSaver.Save(AStream);
  finally
    LSaver.Free;
  end;
end;

procedure TTestD3GameBfgProjectile.TGame.RestoreFrom(const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
begin
  LSaver := FComposition.CreateSaveGame;
  try
    AStream.Position := 0;
    LSaver.Restore(AStream);
  finally
    LSaver.Free;
  end;
end;

function TTestD3GameBfgProjectile.TGame.Digest: string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LTarget: TD3Entity;
begin
  Result := Format('time %d seed %d', [FComposition.Game.Time, FComposition.Game.GetSaveState.RandomSeed]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FComposition.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    Result := Result + Format(' | %d %s %d %d %d', [LNumber, string(LEntity.GetName), LEntity.Health,
      LEntity.ThinkFlags, Ord(LEntity.IsHidden)]) + Bits(LOrigin.X) + Bits(LOrigin.Y) + Bits(LOrigin.Z);
    if LEntity is TD3BFGProjectile then
    begin
      Result := Result + Format(' state %d targets', [Ord(TD3BFGProjectile(LEntity).State)]);
      for LTarget in TD3BFGProjectile(LEntity).BeamTargets do
        Result := Result + Format(' %d', [LTarget.EntityNumber]);
    end;
  end;
end;

{ TTestD3GameBfgProjectile }

class function TTestD3GameBfgProjectile.HasTarget(const AProjectile: TD3BFGProjectile;
  const AEntity: TD3Entity): Boolean;
var
  LTarget: TD3Entity;
begin
  Result := False;
  for LTarget in AProjectile.BeamTargets do
    if LTarget = AEntity then
      Exit(True);
end;

procedure TTestD3GameBfgProjectile.DovrebbePrendereComeBersagliGliAttoriNelRaggio;
var
  LGame: TGame;
  LSeed: Integer;
  LRandom: TIdRandom;
  LProjectile: TD3BFGProjectile;
  LIndex: Integer;
begin
  LGame := TGame.Create;
  try
    LSeed := LGame.Composition.Game.GetSaveState.RandomSeed;
    LProjectile := LGame.Launch;
    Assert.IsTrue(HasTarget(LProjectile, LGame.Find('near1')), 'near1');
    Assert.IsTrue(HasTarget(LProjectile, LGame.Find('near2')), 'near2');
    Assert.IsFalse(HasTarget(LProjectile, LGame.Find('owner1')), 'not the owner');
    Assert.IsFalse(HasTarget(LProjectile, LGame.Find('far1')), 'not beyond the radius');
    Assert.IsFalse(HasTarget(LProjectile, LGame.Composition.Game.GetLocalPlayer), 'the player beyond the radius');
    Assert.AreEqual(2, Integer(Length(LProjectile.BeamTargets)), 'two targets');
    // one CRandomFloat a target, nothing else in the launch with these keys
    LRandom.SetSeed(LSeed);
    for LIndex := 1 to Length(LProjectile.BeamTargets) do
      LRandom.CRandomFloat;
    Assert.AreEqual(LRandom.GetSeed, LGame.Composition.Game.GetSaveState.RandomSeed, 'one number a target');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameBfgProjectile.DovrebbeDanneggiareIBersagliInVoloEAllEsplosione;
var
  LGame: TGame;
  LProjectile: TD3BFGProjectile;
  LFirst: TD3Entity;
  LTarget: TD3Entity;
  LFrame: Integer;
  LIndex: Integer;
  LTargets: TArray<TD3Entity>;
begin
  LGame := TGame.Create;
  try
    LProjectile := LGame.Launch;
    LTargets := LProjectile.BeamTargets;
    LFirst := LTargets[0];
    // in the air: about 1 s, the damage comes every 333 ms to the first target only
    LFrame := 0;
    while (LProjectile.State = TD3ProjectileState.Launched) and (LFrame < FUSE_FRAMES) do
    begin
      LGame.Frames(1);
      Inc(LFrame);
    end;
    Assert.IsTrue(LProjectile.State = TD3ProjectileState.Exploded,
      'exploded by the fuse ' + LGame.Recorder.Entries.Text);
    for LIndex := 1 to Length(LTargets) - 1 do
    begin
      LTarget := LTargets[LIndex];
      Assert.AreEqual(FULL_HEALTH - EXPLODE_DAMAGE, LTarget.Health, string(LTarget.GetName) + ' explosion only');
    end;
    // the first target: the damage in the air (3 times in 1 s: after 336, 672 and 1008 ms) and the explosion
    Assert.AreEqual(FULL_HEALTH - 3 * FREQ_DAMAGE - EXPLODE_DAMAGE, LFirst.Health,
      string(LFirst.GetName) + ' in the air and at the explosion');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameBfgProjectile.DovrebbePassareDalSalvataggioConIBersagli(const ASaveFrames: Integer);
var
  LReference, LRestored: TGame;
  LFirst, LSecond: TMemoryStream;
  LFrame: Integer;
  LExpected, LDigest: string;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LReference := nil;
  LRestored := nil;
  try
    LReference := TGame.Create;
    LReference.Launch;
    LReference.Frames(ASaveFrames);
    LReference.SaveTo(LFirst);
    LRestored := TGame.Create;
    LRestored.RestoreFrom(LFirst);
    LRestored.Frame := LReference.Frame;
    Assert.AreEqual(LReference.Digest, LRestored.Digest, 'after the restore');
    LRestored.SaveTo(LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of a second save');
    for LFrame := 1 to FUSE_FRAMES do
    begin
      LReference.Frames(1);
      LRestored.Frames(1);
      LExpected := LReference.Digest;
      LDigest := LRestored.Digest;
      Assert.AreEqual(LExpected, LDigest, Format('frame %d after the restore', [LFrame]));
    end;
  finally
    LRestored.Free;
    LReference.Free;
    LSecond.Free;
    LFirst.Free;
  end;
end;

procedure TTestD3GameBfgProjectile.DovrebbeDisegnareUnRaggioPerBersaglio;
var
  LGame: TGame;
  LSeed, LIndex, LFrame: Integer;
  LRandom: TIdRandom;
  LProjectile: TD3BFGProjectile;
  LBeam: TD3BfgBeam;
  LTarget: TD3Entity;
  LCentre, LOrigin: TIdVec3;
  LDiversity: Single;
  LHandles: ID3RenderEntityHandles;
  LDefs: TArray<Integer>;
begin
  LGame := TGame.Create;
  try
    LSeed := LGame.Composition.Game.GetSaveState.RandomSeed;
    LProjectile := LGame.Launch;
    Assert.AreEqual(2, LProjectile.Beams.Count, 'one beam a target');
    Assert.IsTrue(Supports(LGame.Composition.Game.RenderWorld, ID3RenderEntityHandles, LHandles));
    SetLength(LDefs, LProjectile.Beams.Count);
    for LIndex := 0 to LProjectile.Beams.Count - 1 do
    begin
      LDefs[LIndex] := LProjectile.Beams[LIndex].Handle;
      Assert.IsTrue(LHandles.IsEntityDef(LDefs[LIndex]), 'a definition of the world');
    end;
    LRandom.SetSeed(LSeed);
    for LIndex := 0 to LProjectile.Beams.Count - 1 do
    begin
      LBeam := LProjectile.Beams[LIndex];
      Assert.IsTrue(LBeam.Handle >= 0, 'a definition of the render world');
      Assert.IsNotNull(LBeam.Parms.Model, 'the model');
      Assert.AreEqual('_BEAM', string(LBeam.Parms.Model.Name));
      Assert.AreEqual('skins/test_beam', string(LBeam.Parms.CustomSkin));
      Assert.AreEqual(Single(24), LBeam.Parms.ShaderParms[D3_SHADERPARM_BEAM_WIDTH], 'beam_WidthFly');
      LDiversity := LRandom.CRandomFloat * 0.75;
      Assert.AreEqual(LDiversity, LBeam.Parms.ShaderParms[D3_SHADERPARM_DIVERSITY], 'the diversity');
    end;
    // the beams are moved at the start of the think, before the physics of the projectile
    LOrigin := LProjectile.GetPhysics.GetOrigin;
    LGame.Frames(1);
    for LIndex := 0 to LProjectile.Beams.Count - 1 do
    begin
      LBeam := LProjectile.Beams[LIndex];
      LTarget := LBeam.Target.GetEntity(LGame.Composition.Game);
      LCentre := (LTarget.GetPhysics.GetAbsBoundsMin + LTarget.GetPhysics.GetAbsBoundsMax) * 0.5;
      Assert.AreEqual(LCentre.X, LBeam.Parms.ShaderParms[D3_SHADERPARM_BEAM_END_X], 'the end x');
      Assert.AreEqual(LCentre.Y, LBeam.Parms.ShaderParms[D3_SHADERPARM_BEAM_END_Y], 'the end y');
      Assert.AreEqual(LCentre.Z, LBeam.Parms.ShaderParms[D3_SHADERPARM_BEAM_END_Z], 'the end z');
      Assert.IsTrue(LBeam.Parms.Origin = LOrigin, 'from the projectile');
      Assert.AreEqual(Single(1), LBeam.Parms.ShaderParms[0], 'visible');
    end;
    LFrame := 0;
    while (LProjectile.State = TD3ProjectileState.Launched) and (LFrame < FUSE_FRAMES) do
    begin
      LGame.Frames(1);
      Inc(LFrame);
    end;
    Assert.IsTrue(LProjectile.State = TD3ProjectileState.Exploded, 'exploded');
    for LIndex := 0 to LProjectile.Beams.Count - 1 do
      Assert.AreEqual(Single(128), LProjectile.Beams[LIndex].Parms.ShaderParms[D3_SHADERPARM_BEAM_WIDTH],
        'beam_WidthExplode');
    Assert.IsTrue(LProjectile.Beams.SecondHandle < 0, 'no second model');
    // the explosion of the fuse (no entity hit) frees the beams at once (<removeBeams> at 0 ms), the projectile goes
    // 100 ms later
    LGame.Frames(50);
    for LIndex := 0 to High(LDefs) do
      Assert.IsFalse(LHandles.IsEntityDef(LDefs[LIndex]), 'freed');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameBfgProjectile.DovrebbeAccendereLaVisioneDelGiocatoreFinoAllaFineDeiRaggi;
var
  LGame: TGame;
  LProjectile: TD3BFGProjectile;
  LPlayer: TD3Player;
  LFrame: Integer;
begin
  LGame := TGame.Create;
  try
    LPlayer := LGame.Composition.Game.GetLocalPlayer as TD3Player;
    Assert.IsFalse(LPlayer.View.BfgVision);
    LProjectile := LGame.Launch('projectile_bfg_wide');
    Assert.IsTrue(HasTarget(LProjectile, LPlayer), 'the player within the radius');
    Assert.IsTrue(LPlayer.View.BfgVision, 'the vision at the launch');
    LFrame := 0;
    while (LProjectile.State = TD3ProjectileState.Launched) and (LFrame < FUSE_FRAMES) do
    begin
      LGame.Frames(1);
      Inc(LFrame);
    end;
    LGame.Frames(50);
    Assert.IsFalse(LPlayer.View.BfgVision, 'no vision once the beams are freed');
  finally
    LGame.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameBfgProjectile);

end.
