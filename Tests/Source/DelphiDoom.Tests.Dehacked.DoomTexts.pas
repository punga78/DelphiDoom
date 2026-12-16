{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Doom - TDoomTexts against the variables   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Dehacked.DoomTexts;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections,
  DUnitX.TestFramework, d_englsh, DelphiDoom.Tests.Dehacked.DoomTextsLegacy;

type
  /// <summary>
  ///   Issue #278: the texts of Doom that DEHACKED/BEX changes by name passed from the variables of d_englsh to
  ///   TDoomTexts, and the DEH_AddString calls of deh_main with their addresses to the typed table of TDoomTexts.
  ///   For every name the old mechanism (TLegacyDoomTexts, copied from the base commit) and the new one must give
  ///   the same initial value, the same entries in the same order and the same change after a replacement
  /// </summary>
  [TestFixture]
  [Category('dehacked')]
  TTestDehackedDoomTexts = class(TObject)
  strict private
    FLegacyVariables: TArray<TLegacyDoomTexts.TVariable>;
    FLegacyEntries: TArray<TLegacyDoomTexts.TEntry>;
    FNewVariables: TArray<TLegacyDoomTexts.TVariable>;
    FLegacySaved: TArray<string>;
    FNewSaved: TArray<string>;
    class function NewVariables: TArray<TLegacyDoomTexts.TVariable>; static;
    class function NameOf(const AVariables: TArray<TLegacyDoomTexts.TVariable>; AText: PString): string; static;
    class function Snapshot(const AVariables: TArray<TLegacyDoomTexts.TVariable>): TArray<string>; static;
    class procedure Restore(const AVariables: TArray<TLegacyDoomTexts.TVariable>;
      const AValues: TArray<string>); static;
    class function Changed(const AVariables: TArray<TLegacyDoomTexts.TVariable>;
      const ABefore: TArray<string>): string; static;
    class function CodeUnits(const AText: string): string; static;
    class function FirstByValue(const ATexts: TArray<PString>; const AValue: string): Integer; static;
    function LegacyTexts: TArray<PString>;
    function NewTexts: TArray<PString>;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeAvereLeStesseVariabiliConGliStessiValori;

    [Test]
    procedure DovrebbeAvereSoloTestiAscii;

    [Test]
    procedure DovrebbeDareGliStessiNomiNelloStessoOrdineEGruppo;

    [Test]
    procedure DovrebbeLegareOgniNomeAllaStessaVariabile;

    [Test]
    procedure DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerNome;

    [Test]
    procedure DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerTesto;

    [Test]
    procedure DovrebbeSuperareIlControlloDellaTabella;
  end;

implementation

uses
  DelphiDoom.Dehacked.Text;

// every variable of TDoomTexts by its name, to read the new side by name (the class constants have no RTTI)
{$TYPEDADDRESS ON}
const
  CNewVariables: array[0..152] of TLegacyDoomTexts.TVariable = (
    (Name: 'D_DEVSTR'; Text: @TDoomTexts.D_DEVSTR),
    (Name: 'D_CDROM'; Text: @TDoomTexts.D_CDROM),
    (Name: 'PRESSKEY'; Text: @TDoomTexts.PRESSKEY),
    (Name: 'PRESSYN'; Text: @TDoomTexts.PRESSYN),
    (Name: 'QUITMSG'; Text: @TDoomTexts.QUITMSG),
    (Name: 'LOADNET'; Text: @TDoomTexts.LOADNET),
    (Name: 'QLOADNET'; Text: @TDoomTexts.QLOADNET),
    (Name: 'QSAVESPOT'; Text: @TDoomTexts.QSAVESPOT),
    (Name: 'SAVEDEAD'; Text: @TDoomTexts.SAVEDEAD),
    (Name: 'QSPROMPT'; Text: @TDoomTexts.QSPROMPT),
    (Name: 'QLPROMPT'; Text: @TDoomTexts.QLPROMPT),
    (Name: 'SNEWGAME'; Text: @TDoomTexts.SNEWGAME),
    (Name: 'SNIGHTMARE'; Text: @TDoomTexts.SNIGHTMARE),
    (Name: 'SWSTRING'; Text: @TDoomTexts.SWSTRING),
    (Name: 'MSGOFF'; Text: @TDoomTexts.MSGOFF),
    (Name: 'MSGON'; Text: @TDoomTexts.MSGON),
    (Name: 'NETEND'; Text: @TDoomTexts.NETEND),
    (Name: 'SENDGAME'; Text: @TDoomTexts.SENDGAME),
    (Name: 'DOSY'; Text: @TDoomTexts.DOSY),
    (Name: 'DETAILULTRA'; Text: @TDoomTexts.DETAILULTRA),
    (Name: 'DETAILHI'; Text: @TDoomTexts.DETAILHI),
    (Name: 'DETAILNORM'; Text: @TDoomTexts.DETAILNORM),
    (Name: 'DETAILMED'; Text: @TDoomTexts.DETAILMED),
    (Name: 'DETAILLOW'; Text: @TDoomTexts.DETAILLOW),
    (Name: 'DETAILLOWEST'; Text: @TDoomTexts.DETAILLOWEST),
    (Name: 'GAMMALVL0'; Text: @TDoomTexts.GAMMALVL0),
    (Name: 'GAMMALVL1'; Text: @TDoomTexts.GAMMALVL1),
    (Name: 'GAMMALVL2'; Text: @TDoomTexts.GAMMALVL2),
    (Name: 'GAMMALVL3'; Text: @TDoomTexts.GAMMALVL3),
    (Name: 'GAMMALVL4'; Text: @TDoomTexts.GAMMALVL4),
    (Name: 'EMPTYSTRING'; Text: @TDoomTexts.EMPTYSTRING),
    (Name: 'GOTARMOR'; Text: @TDoomTexts.GOTARMOR),
    (Name: 'GOTMEGA'; Text: @TDoomTexts.GOTMEGA),
    (Name: 'GOTHTHBONUS'; Text: @TDoomTexts.GOTHTHBONUS),
    (Name: 'GOTARMBONUS'; Text: @TDoomTexts.GOTARMBONUS),
    (Name: 'GOTSTIM'; Text: @TDoomTexts.GOTSTIM),
    (Name: 'GOTMEDINEED'; Text: @TDoomTexts.GOTMEDINEED),
    (Name: 'GOTMEDIKIT'; Text: @TDoomTexts.GOTMEDIKIT),
    (Name: 'GOTSUPER'; Text: @TDoomTexts.GOTSUPER),
    (Name: 'GOTBLUECARD'; Text: @TDoomTexts.GOTBLUECARD),
    (Name: 'GOTYELWCARD'; Text: @TDoomTexts.GOTYELWCARD),
    (Name: 'GOTREDCARD'; Text: @TDoomTexts.GOTREDCARD),
    (Name: 'GOTBLUESKUL'; Text: @TDoomTexts.GOTBLUESKUL),
    (Name: 'GOTYELWSKUL'; Text: @TDoomTexts.GOTYELWSKUL),
    (Name: 'GOTREDSKULL'; Text: @TDoomTexts.GOTREDSKULL),
    (Name: 'GOTINVUL'; Text: @TDoomTexts.GOTINVUL),
    (Name: 'GOTBERSERK'; Text: @TDoomTexts.GOTBERSERK),
    (Name: 'GOTINVIS'; Text: @TDoomTexts.GOTINVIS),
    (Name: 'GOTSUIT'; Text: @TDoomTexts.GOTSUIT),
    (Name: 'GOTMAP'; Text: @TDoomTexts.GOTMAP),
    (Name: 'GOTVISOR'; Text: @TDoomTexts.GOTVISOR),
    (Name: 'GOTMSPHERE'; Text: @TDoomTexts.GOTMSPHERE),
    (Name: 'GOTCLIP'; Text: @TDoomTexts.GOTCLIP),
    (Name: 'GOTCLIPBOX'; Text: @TDoomTexts.GOTCLIPBOX),
    (Name: 'GOTROCKET'; Text: @TDoomTexts.GOTROCKET),
    (Name: 'GOTROCKBOX'; Text: @TDoomTexts.GOTROCKBOX),
    (Name: 'GOTCELL'; Text: @TDoomTexts.GOTCELL),
    (Name: 'GOTCELLBOX'; Text: @TDoomTexts.GOTCELLBOX),
    (Name: 'GOTSHELLS'; Text: @TDoomTexts.GOTSHELLS),
    (Name: 'GOTONESHELL'; Text: @TDoomTexts.GOTONESHELL),
    (Name: 'GOTMANYSHELLS'; Text: @TDoomTexts.GOTMANYSHELLS),
    (Name: 'GOTSHELLBOX'; Text: @TDoomTexts.GOTSHELLBOX),
    (Name: 'GOTBACKPACK'; Text: @TDoomTexts.GOTBACKPACK),
    (Name: 'GOTBFG9000'; Text: @TDoomTexts.GOTBFG9000),
    (Name: 'GOTCHAINGUN'; Text: @TDoomTexts.GOTCHAINGUN),
    (Name: 'GOTCHAINSAW'; Text: @TDoomTexts.GOTCHAINSAW),
    (Name: 'GOTLAUNCHER'; Text: @TDoomTexts.GOTLAUNCHER),
    (Name: 'GOTPLASMA'; Text: @TDoomTexts.GOTPLASMA),
    (Name: 'GOTSHOTGUN'; Text: @TDoomTexts.GOTSHOTGUN),
    (Name: 'GOTSHOTGUN2'; Text: @TDoomTexts.GOTSHOTGUN2),
    (Name: 'MSGSECRETSECTOR'; Text: @TDoomTexts.MSGSECRETSECTOR),
    (Name: 'PD_BLUEO'; Text: @TDoomTexts.PD_BLUEO),
    (Name: 'PD_REDO'; Text: @TDoomTexts.PD_REDO),
    (Name: 'PD_YELLOWO'; Text: @TDoomTexts.PD_YELLOWO),
    (Name: 'PD_BLUEK'; Text: @TDoomTexts.PD_BLUEK),
    (Name: 'PD_REDK'; Text: @TDoomTexts.PD_REDK),
    (Name: 'PD_YELLOWK'; Text: @TDoomTexts.PD_YELLOWK),
    (Name: 'PD_BLUEC'; Text: @TDoomTexts.PD_BLUEC),
    (Name: 'PD_REDC'; Text: @TDoomTexts.PD_REDC),
    (Name: 'PD_YELLOWC'; Text: @TDoomTexts.PD_YELLOWC),
    (Name: 'PD_BLUES'; Text: @TDoomTexts.PD_BLUES),
    (Name: 'PD_REDS'; Text: @TDoomTexts.PD_REDS),
    (Name: 'PD_YELLOWS'; Text: @TDoomTexts.PD_YELLOWS),
    (Name: 'PD_ANY'; Text: @TDoomTexts.PD_ANY),
    (Name: 'PD_ALL3'; Text: @TDoomTexts.PD_ALL3),
    (Name: 'PD_ALL6'; Text: @TDoomTexts.PD_ALL6),
    (Name: 'GGSAVED'; Text: @TDoomTexts.GGSAVED),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @TDoomTexts.HUSTR_TALKTOSELF1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @TDoomTexts.HUSTR_TALKTOSELF2),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @TDoomTexts.HUSTR_TALKTOSELF3),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @TDoomTexts.HUSTR_TALKTOSELF4),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @TDoomTexts.HUSTR_TALKTOSELF5),
    (Name: 'HUSTR_MESSAGESENT'; Text: @TDoomTexts.HUSTR_MESSAGESENT),
    (Name: 'HUSTR_MSGU'; Text: @TDoomTexts.HUSTR_MSGU),
    (Name: 'HUSTR_PLRGREEN'; Text: @TDoomTexts.HUSTR_PLRGREEN),
    (Name: 'HUSTR_PLRINDIGO'; Text: @TDoomTexts.HUSTR_PLRINDIGO),
    (Name: 'HUSTR_PLRBROWN'; Text: @TDoomTexts.HUSTR_PLRBROWN),
    (Name: 'HUSTR_PLRRED'; Text: @TDoomTexts.HUSTR_PLRRED),
    (Name: 'HUSTR_KEYGREEN'; Text: @TDoomTexts.HUSTR_KEYGREEN),
    (Name: 'HUSTR_KEYINDIGO'; Text: @TDoomTexts.HUSTR_KEYINDIGO),
    (Name: 'HUSTR_KEYBROWN'; Text: @TDoomTexts.HUSTR_KEYBROWN),
    (Name: 'HUSTR_KEYRED'; Text: @TDoomTexts.HUSTR_KEYRED),
    (Name: 'AMSTR_FOLLOWON'; Text: @TDoomTexts.AMSTR_FOLLOWON),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @TDoomTexts.AMSTR_FOLLOWOFF),
    (Name: 'AMSTR_GRIDON'; Text: @TDoomTexts.AMSTR_GRIDON),
    (Name: 'AMSTR_GRIDOFF'; Text: @TDoomTexts.AMSTR_GRIDOFF),
    (Name: 'AMSTR_ROTATEON'; Text: @TDoomTexts.AMSTR_ROTATEON),
    (Name: 'AMSTR_ROTATEOFF'; Text: @TDoomTexts.AMSTR_ROTATEOFF),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @TDoomTexts.AMSTR_MARKEDSPOT),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @TDoomTexts.AMSTR_MARKSCLEARED),
    (Name: 'STSTR_MUS'; Text: @TDoomTexts.STSTR_MUS),
    (Name: 'STSTR_NOMUS'; Text: @TDoomTexts.STSTR_NOMUS),
    (Name: 'STSTR_DQDON'; Text: @TDoomTexts.STSTR_DQDON),
    (Name: 'STSTR_DQDOFF'; Text: @TDoomTexts.STSTR_DQDOFF),
    (Name: 'STSTR_LGON'; Text: @TDoomTexts.STSTR_LGON),
    (Name: 'STSTR_LGOFF'; Text: @TDoomTexts.STSTR_LGOFF),
    (Name: 'STSTR_KEYSADDED'; Text: @TDoomTexts.STSTR_KEYSADDED),
    (Name: 'STSTR_KFAADDED'; Text: @TDoomTexts.STSTR_KFAADDED),
    (Name: 'STSTR_FAADDED'; Text: @TDoomTexts.STSTR_FAADDED),
    (Name: 'STSTR_NCON'; Text: @TDoomTexts.STSTR_NCON),
    (Name: 'STSTR_NCOFF'; Text: @TDoomTexts.STSTR_NCOFF),
    (Name: 'STSTR_BEHOLD'; Text: @TDoomTexts.STSTR_BEHOLD),
    (Name: 'STSTR_BEHOLDX'; Text: @TDoomTexts.STSTR_BEHOLDX),
    (Name: 'STSTR_CHOPPERS'; Text: @TDoomTexts.STSTR_CHOPPERS),
    (Name: 'STSTR_CLEV'; Text: @TDoomTexts.STSTR_CLEV),
    (Name: 'STSTR_WLEV'; Text: @TDoomTexts.STSTR_WLEV),
    (Name: 'STSTR_MASSACRE'; Text: @TDoomTexts.STSTR_MASSACRE),
    (Name: 'E1TEXT'; Text: @TDoomTexts.E1TEXT),
    (Name: 'E2TEXT'; Text: @TDoomTexts.E2TEXT),
    (Name: 'E3TEXT'; Text: @TDoomTexts.E3TEXT),
    (Name: 'E4TEXT'; Text: @TDoomTexts.E4TEXT),
    (Name: 'C1TEXT'; Text: @TDoomTexts.C1TEXT),
    (Name: 'C2TEXT'; Text: @TDoomTexts.C2TEXT),
    (Name: 'C3TEXT'; Text: @TDoomTexts.C3TEXT),
    (Name: 'C4TEXT'; Text: @TDoomTexts.C4TEXT),
    (Name: 'C5TEXT'; Text: @TDoomTexts.C5TEXT),
    (Name: 'C6TEXT'; Text: @TDoomTexts.C6TEXT),
    (Name: 'P1TEXT'; Text: @TDoomTexts.P1TEXT),
    (Name: 'P2TEXT'; Text: @TDoomTexts.P2TEXT),
    (Name: 'P3TEXT'; Text: @TDoomTexts.P3TEXT),
    (Name: 'P4TEXT'; Text: @TDoomTexts.P4TEXT),
    (Name: 'P5TEXT'; Text: @TDoomTexts.P5TEXT),
    (Name: 'P6TEXT'; Text: @TDoomTexts.P6TEXT),
    (Name: 'T1TEXT'; Text: @TDoomTexts.T1TEXT),
    (Name: 'T2TEXT'; Text: @TDoomTexts.T2TEXT),
    (Name: 'T3TEXT'; Text: @TDoomTexts.T3TEXT),
    (Name: 'T4TEXT'; Text: @TDoomTexts.T4TEXT),
    (Name: 'T5TEXT'; Text: @TDoomTexts.T5TEXT),
    (Name: 'T6TEXT'; Text: @TDoomTexts.T6TEXT),
    (Name: 'MSG_MODIFIEDGAME'; Text: @TDoomTexts.MSG_MODIFIEDGAME),
    (Name: 'MSG_SHAREWARE'; Text: @TDoomTexts.MSG_SHAREWARE),
    (Name: 'MSG_COMMERCIAL'; Text: @TDoomTexts.MSG_COMMERCIAL),
    (Name: 'MSG_UNDETERMINED'; Text: @TDoomTexts.MSG_UNDETERMINED));
{$TYPEDADDRESS OFF}

