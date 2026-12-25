{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the classes that blocked or  }
{  warned on mc_underground (#255: idElevator, idVacuumEntity and the classes  }
{  of TD3MiscClasses), saved at a frame and restored into a game made again,   }
{  go on as a run with no interruption                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveMiscClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveMiscClasses = class
  strict private
    class function CreateRig: TD3SavePlayerRig; static;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
    class procedure SaveTo(const ARig: TD3MapRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3MapRig; const AStream: TStream); static;
    class function Digest(const ARig: TD3MapRig): string; static;
  public
    /// <summary>Every class of the map can be saved</summary>
    [Test]
    procedure DovrebbePoterSalvareLaMappa;
    /// <summary>
    ///   The run the saves cross moves the elevator to the second floor and back (the doors close after 0.5 s); the
    ///   frames of the move are printed in the message, to choose the frames of the saves
    /// </summary>
    [Test]
    procedure DovrebbeMuovereLAscensoreNellaCorsa;
    /// <summary>
    ///   Saved before, during and after the moves of the elevator, the lock of the door, the stop of the shaking and
    ///   the start of the smoke, the restored game goes on as the run with no interruption
    /// </summary>
    [Test]
    [TestCase('AlFotogramma1', '1,60')]
    [TestCase('AlFotogramma30', '30,90')]
    [TestCase('AlFotogramma80', '80,90')]
    [TestCase('AlFotogramma200', '200,60')]
    procedure DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame, AFramesAfter: Integer);
    /// <summary>
    ///   The floors of the elevator that the spawn of the restored map found are replaced by the ones of the save, not
    ///   added to them
    /// </summary>
    [Test]
    procedure DovrebbeRimettereIPianiDellAscensoreSenzaDuplicarli;
    /// <summary>
    ///   idItemPowerup: the keys of its def (type 3, adrenaline, for 8 s), the powerup given to the player, and both
    ///   through the save (idItemPowerup::Save and the powerups of idInventory::Save)
    /// </summary>
    [Test]
    procedure IlPowerupDovrebbeDarsiAlGiocatoreEPassareDalSalvataggio;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.Elevator,
  DelphiDoom.D3Game.Door, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.FuncAasObstacle,
  DelphiDoom.D3Game.Shaking, DelphiDoom.D3Game.FuncSmoke, DelphiDoom.D3Game.CombatNode, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.PlayerPowerUps, DelphiDoom.D3Game.Item.Powerup;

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
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "30"'#10'}'#10;
  // an elevator with an inner door and the doors of its two floors (as the tests of idElevator), a door the target
  // locks, the classes of TD3MiscClasses and the vacuum
  SEntities =
    '{'#10'"classname" "func_elevator"'#10'"name" "elev1"'#10'"origin" "0 400 0"'#10'"size" "64 64 8"'#10 +
    '"floorPos_1" "0 400 0"'#10'"floorDoor_1" "fd1"'#10'"floorPos_2" "0 400 128"'#10'"floorDoor_2" "fd2"'#10 +
    '"innerdoor" "in1"'#10'"returnTime" "0.5"'#10'"returnFloor" "1"'#10'}'#10 +
    '{'#10'"classname" "func_door"'#10'"name" "in1"'#10'"origin" "0 440 0"'#10'"size" "64 8 96"'#10 +
    '"angle" "-1"'#10'"time" "0.3"'#10'"wait" "0.5"'#10'"no_touch" "1"'#10'}'#10 +
    '{'#10'"classname" "func_door"'#10'"name" "fd1"'#10'"origin" "0 460 0"'#10'"size" "64 8 96"'#10 +
    '"angle" "-1"'#10'"time" "0.3"'#10'"wait" "0.5"'#10'"no_touch" "1"'#10'}'#10 +
    '{'#10'"classname" "func_door"'#10'"name" "fd2"'#10'"origin" "0 460 128"'#10'"size" "64 8 96"'#10 +
    '"angle" "-1"'#10'"time" "0.3"'#10'"wait" "0.5"'#10'"no_touch" "1"'#10'}'#10 +
    '{'#10'"classname" "func_door"'#10'"name" "dl"'#10'"origin" "-300 -300 64"'#10'"size" "8 64 128"'#10'}'#10 +
    '{'#10'"classname" "target_lock"'#10'"name" "lock1"'#10'"origin" "0 -200 16"'#10'"target" "dl"'#10'}'#10 +
    '{'#10'"classname" "target_enableweapons"'#10'"name" "weapons1"'#10'"origin" "0 -250 16"'#10 +
    '"disable" "1"'#10'}'#10 +
    '{'#10'"classname" "func_portal"'#10'"name" "portal1"'#10'"origin" "-200 0 16"'#10'"size" "4 4 4"'#10 +
    '"start_on" "1"'#10'}'#10 +
    '{'#10'"classname" "func_aas_obstacle"'#10'"name" "obstacle1"'#10'"origin" "200 200 16"'#10 +
    '"size" "32 32 32"'#10'}'#10 +
    '{'#10'"classname" "func_shaking"'#10'"name" "shake1"'#10'"origin" "300 0 32"'#10'"size" "16 16 16"'#10 +
    '"shake" "2 3 4"'#10'"period" "0.2"'#10'}'#10 +
    '{'#10'"classname" "func_smoke"'#10'"name" "smoke1"'#10'"origin" "300 100 32"'#10'"size" "16 16 16"'#10 +
    '"smoke" "rig_smoke.prt"'#10'"start_off" "1"'#10'}'#10 +
    '{'#10'"classname" "ai_attackcone"'#10'"name" "node1"'#10'"origin" "-100 -100 0"'#10'"min" "16"'#10 +
    '"max" "256"'#10'"height" "64"'#10'"use_once" "1"'#10'}'#10 +
    '{'#10'"classname" "ai_lostcombat"'#10'"name" "lost1"'#10'"origin" "-150 -100 0"'#10'}'#10 +
    '{'#10'"classname" "info_vacuum"'#10'"name" "vacuum1"'#10'"origin" "-400 400 16"'#10'}'#10 +
    '{'#10'"classname" "powerup_adrenaline"'#10'"name" "powerup1"'#10'"origin" "400 -400 16"'#10'}'#10;
  SScript = 'scriptEvent void activate( entity activator );'#10 +
    'scriptEvent void gotoFloor( float floor );'#10 +
    'scriptEvent void markUsed();'#10 +
    'void main() {'#10 +
    '  sys.wait( 0.2 );'#10 +
    '  $elev1.gotoFloor( 2 );'#10 +
    '  $lock1.activate( $player1 );'#10 +
    '  $obstacle1.activate( $player1 );'#10 +
    '  sys.wait( 0.5 );'#10 +
    '  $shake1.activate( $player1 );'#10 +
    '  $smoke1.activate( $player1 );'#10 +
    '  $node1.markUsed();'#10 +
    '  $portal1.activate( $player1 );'#10 +
    '  $weapons1.activate( $player1 );'#10 +
    '  sys.wait( 1.5 );'#10 +
    '  $elev1.gotoFloor( 2 );'#10 +
    '  $shake1.activate( $player1 );'#10 +
    '}'#10;

