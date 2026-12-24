{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - TD3GameSaveGame: save at a  }
{  frame, restore into a game made again, go on as a run with no interruption }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.GameSaveGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>The rig of the save tests with the player of client 0 spawned after the map (as the session does)</summary>
  TD3SavePlayerRig = class
  strict private
    FRig: TD3MapRig;
    FLoader: ID3MapLoader;
    FFrame: Integer;
  public
    /// <summary>The map of the movers with a point where the player starts, loaded, and its player</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   Runs frames; before each one the player gets the usercmd of the number of the frame from the start of the map
    ///   (the same in a run that is restored: the count goes on from the save)
    /// </summary>
    procedure Frames(const ACount: Integer);
    /// <summary>The usercmd of a frame: it walks, runs, turns, jumps and crouches</summary>
    class function UsercmdOf(const AFrame: Integer): TD3Usercmd; static;
    /// <summary>The rig</summary>
    property Rig: TD3MapRig read FRig;
    /// <summary>The frames run from the start of the map</summary>
    property Frame: Integer read FFrame write FFrame;
  end;

  [TestFixture]
  [Category('D3Game')]
  TTestD3GameGameSaveGame = class
  strict private
    class function CreateRig: TD3MapRig; static;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
    class function Digest(const ARig: TD3MapRig): string; static;
    class procedure SaveTo(const ARig: TD3MapRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3MapRig; const AStream: TStream); static;
    class function PlayerDigest(const ARig: TD3MapRig): string; static;
  public
    [Test]
    [TestCase('AlFotogramma1', '1,40')]
    [TestCase('AlFotogramma37', '37,60')]
    [TestCase('AlFotogramma100', '100,45')]
    procedure DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame, AFramesAfter: Integer);
    [Test]
    procedure DovrebbeRiscrivereGliStessiByteDopoIlRestore;
    [Test]
    procedure DovrebbeRifiutareDiSalvareUnaMappaConUnaClasseSenzaSalvataggio;
    [Test]
    procedure DovrebbeRifiutareUnSalvataggioDiUnAltraMappa;
    [Test]
    procedure DovrebbeElencareLeClassiDelGiocoCheNonSiPossonoSalvare;
    [Test]
    procedure ConIlGiocatoreDovrebbePoterSalvareLaMappa;
    [Test]
    [TestCase('AlFotogramma1', '1,60')]
    [TestCase('AlFotogramma45', '45,80')]
    [TestCase('AlFotogramma130', '130,70')]
    procedure ConIlGiocatoreDovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame, AFramesAfter: Integer);
    [Test]
    procedure ConIlGiocatoreDovrebbeRiscrivereGliStessiByteDopoIlRestore;
    [Test]
    procedure DovrebbeContareLeEntitaDelleClassiCheNonSiPossonoSalvare;
    [Test]
    procedure DovrebbeRestituireLoScriptObjectDiUnaEntita;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveClassTable, DelphiDoom.D3Game.WorldSaveClasses,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.PlayerMapLoader, DelphiDoom.D3Game.Player,
  System.Generics.Collections, DelphiDoom.MathCore.Float.Angles, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.ScriptObject, DelphiDoom.Collision.Intf, DelphiDoom.Collision.Types;

const
  SMapName = 'savetest';
  // the room of TD3MapRig with the periodic movers and a func_static that the script changes
  SMapMovers = 'Version 2'#10 +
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
    '{'#10 + '"classname" "func_rotating"'#10 + '"name" "rot1"'#10 + '"origin" "-200 0 64"'#10 +
    '"size" "16 16 16"'#10 + '"start_on" "1"'#10 + '"speed" "45"'#10 + '}'#10 +
    '{'#10 + '"classname" "func_bobbing"'#10 + '"name" "bob1"'#10 + '"origin" "0 200 64"'#10 +
    '"size" "16 16 16"'#10 + '"height" "24"'#10 + '"speed" "3"'#10 + '}'#10 +
    '{'#10 + '"classname" "func_pendulum"'#10 + '"name" "pen1"'#10 + '"origin" "200 0 128"'#10 +
    '"size" "16 16 16"'#10 + '"freq" "0.5"'#10 + '"speed" "20"'#10 + '}'#10;
  SStaticEntity = '{'#10 + '"classname" "func_static"'#10 + '"name" "static1"'#10 + '"origin" "0 -200 32"'#10 + '}'#10;
  SMap = SMapMovers + SStaticEntity;
  // a thread that waits, counts and changes the entity: its state and the queue are in the save (sys.random of the rig
  // is the fake host's generator, not the game's: the generator of the game is drawn by Digest)
  SScript = 'scriptEvent void setShaderParm( float parm, float value );'#10 +
    'float count;'#10 +
    'void main() {'#10 +
    '  while ( 1 ) {'#10 +
    '    sys.wait( 0.25 );'#10 +
    '    count = count + 1;'#10 +
    '    $static1.setShaderParm( 4, count );'#10 +
    '    $static1.setShaderParm( 5, count * 0.5 );'#10 +
    '  }'#10 +
    '}'#10;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