const
  // a text that no default has, with an escape that the DEH conversion turns into a line break
  CSentinel = 'Prova #278\nseconda riga';

class function TTestDehackedDoomTexts.NewVariables: TArray<TLegacyDoomTexts.TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CNewVariables));
  for LIndex := Low(CNewVariables) to High(CNewVariables) do
    Result[LIndex] := CNewVariables[LIndex];
end;

class function TTestDehackedDoomTexts.NameOf(const AVariables: TArray<TLegacyDoomTexts.TVariable>;
  AText: PString): string;
var
  LVariable: TLegacyDoomTexts.TVariable;
begin
  for LVariable in AVariables do
    if LVariable.Text = AText then
      Exit(LVariable.Name);
  Result := '<none>';
end;

class function TTestDehackedDoomTexts.Snapshot(const AVariables: TArray<TLegacyDoomTexts.TVariable>): TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AVariables));
  for LIndex := 0 to High(AVariables) do
    Result[LIndex] := AVariables[LIndex].Text^;
end;

class procedure TTestDehackedDoomTexts.Restore(const AVariables: TArray<TLegacyDoomTexts.TVariable>;
  const AValues: TArray<string>);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AVariables) do
    AVariables[LIndex].Text^ := AValues[LIndex];
end;

class function TTestDehackedDoomTexts.Changed(const AVariables: TArray<TLegacyDoomTexts.TVariable>;
  const ABefore: TArray<string>): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to High(AVariables) do
    if AVariables[LIndex].Text^ <> ABefore[LIndex] then
      Result := Result + AVariables[LIndex].Name + '=' + CodeUnits(AVariables[LIndex].Text^) + ';';
