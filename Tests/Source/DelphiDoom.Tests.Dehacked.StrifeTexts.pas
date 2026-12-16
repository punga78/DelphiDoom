{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Strife - TStrifeTexts against the         }
{  variables                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Dehacked.StrifeTexts;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections,
  DUnitX.TestFramework, d_englsh, DelphiDoom.Tests.Dehacked.StrifeTextsLegacy;

type
  /// <summary>
  ///   Issue #278: the texts of Strife that DEHACKED/BEX changes by name passed from the variables of d_englsh to
  ///   TStrifeTexts, and the DEH_AddString calls of deh_main with their addresses to the typed table of TStrifeTexts.
  ///   For every name the old mechanism (TLegacyStrifeTexts, copied from the base commit) and the new one must give
  ///   the same initial value, the same entries in the same order, the same original text and hash (DEH_GetString
  ///   of Strife searches by original text) and the same change after a replacement
  /// </summary>
  [TestFixture]
  [Category('dehacked')]
  TTestDehackedStrifeTexts = class(TObject)
  strict private
    type
      /// <summary>What DEH_AddString keeps for DEH_GetString: the entries of every hash, in insertion order</summary>
      TLookup = record
        Originals: TArray<TLegacyStrifeTexts.TOriginal>;
        Buckets: array[Byte] of TArray<Integer>;
      end;
  strict private
    FLegacyVariables: TArray<TLegacyStrifeTexts.TVariable>;
    FLegacyEntries: TArray<TLegacyStrifeTexts.TEntry>;
    FNewVariables: TArray<TLegacyStrifeTexts.TVariable>;
    FLegacySaved: TArray<string>;
    FNewSaved: TArray<string>;
    class function NewVariables: TArray<TLegacyStrifeTexts.TVariable>; static;
    class function NameOf(const AVariables: TArray<TLegacyStrifeTexts.TVariable>; AText: PString): string; static;
    class function Snapshot(const AVariables: TArray<TLegacyStrifeTexts.TVariable>): TArray<string>; static;
    class procedure Restore(const AVariables: TArray<TLegacyStrifeTexts.TVariable>;
      const AValues: TArray<string>); static;
    class function Changed(const AVariables: TArray<TLegacyStrifeTexts.TVariable>;
      const ABefore: TArray<string>): string; static;
    class function CodeUnits(const AText: string): string; static;
    class function OriginalBytes(const AOriginal: TLegacyStrifeTexts.TOriginal): string; static;
    class function FirstByValue(const ATexts: TArray<PString>; const AValue: string): Integer; static;
    class function BuildLookup(const ATexts: TArray<PString>): TLookup; static;
    class function FindByOriginal(const ALookup: TLookup; const AText: string): Integer; static;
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

    [Test]
    procedure DovrebbeDareLoStessoTestoOriginaleELoStessoHash;

    [Test]
    procedure DovrebbeTrovarePerTestoOriginaleLaStessaVoce;
  end;

implementation

uses
  DelphiDoom.Dehacked.Text;

// every variable of TStrifeTexts by its name, to read the new side by name (the class constants have no RTTI)
{$TYPEDADDRESS ON}
const
  CNewVariables: array[0..118] of TLegacyStrifeTexts.TVariable = (
    (Name: 'D_DEVSTR'; Text: @TStrifeTexts.D_DEVSTR),
    (Name: 'D_CDROM'; Text: @TStrifeTexts.D_CDROM),
    (Name: 'PRESSKEY'; Text: @TStrifeTexts.PRESSKEY),
    (Name: 'PRESSYN'; Text: @TStrifeTexts.PRESSYN),
    (Name: 'QUITMSG'; Text: @TStrifeTexts.QUITMSG),
    (Name: 'LOADNET'; Text: @TStrifeTexts.LOADNET),
    (Name: 'QLOADNET'; Text: @TStrifeTexts.QLOADNET),
    (Name: 'QSAVESPOT'; Text: @TStrifeTexts.QSAVESPOT),
    (Name: 'SAVEDEAD'; Text: @TStrifeTexts.SAVEDEAD),
    (Name: 'QSPROMPT'; Text: @TStrifeTexts.QSPROMPT),
    (Name: 'QLPROMPT'; Text: @TStrifeTexts.QLPROMPT),
    (Name: 'SNEWGAME'; Text: @TStrifeTexts.SNEWGAME),
    (Name: 'SNIGHTMARE'; Text: @TStrifeTexts.SNIGHTMARE),
    (Name: 'MSGOFF'; Text: @TStrifeTexts.MSGOFF),
    (Name: 'MSGON'; Text: @TStrifeTexts.MSGON),
    (Name: 'NETEND'; Text: @TStrifeTexts.NETEND),
    (Name: 'SENDGAME'; Text: @TStrifeTexts.SENDGAME),
    (Name: 'DOSY'; Text: @TStrifeTexts.DOSY),
    (Name: 'DETAILULTRA'; Text: @TStrifeTexts.DETAILULTRA),
    (Name: 'DETAILHI'; Text: @TStrifeTexts.DETAILHI),
    (Name: 'DETAILNORM'; Text: @TStrifeTexts.DETAILNORM),
    (Name: 'DETAILMED'; Text: @TStrifeTexts.DETAILMED),
    (Name: 'DETAILLOW'; Text: @TStrifeTexts.DETAILLOW),
    (Name: 'DETAILLOWEST'; Text: @TStrifeTexts.DETAILLOWEST),
    (Name: 'GAMMALVL0'; Text: @TStrifeTexts.GAMMALVL0),
    (Name: 'GAMMALVL1'; Text: @TStrifeTexts.GAMMALVL1),
    (Name: 'GAMMALVL2'; Text: @TStrifeTexts.GAMMALVL2),
    (Name: 'GAMMALVL3'; Text: @TStrifeTexts.GAMMALVL3),
    (Name: 'GAMMALVL4'; Text: @TStrifeTexts.GAMMALVL4),
    (Name: 'EMPTYSTRING'; Text: @TStrifeTexts.EMPTYSTRING),
    (Name: 'GOTARMOR'; Text: @TStrifeTexts.GOTARMOR),
    (Name: 'GOTMEGA'; Text: @TStrifeTexts.GOTMEGA),
    (Name: 'GOTHTHBONUS'; Text: @TStrifeTexts.GOTHTHBONUS),
    (Name: 'GOTARMBONUS'; Text: @TStrifeTexts.GOTARMBONUS),
    (Name: 'GOTSTIM'; Text: @TStrifeTexts.GOTSTIM),
    (Name: 'GOTMEDINEED'; Text: @TStrifeTexts.GOTMEDINEED),
    (Name: 'GOTMEDIKIT'; Text: @TStrifeTexts.GOTMEDIKIT),
    (Name: 'GOTSUPER'; Text: @TStrifeTexts.GOTSUPER),
    (Name: 'GOTBLUECARD'; Text: @TStrifeTexts.GOTBLUECARD),
    (Name: 'GOTYELWCARD'; Text: @TStrifeTexts.GOTYELWCARD),
    (Name: 'GOTREDCARD'; Text: @TStrifeTexts.GOTREDCARD),
    (Name: 'GOTBLUESKUL'; Text: @TStrifeTexts.GOTBLUESKUL),
    (Name: 'GOTYELWSKUL'; Text: @TStrifeTexts.GOTYELWSKUL),
    (Name: 'GOTREDSKULL'; Text: @TStrifeTexts.GOTREDSKULL),
    (Name: 'GOTINVUL'; Text: @TStrifeTexts.GOTINVUL),
    (Name: 'GOTBERSERK'; Text: @TStrifeTexts.GOTBERSERK),
    (Name: 'GOTINVIS'; Text: @TStrifeTexts.GOTINVIS),
    (Name: 'GOTSUIT'; Text: @TStrifeTexts.GOTSUIT),
    (Name: 'GOTMAP'; Text: @TStrifeTexts.GOTMAP),
    (Name: 'GOTVISOR'; Text: @TStrifeTexts.GOTVISOR),
    (Name: 'GOTMSPHERE'; Text: @TStrifeTexts.GOTMSPHERE),
    (Name: 'GOTCLIP'; Text: @TStrifeTexts.GOTCLIP),
    (Name: 'GOTCLIPBOX'; Text: @TStrifeTexts.GOTCLIPBOX),
    (Name: 'GOTROCKET'; Text: @TStrifeTexts.GOTROCKET),
    (Name: 'GOTROCKBOX'; Text: @TStrifeTexts.GOTROCKBOX),
    (Name: 'GOTCELL'; Text: @TStrifeTexts.GOTCELL),
    (Name: 'GOTCELLBOX'; Text: @TStrifeTexts.GOTCELLBOX),
    (Name: 'GOTSHELLS'; Text: @TStrifeTexts.GOTSHELLS),
    (Name: 'GOTSHELLBOX'; Text: @TStrifeTexts.GOTSHELLBOX),
    (Name: 'GOTBACKPACK'; Text: @TStrifeTexts.GOTBACKPACK),
    (Name: 'GOTBFG9000'; Text: @TStrifeTexts.GOTBFG9000),
    (Name: 'GOTCHAINGUN'; Text: @TStrifeTexts.GOTCHAINGUN),
    (Name: 'GOTCHAINSAW'; Text: @TStrifeTexts.GOTCHAINSAW),
    (Name: 'GOTLAUNCHER'; Text: @TStrifeTexts.GOTLAUNCHER),
    (Name: 'GOTPLASMA'; Text: @TStrifeTexts.GOTPLASMA),
    (Name: 'GOTSHOTGUN'; Text: @TStrifeTexts.GOTSHOTGUN),
    (Name: 'GOTSHOTGUN2'; Text: @TStrifeTexts.GOTSHOTGUN2),
    (Name: 'MSGSECRETSECTOR'; Text: @TStrifeTexts.MSGSECRETSECTOR),
    (Name: 'PD_ANY'; Text: @TStrifeTexts.PD_ANY),
    (Name: 'PD_ALL6'; Text: @TStrifeTexts.PD_ALL6),
    (Name: 'GGSAVED'; Text: @TStrifeTexts.GGSAVED),
    (Name: 'HUSTR_PLAYER1'; Text: @TStrifeTexts.HUSTR_PLAYER1),
    (Name: 'HUSTR_PLAYER2'; Text: @TStrifeTexts.HUSTR_PLAYER2),
    (Name: 'HUSTR_PLAYER3'; Text: @TStrifeTexts.HUSTR_PLAYER3),
    (Name: 'HUSTR_PLAYER4'; Text: @TStrifeTexts.HUSTR_PLAYER4),
    (Name: 'HUSTR_PLAYER5'; Text: @TStrifeTexts.HUSTR_PLAYER5),
    (Name: 'HUSTR_PLAYER6'; Text: @TStrifeTexts.HUSTR_PLAYER6),
    (Name: 'HUSTR_PLAYER7'; Text: @TStrifeTexts.HUSTR_PLAYER7),
    (Name: 'HUSTR_PLAYER8'; Text: @TStrifeTexts.HUSTR_PLAYER8),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @TStrifeTexts.HUSTR_TALKTOSELF1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @TStrifeTexts.HUSTR_TALKTOSELF2),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @TStrifeTexts.HUSTR_TALKTOSELF3),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @TStrifeTexts.HUSTR_TALKTOSELF4),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @TStrifeTexts.HUSTR_TALKTOSELF5),
    (Name: 'HUSTR_MESSAGESENT'; Text: @TStrifeTexts.HUSTR_MESSAGESENT),
    (Name: 'HUSTR_MSGU'; Text: @TStrifeTexts.HUSTR_MSGU),
    (Name: 'HUSTR_KEYGREEN'; Text: @TStrifeTexts.HUSTR_KEYGREEN),
    (Name: 'HUSTR_KEYINDIGO'; Text: @TStrifeTexts.HUSTR_KEYINDIGO),
    (Name: 'HUSTR_KEYBROWN'; Text: @TStrifeTexts.HUSTR_KEYBROWN),
    (Name: 'HUSTR_KEYRED'; Text: @TStrifeTexts.HUSTR_KEYRED),
    (Name: 'AMSTR_FOLLOWON'; Text: @TStrifeTexts.AMSTR_FOLLOWON),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @TStrifeTexts.AMSTR_FOLLOWOFF),
    (Name: 'AMSTR_GRIDON'; Text: @TStrifeTexts.AMSTR_GRIDON),
    (Name: 'AMSTR_GRIDOFF'; Text: @TStrifeTexts.AMSTR_GRIDOFF),
    (Name: 'AMSTR_ROTATEON'; Text: @TStrifeTexts.AMSTR_ROTATEON),
    (Name: 'AMSTR_ROTATEOFF'; Text: @TStrifeTexts.AMSTR_ROTATEOFF),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @TStrifeTexts.AMSTR_MARKEDSPOT),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @TStrifeTexts.AMSTR_MARKSCLEARED),
    (Name: 'STSTR_MUS'; Text: @TStrifeTexts.STSTR_MUS),
    (Name: 'STSTR_NOMUS'; Text: @TStrifeTexts.STSTR_NOMUS),
    (Name: 'STSTR_DQDON'; Text: @TStrifeTexts.STSTR_DQDON),
    (Name: 'STSTR_DQDOFF'; Text: @TStrifeTexts.STSTR_DQDOFF),
    (Name: 'STSTR_LGON'; Text: @TStrifeTexts.STSTR_LGON),
    (Name: 'STSTR_LGOFF'; Text: @TStrifeTexts.STSTR_LGOFF),
    (Name: 'STSTR_KEYSADDED'; Text: @TStrifeTexts.STSTR_KEYSADDED),
    (Name: 'STSTR_KFAADDED'; Text: @TStrifeTexts.STSTR_KFAADDED),
    (Name: 'STSTR_FAADDED'; Text: @TStrifeTexts.STSTR_FAADDED),
    (Name: 'STSTR_NCON'; Text: @TStrifeTexts.STSTR_NCON),
    (Name: 'STSTR_NCOFF'; Text: @TStrifeTexts.STSTR_NCOFF),
    (Name: 'STSTR_BEHOLD'; Text: @TStrifeTexts.STSTR_BEHOLD),
    (Name: 'STSTR_BEHOLDX'; Text: @TStrifeTexts.STSTR_BEHOLDX),
    (Name: 'STSTR_CHOPPERS'; Text: @TStrifeTexts.STSTR_CHOPPERS),
    (Name: 'STSTR_CLEV'; Text: @TStrifeTexts.STSTR_CLEV),
    (Name: 'STSTR_WLEV'; Text: @TStrifeTexts.STSTR_WLEV),
    (Name: 'STSTR_MASSACRE'; Text: @TStrifeTexts.STSTR_MASSACRE),
    (Name: 'MSG_MODIFIEDGAME'; Text: @TStrifeTexts.MSG_MODIFIEDGAME),
    (Name: 'MSG_SHAREWARE'; Text: @TStrifeTexts.MSG_SHAREWARE),
    (Name: 'MSG_COMMERCIAL'; Text: @TStrifeTexts.MSG_COMMERCIAL),
    (Name: 'MSG_UNDETERMINED'; Text: @TStrifeTexts.MSG_UNDETERMINED));
{$TYPEDADDRESS OFF}