class function TTestD3GameGameSaveGame.CreateRig: TD3MapRig;
begin
  Result := TD3MapRig.Create;
  Result.Scripts.Files.SetFile('maps/' + SMapName + '.map', SMap);
  Result.Scripts.Files.SetFile('maps/' + SMapName + '.script', SScript);
  Result.Runner.LoadMap('maps/' + SMapName + '.map');
end;

class function TTestD3GameGameSaveGame.CreateClasses(const ARig: TD3MapRig): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  // the point where the player starts in the rig: an idEntity with nothing of its own
  LTable.RegisterClass('idPlainStart', nil, nil);
end;

class function TTestD3GameGameSaveGame.PlayerDigest(const ARig: TD3MapRig): string;
var
  LPlayer: TD3Player;
  LAngles: TIdAngles;
  LIndex: Integer;
begin
  LPlayer := ARig.Game.GetLocalPlayer as TD3Player;
  LAngles := LPlayer.ViewAngles;
  Result := Format(' | player health %d armor %d weapon %d bob %d foot %d', [LPlayer.Health, LPlayer.Armor,
    LPlayer.Weapons.CurrentWeapon, LPlayer.View.Bob.BobCycle, LPlayer.View.Bob.BobFoot]) +
    Bits(LPlayer.Movement.Physics.PlayerGetOrigin.X) + Bits(LPlayer.Movement.Physics.PlayerGetOrigin.Y) +
    Bits(LPlayer.Movement.Physics.PlayerGetOrigin.Z) + Bits(LPlayer.Movement.Physics.GetLinearVelocity.X) +
    Bits(LPlayer.Movement.Physics.GetLinearVelocity.Y) + Bits(LPlayer.Movement.Physics.GetLinearVelocity.Z) +
    Bits(LAngles.Pitch) + Bits(LAngles.Yaw) + Bits(LAngles.Roll) + Bits(LPlayer.Stamina) +
    Bits(LPlayer.View.Bob.EyeHeight) + Bits(LPlayer.View.Bob.XySpeed) +
    Format(' crouch %d ground %d jumps %d landings %d', [Ord(LPlayer.Movement.Physics.IsCrouching),
    Ord(LPlayer.Movement.Physics.HasGroundContacts), LPlayer.Movement.Jumps, LPlayer.Movement.Landings]) +
    Bits(LPlayer.View.FirstPersonViewOrigin.X) + Bits(LPlayer.View.FirstPersonViewOrigin.Y) +
    Bits(LPlayer.View.FirstPersonViewOrigin.Z);
  for LIndex := 0 to 2 do
    Result := Result + Bits(LPlayer.View.FirstPersonViewAxis.Rows[LIndex].X) +
      Bits(LPlayer.View.FirstPersonViewAxis.Rows[LIndex].Y) + Bits(LPlayer.View.FirstPersonViewAxis.Rows[LIndex].Z);
end;

