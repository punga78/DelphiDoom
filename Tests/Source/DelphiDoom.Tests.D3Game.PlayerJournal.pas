{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the journal of the player    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerJournal;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.PlayerJournal;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3PlayerJournal = class
  strict private
    FJournal: TD3PlayerJournal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnDiarioNuovoDovrebbeEssereVuoto;
    [Test]
    procedure UnSuggerimentoDovrebbeMostrarsiEMemorizzareTitoloETesto;
    [Test]
    procedure UnSuggerimentoGiaVisibileNonDovrebbeEssereSostituito;
    [Test]
    procedure NascondereUnSuggerimentoDovrebbeFarneMostrareUnAltro;
    [Test]
    procedure UnPdaSenzaNomeDovrebbeDiventarePersonale;
    [Test]
    procedure UnPdaConNomeDovrebbeAggiungereLaSicurezza;
    [Test]
    procedure PdaESicurezzaRipetutiNonDovrebberoDuplicarsi;
    [Test]
    procedure UnaEmailVuotaDovrebbeEssereIgnorata;
    [Test]
    procedure LeEmailDovrebberoMantenereLOrdineSenzaRipetizioni;
    [Test]
    procedure UnVideoVuotoDovrebbeEssereIgnorato;
    [Test]
    procedure iVideoDovrebberoMantenereLOrdineSenzaRipetizioni;
    [Test]
    procedure UnObiettivoDovrebbeMostrarsiConIlSuoTesto;
    [Test]
    procedure CompletareUnObiettivoDovrebbeTogliereSoloIlPrimoConQuelTitolo;
    [Test]
    procedure CompletareUnObiettivoDovrebbeIgnorareLeMaiuscole;
    [Test]
    procedure CompletareUnObiettivoInesistenteDovrebbeLasciareLaListaUguale;
    [Test]
    procedure NascondereGliObiettiviDovrebbeChiudereLaFinestra;
    [Test]
    procedure LObiettivoPrincipaleDovrebbeEssereScrivibile;
  end;

implementation

{ TTestD3PlayerJournal }

procedure TTestD3PlayerJournal.Setup;
begin
  FJournal := TD3PlayerJournal.Create;
end;

procedure TTestD3PlayerJournal.TearDown;
begin
  FJournal.Free;
end;

procedure TTestD3PlayerJournal.UnDiarioNuovoDovrebbeEssereVuoto;
begin
  Assert.IsFalse(FJournal.TipVisible);
  Assert.IsFalse(FJournal.ObjectiveVisible);
  Assert.AreEqual(0, FJournal.Objectives.Count);
  Assert.AreEqual(0, FJournal.Pdas.Count);
  Assert.AreEqual(0, FJournal.Emails.Count);
  Assert.AreEqual(0, FJournal.Videos.Count);
  Assert.AreEqual(0, FJournal.PdaSecurity.Count);
end;

procedure TTestD3PlayerJournal.UnSuggerimentoDovrebbeMostrarsiEMemorizzareTitoloETesto;
begin
  Assert.IsTrue(FJournal.ShowTip('Titolo', 'Testo'));
  Assert.IsTrue(FJournal.TipVisible);
  Assert.AreEqual(AnsiString('Titolo'), FJournal.TipTitle);
  Assert.AreEqual(AnsiString('Testo'), FJournal.TipText);
end;

procedure TTestD3PlayerJournal.UnSuggerimentoGiaVisibileNonDovrebbeEssereSostituito;
begin
  FJournal.ShowTip('Primo', 'Uno');
  Assert.IsFalse(FJournal.ShowTip('Secondo', 'Due'));
  Assert.AreEqual(AnsiString('Primo'), FJournal.TipTitle);
  Assert.AreEqual(AnsiString('Uno'), FJournal.TipText);
end;

procedure TTestD3PlayerJournal.NascondereUnSuggerimentoDovrebbeFarneMostrareUnAltro;
begin
  FJournal.ShowTip('Primo', 'Uno');
  FJournal.HideTip;
  Assert.IsFalse(FJournal.TipVisible);
  Assert.IsTrue(FJournal.ShowTip('Secondo', 'Due'));
  Assert.AreEqual(AnsiString('Secondo'), FJournal.TipTitle);
end;

procedure TTestD3PlayerJournal.UnPdaSenzaNomeDovrebbeDiventarePersonale;
begin
  FJournal.GivePda('', 'sicurezza');
  Assert.AreEqual(1, FJournal.Pdas.Count);
  Assert.AreEqual(AnsiString('personal'), FJournal.Pdas[0]);
end;

procedure TTestD3PlayerJournal.UnPdaConNomeDovrebbeAggiungereLaSicurezza;
begin
  FJournal.GivePda('pda_marte', 'rosso');
  Assert.AreEqual(AnsiString('pda_marte'), FJournal.Pdas[0]);
  Assert.AreEqual(AnsiString('rosso'), FJournal.PdaSecurity[0]);
end;

procedure TTestD3PlayerJournal.PdaESicurezzaRipetutiNonDovrebberoDuplicarsi;
begin
  FJournal.GivePda('pda_marte', 'rosso');
  FJournal.GivePda('pda_marte', 'rosso');
  FJournal.GivePda('pda_luna', 'rosso');
  Assert.AreEqual(2, FJournal.Pdas.Count);
  Assert.AreEqual(1, FJournal.PdaSecurity.Count);
end;

procedure TTestD3PlayerJournal.UnaEmailVuotaDovrebbeEssereIgnorata;
begin
  FJournal.GiveEmail('');
  Assert.AreEqual(0, FJournal.Emails.Count);
end;

procedure TTestD3PlayerJournal.LeEmailDovrebberoMantenereLOrdineSenzaRipetizioni;
begin
  FJournal.GiveEmail('b');
  FJournal.GiveEmail('a');
  FJournal.GiveEmail('b');
  Assert.AreEqual(2, FJournal.Emails.Count);
  Assert.AreEqual(AnsiString('b'), FJournal.Emails[0]);
  Assert.AreEqual(AnsiString('a'), FJournal.Emails[1]);
end;

procedure TTestD3PlayerJournal.UnVideoVuotoDovrebbeEssereIgnorato;
begin
  FJournal.GiveVideo('');
  Assert.AreEqual(0, FJournal.Videos.Count);
end;

procedure TTestD3PlayerJournal.iVideoDovrebberoMantenereLOrdineSenzaRipetizioni;
begin
  FJournal.GiveVideo('v1');
  FJournal.GiveVideo('v2');
  FJournal.GiveVideo('v1');
  Assert.AreEqual(2, FJournal.Videos.Count);
  Assert.AreEqual(AnsiString('v2'), FJournal.Videos[1]);
end;

procedure TTestD3PlayerJournal.UnObiettivoDovrebbeMostrarsiConIlSuoTesto;
begin
  FJournal.GiveObjective('Titolo', 'Testo', 'foto');
  Assert.IsTrue(FJournal.ObjectiveVisible);
  Assert.AreEqual(1, FJournal.Objectives.Count);
  Assert.AreEqual(AnsiString('Titolo'), FJournal.Objectives[0].Title);
  Assert.AreEqual(AnsiString('Testo'), FJournal.Objectives[0].Text);
  Assert.AreEqual(AnsiString('foto'), FJournal.Objectives[0].Screenshot);
end;

procedure TTestD3PlayerJournal.CompletareUnObiettivoDovrebbeTogliereSoloIlPrimoConQuelTitolo;
begin
  FJournal.GiveObjective('Uno', 'a', '');
  FJournal.GiveObjective('Due', 'b', '');
  FJournal.GiveObjective('Uno', 'c', '');
  FJournal.CompleteObjective('Uno');
  Assert.AreEqual(2, FJournal.Objectives.Count);
  Assert.AreEqual(AnsiString('Due'), FJournal.Objectives[0].Title);
  Assert.AreEqual(AnsiString('c'), FJournal.Objectives[1].Text);
end;

procedure TTestD3PlayerJournal.CompletareUnObiettivoDovrebbeIgnorareLeMaiuscole;
begin
  FJournal.GiveObjective('Trova la CHIAVE', 'a', '');
  FJournal.CompleteObjective('trova la chiave');
  Assert.AreEqual(0, FJournal.Objectives.Count);
end;

procedure TTestD3PlayerJournal.CompletareUnObiettivoInesistenteDovrebbeLasciareLaListaUguale;
begin
  FJournal.GiveObjective('Uno', 'a', '');
  FJournal.HideObjective;
  FJournal.CompleteObjective('Altro');
  Assert.AreEqual(1, FJournal.Objectives.Count);
  // la finestra si riapre comunque, come nel gioco
  Assert.IsTrue(FJournal.ObjectiveVisible);
end;

procedure TTestD3PlayerJournal.NascondereGliObiettiviDovrebbeChiudereLaFinestra;
begin
  FJournal.GiveObjective('Uno', 'a', '');
  FJournal.HideObjective;
  Assert.IsFalse(FJournal.ObjectiveVisible);
  Assert.AreEqual(1, FJournal.Objectives.Count);
end;

procedure TTestD3PlayerJournal.LObiettivoPrincipaleDovrebbeEssereScrivibile;
begin
  FJournal.PrimaryObjective := 'Raggiungi il reattore';
  Assert.AreEqual(AnsiString('Raggiungi il reattore'), FJournal.PrimaryObjective);
end;

end.