const
  // a text that no default has, with an escape that the DEH conversion turns into a line break
  CSentinel = 'Prova #278\nseconda riga';

class function TTestDehackedStrifeTexts.NewVariables: TArray<TLegacyStrifeTexts.TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CNewVariables));
  for LIndex := Low(CNewVariables) to High(CNewVariables) do
    Result[LIndex] := CNewVariables[LIndex];
end;

class function TTestDehackedStrifeTexts.NameOf(const AVariables: TArray<TLegacyStrifeTexts.TVariable>;
  AText: PString): string;
var
  LVariable: TLegacyStrifeTexts.TVariable;
begin
  for LVariable in AVariables do
    if LVariable.Text = AText then
      Exit(LVariable.Name);
  Result := '<none>';
end;

class function TTestDehackedStrifeTexts.Snapshot(
  const AVariables: TArray<TLegacyStrifeTexts.TVariable>): TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AVariables));
  for LIndex := 0 to High(AVariables) do
    Result[LIndex] := AVariables[LIndex].Text^;
end;

class procedure TTestDehackedStrifeTexts.Restore(const AVariables: TArray<TLegacyStrifeTexts.TVariable>;
  const AValues: TArray<string>);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AVariables) do
    AVariables[LIndex].Text^ := AValues[LIndex];
