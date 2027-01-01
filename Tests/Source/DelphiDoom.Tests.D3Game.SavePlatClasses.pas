{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the save of the last five    }
{  classes that refused it (#299): idPlat, idRiser, idTrigger_Timer,           }
{  idFuncSplat and idVacuumSeparatorEntity                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SavePlatClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSavePlatClasses = class
  strict private
    class function CreateRig: TD3SavePlayerRig; static;
    class function CreateSeparatorRig: TD3MapRig; static;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
    class procedure SaveTo(const ARig: TD3MapRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3MapRig; const AStream: TStream); static;
    class function Digest(const ARig: TD3MapRig): string; static;
  public
    /// <summary>The cases cross the life of the classes: see DovrebbeAttraversareLaVitaDelleClassi</summary>
    [Test]
    [TestCase('AlFotogramma1', '1,90')]
    [TestCase('ConLoSplatInAttesa', '35,90')]
    [TestCase('ConPiattaformeInMoto', '60,120')]
    [TestCase('ConIlTimerSpento', '130,120')]
    procedure DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame, AFramesAfter: Integer);
    [Test]
    [TestCase('ConLoSplatInAttesa', '35')]
    [TestCase('ConPiattaformeInMoto', '60')]
    procedure DovrebbeRiscrivereGliStessiByteDopoIlRestore(const ASaveFrame: Integer);
    /// <summary>What the map does at the frames of the saves, so that the cases above are not empty</summary>
    [Test]
    procedure DovrebbeAttraversareLaVitaDelleClassi;
    /// <summary>The members of idTrigger_Timer, from a timer to another with other values in every key</summary>
    [Test]
    procedure DovrebbeRileggereICampiDelTimer;
    /// <summary>A plat with no_touch saves no trigger; the restore takes away the one of the spawn</summary>
    [Test]
    procedure DovrebbeTogliereIlTriggerSeIlSalvataggioNonLoHa;
    [Test]
    [TestCase('Chiuso', 'False')]
    [TestCase('Aperto', 'True')]
    procedure DovrebbeRimettereLoStatoDelPortaleDelSeparatore(const AActivated: Boolean);
    /// <summary>With no render world the separator has no portal; the save is written and read all the same</summary>
    [Test]
    procedure DovrebbeSalvareUnSeparatoreSenzaMondoDiRendering;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Collision.Intf,
  DelphiDoom.Collision.Types, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.SaveClassTable, DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame,
  DelphiDoom.D3Game.SaveGame, DelphiDoom.D3Game.RestoreGame, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Plat,
  DelphiDoom.D3Game.FuncSplat, DelphiDoom.D3Game.Trigger.Timer, DelphiDoom.D3Game.VacuumSeparator;

const
  SSeparatorMap = 'separator';
  // a plat on its own and one bound to a mover that turns (its trigger follows with the id 0), a riser, a splat and two
  // timers: one that runs, one with other values in every key
  SEntities =
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "30"'#10'}'#10 +
    '{'#10'"classname" "func_mover"'#10'"name" "mover1"'#10'"origin" "-200 -200 64"'#10'"size" "16 16 16"'#10'}'#10 +
    '{'#10'"classname" "func_plat"'#10'"name" "plat1"'#10'"origin" "0 200 100"'#10'"size" "128 128 32"'#10 +
    '"time" "1"'#10'"wait" "0.5"'#10'}'#10 +
    '{'#10'"classname" "func_plat"'#10'"name" "plat2"'#10'"origin" "-200 -100 100"'#10'"size" "96 96 16"'#10 +
    '"time" "1"'#10'"bind" "mover1"'#10'}'#10 +
    '{'#10'"classname" "func_plat"'#10'"name" "plat3"'#10'"origin" "300 300 100"'#10'"size" "64 64 16"'#10 +
    '"no_touch" "1"'#10'}'#10 +
    '{'#10'"classname" "func_riser"'#10'"name" "riser1"'#10'"origin" "-300 200 0"'#10'"size" "32 32 8"'#10 +
    '"height" "40"'#10'"time" "1.5"'#10'}'#10 +
    '{'#10'"classname" "func_splat"'#10'"name" "splat1"'#10'"origin" "300 -300 64"'#10'"mtr_splat" "textures/a"'#10 +
    '"mtr_splat2" "textures/b"'#10'"splatDelay" "0.3"'#10'"splatCount" "2"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_Timer"'#10'"name" "timer1"'#10 +
    '"origin" "450 450 16"'#10'"size" "8 8 8"'#10'"start_on" "1"'#10'"wait" "0.4"'#10'"random" "0.3"'#10 +
    '"delay" "0.2"'#10'"onName" "player1"'#10'"offName" "mover1"'#10'"target" "splat1"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_Timer"'#10'"name" "timer2"'#10 +
    '"origin" "450 400 16"'#10'"size" "8 8 8"'#10'"wait" "5"'#10'"random" "1"'#10'"delay" "3"'#10 +
    '"target" "timer1"'#10'}'#10;
  SScript = 'scriptEvent void activate( entity activator );'#10 +
    'scriptEvent void rotateOnce( vector angles );'#10 +
    'scriptEvent void time( float time );'#10 +
    'void main() {'#10 +
    '  sys.wait( 0.4 );'#10 +
    '  $plat1.activate( $player1 );'#10 +
    '  $riser1.activate( $player1 );'#10 +
    '  $mover1.time( 1.2 );'#10 +
    '  $mover1.rotateOnce( ''0 90 0'' );'#10 +
    '  sys.wait( 0.2 );'#10 +
    '  $plat2.activate( $player1 );'#10 +
    '  sys.wait( 1.2 );'#10 +
    // the timer stops only for mover1 and starts only for the player
    '  $timer1.activate( $player1 );'#10 +
    '  $timer1.activate( $mover1 );'#10 +
    '  sys.wait( 1 );'#10 +
    '  $timer1.activate( $player1 );'#10 +
    '}'#10;
  // two areas split by the plane x = 0 and a portal on it
  SProc = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "_area1" 0 }'#10 +
    'interAreaPortals { 2 1'#10 +
    '4 0 1 ( 0 -100 -200 ) ( 0 100 -200 ) ( 0 100 200 ) ( 0 -100 200 )'#10 +
    '}'#10 +
    'nodes { 1'#10 +
    '( 1 0 0 0 ) -2 -1'#10 +
    '}'#10;
  SSeparator = '{'#10'"classname" "func_vacuumSeparator"'#10'"name" "sep"'#10'"origin" "0 0 50"'#10'}'#10;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

