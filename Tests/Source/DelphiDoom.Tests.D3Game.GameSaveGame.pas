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
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameGameSaveGame = class
  strict private
    class function CreateRig: TD3MapRig; static;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
    /// <summary>
    ///   The table with every class of the game but these, none with members of its own: every class of the game can be
    ///   saved (#299), the refusal is seen only with a table that lacks some
    /// </summary>
    class function CreateClassesWithout(const ARig: TD3MapRig; const ANames: TArray<AnsiString>): ID3SaveClasses; static;
    class function Digest(const ARig: TD3MapRig): string; static;
    class procedure SaveTo(const ARig: TD3MapRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3MapRig; const AStream: TStream); static;
    class function PlayerDigest(const ARig: TD3MapRig): string; static;
    class function CreateWorldRig: TD3MapRig; static;
    class function CreatePlayerRig: TD3SavePlayerRig; static;
    class function WorldDigest(const ARig: TD3MapRig): string; static;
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
    procedure DovrebbePoterSalvareOgniClasseDichiarataDelGioco;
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
    [TestCase('AlFotogramma20', '20,90')]
    [TestCase('AlFotogramma71', '71,90')]
    procedure ConLuciSuoniETriggerDovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame,
      AFramesAfter: Integer);
    [Test]
    procedure DovrebbeContareLeEntitaDelleClassiCheNonSiPossonoSalvare;
    [Test]
    procedure DovrebbeRestituireLoScriptObjectDiUnaEntita;
    [Test]
    procedure DovrebbeRifiutareUnaEntitaDueVolteNellaTabella;
    [Test]
    [TestCase('FirstFreeIndexOltreLaTabella', '0,5000')]
    [TestCase('FirstFreeIndexNegativo', '0,-1')]
    [TestCase('NumEntitiesNegativo', '1,-1')]
    [TestCase('EntitaAttivaFuoriTabella', '2,4095')]
    [TestCase('NumEntitiesToDeactivateNegativo', '3,-7')]
    [TestCase('SpawnCountNegativo', '4,-2')]
    [TestCase('SpawnCountSottoGliSpawnId', '4,1')]
    [TestCase('SpawnCountOltreIBit', '4,1048577')]
    procedure DovrebbeRifiutareUnoStatoDelGiocoFuoriDaiLimiti(const AField, AValue: Integer);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveClassTable, DelphiDoom.D3Game.WorldSaveClasses,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.Player,
  System.Generics.Collections, DelphiDoom.MathCore.Float.Angles, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.ScriptObject, DelphiDoom.Collision.Intf, DelphiDoom.Collision.Types,
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.D3Game.Light, DelphiDoom.D3Game.Sound, DelphiDoom.D3Game.Trigger.Multi,
  DelphiDoom.D3Game.SaveGame, DelphiDoom.D3Game.RestoreGame;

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

class function TTestD3GameGameSaveGame.CreateClassesWithout(const ARig: TD3MapRig;
  const ANames: TArray<AnsiString>): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
  LIndex: Integer;
  LType: TD3TypeInfo;
  LName: AnsiString;
  LLeftOut: Boolean;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  for LIndex := 0 to ARig.Classes.DeclaredCount - 1 do
  begin
    LType := ARig.Classes.DeclaredClass(LIndex);
    LLeftOut := False;
    for LName in ANames do
      LLeftOut := LLeftOut or (LType.Name = LName);
    if not LLeftOut then
      LTable.RegisterClass(LType.Name, nil, nil);
  end;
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
  LSaver: TD3GameSaveGame;
