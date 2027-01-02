{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the entities born after the  }
{  map in a save game: the items given to the player                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveBornAfter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  /// <summary>
  ///   An item given to the player (idPlayer::GiveItem: spawned with the player as owner, who touches it at once) is
  ///   born after the map: the save holds its spawn arguments, the restore spawns it again at its number and spawn
  ///   id, then reads its state. Before, the save was refused ("born after the map and the player").
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveBornAfter = class
  strict private
    FRig: TD3SavePlayerRig;
    function SpawnNamed(const AClassName, AName: AnsiString; const AKey: AnsiString = '';
      const AValue: AnsiString = ''): TD3Entity;
    class function CreateRig: TD3SavePlayerRig; static;
    class procedure SaveRig(const ARig: TD3SavePlayerRig; const AStream: TStream); static;
    class procedure RestoreRig(const ARig: TD3SavePlayerRig; const AStream: TStream); static;
    class function Digest(const ARig: TD3SavePlayerRig): string; static;
    procedure Give(const AName: AnsiString; const ACarry: Boolean);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   Two items given and picked up: one carried (it stays, hidden, in the table), one that goes 5 s later. A save
    ///   with both alive is restored, goes on as the run that was not saved (the second item goes at the same frame)
    ///   and a second save has the same bytes
    /// </summary>
    [Test]
    procedure GliOggettiDatiDovrebberoPassareDalSalvataggioComeLaCorsaIntera;
    /// <summary>
    ///   An item born after the map whose number the save has, where the map populated again has an entity that was
    ///   gone at the save (a trigger that removed itself): the entity of the map goes, the item takes its number
    /// </summary>
    [Test]
    procedure UnOggettoAlPostoDiUnEntitaTolta;
    /// <summary>
    ///   The lantern and the point to look at that the script of a scientist spawns (<c>sys.spawn</c>), bound to an
    ///   actor and changed after the spawn: the restore spawns them again and gives them what the script changed
    /// </summary>
    [Test]
    procedure LaLuceEIlBersaglioDiUnoScriptDovrebberoRinascere;
    /// <summary>
    ///   The static, the beam and the mover that a script spawns (hell1, hellhole): the mover saved while it moves and
    ///   the static bound to it go on as the run that was not saved, a second save has the same bytes
    /// </summary>
    [Test]
    procedure LaStaticaIlRaggioEIlMoverDiUnoScriptDovrebberoRinascere;
    /// <summary>
    ///   The targets of the player and the teleporter of the map, and the level trigger that one of them left to the
    ///   player, pass through a save
    /// </summary>
    [Test]
    procedure IBersagliDelGiocatoreEIlTeletrasportoDovrebberoPassareDalSalvataggio;
    /// <summary>
    ///   The effect of <c>startFx</c> (the smoke of a door, the sparks of a wreck), bound to a mover that moves: saved
    ///   while it plays, it goes on with the mover and goes at the same frame as in the run that was not saved
    /// </summary>
    [Test]
    procedure LEffettoDiStartFxDovrebbeRinascereEFinireAlloStessoFotogramma;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Mover, DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.Light, DelphiDoom.D3Game.EntityFx, DelphiDoom.D3Game.Entity.FxEvents,
  DelphiDoom.D3Game.SaveClassTable, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.WorldSaveClasses,
  DelphiDoom.D3Game.GameSaveGame;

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
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "0"'#10'}'#10 +
    // an entity of the map that the test takes away, as a trigger that removed itself
    '{'#10'"classname" "target_remove"'#10'"name" "remover"'#10'}'#10;
  SPlayerTargets = '{'#10'"classname" "target_removeweapons"'#10'"name" "remove1"'#10'}'#10 +
    '{'#10'"classname" "target_enablestamina"'#10'"name" "stamina1"'#10'}'#10 +
    '{'#10'"classname" "target_leveltrigger"'#10'"name" "level1"'#10'"levelName" "hell1"'#10 +
    '"triggerName" "relay"'#10'}'#10 +
    '{'#10'"classname" "func_teleporter"'#10'"name" "tele1"'#10'"origin" "0 -200 16"'#10'"fx" "rig_model"'#10 +
    '"triggered" "1"'#10'"fxActionDelay" "0.5"'#10'}'#10;
  SScript = 'void main() { }'#10;
  FRAMES_TO_SETTLE = 10;
  // the item that is not carried goes 5 s after the pickup (16 ms a frame)
  FRAMES_SIX_SECONDS = 380;
  // longer than the move of the mover (1 s) and than the delay of the teleporter (0.5 s)
  FRAMES_OF_THE_MOVE = 80;

