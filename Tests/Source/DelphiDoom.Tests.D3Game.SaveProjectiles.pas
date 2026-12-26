{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the projectiles in a save    }
{  game: in the air and in the hand (createProjectile)                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveProjectiles;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.Projectile,
  DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  /// <summary>
  ///   A projectile is born after the map: the save holds its spawn arguments and idProjectile::Save, the restore
  ///   spawns it again at its number and spawn id with the body of the save. Before, the save was refused (idProjectile
  ///   had no Save and was not a class of the save).
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveProjectiles = class
  strict private
    FRig: TD3SavePlayerRig;
    class function CreateRig: TD3SavePlayerRig; static;
    class procedure SaveRig(const ARig: TD3SavePlayerRig; const AStream: TStream); static;
    class procedure RestoreRig(const ARig: TD3SavePlayerRig; const AStream: TStream); static;
    class function Digest(const ARig: TD3SavePlayerRig): string; static;
    function Spawn(const ASmoke: Boolean): TD3Projectile;
    procedure Launch(const AProjectile: TD3Projectile);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   A projectile that bounces on the floor with a fuse is saved in the air: the restored game goes on as the run
    ///   that was not saved, frame by frame, until it explodes and goes; a save just after the restore has the same
    ///   bytes
    /// </summary>
    [Test]
    procedure UnProiettileInVoloDovrebbePassareDalSalvataggioComeLaCorsaIntera;
    /// <summary>
    ///   A grenade in the hand (createProjectile: spawned, bound to the player, hidden) comes back bound and hidden,
    ///   and once launched it flies
    /// </summary>
    [Test]
    procedure UnaGranataInManoDovrebbeTornareLegataENascosta;
    /// <summary>
    ///   With a fly smoke idProjectile::Restore of the original emits a particle with gameLocal.random.RandomFloat();
    ///   the port does not (no restore draws a number): the restored game has the seed of the save and goes on as the
    ///   run that was not saved
    /// </summary>
    [Test]
    procedure IlFumoDiVoloNonDovrebbeEstrarreNumeriAlRestore;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.Collision.Types,
  DelphiDoom.Collision.Intf, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame;

const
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
  FRAMES_TO_SETTLE = 10;
  FRAMES_IN_THE_AIR = 20;
  // the fuse is 2 s and the projectile goes remove_time (1.5 s) after it explodes: 16 ms a frame
  FRAMES_FOUR_SECONDS = 250;

class function TTestD3GameSaveProjectiles.CreateRig: TD3SavePlayerRig;
begin
  Result := TD3SavePlayerRig.Create(SRoom, SScript);
end;

procedure TTestD3GameSaveProjectiles.Setup;
begin
  FRig := CreateRig;
  FRig.Rig.Frames(FRAMES_TO_SETTLE);
end;

procedure TTestD3GameSaveProjectiles.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameSaveProjectiles.Spawn(const ASmoke: Boolean): TD3Projectile;
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'projectile_test');
    LArgs.SetValue('origin', '0 100 40');
    LArgs.SetValue('velocity', '300 0 0');
    LArgs.SetValue('gravity', '1066');
    LArgs.SetValue('bounce', '0.5');
    LArgs.SetValue('fuse', '2');
    LArgs.SetValue('detonate_on_fuse', '1');
    if ASmoke then
      LArgs.SetValue('smoke_fly', 'trail.prt');
    Assert.IsTrue(FRig.Rig.Game.SpawnEntityDef(LArgs, LEntity), 'spawn');
  finally
    LArgs.Free;
  end;
  Assert.IsTrue(LEntity is TD3Projectile, 'class');
  Result := TD3Projectile(LEntity);
  Assert.IsNotNull(Result.Body, 'body');
end;

procedure TTestD3GameSaveProjectiles.Launch(const AProjectile: TD3Projectile);
var
  LStart, LDir: TIdVec3;
begin
  LStart := TIdVec3.Create(0, 100, 40);
  LDir := TIdVec3.Create(1, 0, 0);
  AProjectile.CreateProjectile(FRig.Rig.Game.GetLocalPlayer, LStart, LDir);
  AProjectile.Launch(LStart, LDir, TIdVec3.Create(0, 0, 0), 0);
end;

class procedure TTestD3GameSaveProjectiles.SaveRig(const ARig: TD3SavePlayerRig; const AStream: TStream);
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

class procedure TTestD3GameSaveProjectiles.RestoreRig(const ARig: TD3SavePlayerRig; const AStream: TStream);
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LSaver: TD3GameSaveGame;
  LCatalog: ICollisionMaterialCatalog;
begin
  LTable := TD3SaveClassTable.Create(ARig.Rig.Classes);
  LClasses := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  LTable.RegisterClass('idPlainStart', nil, nil);
  LCatalog := ARig.Rig.Catalog;
  LSaver := TD3GameSaveGame.Create(ARig.Rig.Game, LClasses, ARig.Rig.Scripts.Machine,
    function(const AName: AnsiString): TCollisionMaterial
    begin
      Result := LCatalog.FindMaterial(string(AName));
    end);
  try
    AStream.Position := 0;
    LSaver.Restore(AStream);
  finally
    LSaver.Free;
  end;
end;

