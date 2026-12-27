{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idBarrel, idExplodingBarrel  }
{  and idDebris on a map of the rig with the player                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Barrels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Barrel,
  DelphiDoom.D3Game.ExplodingBarrel, DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameBarrels = class
  strict private
    FRig: TD3SavePlayerRig;
    class function CreateRig: TD3SavePlayerRig; static;
    class function Barrel(const ARig: TD3SavePlayerRig; const AName: AnsiString): TD3Barrel; static;
    class function Exploding(const ARig: TD3SavePlayerRig; const AName: AnsiString): TD3ExplodingBarrel; static;
    function CountDebris: Integer;
    procedure Kill(const AName: AnsiString);
    procedure SaveAndRestore(const ATarget: TD3SavePlayerRig);
    class procedure SaveRig(const ARig: TD3SavePlayerRig; const AStream: TStream); static;
    class function Digest(const ARig: TD3SavePlayerRig): string; static;
    class function SpawnBorn(const ARig: TD3SavePlayerRig; const AClass, AName, AOrigin: AnsiString;
      const AKeys: array of AnsiString): TD3Entity; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>idBarrel::Spawn: the radius is half the width of the body (the cube of side 16)</summary>
    [Test]
    procedure LoSpawnDovrebbeDareIlRaggioDelCorpo;
    /// <summary>
    ///   idBarrel::BarrelThink: a barrel on its side that slides on the floor turns its model about its axis (the
    ///   render axis is no longer the one of the body)
    /// </summary>
    [Test]
    procedure UnBarileSdraiatoSpintoDovrebbeRotolare;
    /// <summary>An upright barrel (axis along the gravity) slides without turning its model</summary>
    [Test]
    procedure UnBarileInPiediSpintoNonDovrebbeRotolare;
    /// <summary>
    ///   idExplodingBarrel::Spawn: health, takedamage, state normal, no particle and no light
    /// </summary>
    [Test]
    procedure LoSpawnDovrebbeDareSaluteEStatoNormale;
    /// <summary>
    ///   idExplodingBarrel::Killed: hidden and not solid, the particles of model_detonate (diversity drawn below 90)
    ///   and the light of the explosion, two debris, the barrel nearby hit by the splash explodes 400 ms later, the
    ///   barrel goes 5 s later
    /// </summary>
    [Test]
    procedure IlDannoDovrebbeFarEsplodereIlBarile;
    /// <summary>
    ///   With <c>burn</c> the first death burns (the particles of model_burn, black, diversity 1, thinking) and the
    ///   barrel explodes <c>burn</c> seconds later
    /// </summary>
    [Test]
    procedure LaBruciaturaDovrebbePrecedereLEsplosione;
    /// <summary><c>activate</c> makes it explode; with <c>respawn</c> it comes back, solid, with its health</summary>
    [Test]
    procedure DopoLEsplosioneDovrebbeRinascereConRespawn;
    /// <summary>
    ///   idDebris::Launch: a body thrown up, the smoke started; at the end of its fuse it explodes and goes away
    /// </summary>
    [Test]
    procedure UnDetritoDovrebbeVolareESparireAllaFineDellaMiccia;
    /// <summary>A def_debris that is not an idDebris is an error of the game</summary>
    [Test]
    procedure UnDetritoCheNonEUnIdDebrisDovrebbeEssereUnErrore;
    /// <summary>
    ///   idBarrel::Save and idExplodingBarrel::Save: the roll and a burning barrel go through the save, and the burn
    ///   still ends in the explosion after the restore
    /// </summary>
    [Test]
    procedure IBariliDovrebberoPassareDalSalvataggio;
    /// <summary>
    ///   The debris of an explosion are born after the map: the save holds them (before it was refused), the restore
    ///   spawns them again with the body of the save, and the game goes on as the run that was not saved, frame by
    ///   frame, until the debris explode at the end of their fuse; a save just after the restore has the same bytes
    /// </summary>
    [Test]
    procedure IDetritiViviDovrebberoPassareDalSalvataggioComeLaCorsaIntera;
    /// <summary>
    ///   With a render world the light of the explosion is a light definition of the world, updated and freed 250 ms
    ///   later; the barrel freed with the map takes its definitions away
    /// </summary>
    [Test]
    procedure LaLuceDellEsplosioneDovrebbeEntrareEUscireDalMondoDiRender;
    /// <summary>
    ///   Barrels spawned during the game (as the <c>spawn</c> command): a barrel on its side that rolls, an exploding
    ///   barrel that burns, one that exploded with its debris in the air. Before, the save refused them (<c>born after
    ///   the map and the player</c>); now the restore spawns them again, the game goes on as the run that was not
    ///   saved frame by frame (the burn ends in the explosion, the debris at the end of their fuse) and a save just
    ///   after the restore has the same bytes
    /// </summary>
    [Test]
    [TestCase('Rotola', '0')]
    [TestCase('Brucia', '1')]
    [TestCase('Esploso', '2')]
    procedure IBariliNatiDopoLaMappaDovrebberoPassareDalSalvataggio(const AState: Integer);
  end;

implementation

uses
  System.Math, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.DoomScript.Types,
  DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Debris, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame,
  DelphiDoom.D3Render.Types, DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.AseCube;

const
  SModel = 'models/cube.ase';
  SRoom = 'Version 2'#10 +
    '{'#10 +
    '"classname" "worldspawn"'#10 +
    '{'#10 +
    'brushDef3'#10 +
    '{'#10 +
    '( 1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( -1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 -1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 1 0 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 -1 -16 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '}'#10 +
    '}'#10 +
    '}'#10 +
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "0"'#10'}'#10;
  SScript = 'void main() { }'#10;
  // on its side: the axis of the cylinder (the third row) is horizontal
  SLying = '"rotation" "1 0 0 0 0 1 0 -1 0"'#10;
  SExplosive = '"health" "5"'#10'"def_splash_damage" "damage_barrel_splash"'#10'"model_detonate" "boom.prt"'#10 +
    '"mtr_lightexplode" "lights/flash"'#10'"light_radius" "300"'#10'"mtr_burnmark" "textures/decals/burn"'#10;
  FRAMES_TO_SETTLE = 30;
  // 16 ms a frame
  FRAMES_HALF_SECOND = 31;
  FRAMES_SECOND_AND_A_HALF = 94;
  FRAMES_SIX_SECONDS = 380;