function PlaceBits(const AOrigin: TIdVec3; const AAxis: TIdMat3): string;
var
  LRow: Integer;
begin
  Result := Bits(AOrigin.X) + Bits(AOrigin.Y) + Bits(AOrigin.Z);
  for LRow := 0 to 2 do
    Result := Result + Bits(AAxis.Rows[LRow].X) + Bits(AAxis.Rows[LRow].Y) + Bits(AAxis.Rows[LRow].Z);
end;

{ TTestD3GameSavePlatClasses }

class function TTestD3GameSavePlatClasses.CreateRig: TD3SavePlayerRig;
begin
  Result := TD3SavePlayerRig.Create(TD3MapRig.MapText(False) + SEntities, SScript);
end;

class function TTestD3GameSavePlatClasses.CreateSeparatorRig: TD3MapRig;
begin
  Result := TD3MapRig.Create(nil, True);
  Result.AddMap(SSeparatorMap, 'void main() {}'#10);
  Result.Scripts.Files.SetFile('maps/' + SSeparatorMap + '.proc', SProc);
  Result.Scripts.Files.SetFile('maps/' + SSeparatorMap + '.map', TD3MapRig.MapText(False) + SSeparator);
  Result.Runner.LoadMap('maps/' + SSeparatorMap);
end;

class function TTestD3GameSavePlatClasses.CreateClasses(const ARig: TD3MapRig): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  // the point where the player starts in the rig: an idEntity with nothing of its own
  LTable.RegisterClass('idPlainStart', nil, nil);
end;

class procedure TTestD3GameSavePlatClasses.SaveTo(const ARig: TD3MapRig; const AStream: TStream);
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

class procedure TTestD3GameSavePlatClasses.RestoreFrom(const ARig: TD3MapRig; const AStream: TStream);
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

class function TTestD3GameSavePlatClasses.Digest(const ARig: TD3MapRig): string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LPlat: TD3Plat;
begin
  Result := '';
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := ARig.Game.GetEntityByNumber(LNumber);
    if not Assigned(LEntity) then
      Continue;
    Result := Result + Format('%d %s', [LNumber, string(LEntity.GetName)]) +
      PlaceBits(LEntity.GetPhysics.GetOrigin, LEntity.GetPhysics.GetAxis);
    if LEntity is TD3TriggerTimer then
      Result := Result + Format(' on %d', [Ord(TD3TriggerTimer(LEntity).IsOn)]);
    if LEntity is TD3Plat then
    begin
      LPlat := TD3Plat(LEntity);
      Result := Result + Format(' state %d', [Ord(LPlat.MoverState)]);
      if Assigned(LPlat.Trigger) then
        Result := Result + Format(' trigger %d contents %d enabled %d', [LPlat.Trigger.Id, LPlat.Trigger.Contents,
          Ord(LPlat.Trigger.IsEnabled)]) + PlaceBits(LPlat.Trigger.Origin, LPlat.Trigger.Axis) +
          Bits(LPlat.Trigger.AbsBounds.Mins[2]) + Bits(LPlat.Trigger.AbsBounds.Maxs[2]);
    end;
    Result := Result + sLineBreak;
  end;
  // the draws of the timer and of the splat (its materials and angles) move the generator of the game
  Result := Result + 'random' + Bits(ARig.Game.RandomFloat);
end;

procedure TTestD3GameSavePlatClasses.DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame,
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
    LReference := CreateRig;
    LReference.Frames(ASaveFrame);
    LExpected.Add(Digest(LReference.Rig));
    for LFrame := 1 to AFramesAfter do
    begin
      LReference.Frames(1);
      LExpected.Add(Digest(LReference.Rig));
    end;
    LSaved := CreateRig;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved.Rig, LStream);
    FreeAndNil(LSaved);
    LRestored := CreateRig;
    RestoreFrom(LRestored.Rig, LStream);
    LRestored.Frame := ASaveFrame;
    // before any frame: the trigger of a bound plat is linked again by the first Think
    Assert.AreEqual(LExpected[0], Digest(LRestored.Rig), 'after the restore');
    for LFrame := 1 to AFramesAfter do
    begin
      LRestored.Frames(1);
      Assert.AreEqual(LExpected[LFrame], Digest(LRestored.Rig), Format('frame %d after the save', [LFrame]));
    end;
  finally
    LRestored.Free;
    LSaved.Free;
    LReference.Free;
    LStream.Free;
    LExpected.Free;
  end;
