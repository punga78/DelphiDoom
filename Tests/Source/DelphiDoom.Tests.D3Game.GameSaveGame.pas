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
  DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameGameSaveGame = class
  strict private
    class function CreateRig: TD3MapRig; static;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
    class function Digest(const ARig: TD3MapRig): string; static;
    class procedure SaveTo(const ARig: TD3MapRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3MapRig; const AStream: TStream); static;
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
    procedure ConIlGiocatoreDovrebbeDireCheIlGiocatoreNonSiPuoSalvare;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveClassTable, DelphiDoom.D3Game.WorldSaveClasses,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.PlayerMapLoader;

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
begin
  LSaver := TD3GameSaveGame.Create(ARig.Game, CreateClasses(ARig), ARig.Scripts.Machine);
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

procedure TTestD3GameGameSaveGame.ConIlGiocatoreDovrebbeDireCheIlGiocatoreNonSiPuoSalvare;
var
  LRig: TD3MapRig;
  LLoader: ID3MapLoader;
  LSaver: TD3GameSaveGame;
  LUnsaved: string;
  LName: AnsiString;
begin
  LRig := TD3MapRig.Create;
  try
    // the movers with the point where the player starts: the player and what it brings with it
    LRig.Scripts.Files.SetFile('maps/player.map', SMap + '{'#10'"classname" "info_player_start"'#10 +
      '"origin" "100 0 20"'#10'}'#10);
    LRig.Scripts.Files.SetFile('maps/player.script', 'void main() { }'#10);
    LLoader := TD3PlayerMapLoader.Create(LRig.Runner, LRig.Game);
    LLoader.LoadMap('maps/player');
    LRig.Frames(3);
    LSaver := TD3GameSaveGame.Create(LRig.Game, CreateClasses(LRig), LRig.Scripts.Machine);
    try
      LUnsaved := '';
      for LName in LSaver.UnsavedClasses do
        LUnsaved := LUnsaved + ' ' + string(LName);
    finally
      LSaver.Free;
    end;
    Assert.AreEqual(' idPlayer idPlainStart', LUnsaved);
    LLoader.UnloadMap;
    LLoader := nil;
  finally
    LRig.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameGameSaveGame);

end.