end;

class function TTestDehackedDoomTexts.CodeUnits(const AText: string): string;
var
  LChar: Char;
begin
  // the code units one by one: two texts that print the same but differ in a byte do not compare equal
  Result := IntToStr(Length(AText)) + ':';
  for LChar in AText do
    Result := Result + IntToHex(Ord(LChar), 4);
end;

class function TTestDehackedDoomTexts.FirstByValue(const ATexts: TArray<PString>; const AValue: string): Integer;
var
  LIndex: Integer;
begin
  // as ApplyText of TEngineDehackedApplier: the first entry whose value is the old text, then break
  for LIndex := 0 to High(ATexts) do
    if TDehackedText.StringValue(ATexts[LIndex]^) = TDehackedText.StringValue(AValue) then
      Exit(LIndex);
  Result := -1;
end;

function TTestDehackedDoomTexts.LegacyTexts: TArray<PString>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(FLegacyEntries));
  for LIndex := 0 to High(FLegacyEntries) do
    Result[LIndex] := FLegacyEntries[LIndex].Text;
end;

function TTestDehackedDoomTexts.NewTexts: TArray<PString>;
var
  LIndex: Integer;
begin
  SetLength(Result, TDoomTexts.EntryCount);
  for LIndex := 0 to TDoomTexts.EntryCount - 1 do
    Result[LIndex] := TDoomTexts.Entry(LIndex).Text;
