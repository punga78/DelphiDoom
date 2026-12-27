{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the PDA of the player        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerPda;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.PlayerJournal, DelphiDoom.D3Game.PlayerItems,
  DelphiDoom.D3Game.PlayerPda, DelphiDoom.Tests.D3Game.FakeHudGuis, DelphiDoom.Tests.Decl.Support;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3PlayerPda = class
  strict private
    FKit: TDeclKit;
    FJournal: TD3PlayerJournal;
    FItems: TD3PlayerItems;
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FPda: TD3PlayerPda;
    FTips: Integer;
    FHides: Integer;
    function State(const AName: AnsiString): AnsiString;
    function GuiText: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaPdaDovrebbeMostrareIlSuggerimentoERestareChiuso;
    [Test]
    procedure AprireDovrebbeScrivereOggettiArmiEIlPdaPersonale;
    [Test]
    procedure ChiudereDovrebbeTenereLeSelezioni;
    [Test]
    procedure UnAltroPdaDovrebbeMostrareAudioEMail;
    [Test]
    procedure UnPdaLettoDovrebbeDiventareGrigio;
    [Test]
    procedure LaSicurezzaVuotaDovrebbeEssereQuellaDelDizionario;
    [Test]
    procedure GliObiettiviDovrebberoAndareNellaGui;
    [Test]
    procedure IPersistentiDovrebberoTornareComeErano;
    [Test]
    procedure IlSalvataggioDovrebbeRimettereLoStato;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Decl.Types, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.FakeSaveClasses;

const
  PDA_TEXT =
    'pda personal { name "Personal" }'#10 +
    'pda pda_other { name "^2Other" fullname "John Doe" post "Engineer" icon "gfx/icon" id "7" title "Tech" ' +
    'security "Clearance 1" pda_audio log1 pda_email mail1 }'#10 +
    'email mail1 { subject "Hello" to "you" from "me" date "today" text { "body" } }'#10 +
    'video vid1 { name "Welcome" preview "pv" video "mat/video" info "inf" audio "snd/video" }'#10 +
    'audio log1 { name "Log one" audio "snd/log" info "li" preview "lp" }';

procedure TTestD3PlayerPda.Setup;
var
  LLinks: TD3PlayerPdaLinks;
  LSelf: TTestD3PlayerPda;
begin
  FKit := TDeclKit.Create;
  FKit.Source.Add('newpdas/pda.pda', PDA_TEXT);
  FKit.Start(True, False);
  FKit.Manager.GetRegistry.RegisterDeclFolder('newpdas', '.pda', DECL_PDA);
  FJournal := TD3PlayerJournal.Create;
  FItems := TD3PlayerItems.Create;
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis;
  FGuis.AddString('#str_00066', 'None');
  LSelf := Self;
  LLinks := Default(TD3PlayerPdaLinks);
  LLinks.Time :=
    function: Integer
    begin
      Result := 1000;
    end;
  LLinks.Location :=
    function: AnsiString
    begin
      Result := 'Hangar';
    end;
  LLinks.PlayerName :=
    function: AnsiString
    begin
      Result := 'Marine';
    end;
  LLinks.LanguageString :=
    function(AText: AnsiString): AnsiString
    begin
      Result := LSelf.FGuis.GetLanguageString(AText);
    end;
  LLinks.WeaponState :=
    function(ASlot: Integer): Integer
    begin
      Result := Ord(ASlot = 2);
    end;
  LLinks.ShowNoPdaTip :=
    procedure
    begin
      Inc(LSelf.FTips);
    end;
  LLinks.HidePdaPickups :=
    procedure
    begin
      Inc(LSelf.FHides);
    end;
  FPda := TD3PlayerPda.Create(FJournal, FItems, LLinks);
  FPda.Load(FGuis, FKit.Manager);
end;

procedure TTestD3PlayerPda.TearDown;
begin
  FPda.Free;
  FGuisRef := nil;
  FItems.Free;
  FJournal.Free;
  FKit.Free;
end;

function TTestD3PlayerPda.State(const AName: AnsiString): AnsiString;
begin
  Result := FPda.Gui.GetStateString(AName);
end;

function TTestD3PlayerPda.GuiText: string;
begin
  Result := FGuis.Lines.Text;
end;

procedure TTestD3PlayerPda.SenzaPdaDovrebbeMostrareIlSuggerimentoERestareChiuso;
begin
  FPda.Toggle;
  Assert.AreEqual(1, FTips);
  Assert.IsFalse(FPda.IsOpen);
end;

procedure TTestD3PlayerPda.AprireDovrebbeScrivereOggettiArmiEIlPdaPersonale;
var
  LArgs: TIdDict;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('inv_name', 'PDA');
    LArgs.SetValue('inv_pda', '1');
    FItems.Give(LArgs);
  finally
    LArgs.Free;
  end;
  FItems.GiveNamed('Key');
  FJournal.GivePda('', '', False);
  FJournal.GiveVideo('vid1');
  FPda.Toggle;
  Assert.IsTrue(FPda.IsOpen);
  Assert.AreEqual(1, FHides, 'the pickups of the hud hidden');
  Assert.AreEqual(AnsiString('2'), State('inv_count'));
  Assert.AreEqual(AnsiString(''), State('inv_name_0'), 'the item of the PDA is not listed');
  Assert.AreEqual(AnsiString('Key'), State('inv_name_1'));
  Assert.AreEqual(AnsiString('1'), State('weapon2'));
  Assert.AreEqual(AnsiString('0'), State('weapon3'));
  Assert.AreEqual(AnsiString('Personal'), State('listPDA_item_0'));
  Assert.AreEqual(AnsiString('1'), State('pda_personal'));
  Assert.AreEqual(AnsiString('Hangar'), State('pda_location'));
  Assert.AreEqual(AnsiString('Marine'), State('pda_name'));
  Assert.AreEqual(AnsiString('Welcome'), State('listPDAVideo_item_0'));
  Assert.AreEqual(AnsiString('Welcome'), State('PDAVideoTitle'));
  Assert.AreEqual(AnsiString('mat/video'), FPda.PdaVideo);
  Assert.AreEqual(AnsiString('snd/video'), FPda.PdaVideoWave);
  Assert.IsTrue(GuiText.Contains('EVENT playerPDAActive'), GuiText);
  Assert.IsTrue(GuiText.Contains('ACTIVATE 1 1000'), GuiText);
end;

procedure TTestD3PlayerPda.ChiudereDovrebbeTenereLeSelezioni;
var
  LDict: TIdDict;
begin
  FJournal.GivePda('', '', False);
  FPda.Toggle;
  FPda.Gui.SetStateInt('listPDAEmail_sel_0', 3);
  FPda.Toggle;
  Assert.IsFalse(FPda.IsOpen);
  Assert.IsTrue(GuiText.Contains('ACTIVATE 0 1000'), GuiText);
  LDict := TIdDict.Create;
  try
    FPda.GetPersistantData(LDict);
    Assert.AreEqual(3, LDict.GetInt('selEmail'));
    Assert.AreEqual(1, LDict.GetInt('pdaOpened'));
  finally
    LDict.Free;
  end;
end;

procedure TTestD3PlayerPda.UnAltroPdaDovrebbeMostrareAudioEMail;
begin
  FJournal.GivePda('', '', False);
  FJournal.GivePda('pda_other', 'Clearance 1');
  FPda.Toggle;
  // the list shows the first PDA at 0 and the others from the last: pdas[1] is item 1
  Assert.AreEqual(AnsiString('^2Other'), State('listPDA_item_1'));
  FPda.Gui.SetStateInt('listPDA_sel_0', 1);
  FPda.UpdatePdaInfo(True);
  Assert.AreEqual(AnsiString('0'), State('pda_personal'));
  Assert.IsTrue(GuiText.Contains('EVENT playerPDANotActive'), GuiText);
  Assert.AreEqual(AnsiString('John Doe'), State('pda_name'));
  Assert.AreEqual(AnsiString('Engineer'), State('pda_location'));
  Assert.AreEqual(AnsiString('Tech'), State('pda_title'));
  Assert.AreEqual(AnsiString('1'), State('audioLogCount'));
  Assert.AreEqual(AnsiString('Log one'), State('listPDAAudio_item_0'));
  Assert.AreEqual(AnsiString('snd/log'), FPda.PdaAudio);
  Assert.AreEqual(AnsiString('me'#9'Hello'#9'today'), State('listPDAEmail_item_0'));
  Assert.AreEqual(AnsiString('Hello'), State('PDAEmailTitle'));
  Assert.AreEqual(AnsiString('Clearance 1'), State('PDASecurityClearance'));
end;

procedure TTestD3PlayerPda.UnPdaLettoDovrebbeDiventareGrigio;
begin
  FJournal.GivePda('', '', False);
  FJournal.GivePda('pda_other', '');
  FPda.Toggle;
  FPda.Gui.SetStateInt('listPDA_sel_0', 1);
  FPda.UpdatePdaInfo(True);
  Assert.AreEqual(AnsiString('^2Other'), State('listPDA_item_1'), 'the one being read is not gray');
  FPda.Gui.SetStateInt('listPDA_sel_0', 0);
  FPda.UpdatePdaInfo(True);
  Assert.AreEqual(AnsiString('^8^2Other'), State('listPDA_item_1'));
end;

procedure TTestD3PlayerPda.LaSicurezzaVuotaDovrebbeEssereQuellaDelDizionario;
begin
  FJournal.GivePda('', '', False);
  FPda.Toggle;
  Assert.AreEqual(AnsiString('None'), State('PDASecurityClearance'));
end;

procedure TTestD3PlayerPda.GliObiettiviDovrebberoAndareNellaGui;
begin
  FJournal.GivePda('', '', False);
  FJournal.GiveObjective('Find', 'the reactor', 'shot');
  FPda.Toggle;
  Assert.AreEqual(AnsiString('1'), State('objective1'));
  Assert.AreEqual(AnsiString('Find'), State('objectivetitle1'));
  Assert.AreEqual(AnsiString('the reactor'), State('objectivetext1'));
  Assert.AreEqual(AnsiString('shot'), State('objectiveshot1'));
  Assert.AreEqual(AnsiString(''), State('objective2'));
end;

procedure TTestD3PlayerPda.IPersistentiDovrebberoTornareComeErano;
var
  LDict: TIdDict;
begin
  LDict := TIdDict.Create;
  try
    FJournal.GivePda('', '', False);
    FJournal.GivePda('pda_other', '');
    FPda.Toggle;
    FPda.Gui.SetStateInt('listPDA_sel_0', 1);
    FPda.UpdatePdaInfo(True);
    FPda.Toggle;
    FPda.GetPersistantData(LDict);
    FJournal.GetPersistantData(LDict);
    Assert.AreEqual(1, LDict.GetInt('selPDA'));
    Assert.AreEqual(2, LDict.GetInt('pdas'));
    Assert.AreEqual(AnsiString('pda_other'), LDict.GetString('pda_1'));
    FJournal.Pdas.Clear;
    FPda.RestorePersistantData(LDict);
    FJournal.RestorePersistantData(LDict);
    Assert.AreEqual(2, FJournal.Pdas.Count);
    FPda.Toggle;
    Assert.AreEqual(AnsiString('1'), State('listPDA_sel_0'), 'the selection of the last map');
  finally
    LDict.Free;
  end;
end;

procedure TTestD3PlayerPda.IlSalvataggioDovrebbeRimettereLoStato;
var
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
begin
  LStream := TMemoryStream.Create;
  try
    FJournal.GivePda('', '', False);
    FJournal.GiveVideo('vid1');
    FPda.Toggle;
    LSave := TD3FakeSaveClasses.CreateSave(LStream);
    FPda.SaveTo(LSave);
    LSave := nil;
    FPda.Toggle;
    Assert.IsFalse(FPda.IsOpen);
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    FPda.RestoreFrom(LRestore);
    LRestore := nil;
    Assert.IsTrue(FPda.IsOpen);
    Assert.AreEqual(AnsiString('mat/video'), FPda.PdaVideo);
    Assert.AreEqual(AnsiString('Personal'), State('listPDA_item_0'));
  finally
    LStream.Free;
  end;
end;

end.