end;

class function TTestDehackedStrifeTexts.Changed(const AVariables: TArray<TLegacyStrifeTexts.TVariable>;
  const ABefore: TArray<string>): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to High(AVariables) do
    if AVariables[LIndex].Text^ <> ABefore[LIndex] then
      Result := Result + AVariables[LIndex].Name + '=' + CodeUnits(AVariables[LIndex].Text^) + ';';
end;

class function TTestDehackedStrifeTexts.CodeUnits(const AText: string): string;
var
  LChar: Char;
begin
  // the code units one by one: two texts that print the same but differ in a byte do not compare equal
  Result := IntToStr(Length(AText)) + ':';
  for LChar in AText do
    Result := Result + IntToHex(Ord(LChar), 4);
end;

class function TTestDehackedStrifeTexts.OriginalBytes(const AOriginal: TLegacyStrifeTexts.TOriginal): string;
var
  LIndex: Integer;
begin
  // the length byte and the bytes of the text, as they stand in deh_string_t.original
  Result := '';
  for LIndex := 0 to Length(AOriginal) do
    Result := Result + IntToHex(Ord(AOriginal[LIndex]), 2);
end;

class function TTestDehackedStrifeTexts.FirstByValue(const ATexts: TArray<PString>; const AValue: string): Integer;
var
  LIndex: Integer;