class function TTestD3GameSaveBornAfter.CreateRig: TD3SavePlayerRig;
begin
  Result := TD3SavePlayerRig.Create(SRoom, SScript);
end;

procedure TTestD3GameSaveBornAfter.Setup;
begin
  FRig := CreateRig;
  FRig.Rig.Frames(FRAMES_TO_SETTLE);
end;

procedure TTestD3GameSaveBornAfter.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameSaveBornAfter.Give(const AName: AnsiString; const ACarry: Boolean);
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  // idPlayer::GiveItem( itemname ): the player as owner
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'item_pickup');
    LArgs.SetValue('owner', FRig.Rig.Game.GetLocalPlayer.GetName);
    LArgs.SetValue('inv_name', AName);
    if ACarry then
      LArgs.SetValue('inv_carry', '1')
    else
      LArgs.SetValue('inv_health', '1');
    Assert.IsTrue(FRig.Rig.Game.SpawnEntityDef(LArgs, LEntity), string(AName));
    Assert.IsTrue(LEntity is TD3Item, string(AName));
  finally
    LArgs.Free;
  end;
end;

class procedure TTestD3GameSaveBornAfter.SaveRig(const ARig: TD3SavePlayerRig; const AStream: TStream);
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

class procedure TTestD3GameSaveBornAfter.RestoreRig(const ARig: TD3SavePlayerRig; const AStream: TStream);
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

class function TTestD3GameSaveBornAfter.Digest(const ARig: TD3SavePlayerRig): string;
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LPlayer: TD3Player;
begin
  Result := Format('time %d seed %d', [ARig.Rig.Game.Time, ARig.Rig.Game.GetSaveState.RandomSeed]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := ARig.Rig.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    Result := Result + Format(' | %d %d %s %s %d %d %d %g %g %g', [LNumber, ARig.Rig.Game.SpawnIds[LNumber],
      string(LEntity.GetClassname), string(LEntity.GetName), LEntity.ThinkFlags, Ord(LEntity.IsHidden),
      LEntity.GetPhysics.GetContents, LOrigin.X, LOrigin.Y, LOrigin.Z]);
  end;
  LPlayer := ARig.Rig.Game.GetLocalPlayer as TD3Player;
  Result := Result + Format(' | health %d items %s', [LPlayer.Health, LPlayer.ItemsText]);
end;

procedure TTestD3GameSaveBornAfter.GliOggettiDatiDovrebberoPassareDalSalvataggioComeLaCorsaIntera;
var
  LRestored: TD3SavePlayerRig;
  LFirst, LSecond: TMemoryStream;
  LFrame: Integer;
begin
  Give('flashlight', True);
  Give('medkit', False);
  FRig.Rig.Frames(3);
  Assert.IsTrue((FRig.Rig.Game.GetLocalPlayer as TD3Player).FindInventoryItem('flashlight'), 'picked up');
  LRestored := CreateRig;
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  try
    SaveRig(FRig, LFirst);
    RestoreRig(LRestored, LFirst);
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the restore');
    SaveRig(LRestored, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of a second save');
    for LFrame := 1 to FRAMES_SIX_SECONDS do
    begin
      FRig.Rig.Frames(1);
      LRestored.Rig.Frames(1);
      if LFrame mod 20 = 0 then
        Assert.AreEqual(Digest(FRig), Digest(LRestored), Format('frame %d after the restore', [LFrame]));
    end;
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'at the end');
  finally
    LSecond.Free;
    LFirst.Free;
    LRestored.Free;
  end;
end;

procedure TTestD3GameSaveBornAfter.UnOggettoAlPostoDiUnEntitaTolta;
var
  LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LRemover: TD3Entity;
  LNumber: Integer;
begin
  LRemover := FRig.Rig.Game.FindEntity('remover');
  Assert.IsNotNull(LRemover);
  LNumber := LRemover.EntityNumber;
  FRig.Rig.Game.RemoveEntity(LNumber);
  Give('flashlight', True);
  Assert.IsTrue(FRig.Rig.Game.Entities[LNumber] is TD3Item, 'the item takes the first free number');
  FRig.Rig.Frames(3);
  LRestored := CreateRig;
  LStream := TMemoryStream.Create;
  try
    SaveRig(FRig, LStream);
    Assert.IsNotNull(LRestored.Rig.Game.FindEntity('remover'), 'the map populated again has it');
    RestoreRig(LRestored, LStream);
    Assert.IsNull(LRestored.Rig.Game.FindEntity('remover'), 'gone, as in the save');
    Assert.IsTrue(LRestored.Rig.Game.Entities[LNumber] is TD3Item, 'the item at its number');
    Assert.AreEqual(Digest(FRig), Digest(LRestored));
  finally
    LStream.Free;
    LRestored.Free;
  end;
end;

function TTestD3GameSaveBornAfter.SpawnNamed(const AClassName, AName, AKey, AValue: AnsiString): TD3Entity;
var
  LArgs: TIdDict;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AClassName);
    LArgs.SetValue('name', AName);
    if AKey <> '' then
      LArgs.SetValue(AKey, AValue);
    Assert.IsTrue(FRig.Rig.Game.SpawnEntityDef(LArgs, Result), string(AClassName));
  finally
    LArgs.Free;
  end;