end;

procedure TTestD3GameSavePlatClasses.DovrebbeRiscrivereGliStessiByteDopoIlRestore(const ASaveFrame: Integer);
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
    LSaved := CreateRig;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved.Rig, LFirst);
    LRestored := CreateRig;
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

procedure TTestD3GameSavePlatClasses.DovrebbeAttraversareLaVitaDelleClassi;
var
  LRig: TD3SavePlayerRig;
  LFreePlat: TD3Plat;
  LBoundPlat: TD3Plat;
  LRiser: TD3Entity;
  LSplat: TD3FuncSplat;
  LTimer: TD3TriggerTimer;
  LRiserZ: Single;
begin
  LRig := CreateRig;
  try
    LFreePlat := LRig.Rig.Game.FindEntity('plat1') as TD3Plat;
    LBoundPlat := LRig.Rig.Game.FindEntity('plat2') as TD3Plat;
    LRiser := LRig.Rig.Game.FindEntity('riser1');
    LSplat := LRig.Rig.Game.FindEntity('splat1') as TD3FuncSplat;
    LTimer := LRig.Rig.Game.FindEntity('timer1') as TD3TriggerTimer;
    LRiserZ := LRiser.GetPhysics.GetOrigin.Z;
    LRig.Frames(35);
    Assert.AreEqual(2, LSplat.SplatCount, 'frame 35: one splat done, the next waits');
    Assert.AreEqual(255, LFreePlat.Trigger.Id, 'the trigger of the free plat');
    Assert.AreEqual(255, LBoundPlat.Trigger.Id, 'the trigger of the bound plat before it thinks');
    LRig.Frames(25);
    Assert.AreEqual(0, LBoundPlat.Trigger.Id, 'the trigger of the bound plat, linked again by Think');
    Assert.IsTrue(LFreePlat.MoverState = ms1To2, 'frame 60: plat1 goes up');
    Assert.IsTrue(LBoundPlat.MoverState = ms1To2, 'frame 60: plat2 goes up');
    Assert.IsTrue(LRiser.GetPhysics.GetOrigin.Z > LRiserZ, 'frame 60: the riser goes up');
    Assert.IsTrue(Abs(LBoundPlat.Trigger.Axis.Rows[0].Y) > 0.01, 'frame 60: the trigger turns with the mover');
    Assert.IsTrue(LTimer.IsOn, 'frame 60: the timer runs');
    LRig.Frames(70);
    Assert.IsFalse(LTimer.IsOn, 'frame 130: stopped by mover1');
    LRig.Frames(60);
    Assert.IsTrue(LTimer.IsOn, 'frame 190: started by the player');
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameSavePlatClasses.DovrebbeRileggereICampiDelTimer;
var
  LRig: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
  LTimer: TD3TriggerTimer;