begin
  // as ApplyText of TEngineDehackedApplier: the first entry whose value is the old text, then break
  for LIndex := 0 to High(ATexts) do
    if TDehackedText.StringValue(ATexts[LIndex]^) = TDehackedText.StringValue(AValue) then
      Exit(LIndex);
  Result := -1;
end;

class function TTestDehackedStrifeTexts.BuildLookup(const ATexts: TArray<PString>): TLookup;
var
  LIndex: Integer;
  LHash: Byte;
begin
  // as DEH_AddString of deh_main: the original text of every entry and its number in the list of its hash
  SetLength(Result.Originals, Length(ATexts));
  for LIndex := 0 to High(ATexts) do
  begin
    Result.Originals[LIndex] := TLegacyStrifeTexts.Original(ATexts[LIndex]^);
    LHash := TLegacyStrifeTexts.Hash(ATexts[LIndex]^);
    Result.Buckets[LHash] := Result.Buckets[LHash] + [LIndex];
  end;
end;

class function TTestDehackedStrifeTexts.FindByOriginal(const ALookup: TLookup; const AText: string): Integer;
var
  LNumber: Integer;
begin
  // as DEH_GetString of deh_main: the first entry of the hash of the text whose original text is the text (the
  // comparison of deh_main converts the original text to string, as this cast)
  for LNumber in ALookup.Buckets[TLegacyStrifeTexts.Hash(AText)] do
    if string(ALookup.Originals[LNumber]) = AText then
      Exit(LNumber);
  Result := -1;
