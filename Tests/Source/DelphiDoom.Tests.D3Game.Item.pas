{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idItem on a game that loads  }
{  synthetic maps                                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Item;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Player, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameItem = class
  strict private
    FRig: TD3MapRig;
    class function ItemText(const AOrigin, AKeys: AnsiString): AnsiString; static;
    class function PlayerText(const AHealth, AOrigin: AnsiString; const AKeys: AnsiString = ''): AnsiString; static;
    procedure Load(const AEntities: AnsiString);
    function Item: TD3Item;
    function Player: TD3Player;
    procedure Activate;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A touch gives the health, hides the item and clears its contents</summary>
    [Test]
    procedure DovrebbeDareSaluteAlGiocatoreCheLoTocca;
    /// <summary>A player at full health leaves the item</summary>
    [Test]
    procedure NonDovrebbeEsserePresoDaChiHaLaSaluteAlMassimo;
    /// <summary>A player with no <c>max_</c> key takes no ammunition: the item stays</summary>
    [Test]
    procedure NonDovrebbeDareMunizioniSenzaLimite;
    /// <summary>An item gives a weapon and its ammunition to the inventory</summary>
    [Test]
    procedure DovrebbeDareArmaEMunizioni;
    /// <summary>A picked up item with no respawn goes away after five seconds</summary>
    [Test]
    procedure DovrebbeSparireDopoCinqueSecondi;
    /// <summary>A carried item goes to the inventory and is not removed</summary>
    [Test]
    procedure DovrebbeMettereInInventarioUnOggettoDaPortare;
    /// <summary><c>respawn</c> brings the item back where it was</summary>
    [Test]
    procedure DovrebbeRicomparireDopoRespawn;
    /// <summary><c>start_off</c></summary>
    [Test]
    procedure DovrebbeNascereSpentoConStartOff;
    /// <summary><c>triggerFirst</c>: the first trigger only arms</summary>
    [Test]
    procedure DovrebbeRichiedereUnPrimoInnescoConTriggerFirst;
    /// <summary>An activator that is not a player takes nothing</summary>
    [Test]
    procedure NonDovrebbeEsserePresoDaUnAttivatoreNonGiocatore;
    /// <summary>A picked up item activates its targets</summary>
    [Test]
    procedure DovrebbeAttivareIBersagli;
    /// <summary>The <c>owner</c> key gives the item at the spawn</summary>
    [Test]
    procedure DovrebbeDarsiAlProprietario;
    /// <summary>An owner that does not exist is an error</summary>
    [Test]
    procedure DovrebbeDareErroreSeIlProprietarioNonEsiste;
    /// <summary>The bob above the point of the spawn</summary>
    [Test]
    procedure DovrebbeOndeggiareSeGira;
    /// <summary><c>dropToFloor</c> onto the floor of the world</summary>
    [Test]
    procedure DovrebbeCadereSulPavimento;
    /// <summary>With no floor within 64 units the item goes down 64 units</summary>
    [Test]
    procedure DovrebbeScendereDiSessantaquattroSenzaPavimento;
    /// <summary><c>triggersize</c> replaces the shape</summary>
    [Test]
    procedure DovrebbeUsareTriggerSize;
    /// <summary>Only the keys with the lower case prefix are attributes</summary>
    [Test]
    procedure DovrebbeLeggereGliAttributiConPrefissoMinuscolo;
    /// <summary>Armor, stamina and health have their limits</summary>
    [Test]
    procedure DovrebbeLimitareCorazzaEStamina;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Scanner.IdDict, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Entity;

const
  SMapName = 'i';
  SNoScript = 'void main() {}'#10;
  ITEM_ORIGIN = '0 -300 1';
  FAR_ORIGIN = '0 300 1';
  HEALTH_KEYS = '"size" "16 16 16"'#10'"inv_health" "25"'#10;
  POSITION_TOLERANCE = 0.01;
  FRAMES_OF_SIX_SECONDS = 380;
  FRAMES_OF_A_SECOND_AND_A_HALF = 95;

class function TTestD3GameItem.ItemText(const AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "item_pickup"'#10'"name" "item1"'#10'"origin" "' + AOrigin + '"'#10 + AKeys + '}'#10;
end;

class function TTestD3GameItem.PlayerText(const AHealth, AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "player_doommarine"'#10'"name" "p1"'#10'"size" "32 32 64"'#10'"origin" "' + AOrigin
    + '"'#10'"health" "' + AHealth + '"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GameItem.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameItem.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameItem.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GameItem.Item: TD3Item;
begin
  Assert.IsTrue(FRig.Game.FindEntity('item1') is TD3Item, 'item1');
  Result := TD3Item(FRig.Game.FindEntity('item1'));
end;

function TTestD3GameItem.Player: TD3Player;
begin
  Assert.IsTrue(FRig.Game.FindEntity('p1') is TD3Player, 'p1');
  Result := TD3Player(FRig.Game.FindEntity('p1'));
end;

procedure TTestD3GameItem.Activate;
begin
  Item.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Player);
end;

procedure TTestD3GameItem.DovrebbeDareSaluteAlGiocatoreCheLoTocca;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS) + PlayerText('50', ITEM_ORIGIN));
  Assert.AreEqual(75, Player.Health);
  Assert.IsTrue(Item.IsHidden);
  Assert.AreEqual(0, Item.GetPhysics.GetContents);