end;

procedure TTestDehackedDoomTexts.Setup;
begin
  FLegacyVariables := TLegacyDoomTexts.Variables;
  FLegacyEntries := TLegacyDoomTexts.Entries;
  FNewVariables := NewVariables;
  FLegacySaved := Snapshot(FLegacyVariables);
  FNewSaved := Snapshot(FNewVariables);
end;

procedure TTestDehackedDoomTexts.TearDown;
begin
  // the texts are shared by the whole run: every test leaves them as it found them
  Restore(FLegacyVariables, FLegacySaved);
  Restore(FNewVariables, FNewSaved);
end;

procedure TTestDehackedDoomTexts.DovrebbeAvereLeStesseVariabiliConGliStessiValori;
var
  LIndex: Integer;
begin
  Assert.AreEqual(153, Integer(Length(FLegacyVariables)));
  Assert.AreEqual(Length(FLegacyVariables), Length(FNewVariables));
  for LIndex := 0 to High(FLegacyVariables) do
  begin
    Assert.AreEqual(FLegacyVariables[LIndex].Name, FNewVariables[LIndex].Name);
    Assert.AreEqual(CodeUnits(FLegacyVariables[LIndex].Text^), CodeUnits(FNewVariables[LIndex].Text^),
      FLegacyVariables[LIndex].Name);
  end;