begin
  LStream := TMemoryStream.Create;
  LRig := CreateRig;
  try
    LSave := TD3SaveGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil);
    TD3TriggerTimer.SaveClass(LRig.Rig.Game.FindEntity('timer1'), LSave);
    LSave := nil;
    LStream.Position := 0;
    LTimer := LRig.Rig.Game.FindEntity('timer2') as TD3TriggerTimer;
    LRestore := TD3RestoreGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil, nil);
    TD3TriggerTimer.RestoreClass(LTimer, LRestore);
    LRestore := nil;
    Assert.AreEqual<Int64>(LStream.Size, LStream.Position, 'every byte is read');
    Assert.AreEqual(Single(0.3), LTimer.Random, 'random');
    Assert.AreEqual(Single(0.4), LTimer.Wait, 'wait');
    Assert.IsTrue(LTimer.IsOn, 'on');
    Assert.AreEqual(Single(0.2), LTimer.Delay, 'delay');
    Assert.AreEqual(AnsiString('player1'), LTimer.OnName, 'onName');
    Assert.AreEqual(AnsiString('mover1'), LTimer.OffName, 'offName');
  finally
    LRig.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSavePlatClasses.DovrebbeTogliereIlTriggerSeIlSalvataggioNonLoHa;
var
  LRig: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
  LPlat: TD3Plat;
begin
  LStream := TMemoryStream.Create;
  LRig := CreateRig;
  try
    LSave := TD3SaveGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil);
    TD3Plat.SaveClass(LRig.Rig.Game.FindEntity('plat3'), LSave);
    LSave := nil;
    LStream.Position := 0;
    LPlat := LRig.Rig.Game.FindEntity('plat1') as TD3Plat;
    Assert.IsNotNull(LPlat.Trigger, 'the trigger of the spawn');
    LRestore := TD3RestoreGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil, nil);
    TD3Plat.RestoreClass(LPlat, LRestore);
    LRestore := nil;
    Assert.AreEqual<Int64>(LStream.Size, LStream.Position, 'every byte is read');
    Assert.IsNull(LPlat.Trigger, 'no trigger in the save');
  finally
    LRig.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSavePlatClasses.DovrebbeRimettereLoStatoDelPortaleDelSeparatore(const AActivated: Boolean);
var
  LSaved: TD3MapRig;
  LRestored: TD3MapRig;
  LStream: TMemoryStream;
  LSeparator: TD3Entity;
  LClosed: Integer;
  LExpected: Integer;
begin
  LClosed := D3_PS_BLOCK_AIR or D3_PS_BLOCK_LOCATION;
  LExpected := LClosed;
  if AActivated then
    LExpected := D3_PS_BLOCK_NONE;
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := CreateSeparatorRig;
    LSeparator := LSaved.Game.FindEntity('sep');
    if AActivated then
      LSeparator.ProcessEntityEvent(LSaved.Game.GetEvents.Activate, LSeparator);
    SaveTo(LSaved, LStream);
    LRestored := CreateSeparatorRig;
    LSeparator := LRestored.Game.FindEntity('sep');
    // the state of the other case before the restore
    if AActivated then
      Assert.AreEqual(LClosed, LRestored.RenderWorld.Portals.GetPortalState(1), 'closed by the spawn')
    else
      LSeparator.ProcessEntityEvent(LRestored.Game.GetEvents.Activate, LSeparator);
    RestoreFrom(LRestored, LStream);
    Assert.AreEqual(LExpected, LRestored.RenderWorld.Portals.GetPortalState(1), 'the state of the save');
    Assert.AreEqual(1, TD3VacuumSeparator(LRestored.Game.FindEntity('sep')).Portal, 'the portal');
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSavePlatClasses.DovrebbeSalvareUnSeparatoreSenzaMondoDiRendering;
var
  LRig: TD3MapRig;
  LStream: TMemoryStream;
begin
  LStream := TMemoryStream.Create;
  LRig := TD3MapRig.Create;
  try
    LRig.AddMap(SSeparatorMap, 'void main() {}'#10);
    LRig.Scripts.Files.SetFile('maps/' + SSeparatorMap + '.map', TD3MapRig.MapText(False) + SSeparator);
    LRig.Runner.LoadMap('maps/' + SSeparatorMap);
    SaveTo(LRig, LStream);
    RestoreFrom(LRig, LStream);
    Assert.AreEqual(0, TD3VacuumSeparator(LRig.Game.FindEntity('sep')).Portal, 'no portal');
  finally
    LRig.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSavePlatClasses);

end.