end;

function TTestDehackedStrifeTexts.LegacyTexts: TArray<PString>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(FLegacyEntries));
  for LIndex := 0 to High(FLegacyEntries) do
    Result[LIndex] := FLegacyEntries[LIndex].Text;
end;

function TTestDehackedStrifeTexts.NewTexts: TArray<PString>;
var
  LIndex: Integer;
begin
  SetLength(Result, TStrifeTexts.EntryCount);
  for LIndex := 0 to TStrifeTexts.EntryCount - 1 do
    Result[LIndex] := TStrifeTexts.Entry(LIndex).Text;
end;

procedure TTestDehackedStrifeTexts.Setup;
begin
  FLegacyVariables := TLegacyStrifeTexts.Variables;
  FLegacyEntries := TLegacyStrifeTexts.Entries;
  FNewVariables := NewVariables;
  FLegacySaved := Snapshot(FLegacyVariables);
  FNewSaved := Snapshot(FNewVariables);
end;

procedure TTestDehackedStrifeTexts.TearDown;
begin
  // the texts are shared by the whole run: every test leaves them as it found them
  Restore(FLegacyVariables, FLegacySaved);
  Restore(FNewVariables, FNewSaved);
end;

procedure TTestDehackedStrifeTexts.DovrebbeAvereLeStesseVariabiliConGliStessiValori;
var
  LIndex: Integer;