class function TTestD3GameSaveProjectiles.Digest(const ARig: TD3SavePlayerRig): string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LValue: Single;
begin
  Result := Format('time %d seed %d', [ARig.Rig.Game.Time, ARig.Rig.Game.GetSaveState.RandomSeed]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := ARig.Rig.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    Result := Result + Format(' | %d %d %s %s %d %d %d', [LNumber, ARig.Rig.Game.SpawnIds[LNumber],
      string(LEntity.GetClassname), string(LEntity.GetName), LEntity.ThinkFlags, Ord(LEntity.IsHidden),
      LEntity.GetPhysics.GetContents]);
    LValue := LOrigin.X;
    Result := Result + ' ' + IntToHex(PCardinal(@LValue)^, 8);
    LValue := LOrigin.Y;
    Result := Result + ' ' + IntToHex(PCardinal(@LValue)^, 8);
    LValue := LOrigin.Z;
    Result := Result + ' ' + IntToHex(PCardinal(@LValue)^, 8);
    if LEntity is TD3Projectile then
      Result := Result + Format(' state %d', [Ord(TD3Projectile(LEntity).State)]);
  end;
end;

procedure TTestD3GameSaveProjectiles.UnProiettileInVoloDovrebbePassareDalSalvataggioComeLaCorsaIntera;
var
  LRestored: TD3SavePlayerRig;
  LFirst, LSecond: TMemoryStream;
  LFrame, LNumber: Integer;
  LProjectile: TD3Projectile;
begin
  LProjectile := Spawn(False);
  LNumber := LProjectile.EntityNumber;
  Launch(LProjectile);
  FRig.Rig.Frames(FRAMES_IN_THE_AIR);
  Assert.IsTrue(LProjectile.State = TD3ProjectileState.Launched, 'in the air');
  LRestored := CreateRig;
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  try
    SaveRig(FRig, LFirst);
    RestoreRig(LRestored, LFirst);
    Assert.IsTrue(LRestored.Rig.Game.Entities[LNumber] is TD3Projectile, 'spawned again at its number');
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the restore');
    SaveRig(LRestored, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of a second save');
    for LFrame := 1 to FRAMES_FOUR_SECONDS do
    begin
      FRig.Rig.Frames(1);
      LRestored.Rig.Frames(1);
      Assert.AreEqual(Digest(FRig), Digest(LRestored), Format('frame %d after the restore', [LFrame]));
    end;
    Assert.IsNull(LRestored.Rig.Game.Entities[LNumber], 'exploded and gone');
  finally
    LSecond.Free;
    LFirst.Free;
    LRestored.Free;
  end;
end;

procedure TTestD3GameSaveProjectiles.UnaGranataInManoDovrebbeTornareLegataENascosta;
var
  LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LFrame, LNumber: Integer;
  LProjectile, LCopy: TD3Projectile;
begin
  // Event_CreateProjectile: SetOrigin, Bind( owner, false ), Hide
  LProjectile := Spawn(False);
  LNumber := LProjectile.EntityNumber;
  LProjectile.Bind(FRig.Rig.Game.GetLocalPlayer, False);
  LProjectile.Hide;
  FRig.Rig.Frames(FRAMES_IN_THE_AIR);
  LRestored := CreateRig;
  LStream := TMemoryStream.Create;
  try
    SaveRig(FRig, LStream);
    RestoreRig(LRestored, LStream);
    Assert.IsTrue(LRestored.Rig.Game.Entities[LNumber] is TD3Projectile, 'spawned again at its number');
    LCopy := TD3Projectile(LRestored.Rig.Game.Entities[LNumber]);
    Assert.IsTrue(LCopy.IsHidden, 'hidden');
    Assert.IsTrue(LCopy.GetBindMaster = LRestored.Rig.Game.GetLocalPlayer, 'bound to the player');
    Assert.IsTrue(LCopy.State = TD3ProjectileState.Spawned, 'not created yet');
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the restore');
    // the launch of Event_LaunchProjectiles: Show, Unbind, Create, Launch
    LProjectile.Show;
    LProjectile.Unbind;
    Launch(LProjectile);
    LCopy.Show;
    LCopy.Unbind;
    FreeAndNil(FRig);
    FRig := LRestored;
    LRestored := nil;
    Launch(LCopy);
    for LFrame := 1 to FRAMES_IN_THE_AIR do
      FRig.Rig.Frames(1);
    Assert.IsTrue(LCopy.State = TD3ProjectileState.Launched, 'launched after the restore');
    Assert.IsFalse(LCopy.IsHidden, 'shown');
  finally
    LStream.Free;
    LRestored.Free;
  end;
end;

procedure TTestD3GameSaveProjectiles.IlFumoDiVoloNonDovrebbeEstrarreNumeriAlRestore;
var
  LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LFrame: Integer;
begin
  Launch(Spawn(True));
  FRig.Rig.Frames(FRAMES_IN_THE_AIR);
  LRestored := CreateRig;
  LStream := TMemoryStream.Create;
  try
    SaveRig(FRig, LStream);
    RestoreRig(LRestored, LStream);
    Assert.AreEqual(FRig.Rig.Game.GetSaveState.RandomSeed, LRestored.Rig.Game.GetSaveState.RandomSeed,
      'the seed of the save');
    // the fly smoke draws a number every frame in both runs
    for LFrame := 1 to FRAMES_IN_THE_AIR do
    begin
      FRig.Rig.Frames(1);
      LRestored.Rig.Frames(1);
      Assert.AreEqual(Digest(FRig), Digest(LRestored), Format('frame %d after the restore', [LFrame]));
    end;
  finally
    LStream.Free;
    LRestored.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveProjectiles);

end.