end;

procedure TTestD3GameItem.NonDovrebbeEsserePresoDaChiHaLaSaluteAlMassimo;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS) + PlayerText('100', ITEM_ORIGIN));
  Assert.IsFalse(Item.IsHidden);
  Assert.AreEqual(CONTENTS_TRIGGER, Item.GetPhysics.GetContents);
end;

procedure TTestD3GameItem.NonDovrebbeDareMunizioniSenzaLimite;
begin
  Load(ItemText(ITEM_ORIGIN, '"size" "16 16 16"'#10'"inv_ammo_bullets" "20"'#10) + PlayerText('50', ITEM_ORIGIN));
  Assert.IsFalse(Item.IsHidden);
end;

procedure TTestD3GameItem.DovrebbeDareArmaEMunizioni;
begin
  Load(ItemText(ITEM_ORIGIN, '"size" "16 16 16"'#10'"inv_weapon" "weapon_pistol"'#10'"inv_ammo_bullets" "20"'#10)
    + PlayerText('50', ITEM_ORIGIN, '"max_ammo_bullets" "100"'#10'"def_weapon1" "weapon_pistol"'#10));
  Assert.IsTrue(Item.IsHidden);
  Assert.IsTrue(Player.Inventory.HasWeapon(1));
  Assert.AreEqual(20, Player.Inventory.AmmoCount(1));
end;

procedure TTestD3GameItem.DovrebbeSparireDopoCinqueSecondi;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS) + PlayerText('50', ITEM_ORIGIN));
  FRig.Frames(FRAMES_OF_SIX_SECONDS);
  Assert.IsNull(FRig.Game.FindEntity('item1'));
end;

procedure TTestD3GameItem.DovrebbeMettereInInventarioUnOggettoDaPortare;
begin
  Load(ItemText(ITEM_ORIGIN, '"size" "16 16 16"'#10'"inv_carry" "1"'#10'"inv_name" "key"'#10)
    + PlayerText('50', ITEM_ORIGIN));
  Assert.IsTrue(Player.FindInventoryItem('key'));
  FRig.Frames(FRAMES_OF_SIX_SECONDS);
  Assert.IsTrue(Item.IsHidden);
end;

procedure TTestD3GameItem.DovrebbeRicomparireDopoRespawn;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"respawn" "1"'#10) + PlayerText('50', FAR_ORIGIN));
  Activate;
  Assert.IsTrue(Item.IsHidden);
  FRig.Frames(FRAMES_OF_A_SECOND_AND_A_HALF);
  Assert.IsFalse(Item.IsHidden);
  Assert.AreEqual(CONTENTS_TRIGGER, Item.GetPhysics.GetContents);
  Assert.AreEqual(Double(1), Double(Item.GetPhysics.GetOrigin.Z), POSITION_TOLERANCE);
  Assert.AreEqual(75, Player.Health);
end;

procedure TTestD3GameItem.DovrebbeNascereSpentoConStartOff;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"start_off" "1"'#10) + PlayerText('50', ITEM_ORIGIN));
  Assert.IsTrue(Item.IsHidden);
  Assert.AreEqual(0, Item.GetPhysics.GetContents);
  Assert.AreEqual(50, Player.Health);
end;

procedure TTestD3GameItem.DovrebbeRichiedereUnPrimoInnescoConTriggerFirst;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"triggerFirst" "1"'#10) + PlayerText('50', FAR_ORIGIN));
  Assert.IsFalse(Item.CanPickUp);
  Activate;
  Assert.IsTrue(Item.CanPickUp);
  Assert.AreEqual(50, Player.Health);
  Activate;
  Assert.AreEqual(75, Player.Health);
end;

procedure TTestD3GameItem.NonDovrebbeEsserePresoDaUnAttivatoreNonGiocatore;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS));
  Item.ProcessEntityEvent(FRig.Game.GetEvents.Activate, FRig.Game.FindEntity('door1'));
  Assert.IsFalse(Item.IsHidden);
end;

procedure TTestD3GameItem.DovrebbeAttivareIBersagli;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"target" "remover1"'#10)
    + '{'#10'"classname" "target_remove"'#10'"name" "remover1"'#10'"target" "rock1"'#10'}'#10
    + '{'#10'"classname" "info_player_start"'#10'"name" "rock1"'#10'"origin" "200 200 1"'#10'}'#10
    + PlayerText('50', FAR_ORIGIN));
  Activate;
  FRig.Frames(2);
  Assert.IsNull(FRig.Game.FindEntity('rock1'));
end;

procedure TTestD3GameItem.DovrebbeDarsiAlProprietario;
begin
  Load(PlayerText('50', FAR_ORIGIN) + ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"owner" "p1"'#10));
  Assert.AreEqual(75, Player.Health);
  Assert.IsTrue(Item.IsHidden);
end;

procedure TTestD3GameItem.DovrebbeDareErroreSeIlProprietarioNonEsiste;
begin
  Assert.WillRaise(
    procedure
    begin
      Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"owner" "nobody"'#10));
    end, ED3GameException);
end;

procedure TTestD3GameItem.DovrebbeOndeggiareSeGira;
var
  LScale: Single;
  LPhase: Single;
  LExpected: Double;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"spin" "1"'#10));
  Assert.IsTrue(Item.Spin);
  FRig.Frames(10);
  LScale := 0.005 + Item.EntityNumber * 0.00001;
  LPhase := (FRig.Game.Time + 2000) * LScale;
  LExpected := 1 + 4 + Cos(LPhase) * 4;
  Assert.AreEqual(LExpected, Double(Item.GetPhysics.GetOrigin.Z), POSITION_TOLERANCE);
  Assert.AreEqual(Double(1), Double(Item.OrgOrigin.Z), POSITION_TOLERANCE);
end;

procedure TTestD3GameItem.DovrebbeCadereSulPavimento;
begin
  Load(ItemText('0 -300 40', HEALTH_KEYS + '"dropToFloor" "1"'#10));
  // the collision keeps a small distance from the floor
  Assert.IsTrue(InRange(Item.GetPhysics.GetOrigin.Z, 0, 1), FloatToStr(Item.GetPhysics.GetOrigin.Z));
end;

procedure TTestD3GameItem.DovrebbeScendereDiSessantaquattroSenzaPavimento;
begin
  Load(ItemText('0 -300 200', HEALTH_KEYS + '"dropToFloor" "1"'#10));
  Assert.AreEqual(Double(136), Double(Item.GetPhysics.GetOrigin.Z), POSITION_TOLERANCE);
end;

procedure TTestD3GameItem.DovrebbeUsareTriggerSize;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"triggersize" "40"'#10));
  Assert.IsNotNull(Item.GetPhysics.GetClipModel);
  Assert.AreEqual(Double(-40), Double(Item.GetPhysics.GetClipModel.Bounds.Mins[2]), POSITION_TOLERANCE);
  Assert.AreEqual(Double(40), Double(Item.GetPhysics.GetClipModel.Bounds.Maxs[0]), POSITION_TOLERANCE);
  Assert.AreEqual(CONTENTS_TRIGGER, Item.GetPhysics.GetContents);
end;

procedure TTestD3GameItem.DovrebbeLeggereGliAttributiConPrefissoMinuscolo;
var
  LAttributes: TIdDict;
begin
  Load(ItemText(ITEM_ORIGIN, HEALTH_KEYS + '"Inv_armor" "5"'#10));
  LAttributes := TIdDict.Create;
  try
    Item.GetAttributes(LAttributes);
    Assert.AreEqual(1, LAttributes.GetNumKeyVals);
    Assert.IsTrue(LAttributes.GetString('health') = '25');
  finally
    LAttributes.Free;
  end;
end;

procedure TTestD3GameItem.DovrebbeLimitareCorazzaEStamina;
begin
  Load(PlayerText('50', FAR_ORIGIN));
  Assert.AreEqual(50, Player.Armor);
  Assert.IsTrue(Player.Give('armor', '80'));
  Assert.AreEqual(100, Player.Armor);
  Assert.IsFalse(Player.Give('armor', '1'));
  Assert.IsTrue(Player.Give('stamina', '150'));
  Assert.AreEqual(Double(100), Double(Player.Stamina), POSITION_TOLERANCE);
  Assert.IsFalse(Player.Give('stamina', '1'));
  Assert.IsTrue(Player.Give('health', '200'));
  Assert.AreEqual(100, Player.Health);
  Assert.IsFalse(Player.Give('unknownStat', '1'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameItem);

end.