begin
  LStream := TMemoryStream.Create;
  LRig := TD3MapRig.Create;
  LSaver := nil;
  try
    LRig.Scripts.Files.SetFile('maps/plat.map', SMapMovers +
      '{'#10'"classname" "func_plat"'#10'"name" "plat1"'#10'"origin" "0 -100 64"'#10'"size" "32 32 8"'#10'}'#10);
    LRig.Scripts.Files.SetFile('maps/plat.script', 'void main() { }'#10);
    LRig.Runner.LoadMap('maps/plat.map');
    LRig.Frames(3);
    LSaver := TD3GameSaveGame.Create(LRig.Game, CreateClassesWithout(LRig, TArray<AnsiString>.Create('idPlat')),
      LRig.Scripts.Machine);
    Assert.WillRaiseWithMessage(
      procedure
      begin
        LSaver.Save(LStream);
      end, ED3GameException, 'idGameLocal::SaveGame: these classes cannot be saved: idPlat');
    Assert.AreEqual<Int64>(0, LStream.Size, 'nothing written');
  finally
    LSaver.Free;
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

procedure TTestD3GameGameSaveGame.DovrebbePoterSalvareOgniClasseDichiarataDelGioco;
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
    // the class of the rig for the point where the player starts is not of the game
    Assert.AreEqual('idPlainStart', LUnsaved.CommaText, 'classes with no save');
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
  LRun := CreatePlayerRig;
  try
    LRun.Frames(3);
    // idPlayer and its physics, inventory, view and weapons; the point where it started
    LSaver := TD3GameSaveGame.Create(LRun.Rig.Game, CreateClasses(LRun.Rig), LRun.Rig.Scripts.Machine);
    try
      // Length is a NativeInt at 64 bit
      Assert.AreEqual(0, Integer(Length(LSaver.UnsavedClasses)), 'classes that cannot be saved');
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
    LReference := CreatePlayerRig;
    LReference.Frames(ASaveFrame);
    for LFrame := 1 to AFramesAfter do
    begin
      LReference.Frames(1);
      LExpected.Add(Digest(LReference.Rig) + PlayerDigest(LReference.Rig));
    end;
    // the same frames, saved, then restored into a game made again from nothing (map, then the player)
    LSaved := CreatePlayerRig;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved.Rig, LStream);
    FreeAndNil(LSaved);
    LRestored := CreatePlayerRig;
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
    LSaved := CreatePlayerRig;
    LSaved.Frames(77);
    SaveTo(LSaved.Rig, LFirst);
    LRestored := CreatePlayerRig;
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

class function TTestD3GameGameSaveGame.CreateWorldRig: TD3MapRig;
const
  // two lights, a speaker that repeats, a trigger that toggles the first light and is disabled now and then
  SWorld = '{'#10'"classname" "light"'#10'"name" "light1"'#10'"origin" "64 64 64"'#10 +
    '"_color" "1 0.5 0.25"'#10'"light_radius" "100 100 100"'#10'}'#10 +
    '{'#10'"classname" "light"'#10'"name" "light2"'#10'"origin" "-64 64 64"'#10 +
    '"_color" "0.25 1 0.5"'#10'"light_radius" "80 80 80"'#10'}'#10 +
    '{'#10'"classname" "speaker"'#10'"name" "speaker1"'#10'"origin" "0 64 32"'#10 +
    '"s_shader" "rig_shot"'#10'"wait" "0.7"'#10'"random" "0.2"'#10'"s_waitfortrigger" "1"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"name" "trigger1"'#10'"origin" "0 -64 32"'#10 +
    '"size" "32 32 32"'#10'"wait" "0.5"'#10'"random" "0.25"'#10'"target" "light1"'#10'}'#10;
  SWorldScript = 'scriptEvent void activate( entity activator );'#10 +
    'scriptEvent void fadeOutLight( float time );'#10 +
    'scriptEvent void fadeInLight( float time );'#10 +
    'scriptEvent void enable();'#10 +
    'scriptEvent void disable();'#10 +
    'void main() {'#10 +
    '  $speaker1.activate( $static1 );'#10 +
    '  while ( 1 ) {'#10 +
    '    sys.wait( 0.2 );'#10 +
    '    $trigger1.activate( $static1 );'#10 +
    '    sys.wait( 0.3 );'#10 +
    '    $light2.fadeOutLight( 0.4 );'#10 +
    '    $trigger1.activate( $static1 );'#10 +
    '    sys.wait( 0.3 );'#10 +
    '    $trigger1.disable();'#10 +
    '    $light2.fadeInLight( 0.5 );'#10 +
    '    sys.wait( 0.2 );'#10 +
    '    $trigger1.enable();'#10 +
    '  }'#10 +
    '}'#10;
begin
  Result := TD3MapRig.Create;
  Result.Scripts.Files.SetFile('maps/world.map', SMap + SWorld);
  Result.Scripts.Files.SetFile('maps/world.script', SWorldScript);
  Result.Runner.LoadMap('maps/world.map');
end;

class function TTestD3GameGameSaveGame.WorldDigest(const ARig: TD3MapRig): string;
var
  LName: AnsiString;
  LEntity: TD3Entity;
  LColor: TIdVec4;
begin
  Result := '';
  for LName in TArray<AnsiString>.Create('light1', 'light2', 'speaker1', 'trigger1') do
  begin
    LEntity := ARig.Game.FindEntity(LName);
    if not Assigned(LEntity) then
    begin
      Result := Result + ' | ' + string(LName) + ' gone';
      Continue;
    end;
    LColor := LEntity.GetColor;
    Result := Result + ' | ' + string(LName) + Bits(LColor.X) + Bits(LColor.Y) + Bits(LColor.Z) + Bits(LColor.W) +
      Format(' contents %d', [LEntity.GetPhysics.GetContents]);
    if LEntity is TD3Light then
      Result := Result + Format(' level %d', [TD3Light(LEntity).CurrentLevel]);
    if LEntity is TD3TriggerMulti then
      Result := Result + Format(' next %d', [TD3TriggerMulti(LEntity).NextTriggerTime]);
    if LEntity is TD3Sound then
      Result := Result + Format(' timer %d', [Ord(TD3Sound(LEntity).TimerOn)]);
  end;
end;

procedure TTestD3GameGameSaveGame.ConLuciSuoniETriggerDovrebbeProseguireComeUnaCorsaSenzaInterruzione(
  const ASaveFrame, AFramesAfter: Integer);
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
    LReference := CreateWorldRig;
    LReference.Frames(ASaveFrame);
    for LFrame := 1 to AFramesAfter do
    begin
      LReference.Frames(1);
      LExpected.Add(Digest(LReference) + WorldDigest(LReference));
    end;
    LSaved := CreateWorldRig;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved, LStream);
    FreeAndNil(LSaved);
    LRestored := CreateWorldRig;
    RestoreFrom(LRestored, LStream);
    for LFrame := 1 to AFramesAfter do
    begin
      LRestored.Frames(1);
      Assert.AreEqual(LExpected[LFrame - 1], Digest(LRestored) + WorldDigest(LRestored),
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

procedure TTestD3GameGameSaveGame.DovrebbeContareLeEntitaDelleClassiCheNonSiPossonoSalvare;
var
  LRig: TD3MapRig;
  LSaver: TD3GameSaveGame;
  LCounts: TArray<TPair<AnsiString, Integer>>;
begin
  LRig := TD3MapRig.Create;
  try
    // two plats and a riser, left out of the table: the most frequent first
    LRig.Scripts.Files.SetFile('maps/count.map', SMapMovers +
      '{'#10'"classname" "func_riser"'#10'"name" "riser1"'#10'"origin" "0 0 64"'#10'"size" "8 8 8"'#10'}'#10 +
      '{'#10'"classname" "func_plat"'#10'"name" "plat1"'#10'"origin" "64 0 64"'#10'"size" "32 32 8"'#10'}'#10 +
      '{'#10'"classname" "func_plat"'#10'"name" "plat2"'#10'"origin" "-64 0 64"'#10'"size" "32 32 8"'#10'}'#10);
    LRig.Scripts.Files.SetFile('maps/count.script', 'void main() { }'#10);
    LRig.Runner.LoadMap('maps/count.map');
    LSaver := TD3GameSaveGame.Create(LRig.Game, CreateClassesWithout(LRig, TArray<AnsiString>.Create('idPlat',
      'idRiser')), LRig.Scripts.Machine);
    try
      LCounts := LSaver.UnsavedClassCounts;
    finally
      LSaver.Free;
    end;
    Assert.AreEqual(2, Integer(Length(LCounts)), 'classes');
    Assert.AreEqual('idPlat', string(LCounts[0].Key));
    Assert.AreEqual(2, LCounts[0].Value, 'plats');
    Assert.AreEqual('idRiser', string(LCounts[1].Key));
    Assert.AreEqual(1, LCounts[1].Value, 'risers');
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

procedure TTestD3GameGameSaveGame.DovrebbeRifiutareUnaEntitaDueVolteNellaTabella;
var
  LRig: TD3MapRig;
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LEntity: TD3Entity;
  LIndex: Integer;
  LMessage: string;
begin
  LStream := TMemoryStream.Create;
  LRig := CreateRig;
  try
    // a table that names the same entity twice (the rest of the save is missing: the table comes first)
    LEntity := LRig.Game.FindEntity('static1');
    LSave := TD3SaveGame.Create(LStream, CreateClasses(LRig), nil, nil);
    LSave.WriteBuildNumber(D3_BUILD_NUMBER);
    LSave.WriteInt(2);
    LSave.WriteInt(LRig.Game.RestorableSpawnCount);
    for LIndex := 1 to 2 do
    begin
      LSave.WriteInt(LEntity.EntityNumber);
      LSave.WriteInt(LRig.Game.SpawnIds[LEntity.EntityNumber]);
      LSave.WriteString(LEntity.GetClassname);
      LSave.WriteString(LEntity.GetName);
      // not born after the map
      LSave.WriteBool(False);
    end;
    LSave := nil;
    LMessage := '';
    try
      RestoreFrom(LRig, LStream);
    except
      on E: ED3GameException do
        LMessage := E.Message;
    end;
    Assert.Contains(LMessage, 'is twice in the table');
  finally
    LRig.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameGameSaveGame.DovrebbeRifiutareUnoStatoDelGiocoFuoriDaiLimiti(const AField, AValue: Integer);
var
  LSaved: TD3MapRig;
  LRestored: TD3MapRig;
  LStream: TMemoryStream;
  LWalk: ID3RestoreGame;
  LCount: Integer;
  LIndex: Integer;
  LPositions: array[0..4] of Int64;
  LValue: Integer;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := CreateRig;
    LSaved.Frames(5);
    SaveTo(LSaved, LStream);
    // the places of the members of idGameLocal in the save, walked as the restore reads them
    LStream.Position := 0;
    LWalk := TD3RestoreGame.Create(LStream, CreateClasses(LSaved), nil, nil, nil);
    LWalk.ReadBuildNumber;
    LCount := LWalk.ReadInt;
    // the spawn count after the map and the player
    LWalk.ReadInt;
    for LIndex := 1 to LCount do
    begin
      LWalk.ReadInt;
      LWalk.ReadInt;
      LWalk.ReadString;
      LWalk.ReadString;
      Assert.IsFalse(LWalk.ReadBool, 'no entity born after the map');
    end;
    LPositions[0] := LStream.Position;
    LWalk.ReadInt;
    LPositions[1] := LStream.Position;
    LWalk.ReadInt;
    LCount := LWalk.ReadInt;
    Assert.IsTrue(LCount > 0, 'an active entity');
    LPositions[2] := LStream.Position;
    for LIndex := 1 to LCount do
      LWalk.ReadInt;
    LPositions[3] := LStream.Position;
    LWalk.ReadInt;
    LWalk.ReadBool;
    LWalk.ReadBool;
    LWalk.ReadInt;
    LWalk.ReadString;
    for LIndex := 1 to 3 do
      LWalk.ReadInt;
    LWalk.ReadBool;
    LWalk.ReadBool;
    for LIndex := 1 to 4 do
      LWalk.ReadInt;
    LPositions[4] := LStream.Position;
    LWalk := nil;
    // the hostile value
    LValue := AValue;
    LStream.Position := LPositions[AField];
    LStream.WriteBuffer(LValue, SizeOf(LValue));
    LRestored := CreateRig;
    Assert.WillRaise(
      procedure
      begin
        RestoreFrom(LRestored, LStream);
      end, ED3GameException);
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

class function TTestD3GameGameSaveGame.CreatePlayerRig: TD3SavePlayerRig;
begin
  // the movers, the func_static and its script, and the point where the player starts
  Result := TD3SavePlayerRig.Create(SMap + '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10 +
    '"angle" "30"'#10'}'#10, SScript);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameGameSaveGame);

end.