class function TTestD3GameGameSaveGame.Digest(const ARig: TD3MapRig): string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LRow: Integer;
begin
  // a number of gameLocal.random every frame: the seed of the generator goes through the save
  Result := Format('time %d frame %d random %d threads %d', [ARig.Game.Time, ARig.Game.FrameNum,
    ARig.Game.RandomInt(1000000), ARig.Scripts.Machine.NumThreads]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := ARig.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    LAxis := LEntity.GetPhysics.GetAxis;
    Result := Result + Format(' | %d %s %d', [LNumber, string(LEntity.GetClassname), LEntity.ThinkFlags]) +
      Bits(LOrigin.X) + Bits(LOrigin.Y) + Bits(LOrigin.Z);
    for LRow := 0 to 2 do
      Result := Result + Bits(LAxis.Rows[LRow].X) + Bits(LAxis.Rows[LRow].Y) + Bits(LAxis.Rows[LRow].Z);
    Result := Result + Bits(LEntity.GetShaderParm(4)) + Bits(LEntity.GetShaderParm(5));
  end;
end;

class procedure TTestD3GameGameSaveGame.SaveTo(const ARig: TD3MapRig; const AStream: TStream);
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

class procedure TTestD3GameGameSaveGame.RestoreFrom(const ARig: TD3MapRig; const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
  LCatalog: ICollisionMaterialCatalog;
begin
  // the ground of the player is a material of the map: without the catalog it would come back as none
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

procedure TTestD3GameGameSaveGame.DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame,
  AFramesAfter: Integer);
var
  LReference: TD3MapRig;
  LSaved: TD3MapRig;
  LRestored: TD3MapRig;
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
      LExpected.Add(Digest(LReference));
    end;
    // the same frames, saved, then restored into a game made again from nothing
    LSaved := CreateRig;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved, LStream);
    FreeAndNil(LSaved);
    LRestored := CreateRig;
    RestoreFrom(LRestored, LStream);
    for LFrame := 1 to AFramesAfter do
    begin
      LRestored.Frames(1);
      Assert.AreEqual(LExpected[LFrame - 1], Digest(LRestored), Format('frame %d after the save', [LFrame]));
    end;
  finally
    LRestored.Free;
    LSaved.Free;
    LReference.Free;
    LStream.Free;
    LExpected.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.DovrebbeRiscrivereGliStessiByteDopoIlRestore;
var
  LSaved: TD3MapRig;
  LRestored: TD3MapRig;
  LFirst: TMemoryStream;
  LSecond: TMemoryStream;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := CreateRig;
    LSaved.Frames(53);
    SaveTo(LSaved, LFirst);
    LRestored := CreateRig;
    RestoreFrom(LRestored, LFirst);
    SaveTo(LRestored, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'size');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of the two saves');
  finally
    LRestored.Free;
    LSaved.Free;
    LSecond.Free;
    LFirst.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.DovrebbeRifiutareDiSalvareUnaMappaConUnaClasseSenzaSalvataggio;
var
  LRig: TD3MapRig;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  LRig := TD3MapRig.Create;
  try
    // the map of the rig has a func_door: idDoor has no Save yet
    LRig.AddMap('door', TD3MapRig.DoorScript('A'));
    LRig.Runner.LoadMap('maps/door.map');
    LRig.Frames(3);
    Assert.WillRaiseWithMessage(
      procedure
      begin
        SaveTo(LRig, LStream);
      end, ED3GameException, 'idGameLocal::SaveGame: these classes cannot be saved: idDoor');
    Assert.AreEqual<Int64>(0, LStream.Size, 'nothing written');
  finally
    LRig.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.DovrebbeRifiutareUnSalvataggioDiUnAltraMappa;
