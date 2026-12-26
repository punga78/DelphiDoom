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
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.SavePlayerRig;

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
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Player,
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
  SScript = 'void main() { }'#10;
  FRAMES_TO_SETTLE = 10;
  // the item that is not carried goes 5 s after the pickup (16 ms a frame)
  FRAMES_SIX_SECONDS = 380;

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

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveBornAfter);

end.
