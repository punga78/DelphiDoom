{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idMoveableItem and           }
{  idMoveablePDAItem on a game that loads synthetic maps                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MoveableItem;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Item.Moveable, DelphiDoom.D3Game.Player, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMoveableItem = class
  strict private
    FRig: TD3MapRig;
    function BoxModelFile(const AName: AnsiString): AnsiString;
    procedure Load(const AEntities: AnsiString);
    function Item: TD3MoveableItem;
    function Player: TD3Player;
    class function ItemText(const AClass, AKeys: AnsiString): AnsiString; static;
    class function PlayerText: AnsiString; static;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The item falls to the floor and rests there; it has a trigger of its own</summary>
    [Test]
    procedure DovrebbeCadereSulPavimentoConUnTrigger;
    /// <summary>The trigger follows the body</summary>
    [Test]
    procedure DovrebbeFarSeguireIlTriggerAlCorpo;
    /// <summary>A model with no collision model: no body, a warning, the map loads</summary>
    [Test]
    procedure NonDovrebbeAvereUnCorpoSenzaModelloDiCollisione;
    /// <summary>Picking it up takes the contents of the trigger away</summary>
    [Test]
    procedure DovrebbeTogliereIContenutiDelTriggerQuandoERaccolto;
    /// <summary>The PDA gives the PDA and the clearance and is taken</summary>
    [Test]
    procedure DovrebbeDareIlPdaAlGiocatore;
    /// <summary>The PDA spawns with no warning of a missing class</summary>
    [Test]
    procedure DovrebbeNascereSenzaAvvisoDiClasseMancante;
    /// <summary>
    ///   smoke_trail: one emission a think where the body is, also at rest; when the particle ends the item stops
    ///   thinking of it
    /// </summary>
    [Test]
    procedure DovrebbeLasciareIlFumoFinoAllaFineDellaParticella;
    /// <summary>No smoke_trail, no emission</summary>
    [Test]
    procedure SenzaLaChiaveNonDovrebbeFareFumo;
    /// <summary>gib: one puff of smoke_gib and the item goes away</summary>
    [Test]
    procedure GibDovrebbeFareLoSbuffoESparire;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Collision.Types, DelphiDoom.Collision.Model, DelphiDoom.Collision.Builder,
  DelphiDoom.Collision.Factory, DelphiDoom.Collision.CmFile.Writer, DelphiDoom.MapFile.Intf, DelphiDoom.MapFile.Map,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types,
  DelphiDoom.MapFile.Factory, DelphiDoom.D3Game.Item.MoveablePda, DelphiDoom.D3Game.Entity;

const
  SMapName = 'mi';
  SNoScript = 'void main() {}'#10;
  SModel: AnsiString = 'models/box.lwo';
  SModelFile: AnsiString = 'models/box.cm';
  HIGH_ORIGIN = '0 200 40';
  FAR_ORIGIN = '0 -300 40';
  FRAMES_TO_DROP = 600;
  // half side of the box (8) plus the clip epsilon
  REST_HEIGHT = 8.25;

class function TTestD3GameMoveableItem.ItemText(const AClass, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClass + '"'#10'"name" "mi1"'#10'"model" "' + SModel + '"'#10'"origin" "' +
    HIGH_ORIGIN + '"'#10 + AKeys + '}'#10;
end;

class function TTestD3GameMoveableItem.PlayerText: AnsiString;
begin
  Result := '{'#10'"classname" "player_doommarine"'#10'"name" "p1"'#10'"size" "32 32 64"'#10'"origin" "' + FAR_ORIGIN +
    '"'#10'"health" "50"'#10'}'#10;
end;

// a .cm with the box of side 16 around the origin, written by the collision library
function TTestD3GameMoveableItem.BoxModelFile(const AName: AnsiString): AnsiString;
const
  SPlanes: array[0..5] of AnsiString = ('1 0 0 -8', '-1 0 0 -8', '0 1 0 -8', '0 -1 0 -8', '0 0 1 -8', '0 0 -1 -8');
var
  LReader: IMapFileReader;
  LMap: TMapFile;
  LBuilder: TCollisionModelBuilder;
  LModel: TCollisionModel;
  LText: AnsiString;
  LIndex: Integer;
begin
  LText := 'Version 2'#10'{'#10'"classname" "func_static"'#10'"name" "' + AName + '"'#10'{'#10'brushDef3'#10'{'#10;
  for LIndex := Low(SPlanes) to High(SPlanes) do
    LText := LText + '( ' + SPlanes[LIndex] + ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  LText := LText + '}'#10'}'#10'}'#10;

  LReader := TMapFileFactory.CreateReader(FRig.Scripts.Files, FRig.Scripts.Log);
  LMap := LReader.ParseText(LText, 'box');
  try
    LBuilder := TCollisionFactory.CreateBuilder(nil);
    try
      LModel := LBuilder.BuildFromEntity(LMap.GetEntity(0), FRig.Catalog, 0);
      try
        Result := AnsiString(TCollisionFileWriter.ToText([LModel], 0));
      finally
        LModel.Free;
      end;
    finally
      LBuilder.Free;
    end;
  finally
    LMap.Free;
  end;
end;

procedure TTestD3GameMoveableItem.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameMoveableItem.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameMoveableItem.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile(SModelFile, BoxModelFile(SModel));
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GameMoveableItem.Item: TD3MoveableItem;
begin
  Assert.IsTrue(FRig.Game.FindEntity('mi1') is TD3MoveableItem, 'mi1');
  Result := TD3MoveableItem(FRig.Game.FindEntity('mi1'));
end;

function TTestD3GameMoveableItem.Player: TD3Player;
begin
  Assert.IsTrue(FRig.Game.FindEntity('p1') is TD3Player, 'p1');
  Result := TD3Player(FRig.Game.FindEntity('p1'));
end;

procedure TTestD3GameMoveableItem.DovrebbeCadereSulPavimentoConUnTrigger;
begin
  Load(ItemText('item_moveable', '"density" "0.5"'#10));
  FRig.Frames(FRAMES_TO_DROP);
  Assert.IsNotNull(Item.Body, FRig.Scripts.Warnings);
  Assert.IsNotNull(Item.Trigger);
  Assert.AreEqual(CONTENTS_TRIGGER, Item.Trigger.Contents);
  Assert.AreEqual(CONTENTS_RENDERMODEL, Item.GetPhysics.GetContents);
  Assert.AreEqual(REST_HEIGHT, Double(Item.GetPhysics.GetOrigin.Z), 0.3);
end;

procedure TTestD3GameMoveableItem.DovrebbeFarSeguireIlTriggerAlCorpo;
begin
  Load(ItemText('item_moveable', '"density" "0.5"'#10));
  FRig.Frames(FRAMES_TO_DROP);
  Assert.AreEqual(Double(Item.GetPhysics.GetOrigin.Z), Double(Item.Trigger.Origin.Z), 0.5);
end;

procedure TTestD3GameMoveableItem.NonDovrebbeAvereUnCorpoSenzaModelloDiCollisione;
begin
  Load('{'#10'"classname" "item_moveable"'#10'"name" "mi1"'#10'"model" "models/none.lwo"'#10'"origin" "' + HIGH_ORIGIN +
    '"'#10'}'#10);
  Assert.IsNull(Item.Body);
  Assert.AreEqual(40.0, Double(Item.GetPhysics.GetOrigin.Z), 0.01);
end;

procedure TTestD3GameMoveableItem.DovrebbeTogliereIContenutiDelTriggerQuandoERaccolto;
begin
  Load(ItemText('item_moveable', '"inv_health" "25"'#10) + PlayerText);
  Item.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Player);
  Assert.AreEqual(75, Player.Health);
  Assert.IsTrue(Item.IsHidden);
  Assert.AreEqual(0, Item.Trigger.Contents);
end;

procedure TTestD3GameMoveableItem.DovrebbeDareIlPdaAlGiocatore;
begin
  Load(ItemText('item_moveable_pda', '"pda_name" "mypda"'#10'"inv_name" "clearance"'#10) + PlayerText);
  Item.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Player);
  Assert.IsTrue(Item.IsHidden);
  Assert.AreEqual(1, Player.Journal.Pdas.Count);
  Assert.AreEqual('mypda', string(Player.Journal.Pdas[0]));
  Assert.AreEqual('clearance', string(Player.Journal.PdaSecurity[0]));
end;

procedure TTestD3GameMoveableItem.DovrebbeNascereSenzaAvvisoDiClasseMancante;
begin
  Load(ItemText('item_moveable_pda', ''));
  Assert.IsTrue(FRig.Game.FindEntity('mi1') is TD3MoveablePdaItem);
  Assert.AreEqual(0, Pos('not found', FRig.Scripts.Warnings));
end;

procedure TTestD3GameMoveableItem.DovrebbeLasciareIlFumoFinoAllaFineDellaParticella;
var
  LEmissions: Integer;
begin
  FRig.Smoke.Alive := True;
  Load(ItemText('item_moveable', '"density" "0.5"'#10'"smoke_trail" "gibwound.prt"'#10));
  Assert.AreEqual('gibwound.prt;', string(FRig.Smoke.Names));
  FRig.Frames(FRAMES_TO_DROP);
  Assert.AreEqual(0, Item.ThinkFlags and D3_TH_PHYSICS, 'the body is at rest');
  LEmissions := FRig.Smoke.Emissions;
  FRig.Frames(10);
  Assert.AreEqual(LEmissions + 10, FRig.Smoke.Emissions, 'one a think');
  Assert.AreEqual(Double(Item.GetPhysics.GetOrigin.Z), Double(FRig.Smoke.Origin.Z), 0.001);
  FRig.Smoke.Alive := False;
  FRig.Frames(10);
  Assert.AreEqual(LEmissions + 11, FRig.Smoke.Emissions, 'the one that says the end');
  Assert.AreEqual(0, Item.SmokeTime);
  Assert.AreEqual(0, Item.ThinkFlags and D3_TH_UPDATEPARTICLES);
end;

procedure TTestD3GameMoveableItem.SenzaLaChiaveNonDovrebbeFareFumo;
begin
  FRig.Smoke.Alive := True;
  Load(ItemText('item_moveable', ''));
  FRig.Frames(10);
  Assert.AreEqual(0, FRig.Smoke.Emissions);
end;

procedure TTestD3GameMoveableItem.GibDovrebbeFareLoSbuffoESparire;
var
  LGib: TDoomScriptEventDef;
begin
  Load(ItemText('item_moveable', '"smoke_gib" "gibpuff.prt"'#10));
  LGib := FRig.Scripts.Machine.Events.FindEvent('gib');
  Assert.IsNotNull(LGib);
  Item.ProcessEntityEvent(LGib, nil);
  Assert.AreEqual('gibpuff.prt;', string(FRig.Smoke.Names));
  Assert.AreEqual(1, FRig.Smoke.Emissions);
  FRig.Frames(2);
  Assert.IsNull(FRig.Game.FindEntity('mi1'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMoveableItem);

end.