var
  LSaved: TD3MapRig;
  LOther: TD3MapRig;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LOther := nil;
  try
    LSaved := CreateRig;
    LSaved.Frames(5);
    SaveTo(LSaved, LStream);
    // the same map without the func_static: the entity of the save is not there
    LOther := TD3MapRig.Create;
    LOther.Scripts.Files.SetFile('maps/other.map', SMapMovers);
    LOther.Scripts.Files.SetFile('maps/other.script', 'void main() { }'#10);
    LOther.Runner.LoadMap('maps/other.map');
    Assert.WillRaise(
      procedure
      begin
        RestoreFrom(LOther, LStream);
      end, ED3GameException);
  finally
    LOther.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.DovrebbeElencareLeClassiDelGiocoCheNonSiPossonoSalvare;
var
  LRig: TD3MapRig;
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LIndex: Integer;
  LType: TD3TypeInfo;
  LUnsaved: TStringList;
begin
  LUnsaved := TStringList.Create;
  LRig := TD3MapRig.Create;
  try
    LTable := TD3SaveClassTable.Create(LRig.Classes);
    LClasses := LTable;
    TD3WorldSaveClasses.RegisterClasses(LTable);
    for LIndex := 0 to LRig.Classes.DeclaredCount - 1 do
    begin
      LType := LRig.Classes.DeclaredClass(LIndex);
      if not LTable.IsSaveable(LType) then
        LUnsaved.Add(string(LType.Name));
    end;
    TDUnitX.CurrentRunner.Log(TLogLevel.Information, 'classes with no save: ' + LUnsaved.CommaText);
    Assert.IsTrue(LTable.IsSaveable(LRig.Classes.GetClass('idBobber')), 'idBobber');
    Assert.IsTrue(LTable.IsSaveable(LRig.Classes.GetClass('idStaticEntity')), 'idStaticEntity');
    Assert.IsTrue(LUnsaved.IndexOf('idDoor') >= 0, 'idDoor');
  finally
    LClasses := nil;
    LRig.Free;
    LUnsaved.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.ConIlGiocatoreDovrebbePoterSalvareLaMappa;
var
  LRun: TD3SavePlayerRig;
  LSaver: TD3GameSaveGame;
begin
  LRun := TD3SavePlayerRig.Create;
  try
    LRun.Frames(3);
    // idPlayer and its physics, inventory, view and weapons; the point where it started
    LSaver := TD3GameSaveGame.Create(LRun.Rig.Game, CreateClasses(LRun.Rig), LRun.Rig.Scripts.Machine);
    try
      Assert.AreEqual(0, Length(LSaver.UnsavedClasses), 'classes that cannot be saved');
    finally
      LSaver.Free;
    end;
    Assert.IsTrue(Assigned((LRun.Rig.Game.GetLocalPlayer as TD3Player).Movement.Physics), 'the physics of the player');
  finally
    LRun.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.ConIlGiocatoreDovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame,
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
    // the run with no interruption: the player walks, runs, turns, jumps and crouches
    LReference := TD3SavePlayerRig.Create;
    LReference.Frames(ASaveFrame);
    for LFrame := 1 to AFramesAfter do
    begin
      LReference.Frames(1);
      LExpected.Add(Digest(LReference.Rig) + PlayerDigest(LReference.Rig));
    end;
    // the same frames, saved, then restored into a game made again from nothing (map, then the player)
    LSaved := TD3SavePlayerRig.Create;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved.Rig, LStream);
    FreeAndNil(LSaved);
    LRestored := TD3SavePlayerRig.Create;
    RestoreFrom(LRestored.Rig, LStream);
    LRestored.Frame := ASaveFrame;
    for LFrame := 1 to AFramesAfter do
    begin
      LRestored.Frames(1);
      Assert.AreEqual(LExpected[LFrame - 1], Digest(LRestored.Rig) + PlayerDigest(LRestored.Rig),
        Format('frame %d after the save', [LFrame]));
    end;
  finally
    LRestored.Free;
    LSaved.Free;
    LReference.Free;
    LStream.Free;
    LExpected.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.ConIlGiocatoreDovrebbeRiscrivereGliStessiByteDopoIlRestore;
var
  LSaved: TD3SavePlayerRig;
  LRestored: TD3SavePlayerRig;
  LFirst: TMemoryStream;
  LSecond: TMemoryStream;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := TD3SavePlayerRig.Create;
    LSaved.Frames(77);
    SaveTo(LSaved.Rig, LFirst);
    LRestored := TD3SavePlayerRig.Create;
    RestoreFrom(LRestored.Rig, LFirst);
    SaveTo(LRestored.Rig, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'size');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of the two saves');
  finally
    LRestored.Free;
    LSaved.Free;
    LSecond.Free;
    LFirst.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.DovrebbeContareLeEntitaDelleClassiCheNonSiPossonoSalvare;
var
  LRig: TD3MapRig;
  LSaver: TD3GameSaveGame;
  LCounts: TArray<TPair<AnsiString, Integer>>;