begin
  Assert.AreEqual(119, Integer(Length(FLegacyVariables)));
  Assert.AreEqual(Length(FLegacyVariables), Length(FNewVariables));
  for LIndex := 0 to High(FLegacyVariables) do
  begin
    Assert.AreEqual(FLegacyVariables[LIndex].Name, FNewVariables[LIndex].Name);
    Assert.AreEqual(CodeUnits(FLegacyVariables[LIndex].Text^), CodeUnits(FNewVariables[LIndex].Text^),
      FLegacyVariables[LIndex].Name);
  end;
end;

procedure TTestDehackedStrifeTexts.DovrebbeAvereSoloTestiAscii;
var
  LVariable: TLegacyStrifeTexts.TVariable;
  LChar: Char;
begin
  // they are data of the game at 8 bits kept in string: every default fits in a byte and is ASCII
  for LVariable in FNewVariables do
    for LChar in LVariable.Text^ do
      Assert.IsTrue(Ord(LChar) < 128, LVariable.Name);
end;

procedure TTestDehackedStrifeTexts.DovrebbeDareGliStessiNomiNelloStessoOrdineEGruppo;
var
  LIndex: Integer;
  LEntry: TStrifeTexts.TEntry;
begin
  Assert.AreEqual(118, Integer(Length(FLegacyEntries)));
  Assert.AreEqual(Integer(Length(FLegacyEntries)), TStrifeTexts.EntryCount);
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    LEntry := TStrifeTexts.Entry(LIndex);
    Assert.AreEqual(FLegacyEntries[LIndex].Name, LEntry.Name);
    Assert.AreEqual<Integer>(FLegacyEntries[LIndex].Run, Ord(LEntry.Group), LEntry.Name);
  end;
end;

procedure TTestDehackedStrifeTexts.DovrebbeLegareOgniNomeAllaStessaVariabile;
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

procedure TTestDehackedStrifeTexts.DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerNome;
var
  LIndex: Integer;
  LLegacyChanged: string;
  LNewChanged: string;
begin
  // [STRINGS] NAME = text: ApplyStrings writes DEH_CStringToString(text) through the pointer of the name
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    FLegacyEntries[LIndex].Text^ := TDehackedText.CStringToString(CSentinel);
    TStrifeTexts.Entry(LIndex).Text^ := TDehackedText.CStringToString(CSentinel);
    LLegacyChanged := Changed(FLegacyVariables, FLegacySaved);
    LNewChanged := Changed(FNewVariables, FNewSaved);
    Assert.IsNotEmpty(LNewChanged, FLegacyEntries[LIndex].Name);
    Assert.AreEqual(LLegacyChanged, LNewChanged, FLegacyEntries[LIndex].Name);
    Restore(FLegacyVariables, FLegacySaved);
    Restore(FNewVariables, FNewSaved);
  end;
end;

procedure TTestDehackedStrifeTexts.DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerTesto;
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

procedure TTestDehackedStrifeTexts.DovrebbeSuperareIlControlloDellaTabella;
var
  LMessage: string;