function BarrelText(const AClass, AName, AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClass + '"'#10'"name" "' + AName + '"'#10'"model" "' + SModel + '"'#10 +
    '"origin" "' + AOrigin + '"'#10 + AKeys + '}'#10;
end;

class function TTestD3GameBarrels.CreateRig: TD3SavePlayerRig;
begin
  Result := TD3SavePlayerRig.Create(SRoom +
    BarrelText('moveable_barrel', 'b1', '-200 -200 20', SLying) +
    BarrelText('moveable_explodingbarrel', 'b2', '300 300 20', SExplosive +
      '"def_debris" "debris_test"'#10'"def_debris1" "debris_test"'#10) +
    BarrelText('moveable_explodingbarrel', 'b3', '-300 300 20', '"health" "5"'#10'"burn" "1"'#10 +
      '"model_burn" "fire.prt"'#10'"def_splash_damage" "damage_barrel_splash"'#10) +
    BarrelText('moveable_explodingbarrel', 'b4', '300 -300 20', '"respawn" "1"'#10'"respawn_range" "0"'#10 +
      '"def_splash_damage" "damage_barrel_splash"'#10) +
    BarrelText('moveable_explodingbarrel', 'b5', '-300 -400 20', '"def_debris" "debris_wrong"'#10 +
      '"def_splash_damage" "damage_barrel_splash"'#10) +
    BarrelText('moveable_explodingbarrel', 'b6', '360 300 20', SExplosive), SScript, [SModel], [TD3AseCube.Text]);
end;

procedure TTestD3GameBarrels.Setup;
begin
  FRig := CreateRig;
  FRig.Rig.Frames(FRAMES_TO_SETTLE);
end;

procedure TTestD3GameBarrels.TearDown;
begin
  FreeAndNil(FRig);
end;

class function TTestD3GameBarrels.Barrel(const ARig: TD3SavePlayerRig; const AName: AnsiString): TD3Barrel;
var
  LEntity: TD3Entity;
begin
  LEntity := ARig.Rig.Game.FindEntity(AName);
  Assert.IsTrue(LEntity is TD3Barrel, string(AName));
  Result := TD3Barrel(LEntity);
end;

class function TTestD3GameBarrels.Exploding(const ARig: TD3SavePlayerRig;
  const AName: AnsiString): TD3ExplodingBarrel;
var
  LEntity: TD3Entity;
begin
  LEntity := ARig.Rig.Game.FindEntity(AName);
  Assert.IsTrue(LEntity is TD3ExplodingBarrel, string(AName));
  Result := TD3ExplodingBarrel(LEntity);
end;

function TTestD3GameBarrels.CountDebris: Integer;
var
  LNumber: Integer;
begin
  Result := 0;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    if FRig.Rig.Game.Entities[LNumber] is TD3Debris then
      Inc(Result);
end;

procedure TTestD3GameBarrels.Kill(const AName: AnsiString);
begin
  // damage_generic (10) has no radius: the damage of idEntity, more than the health of 5
  Exploding(FRig, AName).Damage(nil, nil, TIdVec3.Create(1, 0, 0), 'damage_generic', 1.0, 0);
end;

procedure TTestD3GameBarrels.LoSpawnDovrebbeDareIlRaggioDelCorpo;
begin
  Assert.IsNotNull(Barrel(FRig, 'b1').Body, 'the body of the cube');
  Assert.AreEqual(Single(8.0), Barrel(FRig, 'b1').Radius, 0.01);
  Assert.AreEqual(Single(0), Barrel(FRig, 'b1').AdditionalRotation, 0);
end;

procedure TTestD3GameBarrels.UnBarileSdraiatoSpintoDovrebbeRotolare;
var
  LBarrel: TD3Barrel;
begin
  LBarrel := Barrel(FRig, 'b1');
  Assert.IsTrue(LBarrel.IsAtRest, 'at rest on the floor');
  LBarrel.Body.SetLinearVelocity(TIdVec3.Create(200, 0, 0));
  FRig.Rig.Frames(5);
  // the gravity cross the axis of the cylinder (0 -1 0) points against the motion: the rotation grows
  Assert.IsTrue(LBarrel.AdditionalRotation > 1.0, Format('rotation %g', [LBarrel.AdditionalRotation]));
  Assert.IsFalse(LBarrel.RenderAxis.Compare(LBarrel.GetPhysics.GetAxis, 0.001), 'the model turns');
end;

procedure TTestD3GameBarrels.UnBarileInPiediSpintoNonDovrebbeRotolare;
var
  LBarrel: TD3Barrel;
begin
  LBarrel := Barrel(FRig, 'b6');
  LBarrel.Body.SetLinearVelocity(TIdVec3.Create(-200, 0, 0));
  FRig.Rig.Frames(5);
  Assert.AreEqual(Single(0), LBarrel.AdditionalRotation, 0);
  Assert.IsTrue(LBarrel.RenderAxis.Compare(LBarrel.GetPhysics.GetAxis, 0.0001));
end;

procedure TTestD3GameBarrels.LoSpawnDovrebbeDareSaluteEStatoNormale;
var
  LBarrel: TD3ExplodingBarrel;
begin
  LBarrel := Exploding(FRig, 'b2');
  Assert.AreEqual(5, LBarrel.Health);
  Assert.IsTrue(LBarrel.TakeDamage);
  Assert.AreEqual(Ord(desNormal), Ord(LBarrel.State));
  Assert.IsFalse(LBarrel.ParticleOn);
  Assert.IsFalse(LBarrel.LightOn);
  Assert.AreEqual(5, Exploding(FRig, 'b4').Health, 'the default health');
end;

procedure TTestD3GameBarrels.IlDannoDovrebbeFarEsplodereIlBarile;
var
  LBarrel: TD3ExplodingBarrel;
begin
  LBarrel := Exploding(FRig, 'b2');
  Kill('b2');
  Assert.AreEqual(Ord(desExploding), Ord(LBarrel.State));
  Assert.IsTrue(LBarrel.IsHidden);
  Assert.AreEqual(0, LBarrel.GetPhysics.GetContents);
  Assert.IsTrue(LBarrel.ParticleOn);
  Assert.AreEqual('boom.prt', string(LBarrel.ParticleName));
  Assert.AreEqual(Single(1), LBarrel.ParticleShaderParms[D3_SHADERPARM_RED], 0);
  Assert.IsTrue((LBarrel.ParticleShaderParms[5] >= 0) and (LBarrel.ParticleShaderParms[5] < 90), 'diversity');
  Assert.IsTrue(LBarrel.LightOn);
  Assert.AreEqual(Single(2), LBarrel.LightShaderParms[D3_SHADERPARM_RED], 0);
  Assert.AreEqual(2, CountDebris, 'def_debris and def_debris1');
  Assert.AreEqual(1, FRig.Rig.Game.ProjectedDecals, 'the burn mark');
  // b6 is 60 units away, within the radius of 140: <explode> 400 ms later
  Assert.AreEqual(Ord(desNormal), Ord(Exploding(FRig, 'b6').State));
  FRig.Rig.Frames(FRAMES_HALF_SECOND);
  Assert.AreEqual(Ord(desExploding), Ord(Exploding(FRig, 'b6').State), 'b6 hit by the splash');
  Assert.IsFalse(LBarrel.LightOn, 'the light goes 250 ms after the explosion');
  FRig.Rig.Frames(FRAMES_SIX_SECONDS);
  Assert.IsNull(FRig.Rig.Game.FindEntity('b2'), 'removed 5 s later');
end;

procedure TTestD3GameBarrels.LaBruciaturaDovrebbePrecedereLEsplosione;
var
  LBarrel: TD3ExplodingBarrel;
begin
  LBarrel := Exploding(FRig, 'b3');
  Kill('b3');
  Assert.AreEqual(Ord(desBurning), Ord(LBarrel.State));
  Assert.IsFalse(LBarrel.IsHidden);
  Assert.IsTrue(LBarrel.ParticleOn);
  Assert.AreEqual('fire.prt', string(LBarrel.ParticleName));
  Assert.AreEqual(Single(0), LBarrel.ParticleShaderParms[D3_SHADERPARM_RED], 0, 'black while burning');
  Assert.AreEqual(Single(1), LBarrel.ParticleShaderParms[5], 0, 'diversity 1');
  Assert.IsTrue((LBarrel.ThinkFlags and D3_TH_THINK) <> 0, 'thinks while burning');
  // a second death while burning does nothing
  Kill('b3');
  Assert.AreEqual(Ord(desBurning), Ord(LBarrel.State));
  FRig.Rig.Frames(FRAMES_SECOND_AND_A_HALF);
  Assert.AreEqual(Ord(desExploding), Ord(LBarrel.State));
  Assert.IsTrue(LBarrel.IsHidden);
end;

procedure TTestD3GameBarrels.DopoLEsplosioneDovrebbeRinascereConRespawn;
var
  LBarrel: TD3ExplodingBarrel;
  LArgs: TDoomScriptEventArgs;
begin
  LBarrel := Exploding(FRig, 'b4');
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(FRig.Rig.Game.GetLocalPlayer);
  Assert.IsTrue(LBarrel.ProcessEvent(FRig.Rig.Game.GetEvents.Activate, LArgs), 'activate');
  Assert.AreEqual(Ord(desExploding), Ord(LBarrel.State));
  Assert.IsTrue(LBarrel.IsHidden);
  FRig.Rig.Frames(FRAMES_SECOND_AND_A_HALF);
  Assert.IsNotNull(FRig.Rig.Game.FindEntity('b4'), 'not removed: it respawns');
  Assert.AreEqual(Ord(desNormal), Ord(LBarrel.State));
  Assert.IsFalse(LBarrel.IsHidden);
  Assert.AreEqual(5, LBarrel.Health);
  Assert.AreEqual(CONTENTS_SOLID, LBarrel.GetPhysics.GetContents);
end;

procedure TTestD3GameBarrels.UnDetritoDovrebbeVolareESparireAllaFineDellaMiccia;
var
  LNumber: Integer;
  LDebris: TD3Debris;
  LStart: Single;
begin
  Kill('b2');
  LDebris := nil;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    if FRig.Rig.Game.Entities[LNumber] is TD3Debris then
      LDebris := TD3Debris(FRig.Rig.Game.Entities[LNumber]);
  Assert.IsNotNull(LDebris);
  Assert.IsNotNull(LDebris.Body, 'the box of mins and maxs');
  Assert.AreEqual(0, LDebris.GetPhysics.GetContents, 'not solid');
  Assert.IsTrue(LDebris.SmokeFlyTime <> 0, 'the smoke of smoke_fly');
  LStart := LDebris.GetPhysics.GetOrigin.Z;
  FRig.Rig.Frames(5);
  Assert.IsTrue(LDebris.GetPhysics.GetOrigin.Z > LStart + 1, 'thrown up');
  // the fuse of debris_test is 1 s
  FRig.Rig.Frames(FRAMES_SECOND_AND_A_HALF);
  Assert.AreEqual(0, CountDebris, 'exploded and removed');
end;

procedure TTestD3GameBarrels.UnDetritoCheNonEUnIdDebrisDovrebbeEssereUnErrore;
begin
  Assert.WillRaise(
    procedure
    begin
      Kill('b5');
    end, ED3GameException);
end;

class procedure TTestD3GameBarrels.SaveRig(const ARig: TD3SavePlayerRig; const AStream: TStream);
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LSaver: TD3GameSaveGame;
begin
  LTable := TD3SaveClassTable.Create(ARig.Rig.Classes);
  LClasses := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  LTable.RegisterClass('idPlainStart', nil, nil);
  LSaver := TD3GameSaveGame.Create(ARig.Rig.Game, LClasses, ARig.Rig.Scripts.Machine);
  try
    Assert.AreEqual(0, Integer(Length(LSaver.UnsavedClasses)), 'classes that cannot be saved');
    LSaver.Save(AStream);
  finally
    LSaver.Free;
  end;
end;

class function TTestD3GameBarrels.Digest(const ARig: TD3SavePlayerRig): string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LValues: TArray<Single>;
  LValue: Single;
  LBits: Single;
begin
  Result := Format('time %d seed %d', [ARig.Rig.Game.Time, ARig.Rig.Game.GetSaveState.RandomSeed]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := ARig.Rig.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    LAxis := LEntity.GetPhysics.GetAxis;
    Result := Result + Format(' | %d %s %d %d %d %d', [LNumber, string(LEntity.GetClassname), LEntity.ThinkFlags,
      Ord(LEntity.IsHidden), LEntity.GetPhysics.GetContents, LEntity.Health]);
    LValues := [LOrigin.X, LOrigin.Y, LOrigin.Z, LAxis.Rows[0].X, LAxis.Rows[0].Y, LAxis.Rows[0].Z,
      LAxis.Rows[1].X, LAxis.Rows[1].Y, LAxis.Rows[1].Z, LAxis.Rows[2].X, LAxis.Rows[2].Y, LAxis.Rows[2].Z];
    for LValue in LValues do
    begin
      LBits := LValue;
      Result := Result + ' ' + IntToHex(PCardinal(@LBits)^, 8);
    end;
  end;
end;

procedure TTestD3GameBarrels.SaveAndRestore(const ATarget: TD3SavePlayerRig);
var
  LStream: TMemoryStream;
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LSaver: TD3GameSaveGame;
  LCatalog: ICollisionMaterialCatalog;
begin
  LStream := TMemoryStream.Create;
  try
    SaveRig(FRig, LStream);
    LTable := TD3SaveClassTable.Create(ATarget.Rig.Classes);
    LClasses := LTable;
    TD3WorldSaveClasses.RegisterClasses(LTable);
    LTable.RegisterClass('idPlainStart', nil, nil);
    LCatalog := ATarget.Rig.Catalog;
    LSaver := TD3GameSaveGame.Create(ATarget.Rig.Game, LClasses, ATarget.Rig.Scripts.Machine,
      function(const AName: AnsiString): TCollisionMaterial
      begin
        Result := LCatalog.FindMaterial(string(AName));
      end);
    try
      LStream.Position := 0;
      LSaver.Restore(LStream);
    finally
      LSaver.Free;
    end;
  finally
    LStream.Free;
  end;
end;

procedure TTestD3GameBarrels.IBariliDovrebberoPassareDalSalvataggio;
var
  LRestored: TD3SavePlayerRig;
begin
  Barrel(FRig, 'b1').Body.SetLinearVelocity(TIdVec3.Create(200, 0, 0));
  FRig.Rig.Frames(5);
  Kill('b3');
  FRig.Rig.Frames(2);
  LRestored := CreateRig;
  try
    SaveAndRestore(LRestored);
    Assert.AreEqual(Barrel(FRig, 'b1').AdditionalRotation, Barrel(LRestored, 'b1').AdditionalRotation, 0);
    Assert.IsTrue(Barrel(FRig, 'b1').AdditionalAxis.Compare(Barrel(LRestored, 'b1').AdditionalAxis, 0));
    Assert.AreEqual(Ord(desBurning), Ord(Exploding(LRestored, 'b3').State));
    Assert.IsTrue(Exploding(LRestored, 'b3').ParticleOn);
    Assert.AreEqual('fire.prt', string(Exploding(LRestored, 'b3').ParticleName));
    Assert.AreEqual(Ord(desNormal), Ord(Exploding(LRestored, 'b2').State));
    // the <explode> of the burn was posted before the save: it comes in the restored game
    LRestored.Rig.Frames(FRAMES_SECOND_AND_A_HALF);
    Assert.AreEqual(Ord(desExploding), Ord(Exploding(LRestored, 'b3').State));
  finally
    LRestored.Free;
  end;
end;

procedure TTestD3GameBarrels.IDetritiViviDovrebberoPassareDalSalvataggioComeLaCorsaIntera;
var
  LRestored: TD3SavePlayerRig;
  LFirst, LSecond: TMemoryStream;
  LFrame: Integer;
  LNumber: Integer;
  LDebris: Integer;
  LRested: TD3Debris;
  LOffset, LIndex: Int64;
  LBytes: string;
begin
  Kill('b2');
  FRig.Rig.Frames(5);
  Assert.AreEqual(2, CountDebris, 'two debris in the air');
  // one of them at rest: it does not think (the restore must not wake it up when it makes its body)
  LRested := nil;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
    if FRig.Rig.Game.Entities[LNumber] is TD3Debris then
      LRested := TD3Debris(FRig.Rig.Game.Entities[LNumber]);
  LRested.Body.PutToRest;
  FRig.Rig.Frames(1);
  Assert.AreEqual(0, LRested.ThinkFlags and D3_TH_PHYSICS, 'at rest');
  LRestored := CreateRig;
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  try
    SaveRig(FRig, LFirst);
    SaveAndRestore(LRestored);
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the restore');
    SaveRig(LRestored, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    LOffset := 0;
    while (LOffset < LFirst.Size) and (PByte(LFirst.Memory)[LOffset] = PByte(LSecond.Memory)[LOffset]) do
      Inc(LOffset);
    LBytes := '';
    for LIndex := Max(0, LOffset - 24) to Min(LFirst.Size - 1, LOffset + 8) do
      LBytes := LBytes + IntToHex(PByte(LFirst.Memory)[LIndex], 2) + '/' + IntToHex(PByte(LSecond.Memory)[LIndex], 2) +
        ' ';
    Assert.AreEqual<Int64>(LFirst.Size, LOffset, 'the first byte that differs in a second save: ' + LBytes);
    for LFrame := 1 to FRAMES_SECOND_AND_A_HALF do
    begin
      FRig.Rig.Frames(1);
      LRestored.Rig.Frames(1);
      Assert.AreEqual(Digest(FRig), Digest(LRestored), Format('frame %d after the restore', [LFrame]));
    end;
    LDebris := 0;
    for LNumber := 0 to D3_MAX_GENTITIES - 1 do
      if LRestored.Rig.Game.Entities[LNumber] is TD3Debris then
        Inc(LDebris);
    Assert.AreEqual(0, LDebris, 'the debris of the restore explode at the end of their fuse');
  finally
    LSecond.Free;
    LFirst.Free;
    LRestored.Free;
  end;
end;

class function TTestD3GameBarrels.SpawnBorn(const ARig: TD3SavePlayerRig; const AClass, AName,
  AOrigin: AnsiString; const AKeys: array of AnsiString): TD3Entity;
var
  LArgs: TIdDict;
  LIndex: Integer;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AClass);
    LArgs.SetValue('name', AName);
    LArgs.SetValue('model', SModel);
    LArgs.SetValue('origin', AOrigin);
    LIndex := 0;
    while LIndex < Length(AKeys) - 1 do
    begin
      LArgs.SetValue(AKeys[LIndex], AKeys[LIndex + 1]);
      Inc(LIndex, 2);
    end;
    Assert.IsTrue(ARig.Rig.Game.SpawnEntityDef(LArgs, Result), 'spawn ' + string(AName));
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameBarrels.IBariliNatiDopoLaMappaDovrebberoPassareDalSalvataggio(const AState: Integer);
var
  LRestored: TD3SavePlayerRig;
  LFirst, LSecond: TMemoryStream;
  LFrame: Integer;
  LBarrel: TD3Entity;
begin
  case AState of
    0:
      begin
        LBarrel := SpawnBorn(FRig, 'moveable_barrel', 'born1', '0 -300 20', ['rotation', '1 0 0 0 0 1 0 -1 0']);
        Assert.IsTrue(LBarrel is TD3Barrel, 'a barrel');
        FRig.Rig.Frames(FRAMES_TO_SETTLE);
        TD3Barrel(LBarrel).Body.SetLinearVelocity(TIdVec3.Create(200, 0, 0));
        FRig.Rig.Frames(5);
        Assert.IsTrue(TD3Barrel(LBarrel).AdditionalRotation > 1.0, 'it rolls');
      end;
    1:
      begin
        SpawnBorn(FRig, 'moveable_explodingbarrel', 'born1', '0 -300 20', ['health', '5', 'burn', '1',
          'model_burn', 'fire.prt', 'def_splash_damage', 'damage_barrel_splash']);
        FRig.Rig.Frames(FRAMES_TO_SETTLE);
        Kill('born1');
        FRig.Rig.Frames(2);
        Assert.AreEqual(Ord(desBurning), Ord(Exploding(FRig, 'born1').State), 'it burns');
      end;
  else
    SpawnBorn(FRig, 'moveable_explodingbarrel', 'born1', '0 -300 20', ['health', '5', 'def_splash_damage',
      'damage_barrel_splash', 'model_detonate', 'boom.prt', 'mtr_lightexplode', 'lights/flash', 'light_radius', '300',
      'mtr_burnmark', 'textures/decals/burn', 'def_debris', 'debris_test', 'def_debris1', 'debris_test']);
    FRig.Rig.Frames(FRAMES_TO_SETTLE);
    Kill('born1');
    FRig.Rig.Frames(5);
    Assert.AreEqual(2, CountDebris, 'two debris in the air');
  end;
  LRestored := CreateRig;
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  try
    SaveRig(FRig, LFirst);
    SaveAndRestore(LRestored);
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the restore');
    SaveRig(LRestored, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of a second save');
    for LFrame := 1 to FRAMES_SECOND_AND_A_HALF do
    begin
      FRig.Rig.Frames(1);
      LRestored.Rig.Frames(1);
      Assert.AreEqual(Digest(FRig), Digest(LRestored), Format('frame %d after the restore', [LFrame]));
    end;
    if AState = 1 then
      Assert.AreEqual(Ord(desExploding), Ord(Exploding(LRestored, 'born1').State), 'the burn ends in the explosion');
  finally
    LSecond.Free;
    LFirst.Free;
    LRestored.Free;
  end;
end;

procedure TTestD3GameBarrels.LaLuceDellEsplosioneDovrebbeEntrareEUscireDalMondoDiRender;
var
  LRig: TD3MapRig;
  LBarrel: TD3ExplodingBarrel;
  LLight: TD3RenderLightParms;
  LHandle: Integer;
begin
  LRig := TD3MapRig.Create(nil, True);
  try
    LRig.AddMap('lit', SScript);
    LRig.Scripts.Files.SetFile(SModel, TD3AseCube.Text);
    LRig.Scripts.Files.SetFile('maps/lit.map', TD3MapRig.MapText(False) +
      BarrelText('moveable_explodingbarrel', 'b2', '0 200 20', SExplosive));
    LRig.Runner.LoadMap('maps/lit');
    LRig.Frames(FRAMES_TO_SETTLE);
    LBarrel := TD3ExplodingBarrel(LRig.Game.FindEntity('b2'));
    Assert.IsTrue(LBarrel is TD3ExplodingBarrel);
    Assert.AreEqual(-1, LBarrel.LightHandle);
    LBarrel.Damage(nil, nil, TIdVec3.Create(1, 0, 0), 'damage_generic', 1.0, 0);
    LHandle := LBarrel.LightHandle;
    Assert.IsTrue(LHandle >= 0, 'the light is in the render world');
    Assert.IsTrue(LRig.RenderWorld.Defs.GetRenderLight(LHandle, LLight));
    Assert.AreEqual('lights/flash', string(LLight.Shader));
    Assert.AreEqual(Single(300), LLight.LightRadius.X, 0);
    Assert.AreEqual(-1, LBarrel.ParticleHandle, 'boom.prt is no model of this world: nothing to draw');
    Assert.IsTrue(LBarrel.ParticleOn);
    LRig.Frames(FRAMES_HALF_SECOND);
    Assert.AreEqual(-1, LBarrel.LightHandle);
    Assert.IsFalse(LRig.RenderWorld.Defs.GetRenderLight(LHandle, LLight), 'freed 250 ms later');
    LRig.Runner.UnloadMap;
  finally
    LRig.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameBarrels);

end.