end;

procedure TTestD3GameSaveBornAfter.LaStaticaIlRaggioEIlMoverDiUnoScriptDovrebberoRinascere;
var
  LRestored: TD3SavePlayerRig;
  LFirst, LSecond: TMemoryStream;
  LMover: TD3Mover;
  LRock: TD3Entity;
  LFrame: Integer;
begin
  LMover := SpawnNamed('func_mover', 'carrier') as TD3Mover;
  LMover.SetOrigin(TIdVec3.Create(-100, 0, 64));
  LRock := SpawnNamed('func_static', 'rock', 'size', '8 8 8');
  LRock.SetOrigin(TIdVec3.Create(-100, 0, 80));
  LRock.Bind(LMover, True);
  LRock.SetColor(0.25, 0.5, 0.75);
  SpawnNamed('func_beam', 'beam_end').SetOrigin(TIdVec3.Create(0, 100, 64));
  SpawnNamed('func_beam', 'ray', 'target', 'beam_end').SetOrigin(TIdVec3.Create(0, 0, 64));
  LMover.MoveToPos(TIdVec3.Create(-100, 200, 64));
  FRig.Rig.Frames(3);
  LRestored := CreateRig;
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  try
    SaveRig(FRig, LFirst);
    RestoreRig(LRestored, LFirst);
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the restore');
    SaveRig(LRestored, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of a second save');
    for LFrame := 1 to FRAMES_OF_THE_MOVE do
    begin
      FRig.Rig.Frames(1);
      LRestored.Rig.Frames(1);
      Assert.AreEqual(Digest(FRig), Digest(LRestored), Format('frame %d after the restore', [LFrame]));
    end;
    Assert.AreEqual(Single(200), LRestored.Rig.Game.FindEntity('rock').GetPhysics.GetOrigin.Y, 'carried to the end');
  finally
    LSecond.Free;
    LFirst.Free;
    LRestored.Free;
  end;
end;

procedure TTestD3GameSaveBornAfter.LEffettoDiStartFxDovrebbeRinascereEFinireAlloStessoFotogramma;
var
  LRestored: TD3SavePlayerRig;
  LFirst, LSecond: TMemoryStream;
  LMover: TD3Mover;
  LFx: TD3EntityFx;
  LName: AnsiString;
  LFrame: Integer;
begin
  LMover := SpawnNamed('func_mover', 'carrier') as TD3Mover;
  LMover.SetOrigin(TIdVec3.Create(-100, 0, 64));
  LMover.MoveToPos(TIdVec3.Create(-100, 200, 64));
  LFx := TD3EntityFxEvents.StartFx(FRig.Rig.Game, 'rig_model', LMover.GetPhysics.GetOrigin,
    LMover.GetPhysics.GetAxis, LMover, True);
  Assert.IsNotNull(LFx, 'the effect');
  LName := LFx.GetName;
  FRig.Rig.Frames(3);
  LRestored := CreateRig;
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  try
    SaveRig(FRig, LFirst);
    RestoreRig(LRestored, LFirst);
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the restore');
    Assert.AreEqual(LFx.Started, (LRestored.Rig.Game.FindEntity(LName) as TD3EntityFx).Started, 'when it started');
    SaveRig(LRestored, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of a second save');
    for LFrame := 1 to FRAMES_OF_THE_MOVE do
    begin
      FRig.Rig.Frames(1);
      LRestored.Rig.Frames(1);
      Assert.AreEqual(Digest(FRig), Digest(LRestored), Format('frame %d after the restore', [LFrame]));
    end;
    Assert.IsNull(LRestored.Rig.Game.FindEntity(LName), 'gone at its end');
  finally
    LSecond.Free;
    LFirst.Free;
    LRestored.Free;
  end;
end;

procedure TTestD3GameSaveBornAfter.IBersagliDelGiocatoreEIlTeletrasportoDovrebberoPassareDalSalvataggio;
var
  LRestored: TD3SavePlayerRig;
  LFirst, LSecond: TMemoryStream;
  LPlayer: TD3Entity;
  LNames: TArray<AnsiString>;
begin
  FreeAndNil(FRig);
  FRig := TD3SavePlayerRig.Create(SRoom + SPlayerTargets, SScript);
  FRig.Rig.Frames(FRAMES_TO_SETTLE);
  LPlayer := FRig.Rig.Game.GetLocalPlayer;
  FRig.Rig.Game.FindEntity('level1').ProcessEntityEvent(FRig.Rig.Game.GetEvents.Activate, LPlayer);
  FRig.Rig.Game.FindEntity('tele1').ProcessEntityEvent(FRig.Rig.Game.GetEvents.Activate, LPlayer);
  FRig.Rig.Frames(3);
  LRestored := TD3SavePlayerRig.Create(SRoom + SPlayerTargets, SScript);
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  try
    SaveRig(FRig, LFirst);
    RestoreRig(LRestored, LFirst);
    LNames := (LRestored.Rig.Game.GetLocalPlayer as TD3Player).LevelTriggers.TriggersOf('hell1');
    Assert.AreEqual(1, Integer(Length(LNames)), 'the level trigger');
    Assert.AreEqual(AnsiString('relay'), LNames[0]);
    SaveRig(LRestored, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'the size of a second save');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of a second save');
    FRig.Rig.Frames(FRAMES_OF_THE_MOVE);
    LRestored.Rig.Frames(FRAMES_OF_THE_MOVE);
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the teleport');
    Assert.AreEqual(Single(-200), LRestored.Rig.Game.GetLocalPlayer.GetPhysics.GetOrigin.Y, 'the pending action');
  finally
    LSecond.Free;
    LFirst.Free;
    LRestored.Free;
  end;
end;

procedure TTestD3GameSaveBornAfter.LaLuceEIlBersaglioDiUnoScriptDovrebberoRinascere;
var
  LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LLook: TD3Entity;
  LLantern: TD3Light;
begin
  LLook := SpawnNamed('target_null', 'look');
  LLook.Bind(FRig.Rig.Game.GetLocalPlayer, True);
  LLook.SetOrigin(TIdVec3.Create(120, 0, 72));
  LLantern := SpawnNamed('light', 'lantern') as TD3Light;
  LLantern.SetShader('lights/lanternglow');
  LLantern.SetRadius(192);
  LLantern.Bind(FRig.Rig.Game.GetLocalPlayer, True);
  FRig.Rig.Frames(3);
  LRestored := CreateRig;
  LStream := TMemoryStream.Create;
  try
    SaveRig(FRig, LStream);
    RestoreRig(LRestored, LStream);
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after the restore');
    LLook := LRestored.Rig.Game.FindEntity('look');
    Assert.IsNotNull(LLook, 'the point');
    Assert.IsTrue(LLook.IsBoundTo(LRestored.Rig.Game.GetLocalPlayer), 'bound as before');
    LLantern := LRestored.Rig.Game.FindEntity('lantern') as TD3Light;
    Assert.IsNotNull(LLantern, 'the lantern');
    Assert.AreEqual('lights/lanternglow', string(LLantern.RenderLight.Shader));
    Assert.AreEqual(Single(192), LLantern.RenderLight.Radius.X);
    FRig.Rig.Frames(FRAMES_TO_SETTLE);
    LRestored.Rig.Frames(FRAMES_TO_SETTLE);
    Assert.AreEqual(Digest(FRig), Digest(LRestored), 'after some frames');
  finally
    LStream.Free;
    LRestored.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveBornAfter);

end.