begin
  Assert.IsTrue(TStrifeTexts.TryCheckEntries(LMessage), LMessage);
  Assert.AreEqual('', LMessage);
end;

procedure TTestDehackedStrifeTexts.DovrebbeDareLoStessoTestoOriginaleELoStessoHash;
var
  LIndex: Integer;
  LLegacy: TArray<PString>;
  LNew: TArray<PString>;
  LTruncated: Integer;
begin
  // DEH_AddString takes the original text and the hash from the value of the variable when the entry is added
  LLegacy := LegacyTexts;
  LNew := NewTexts;
  LTruncated := 0;
  for LIndex := 0 to High(LLegacy) do
  begin
    Assert.AreEqual(OriginalBytes(TLegacyStrifeTexts.Original(LLegacy[LIndex]^)),
      OriginalBytes(TLegacyStrifeTexts.Original(LNew[LIndex]^)), FLegacyEntries[LIndex].Name);
    Assert.AreEqual<Integer>(TLegacyStrifeTexts.Hash(LLegacy[LIndex]^), TLegacyStrifeTexts.Hash(LNew[LIndex]^),
      FLegacyEntries[LIndex].Name);
    if Length(LNew[LIndex]^) > 255 then
      Inc(LTruncated);
  end;
  // the texts of MSG_MODIFIEDGAME and MSG_COMMERCIAL do not fit in the 255 characters of the original text, as before
  Assert.AreEqual(2, LTruncated);
end;

procedure TTestDehackedStrifeTexts.DovrebbeTrovarePerTestoOriginaleLaStessaVoce;
var
  LIndex: Integer;
  LHash: Integer;
  LLegacy: TArray<PString>;
  LNew: TArray<PString>;
  LLegacyLookup: TLookup;
  LNewLookup: TLookup;
  LLegacyFound: Integer;
  LNewFound: Integer;
  LText: string;
begin
  LLegacy := LegacyTexts;
  LNew := NewTexts;
  LLegacyLookup := BuildLookup(LLegacy);
  LNewLookup := BuildLookup(LNew);
  // the same entries under every hash, in the same order of insertion
  for LHash := Low(Byte) to High(Byte) do
  begin
    Assert.AreEqual(Length(LLegacyLookup.Buckets[LHash]), Length(LNewLookup.Buckets[LHash]), IntToStr(LHash));
    for LIndex := 0 to High(LLegacyLookup.Buckets[LHash]) do
      Assert.AreEqual(LLegacyLookup.Buckets[LHash][LIndex], LNewLookup.Buckets[LHash][LIndex], IntToStr(LHash));
  end;
  for LIndex := 0 to High(LLegacy) do
  begin
    LText := LLegacy[LIndex]^;
    LLegacyFound := FindByOriginal(LLegacyLookup, LText);
    LNewFound := FindByOriginal(LNewLookup, LNew[LIndex]^);
    // DEH_GetString gives the first entry of the hash with that original text (an alias gives its first name)
    Assert.AreEqual(LLegacyFound, LNewFound, FLegacyEntries[LIndex].Name);
    if LLegacyFound < 0 then
      Continue;
    Assert.AreEqual(NameOf(FLegacyVariables, LLegacy[LLegacyFound]), NameOf(FNewVariables, LNew[LNewFound]),
      FLegacyEntries[LIndex].Name);
    // after a replacement by name DEH_GetString of the original text gives the new value of the same variable
    LLegacy[LIndex]^ := TDehackedText.CStringToString(CSentinel);
    LNew[LIndex]^ := TDehackedText.CStringToString(CSentinel);
    Assert.AreEqual(CodeUnits(LLegacy[FindByOriginal(LLegacyLookup, LText)]^),
      CodeUnits(LNew[FindByOriginal(LNewLookup, LText)]^), FLegacyEntries[LIndex].Name);
    Restore(FLegacyVariables, FLegacySaved);
    Restore(FNewVariables, FNewSaved);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDehackedStrifeTexts);

end.