end;

procedure TTestDehackedDoomTexts.DovrebbeAvereSoloTestiAscii;
var
  LVariable: TLegacyDoomTexts.TVariable;
  LChar: Char;
begin
  // they are data of the game at 8 bits kept in string: every default fits in a byte and is ASCII
  for LVariable in FNewVariables do
    for LChar in LVariable.Text^ do
      Assert.IsTrue(Ord(LChar) < 128, LVariable.Name);
end;

procedure TTestDehackedDoomTexts.DovrebbeDareGliStessiNomiNelloStessoOrdineEGruppo;
var
  LIndex: Integer;
  LEntry: TDoomTexts.TEntry;
begin
  Assert.AreEqual(152, Integer(Length(FLegacyEntries)));
  Assert.AreEqual(Integer(Length(FLegacyEntries)), TDoomTexts.EntryCount);
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    LEntry := TDoomTexts.Entry(LIndex);
    Assert.AreEqual(FLegacyEntries[LIndex].Name, LEntry.Name);
    Assert.AreEqual<Integer>(FLegacyEntries[LIndex].Run, Ord(LEntry.Group), LEntry.Name);
  end;
end;

procedure TTestDehackedDoomTexts.DovrebbeLegareOgniNomeAllaStessaVariabile;
var
  LIndex: Integer;
  LOther: Integer;
  LLegacy: TArray<PString>;
  LNew: TArray<PString>;