begin
  LRig := TD3MapRig.Create;
  try
    // two doors and a mover: the most frequent first
    LRig.Scripts.Files.SetFile('maps/count.map', SMapMovers +
      '{'#10'"classname" "func_mover"'#10'"name" "mover1"'#10'"origin" "0 0 64"'#10'"size" "8 8 8"'#10'}'#10 +
      '{'#10'"classname" "func_door"'#10'"name" "door1"'#10'"origin" "64 0 64"'#10'"size" "8 64 128"'#10'}'#10 +
      '{'#10'"classname" "func_door"'#10'"name" "door2"'#10'"origin" "-64 0 64"'#10'"size" "8 64 128"'#10'}'#10);
    LRig.Scripts.Files.SetFile('maps/count.script', 'void main() { }'#10);
    LRig.Runner.LoadMap('maps/count.map');
    LSaver := TD3GameSaveGame.Create(LRig.Game, CreateClasses(LRig), LRig.Scripts.Machine);
    try
      LCounts := LSaver.UnsavedClassCounts;
    finally
      LSaver.Free;
    end;
    Assert.AreEqual(2, Length(LCounts), 'classes');
    Assert.AreEqual('idDoor', string(LCounts[0].Key));
    Assert.AreEqual(2, LCounts[0].Value, 'doors');
    Assert.AreEqual('idMover', string(LCounts[1].Key));
    Assert.AreEqual(1, LCounts[1].Value, 'movers');
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.DovrebbeRestituireLoScriptObjectDiUnaEntita;
const
  // a type of the map script: the restore of the scripts restarts the program, which releases its objects
  SObjectScript = 'object saved_object {'#10 + '  float counter;'#10 + '  float other;'#10 + '};'#10 +
    'void main() { }'#10;
var
  LSaved: TD3MapRig;
  LRestored: TD3MapRig;
  LStream: TMemoryStream;
  LNumber: Integer;
  LObject: TDoomScriptObject;
  LValue: Single;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := TD3MapRig.Create;
    LSaved.Scripts.Files.SetFile('maps/object.map', SMap);
    LSaved.Scripts.Files.SetFile('maps/object.script', SObjectScript);
    LSaved.Runner.LoadMap('maps/object.map');
    LSaved.Frames(5);
    LNumber := LSaved.Game.FindEntity('static1').EntityNumber;
    LObject := LSaved.Scripts.Machine.Entities.ObjectOf(LNumber);
    Assert.IsTrue(LObject.SetType('saved_object'), 'the type of the map script');
    LValue := 12.5;
    Move(LValue, LObject.DataPtr(LObject.GetVariable('other', evFloat), SizeOf(Single))^, SizeOf(Single));
    SaveTo(LSaved, LStream);
    // the same map, whose entity has no script object
    LRestored := TD3MapRig.Create;
    LRestored.Scripts.Files.SetFile('maps/object.map', SMap);
    LRestored.Scripts.Files.SetFile('maps/object.script', SObjectScript);
    LRestored.Runner.LoadMap('maps/object.map');
    Assert.IsFalse(LRestored.Scripts.Machine.Entities.ObjectOf(LNumber).HasObject, 'no object before the restore');
    RestoreFrom(LRestored, LStream);
    LObject := LRestored.Scripts.Machine.Entities.ObjectOf(LNumber);
    Assert.AreEqual('saved_object', string(LObject.GetTypeName), 'the type');
    LValue := 0;
    Move(LObject.DataPtr(LObject.GetVariable('other', evFloat), SizeOf(Single))^, LValue, SizeOf(Single));
    Assert.AreEqual(Single(12.5), LValue, 'the field');
    LRestored.Frames(3);
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

{ TD3SavePlayerRig }

constructor TD3SavePlayerRig.Create;
begin
  inherited Create;
  FRig := TD3MapRig.Create;
  // the movers, the func_static and its script, and the point where the player starts
  FRig.Scripts.Files.SetFile('maps/player.map', SMap + '{'#10'"classname" "info_player_start"'#10 +
    '"origin" "100 0 20"'#10'"angle" "30"'#10'}'#10);
  FRig.Scripts.Files.SetFile('maps/player.script', SScript);
  FLoader := TD3PlayerMapLoader.Create(FRig.Runner, FRig.Game);
  FLoader.LoadMap('maps/player');
end;

destructor TD3SavePlayerRig.Destroy;
begin
  if Assigned(FLoader) then
    FLoader.UnloadMap;
  FLoader := nil;
  FRig.Free;
  inherited Destroy;
end;

class function TD3SavePlayerRig.UsercmdOf(const AFrame: Integer): TD3Usercmd;
begin
  Result := Default(TD3Usercmd);
  // forward always, to the side for a while, running every other second, a jump every 50 frames, crouched now and
  // then; the yaw turns all the time and the pitch goes up and down
  Result.ForwardMove := 127;
  if (AFrame div 30) mod 3 = 1 then
    Result.RightMove := -100;
  if (AFrame div 60) mod 2 = 0 then
    Result.Buttons := BUTTON_RUN;
  if AFrame mod 50 = 10 then
    Result.UpMove := 127
  else if (AFrame mod 90) >= 70 then
    Result.UpMove := -127;
  Result.Angles[1] := SmallInt((AFrame * 300) and $FFFF);
  Result.Angles[0] := SmallInt(((AFrame mod 40) - 20) * 100);
  Result.GameFrame := AFrame;
end;

procedure TD3SavePlayerRig.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    (FRig.Game.GetLocalPlayer as TD3Player).SetUsercmd(UsercmdOf(FFrame));
    FRig.Frames(1);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameGameSaveGame);

end.
