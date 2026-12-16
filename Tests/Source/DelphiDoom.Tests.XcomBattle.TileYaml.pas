{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the tile of a       }
{  saved battle written to and read from the YAML of the save                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.TileYaml;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.Yaml.Types,
  DelphiDoom.Yaml.Intf, DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.Model,
  DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  TTestXcomTileYaml = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    function Ready: Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereLaTegolaDalloYaml;
    [Test]
    procedure DovrebbeScrivereLaTegolaNelloYaml;
    [Test]
    procedure DovrebbeLasciareIlPredefinitoSeMancanoICampi;
  end;

implementation

function TTestXcomTileYaml.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomTileYaml.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
end;

procedure TTestXcomTileYaml.TearDown;
begin
  FreeAndNil(FScene);
end;

procedure TTestXcomTileYaml.DovrebbeLeggereLaTegolaDalloYaml;
var
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  LTile := TXcomTile.Create(TXcomPosition.Make(3, 4, 0), FScene.Battle.Context);
  try
    LTile.Load(TYamlFactory.CreateParser.Load(YamlStringToText('{position: [3, 4, 0], mapDataID: [1, 2, 3, 4], ' +
      'mapDataSetID: [5, 6, 7, 8], fire: 2, smoke: 3, discovered: [true, false, true], openDoorWest: true, ' +
      'openDoorNorth: true}')));
    Assert.AreEqual(2, LTile.Fire);
    Assert.AreEqual(3, LTile.Smoke);
    Assert.IsTrue(LTile.IsDiscovered(0));
    Assert.IsFalse(LTile.IsDiscovered(1));
    Assert.IsTrue(LTile.IsDiscovered(2));
    Assert.AreEqual(7, LTile.CurrentFrame[1], 'the west door is open');
    Assert.AreEqual(7, LTile.CurrentFrame[2], 'the north door is open');
  finally
    LTile.Free;
  end;
end;

procedure TTestXcomTileYaml.DovrebbeScrivereLaTegolaNelloYaml;
var
  LTile: TXcomTile;
  LNode: IYamlNode;
begin
  if not Ready then
    Exit;
  LTile := TXcomTile.Create(TXcomPosition.Make(3, 4, 0), FScene.Battle.Context);
  try
    LTile.Load(TYamlFactory.CreateParser.Load(YamlStringToText('{mapDataID: [1, 2, 3, 4], mapDataSetID: [5, 6, 7, 8], ' +
      'fire: 2, smoke: 3, discovered: [true, false, true]}')));
    LNode := LTile.Save;
    Assert.AreEqual(2, LNode.Find('fire').AsInteger);
    Assert.AreEqual(3, LNode.Find('smoke').AsInteger);
    Assert.IsTrue(LNode.Find('discovered').IsDefined);
    Assert.AreEqual(4, LNode.Find('mapDataID').Size);
    Assert.IsFalse(LNode.Find('openDoorWest').IsDefined);
  finally
    LTile.Free;
  end;
end;

procedure TTestXcomTileYaml.DovrebbeLasciareIlPredefinitoSeMancanoICampi;
var
  LTile: TXcomTile;
begin
  if not Ready then
    Exit;
  LTile := TXcomTile.Create(TXcomPosition.Make(1, 1, 0), FScene.Battle.Context);
  try
    LTile.Load(TYamlFactory.CreateParser.Load(YamlStringToText('{position: [1, 1, 0]}')));
    Assert.AreEqual(0, LTile.Fire);
    Assert.AreEqual(0, LTile.Smoke);
    Assert.IsFalse(LTile.IsDiscovered(0));
    Assert.IsFalse(LTile.Save.Find('smoke').IsDefined, 'a tile with nothing on it writes only the parts');
  finally
    LTile.Free;
  end;
end;

end.
