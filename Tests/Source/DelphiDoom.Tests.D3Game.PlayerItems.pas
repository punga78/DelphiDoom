{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the items of the player      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerItems;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.PlayerItems;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3PlayerItems = class
  strict private
    FItems: TD3PlayerItems;
    FArgs: TIdDict;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure GliOggettiDovrebberoRestareNellOrdineDiConsegnaAncheRipetuti;
    [Test]
    procedure UnOggettoDovrebbeEssereUnaCopiaDiTutteLeChiavi;
    [Test]
    procedure TrovareDovrebbeIgnorareLeMaiuscoleEINomiVuoti;
    [Test]
    procedure TogliereDovrebbeLevareSoloIlPrimoConQuelNome;
    [Test]
    procedure LaGuiDovrebbeRicevereIconaTestoEIdDegliOggetti;
    [Test]
    procedure LaGuiDovrebbeRicevereLeAutorizzazioniNonVuote;
    [Test]
    procedure IPersistentiDovrebberoTenereSoloLeChiaviInvEGliOggettiCheLeHanno;
    [Test]
    procedure IPersistentiDovrebberoTornareComeErano;
    [Test]
    procedure IlSalvataggioDovrebbeRimettereGliOggettiInteri;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.FakeHudGuis, DelphiDoom.Tests.D3Game.FakeSaveClasses;

procedure TTestD3PlayerItems.Setup;
begin
  FItems := TD3PlayerItems.Create;
  FArgs := TIdDict.Create;
end;

procedure TTestD3PlayerItems.TearDown;
begin
  FArgs.Free;
  FItems.Free;
end;

procedure TTestD3PlayerItems.GliOggettiDovrebberoRestareNellOrdineDiConsegnaAncheRipetuti;
begin
  FItems.GiveNamed('zeta');
  FItems.GiveNamed('alpha');
  FItems.GiveNamed('zeta');
  Assert.AreEqual(' zeta alpha zeta', FItems.NamesText);
end;

procedure TTestD3PlayerItems.UnOggettoDovrebbeEssereUnaCopiaDiTutteLeChiavi;
begin
  FArgs.SetValue('classname', 'item_key');
  FArgs.SetValue('inv_name', 'Key');
  FItems.Give(FArgs);
  FArgs.SetValue('inv_name', 'Other');
  Assert.AreEqual(1, FItems.Count);
  Assert.AreEqual(AnsiString('Key'), FItems[0].GetString('inv_name'));
  Assert.AreEqual(AnsiString('item_key'), FItems[0].GetString('classname'));
end;

procedure TTestD3PlayerItems.TrovareDovrebbeIgnorareLeMaiuscoleEINomiVuoti;
begin
  FArgs.SetValue('inv_icon', 'guis/assets/empty');
  FItems.Give(FArgs);
  FItems.GiveNamed('Security Pass');
  Assert.IsNull(FItems.Find(''), 'an item with no name is never found');
  Assert.AreSame(FItems[1], FItems.Find('SECURITY pass'));
  Assert.IsNull(FItems.Find('pass'));
end;

procedure TTestD3PlayerItems.TogliereDovrebbeLevareSoloIlPrimoConQuelNome;
begin
  FItems.GiveNamed('a');
  FArgs.SetValue('inv_name', 'b');
  FArgs.SetValue('inv_text', 'first');
  FItems.Give(FArgs);
  FArgs.SetValue('inv_text', 'second');
  FItems.Give(FArgs);
  FItems.Remove('B');
  Assert.AreEqual(' a b', FItems.NamesText);
  Assert.AreEqual(AnsiString('second'), FItems[1].GetString('inv_text'));
  FItems.Remove('missing');
  Assert.AreEqual(2, FItems.Count);
end;

procedure TTestD3PlayerItems.LaGuiDovrebbeRicevereIconaTestoEIdDegliOggetti;
var
  LLines: TStringList;
  LGui: TD3FakeHudGui;
  LGuiRef: IInterface;
begin
  LLines := TStringList.Create;
  try
    LGui := TD3FakeHudGui.Create('gui', LLines);
    LGuiRef := LGui;
    FArgs.SetValue('inv_name', 'PDA');
    FArgs.SetValue('inv_icon', 'guis/assets/pda');
    FArgs.SetValue('inv_text', 'a pda');
    // the first key that starts with inv_id, not only inv_id itself
    FArgs.SetValue('inv_idx', '7');
    FArgs.SetValue('inv_id', '8');
    FItems.Give(FArgs);
    FItems.GiveNamed('Key');
    FItems.WriteToGui(LGui, nil);
    Assert.AreEqual(AnsiString('2'), LGui.GetStateString('inv_count'));
    Assert.AreEqual(AnsiString('PDA'), LGui.GetStateString('inv_name_0'));
    Assert.AreEqual(AnsiString('guis/assets/pda'), LGui.GetStateString('inv_icon_0'));
    Assert.AreEqual(AnsiString('a pda'), LGui.GetStateString('inv_text_0'));
    Assert.AreEqual(AnsiString('7'), LGui.GetStateString('inv_id_0'));
    Assert.AreEqual(AnsiString('1'), LGui.GetStateString('PDA'));
    Assert.AreEqual(AnsiString('Key'), LGui.GetStateString('inv_name_1'));
    Assert.AreEqual(AnsiString(''), LGui.GetStateString('inv_icon_1'));
    Assert.AreEqual(AnsiString(''), LGui.GetStateString('inv_id_1'), 'no inv_id without the key');
  finally
    LGuiRef := nil;
    LLines.Free;
  end;
end;

procedure TTestD3PlayerItems.LaGuiDovrebbeRicevereLeAutorizzazioniNonVuote;
var
  LLines: TStringList;
  LGui: TD3FakeHudGui;
  LGuiRef: IInterface;
  LSecurity: TList<AnsiString>;
begin
  LLines := TStringList.Create;
  LSecurity := TList<AnsiString>.Create;
  try
    LGui := TD3FakeHudGui.Create('gui', LLines);
    LGuiRef := LGui;
    LSecurity.Add('');
    LSecurity.Add('Security Clearance 1');
    FItems.WriteToGui(LGui, LSecurity);
    Assert.AreEqual(AnsiString('0'), LGui.GetStateString('inv_count'));
    Assert.AreEqual(AnsiString('1'), LGui.GetStateString('Security Clearance 1'));
    Assert.AreEqual(AnsiString(''), LGui.GetStateString(''));
  finally
    LGuiRef := nil;
    LSecurity.Free;
    LLines.Free;
  end;
end;

procedure TTestD3PlayerItems.IPersistentiDovrebberoTenereSoloLeChiaviInvEGliOggettiCheLeHanno;
var
  LDict: TIdDict;
begin
  LDict := TIdDict.Create;
  try
    FArgs.SetValue('classname', 'item_nothing');
    FItems.Give(FArgs);
    FArgs.Clear;
    FArgs.SetValue('classname', 'item_key');
    FArgs.SetValue('inv_name', 'Key');
    FArgs.SetValue('INV_icon', 'icon');
    FItems.Give(FArgs);
    FItems.GetPersistantData(LDict);
    Assert.AreEqual(1, LDict.GetInt('items'), 'an item with no inv_ key is not kept');
    Assert.AreEqual(AnsiString('Key'), LDict.GetString('item_0 inv_name'));
    Assert.AreEqual(AnsiString('icon'), LDict.GetString('item_0 INV_icon'));
    Assert.AreEqual(AnsiString(''), LDict.GetString('item_0 classname'));
    Assert.AreEqual(3, LDict.GetNumKeyVals);
  finally
    LDict.Free;
  end;
end;

procedure TTestD3PlayerItems.IPersistentiDovrebberoTornareComeErano;
var
  LDict: TIdDict;
begin
  LDict := TIdDict.Create;
  try
    FArgs.SetValue('inv_name', 'Key');
    FArgs.SetValue('inv_text', 'the key');
    FItems.Give(FArgs);
    FItems.GiveNamed('Pass');
    FItems.GetPersistantData(LDict);
    FItems.GiveNamed('gone');
    FItems.RestorePersistantData(LDict);
    Assert.AreEqual(' Key Pass', FItems.NamesText);
    Assert.AreEqual(AnsiString('the key'), FItems[0].GetString('inv_text'));
    Assert.AreEqual(2, FItems[0].GetNumKeyVals);
  finally
    LDict.Free;
  end;
end;

procedure TTestD3PlayerItems.IlSalvataggioDovrebbeRimettereGliOggettiInteri;
var
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
  LOther: TD3PlayerItems;
begin
  LStream := TMemoryStream.Create;
  LOther := TD3PlayerItems.Create;
  try
    FArgs.SetValue('classname', 'item_key');
    FArgs.SetValue('inv_name', 'Key');
    FItems.Give(FArgs);
    FItems.GiveNamed('Key');
    LSave := TD3FakeSaveClasses.CreateSave(LStream);
    FItems.SaveTo(LSave);
    LSave := nil;
    LOther.GiveNamed('old');
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    LOther.RestoreFrom(LRestore);
    LRestore := nil;
    Assert.AreEqual(' Key Key', LOther.NamesText);
    Assert.AreEqual(AnsiString('item_key'), LOther[0].GetString('classname'));
    Assert.AreEqual(1, LOther[1].GetNumKeyVals);
  finally
    LOther.Free;
    LStream.Free;
  end;
end;

end.