begin
  LLegacy := LegacyTexts;
  LNew := NewTexts;
  for LIndex := 0 to High(LLegacy) do
  begin
    Assert.AreEqual(NameOf(FLegacyVariables, LLegacy[LIndex]), NameOf(FNewVariables, LNew[LIndex]),
      FLegacyEntries[LIndex].Name);
    // the aliases (DETAILHI and DETAILHIGH...) share a variable on both sides, the other names do not
    for LOther := 0 to High(LLegacy) do
      Assert.AreEqual<Boolean>(LLegacy[LIndex] = LLegacy[LOther], LNew[LIndex] = LNew[LOther],
        FLegacyEntries[LIndex].Name + ' ' + FLegacyEntries[LOther].Name);
  end;
end;

procedure TTestDehackedDoomTexts.DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerNome;
var
  LIndex: Integer;
  LLegacyChanged: string;
  LNewChanged: string;
begin
  // [STRINGS] NAME = text: ApplyStrings writes DEH_CStringToString(text) through the pointer of the name
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    FLegacyEntries[LIndex].Text^ := TDehackedText.CStringToString(CSentinel);
    TDoomTexts.Entry(LIndex).Text^ := TDehackedText.CStringToString(CSentinel);
    LLegacyChanged := Changed(FLegacyVariables, FLegacySaved);
    LNewChanged := Changed(FNewVariables, FNewSaved);
    Assert.IsNotEmpty(LNewChanged, FLegacyEntries[LIndex].Name);
    Assert.AreEqual(LLegacyChanged, LNewChanged, FLegacyEntries[LIndex].Name);
    Restore(FLegacyVariables, FLegacySaved);
    Restore(FNewVariables, FNewSaved);
  end;
end;

procedure TTestDehackedDoomTexts.DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerTesto;
var
  LIndex: Integer;
  LLegacyFound: Integer;
  LNewFound: Integer;
  LLegacy: TArray<PString>;
  LNew: TArray<PString>;
begin
  // a [Text] block with the old text of every entry: the first entry with that value changes, on both sides
  LLegacy := LegacyTexts;
  LNew := NewTexts;
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    LLegacyFound := FirstByValue(LLegacy, LLegacy[LIndex]^);
    LNewFound := FirstByValue(LNew, LNew[LIndex]^);
    Assert.AreEqual(LLegacyFound, LNewFound, FLegacyEntries[LIndex].Name);
    LLegacy[LLegacyFound]^ := TDehackedText.CStringToString(CSentinel);
    LNew[LNewFound]^ := TDehackedText.CStringToString(CSentinel);
    Assert.AreEqual(Changed(FLegacyVariables, FLegacySaved), Changed(FNewVariables, FNewSaved),
      FLegacyEntries[LIndex].Name);
    Restore(FLegacyVariables, FLegacySaved);
    Restore(FNewVariables, FNewSaved);
  end;
end;

procedure TTestDehackedDoomTexts.DovrebbeSuperareIlControlloDellaTabella;
var
  LMessage: string;
begin
  Assert.IsTrue(TDoomTexts.TryCheckEntries(LMessage), LMessage);
  Assert.AreEqual('', LMessage);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDehackedDoomTexts);

end.