const
  // the frames of the run of DovrebbeMuovereLAscensoreNellaCorsa, and one of the saves while the elevator moves
  MAX_FRAMES = 400;
  MOVE_SAVE_FRAME = 80;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

class function TTestD3GameSaveMiscClasses.CreateRig: TD3SavePlayerRig;
begin
  Result := TD3SavePlayerRig.Create(SRoom + SEntities, SScript);
end;

class function TTestD3GameSaveMiscClasses.CreateClasses(const ARig: TD3MapRig): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  // the point where the player starts in the rig: an idEntity with nothing of its own
  LTable.RegisterClass('idPlainStart', nil, nil);
end;

class procedure TTestD3GameSaveMiscClasses.SaveTo(const ARig: TD3MapRig; const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
begin
  LSaver := TD3GameSaveGame.Create(ARig.Game, CreateClasses(ARig), ARig.Scripts.Machine);
  try
    LSaver.Save(AStream);
  finally
    LSaver.Free;
  end;
end;

class procedure TTestD3GameSaveMiscClasses.RestoreFrom(const ARig: TD3MapRig; const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
  LCatalog: ICollisionMaterialCatalog;
begin
  LCatalog := ARig.Catalog;
  LSaver := TD3GameSaveGame.Create(ARig.Game, CreateClasses(ARig), ARig.Scripts.Machine,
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

class function TTestD3GameSaveMiscClasses.Digest(const ARig: TD3MapRig): string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LRow: Integer;
begin
  // a number of gameLocal.random every frame: the seed of the generator goes through the save
  Result := Format('time %d frame %d random %d threads %d no_Weapons %s', [ARig.Game.Time, ARig.Game.FrameNum,
    ARig.Game.RandomInt(1000000), ARig.Scripts.Machine.NumThreads,
    string(ARig.Game.GetWorldEntity.SpawnArgs.GetString('no_Weapons'))]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := ARig.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    LAxis := LEntity.GetPhysics.GetAxis;
    Result := Result + Format(' | %d %s %d %d', [LNumber, string(LEntity.GetClassname), LEntity.ThinkFlags,
      Ord(LEntity.IsHidden)]) + Bits(LOrigin.X) + Bits(LOrigin.Y) + Bits(LOrigin.Z);
    for LRow := 0 to 2 do
      Result := Result + Bits(LAxis.Rows[LRow].X) + Bits(LAxis.Rows[LRow].Y) + Bits(LAxis.Rows[LRow].Z);
    if LEntity is TD3Elevator then
      Result := Result + Format(' elevator %d %d %d %d %d %d', [Ord(TD3Elevator(LEntity).State),
        TD3Elevator(LEntity).CurrentFloor, TD3Elevator(LEntity).PendingFloor, TD3Elevator(LEntity).LastFloor,
        Ord(TD3Elevator(LEntity).ControlsDisabled), TD3Elevator(LEntity).FloorCount]);
    if LEntity is TD3MoverBinary then
      Result := Result + Format(' binary %d %d', [Ord(TD3MoverBinary(LEntity).MoverState),
        TD3MoverBinary(LEntity).StateStartTime]);
    if LEntity is TD3Door then
      Result := Result + Format(' lock %d', [TD3Door(LEntity).IsLocked]);
    if LEntity is TD3FuncAasObstacle then
      Result := Result + Format(' obstacle %d', [Ord(TD3FuncAasObstacle(LEntity).State)]);
    if LEntity is TD3Shaking then
      Result := Result + Format(' shaking %d', [Ord(TD3Shaking(LEntity).Active)]);
    if LEntity is TD3FuncSmoke then
      Result := Result + Format(' smoke %d %d %s', [TD3FuncSmoke(LEntity).SmokeTime,
        Ord(TD3FuncSmoke(LEntity).Restart), string(TD3FuncSmoke(LEntity).SmokeName)]);
    if LEntity is TD3CombatNode then
      Result := Result + Format(' node %d', [Ord(TD3CombatNode(LEntity).IsDisabled)]) +
        Bits(TD3CombatNode(LEntity).MinHeight) + Bits(TD3CombatNode(LEntity).ConeLeft.Y);
  end;
end;

procedure TTestD3GameSaveMiscClasses.DovrebbePoterSalvareLaMappa;
var
  LRig: TD3SavePlayerRig;
  LSaver: TD3GameSaveGame;
begin
  LRig := CreateRig;
  try
    LRig.Frames(3);
    LSaver := TD3GameSaveGame.Create(LRig.Rig.Game, CreateClasses(LRig.Rig), LRig.Rig.Scripts.Machine);
    try
      // Length is a NativeInt at 64 bit
      Assert.AreEqual(0, Integer(Length(LSaver.UnsavedClasses)), 'classes that cannot be saved');
    finally
      LSaver.Free;
    end;
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameSaveMiscClasses.DovrebbeMuovereLAscensoreNellaCorsa;
var
  LRig: TD3SavePlayerRig;
  LElevator: TD3Elevator;
  LFrame: Integer;
  LFirstMoving: Integer;
  LReachedSecond: Integer;
  LBackOnFirst: Integer;
begin
  LRig := CreateRig;
  try
    LElevator := LRig.Rig.Game.FindEntity('elev1') as TD3Elevator;
    LFirstMoving := -1;
    LReachedSecond := -1;
    LBackOnFirst := -1;
    for LFrame := 1 to MAX_FRAMES do
    begin
      LRig.Frames(1);
      if (LFirstMoving < 0) and LElevator.ControlsDisabled then
        LFirstMoving := LFrame;
      if (LReachedSecond < 0) and (LElevator.CurrentFloor = 2) and not LElevator.ControlsDisabled then
        LReachedSecond := LFrame;
      if (LReachedSecond > 0) and (LBackOnFirst < 0) and (LElevator.CurrentFloor = 1) and
        not LElevator.ControlsDisabled then
        LBackOnFirst := LFrame;
    end;
    Assert.IsTrue((LFirstMoving > 0) and (LReachedSecond > LFirstMoving) and (LBackOnFirst > LReachedSecond),
      Format('moving at %d, on the second floor at %d, back at %d', [LFirstMoving, LReachedSecond, LBackOnFirst]));
    Assert.IsTrue(LFirstMoving < MOVE_SAVE_FRAME, Format('moving at %d', [LFirstMoving]));
    Assert.IsTrue(LReachedSecond > MOVE_SAVE_FRAME, Format('on the second floor at %d', [LReachedSecond]));
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameSaveMiscClasses.DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame,
  AFramesAfter: Integer);
var
  LReference: TD3SavePlayerRig;
  LSaved: TD3SavePlayerRig;
  LRestored: TD3SavePlayerRig;
  LExpected: TStringList;
  LStream: TMemoryStream;
  LFrame: Integer;
begin
  LExpected := TStringList.Create;
  LStream := TMemoryStream.Create;
  LReference := nil;
  LSaved := nil;
  LRestored := nil;
  try
    // the run with no interruption
    LReference := CreateRig;
    LReference.Frames(ASaveFrame);
    for LFrame := 1 to AFramesAfter do
    begin
      LReference.Frames(1);
      LExpected.Add(Digest(LReference.Rig));
    end;
    // the same frames, saved, then restored into a game made again from nothing (map, then the player)
    LSaved := CreateRig;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved.Rig, LStream);
    FreeAndNil(LSaved);
    LRestored := CreateRig;
    RestoreFrom(LRestored.Rig, LStream);
    LRestored.Frame := ASaveFrame;
    for LFrame := 1 to AFramesAfter do
    begin
      LRestored.Frames(1);
      Assert.AreEqual(LExpected[LFrame - 1], Digest(LRestored.Rig), Format('frame %d after the save', [LFrame]));
    end;
  finally
    LRestored.Free;
    LSaved.Free;
    LReference.Free;
    LStream.Free;
    LExpected.Free;
  end;
end;

procedure TTestD3GameSaveMiscClasses.DovrebbeRimettereIPianiDellAscensoreSenzaDuplicarli;
var
  LSaved: TD3SavePlayerRig;
  LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LElevator: TD3Entity;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := CreateRig;
    LSaved.Frames(30);
    SaveTo(LSaved.Rig, LStream);
    LRestored := CreateRig;
    LElevator := LRestored.Rig.Game.FindEntity('elev1');
    Assert.IsTrue(LElevator is TD3Elevator, 'elev1');
    Assert.AreEqual(2, TD3Elevator(LElevator).FloorCount, 'after the spawn');
    RestoreFrom(LRestored.Rig, LStream);
    Assert.AreEqual(2, TD3Elevator(LElevator).FloorCount, 'after the restore');
    Assert.AreEqual(TD3Elevator(LSaved.Rig.Game.FindEntity('elev1')).PendingFloor,
      TD3Elevator(LElevator).PendingFloor);
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveMiscClasses.IlPowerupDovrebbeDarsiAlGiocatoreEPassareDalSalvataggio;
var
  LSaved: TD3SavePlayerRig;
  LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LItem: TD3Entity;
  LPlayer: TD3Player;
  LEndTime: Integer;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := CreateRig;
    LSaved.Frames(3);
    LItem := LSaved.Rig.Game.FindEntity('powerup1');
    Assert.IsTrue(LItem is TD3ItemPowerup, 'powerup1');
    Assert.AreEqual(D3_POWERUP_ADRENALINE, TD3ItemPowerup(LItem).PowerUpType);
    Assert.AreEqual(8, TD3ItemPowerup(LItem).Time);
    LPlayer := LSaved.Rig.Game.GetLocalPlayer as TD3Player;
    LPlayer.Spectating := True;
    Assert.IsFalse(TD3ItemPowerup(LItem).GiveToPlayer(LPlayer), 'not to a spectator');
    LPlayer.Spectating := False;
    Assert.IsTrue(TD3ItemPowerup(LItem).GiveToPlayer(LPlayer));
    Assert.IsTrue(LPlayer.PowerUpActive(D3_POWERUP_ADRENALINE));
    LEndTime := LPlayer.PowerUps.EndTime(D3_POWERUP_ADRENALINE);
    Assert.AreEqual(LSaved.Rig.Game.Time + 8000, LEndTime);
    SaveTo(LSaved.Rig, LStream);
    LRestored := CreateRig;
    LPlayer := LRestored.Rig.Game.GetLocalPlayer as TD3Player;
    Assert.IsFalse(LPlayer.PowerUpActive(D3_POWERUP_ADRENALINE), 'not before the restore');
    RestoreFrom(LRestored.Rig, LStream);
    Assert.IsTrue(LPlayer.PowerUpActive(D3_POWERUP_ADRENALINE));
    Assert.AreEqual(LEndTime, LPlayer.PowerUps.EndTime(D3_POWERUP_ADRENALINE));
    LItem := LRestored.Rig.Game.FindEntity('powerup1');
    Assert.AreEqual(8, TD3ItemPowerup(LItem).Time);
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

end.
