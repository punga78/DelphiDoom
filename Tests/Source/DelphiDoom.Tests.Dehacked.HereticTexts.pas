{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the texts of Heretic - THereticTexts vs the variables  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Dehacked.HereticTexts;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections,
  DUnitX.TestFramework, h_strings, DelphiDoom.Tests.Dehacked.HereticTextsLegacy;

type
  /// <summary>
  ///   Issue #278: the texts of Heretic that DEHACKED/BEX changes by name passed from the variables of h_strings to
  ///   THereticTexts, and the DEH_AddString calls of deh_main with their addresses to the typed table of THereticTexts.
  ///   For every name the old mechanism (TLegacyHereticTexts, copied from the base commit) and the new one must give
  ///   the same initial value, the same entries in the same order and the same change after a replacement
  /// </summary>
  [TestFixture]
  [Category('dehacked')]
  TTestDehackedHereticTexts = class(TObject)
  strict private
    FLegacyVariables: TArray<TLegacyHereticTexts.TVariable>;
    FLegacyEntries: TArray<TLegacyHereticTexts.TEntry>;
    FNewVariables: TArray<TLegacyHereticTexts.TVariable>;
    FLegacySaved: TArray<string>;
    FNewSaved: TArray<string>;
    class function NewVariables: TArray<TLegacyHereticTexts.TVariable>; static;
    class function NameOf(const AVariables: TArray<TLegacyHereticTexts.TVariable>; AText: PString): string; static;
    class function Snapshot(const AVariables: TArray<TLegacyHereticTexts.TVariable>): TArray<string>; static;
    class procedure Restore(const AVariables: TArray<TLegacyHereticTexts.TVariable>;
      const AValues: TArray<string>); static;
    class function Changed(const AVariables: TArray<TLegacyHereticTexts.TVariable>;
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

// every variable of THereticTexts by its name, to read the new side by name (the class constants have no RTTI)
{$TYPEDADDRESS ON}
const
  CNewVariables: array[0..147] of TLegacyHereticTexts.TVariable = (
    (Name: 'SAVEGAMENAME'; Text: @THereticTexts.SAVEGAMENAME),
    (Name: 'D_DEVSTR'; Text: @THereticTexts.D_DEVSTR),
    (Name: 'D_CDROM'; Text: @THereticTexts.D_CDROM),
    (Name: 'PRESSKEY'; Text: @THereticTexts.PRESSKEY),
    (Name: 'PRESSYN'; Text: @THereticTexts.PRESSYN),
    (Name: 'QUITMSG'; Text: @THereticTexts.QUITMSG),
    (Name: 'LOADNET'; Text: @THereticTexts.LOADNET),
    (Name: 'QLOADNET'; Text: @THereticTexts.QLOADNET),
    (Name: 'QSAVESPOT'; Text: @THereticTexts.QSAVESPOT),
    (Name: 'SAVEDEAD'; Text: @THereticTexts.SAVEDEAD),
    (Name: 'QSPROMPT'; Text: @THereticTexts.QSPROMPT),
    (Name: 'QLPROMPT'; Text: @THereticTexts.QLPROMPT),
    (Name: 'SNEWGAME'; Text: @THereticTexts.SNEWGAME),
    (Name: 'SNIGHTMARE'; Text: @THereticTexts.SNIGHTMARE),
    (Name: 'SWSTRING'; Text: @THereticTexts.SWSTRING),
    (Name: 'MSGOFF'; Text: @THereticTexts.MSGOFF),
    (Name: 'MSGON'; Text: @THereticTexts.MSGON),
    (Name: 'NETEND'; Text: @THereticTexts.NETEND),
    (Name: 'SENDGAME'; Text: @THereticTexts.SENDGAME),
    (Name: 'DOSY'; Text: @THereticTexts.DOSY),
    (Name: 'DETAILULTRA'; Text: @THereticTexts.DETAILULTRA),
    (Name: 'DETAILHI'; Text: @THereticTexts.DETAILHI),
    (Name: 'DETAILNORM'; Text: @THereticTexts.DETAILNORM),
    (Name: 'DETAILMED'; Text: @THereticTexts.DETAILMED),
    (Name: 'DETAILLOW'; Text: @THereticTexts.DETAILLOW),
    (Name: 'DETAILLOWEST'; Text: @THereticTexts.DETAILLOWEST),
    (Name: 'GAMMALVL0'; Text: @THereticTexts.GAMMALVL0),
    (Name: 'GAMMALVL1'; Text: @THereticTexts.GAMMALVL1),
    (Name: 'GAMMALVL2'; Text: @THereticTexts.GAMMALVL2),
    (Name: 'GAMMALVL3'; Text: @THereticTexts.GAMMALVL3),
    (Name: 'GAMMALVL4'; Text: @THereticTexts.GAMMALVL4),
    (Name: 'EMPTYSTRING'; Text: @THereticTexts.EMPTYSTRING),
    (Name: 'TXT_GOTBLUEKEY'; Text: @THereticTexts.TXT_GOTBLUEKEY),
    (Name: 'TXT_GOTYELLOWKEY'; Text: @THereticTexts.TXT_GOTYELLOWKEY),
    (Name: 'TXT_GOTGREENKEY'; Text: @THereticTexts.TXT_GOTGREENKEY),
    (Name: 'TXT_ARTIHEALTH'; Text: @THereticTexts.TXT_ARTIHEALTH),
    (Name: 'TXT_ARTIFLY'; Text: @THereticTexts.TXT_ARTIFLY),
    (Name: 'TXT_ARTIINVULNERABILITY'; Text: @THereticTexts.TXT_ARTIINVULNERABILITY),
    (Name: 'TXT_ARTITOMEOFPOWER'; Text: @THereticTexts.TXT_ARTITOMEOFPOWER),
    (Name: 'TXT_ARTIINVISIBILITY'; Text: @THereticTexts.TXT_ARTIINVISIBILITY),
    (Name: 'TXT_ARTIEGG'; Text: @THereticTexts.TXT_ARTIEGG),
    (Name: 'TXT_ARTISUPERHEALTH'; Text: @THereticTexts.TXT_ARTISUPERHEALTH),
    (Name: 'TXT_ARTITORCH'; Text: @THereticTexts.TXT_ARTITORCH),
    (Name: 'TXT_ARTIFIREBOMB'; Text: @THereticTexts.TXT_ARTIFIREBOMB),
    (Name: 'TXT_ARTITELEPORT'; Text: @THereticTexts.TXT_ARTITELEPORT),
    (Name: 'TXT_ARTIALL'; Text: @THereticTexts.TXT_ARTIALL),
    (Name: 'TXT_ITEMHEALTH'; Text: @THereticTexts.TXT_ITEMHEALTH),
    (Name: 'TXT_ITEMBAGOFHOLDING'; Text: @THereticTexts.TXT_ITEMBAGOFHOLDING),
    (Name: 'TXT_ITEMSHIELD1'; Text: @THereticTexts.TXT_ITEMSHIELD1),
    (Name: 'TXT_ITEMSHIELD2'; Text: @THereticTexts.TXT_ITEMSHIELD2),
    (Name: 'TXT_ITEMSUPERMAP'; Text: @THereticTexts.TXT_ITEMSUPERMAP),
    (Name: 'TXT_AMMOGOLDWAND1'; Text: @THereticTexts.TXT_AMMOGOLDWAND1),
    (Name: 'TXT_AMMOGOLDWAND2'; Text: @THereticTexts.TXT_AMMOGOLDWAND2),
    (Name: 'TXT_AMMOMACE1'; Text: @THereticTexts.TXT_AMMOMACE1),
    (Name: 'TXT_AMMOMACE2'; Text: @THereticTexts.TXT_AMMOMACE2),
    (Name: 'TXT_AMMOCROSSBOW1'; Text: @THereticTexts.TXT_AMMOCROSSBOW1),
    (Name: 'TXT_AMMOCROSSBOW2'; Text: @THereticTexts.TXT_AMMOCROSSBOW2),
    (Name: 'TXT_AMMOBLASTER1'; Text: @THereticTexts.TXT_AMMOBLASTER1),
    (Name: 'TXT_AMMOBLASTER2'; Text: @THereticTexts.TXT_AMMOBLASTER2),
    (Name: 'TXT_AMMOSKULLROD1'; Text: @THereticTexts.TXT_AMMOSKULLROD1),
    (Name: 'TXT_AMMOSKULLROD2'; Text: @THereticTexts.TXT_AMMOSKULLROD2),
    (Name: 'TXT_AMMOPHOENIXROD1'; Text: @THereticTexts.TXT_AMMOPHOENIXROD1),
    (Name: 'TXT_AMMOPHOENIXROD2'; Text: @THereticTexts.TXT_AMMOPHOENIXROD2),
    (Name: 'TXT_WPNMACE'; Text: @THereticTexts.TXT_WPNMACE),
    (Name: 'TXT_WPNCROSSBOW'; Text: @THereticTexts.TXT_WPNCROSSBOW),
    (Name: 'TXT_WPNBLASTER'; Text: @THereticTexts.TXT_WPNBLASTER),
    (Name: 'TXT_WPNSKULLROD'; Text: @THereticTexts.TXT_WPNSKULLROD),
    (Name: 'TXT_WPNPHOENIXROD'; Text: @THereticTexts.TXT_WPNPHOENIXROD),
    (Name: 'TXT_WPNGAUNTLETS'; Text: @THereticTexts.TXT_WPNGAUNTLETS),
    (Name: 'TXT_CHEATGODON'; Text: @THereticTexts.TXT_CHEATGODON),
    (Name: 'TXT_CHEATGODOFF'; Text: @THereticTexts.TXT_CHEATGODOFF),
    (Name: 'TXT_CHEATNOCLIPON'; Text: @THereticTexts.TXT_CHEATNOCLIPON),
    (Name: 'TXT_CHEATNOCLIPOFF'; Text: @THereticTexts.TXT_CHEATNOCLIPOFF),
    (Name: 'TXT_CHEATWEAPONS'; Text: @THereticTexts.TXT_CHEATWEAPONS),
    (Name: 'TXT_CHEATFLIGHTON'; Text: @THereticTexts.TXT_CHEATFLIGHTON),
    (Name: 'TXT_CHEATFLIGHTOFF'; Text: @THereticTexts.TXT_CHEATFLIGHTOFF),
    (Name: 'TXT_CHEATPOWERON'; Text: @THereticTexts.TXT_CHEATPOWERON),
    (Name: 'TXT_CHEATPOWEROFF'; Text: @THereticTexts.TXT_CHEATPOWEROFF),
    (Name: 'TXT_CHEATHEALTH'; Text: @THereticTexts.TXT_CHEATHEALTH),
    (Name: 'TXT_CHEATKEYS'; Text: @THereticTexts.TXT_CHEATKEYS),
    (Name: 'TXT_CHEATSOUNDON'; Text: @THereticTexts.TXT_CHEATSOUNDON),
    (Name: 'TXT_CHEATSOUNDOFF'; Text: @THereticTexts.TXT_CHEATSOUNDOFF),
    (Name: 'TXT_CHEATTICKERON'; Text: @THereticTexts.TXT_CHEATTICKERON),
    (Name: 'TXT_CHEATTICKEROFF'; Text: @THereticTexts.TXT_CHEATTICKEROFF),
    (Name: 'TXT_CHEATARTIFACTS1'; Text: @THereticTexts.TXT_CHEATARTIFACTS1),
    (Name: 'TXT_CHEATARTIFACTS2'; Text: @THereticTexts.TXT_CHEATARTIFACTS2),
    (Name: 'TXT_CHEATARTIFACTS3'; Text: @THereticTexts.TXT_CHEATARTIFACTS3),
    (Name: 'TXT_CHEATARTIFACTSFAIL'; Text: @THereticTexts.TXT_CHEATARTIFACTSFAIL),
    (Name: 'TXT_CHEATWARP'; Text: @THereticTexts.TXT_CHEATWARP),
    (Name: 'TXT_CHEATSCREENSHOT'; Text: @THereticTexts.TXT_CHEATSCREENSHOT),
    (Name: 'TXT_CHEATCHICKENON'; Text: @THereticTexts.TXT_CHEATCHICKENON),
    (Name: 'TXT_CHEATCHICKENOFF'; Text: @THereticTexts.TXT_CHEATCHICKENOFF),
    (Name: 'TXT_CHEATMASSACRE'; Text: @THereticTexts.TXT_CHEATMASSACRE),
    (Name: 'TXT_CHEATIDDQD'; Text: @THereticTexts.TXT_CHEATIDDQD),
    (Name: 'TXT_CHEATIDKFA'; Text: @THereticTexts.TXT_CHEATIDKFA),
    (Name: 'MSGSECRETSECTOR'; Text: @THereticTexts.MSGSECRETSECTOR),
    (Name: 'TXT_NEEDBLUEKEY'; Text: @THereticTexts.TXT_NEEDBLUEKEY),
    (Name: 'TXT_NEEDGREENKEY'; Text: @THereticTexts.TXT_NEEDGREENKEY),
    (Name: 'TXT_NEEDYELLOWKEY'; Text: @THereticTexts.TXT_NEEDYELLOWKEY),
    (Name: 'GGSAVED'; Text: @THereticTexts.GGSAVED),
    (Name: 'HUSTR_TALKTOSELF1'; Text: @THereticTexts.HUSTR_TALKTOSELF1),
    (Name: 'HUSTR_TALKTOSELF2'; Text: @THereticTexts.HUSTR_TALKTOSELF2),
    (Name: 'HUSTR_TALKTOSELF3'; Text: @THereticTexts.HUSTR_TALKTOSELF3),
    (Name: 'HUSTR_TALKTOSELF4'; Text: @THereticTexts.HUSTR_TALKTOSELF4),
    (Name: 'HUSTR_TALKTOSELF5'; Text: @THereticTexts.HUSTR_TALKTOSELF5),
    (Name: 'HUSTR_MESSAGESENT'; Text: @THereticTexts.HUSTR_MESSAGESENT),
    (Name: 'HUSTR_MSGU'; Text: @THereticTexts.HUSTR_MSGU),
    (Name: 'HUSTR_PLRGREEN'; Text: @THereticTexts.HUSTR_PLRGREEN),
    (Name: 'HUSTR_PLRINDIGO'; Text: @THereticTexts.HUSTR_PLRINDIGO),
    (Name: 'HUSTR_PLRBROWN'; Text: @THereticTexts.HUSTR_PLRBROWN),
    (Name: 'HUSTR_PLRRED'; Text: @THereticTexts.HUSTR_PLRRED),
    (Name: 'HUSTR_KEYGREEN'; Text: @THereticTexts.HUSTR_KEYGREEN),
    (Name: 'HUSTR_KEYINDIGO'; Text: @THereticTexts.HUSTR_KEYINDIGO),
    (Name: 'HUSTR_KEYBROWN'; Text: @THereticTexts.HUSTR_KEYBROWN),
    (Name: 'HUSTR_KEYRED'; Text: @THereticTexts.HUSTR_KEYRED),
    (Name: 'AMSTR_FOLLOWON'; Text: @THereticTexts.AMSTR_FOLLOWON),
    (Name: 'AMSTR_FOLLOWOFF'; Text: @THereticTexts.AMSTR_FOLLOWOFF),
    (Name: 'AMSTR_GRIDON'; Text: @THereticTexts.AMSTR_GRIDON),
    (Name: 'AMSTR_GRIDOFF'; Text: @THereticTexts.AMSTR_GRIDOFF),
    (Name: 'AMSTR_ROTATEON'; Text: @THereticTexts.AMSTR_ROTATEON),
    (Name: 'AMSTR_ROTATEOFF'; Text: @THereticTexts.AMSTR_ROTATEOFF),
    (Name: 'AMSTR_MARKEDSPOT'; Text: @THereticTexts.AMSTR_MARKEDSPOT),
    (Name: 'AMSTR_MARKSCLEARED'; Text: @THereticTexts.AMSTR_MARKSCLEARED),
    (Name: 'STSTR_MUS'; Text: @THereticTexts.STSTR_MUS),
    (Name: 'STSTR_NOMUS'; Text: @THereticTexts.STSTR_NOMUS),
    (Name: 'STSTR_LGON'; Text: @THereticTexts.STSTR_LGON),
    (Name: 'STSTR_LGOFF'; Text: @THereticTexts.STSTR_LGOFF),
    (Name: 'STSTR_KFAADDED'; Text: @THereticTexts.STSTR_KFAADDED),
    (Name: 'STSTR_FAADDED'; Text: @THereticTexts.STSTR_FAADDED),
    (Name: 'STSTR_NCON'; Text: @THereticTexts.STSTR_NCON),
    (Name: 'STSTR_NCOFF'; Text: @THereticTexts.STSTR_NCOFF),
    (Name: 'STSTR_CHOPPERS'; Text: @THereticTexts.STSTR_CHOPPERS),
    (Name: 'STSTR_CLEV'; Text: @THereticTexts.STSTR_CLEV),
    (Name: 'STSTR_WLEV'; Text: @THereticTexts.STSTR_WLEV),
    (Name: 'E1TEXT'; Text: @THereticTexts.E1TEXT),
    (Name: 'E2TEXT'; Text: @THereticTexts.E2TEXT),
    (Name: 'E3TEXT'; Text: @THereticTexts.E3TEXT),
    (Name: 'E4TEXT'; Text: @THereticTexts.E4TEXT),
    (Name: 'E5TEXT'; Text: @THereticTexts.E5TEXT),
    (Name: 'MSG_MODIFIEDGAME'; Text: @THereticTexts.MSG_MODIFIEDGAME),
    (Name: 'MSG_SHAREWARE'; Text: @THereticTexts.MSG_SHAREWARE),
    (Name: 'MSG_COMMERCIAL'; Text: @THereticTexts.MSG_COMMERCIAL),
    (Name: 'MSG_UNDETERMINED'; Text: @THereticTexts.MSG_UNDETERMINED),
    (Name: 'startmsg[0]'; Text: @THereticTexts.startmsg[0]),
    (Name: 'startmsg[1]'; Text: @THereticTexts.startmsg[1]),
    (Name: 'startmsg[2]'; Text: @THereticTexts.startmsg[2]),
    (Name: 'startmsg[3]'; Text: @THereticTexts.startmsg[3]),
    (Name: 'startmsg[4]'; Text: @THereticTexts.startmsg[4]));
{$TYPEDADDRESS OFF}

const
  // a text that no default has, with an escape that the DEH conversion turns into a line break
  CSentinel = 'Prova #278\nseconda riga';

class function TTestDehackedHereticTexts.NewVariables: TArray<TLegacyHereticTexts.TVariable>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(CNewVariables));
  for LIndex := Low(CNewVariables) to High(CNewVariables) do
    Result[LIndex] := CNewVariables[LIndex];
end;

class function TTestDehackedHereticTexts.NameOf(const AVariables: TArray<TLegacyHereticTexts.TVariable>;
  AText: PString): string;
var
  LVariable: TLegacyHereticTexts.TVariable;
begin
  for LVariable in AVariables do
    if LVariable.Text = AText then
      Exit(LVariable.Name);
  Result := '<none>';
end;

class function TTestDehackedHereticTexts.Snapshot(const AVariables: TArray<TLegacyHereticTexts.TVariable>): TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(AVariables));
  for LIndex := 0 to High(AVariables) do
    Result[LIndex] := AVariables[LIndex].Text^;
end;

class procedure TTestDehackedHereticTexts.Restore(const AVariables: TArray<TLegacyHereticTexts.TVariable>;
  const AValues: TArray<string>);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AVariables) do
    AVariables[LIndex].Text^ := AValues[LIndex];
end;

class function TTestDehackedHereticTexts.Changed(const AVariables: TArray<TLegacyHereticTexts.TVariable>;
  const ABefore: TArray<string>): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to High(AVariables) do
    if AVariables[LIndex].Text^ <> ABefore[LIndex] then
      Result := Result + AVariables[LIndex].Name + '=' + CodeUnits(AVariables[LIndex].Text^) + ';';
end;

class function TTestDehackedHereticTexts.CodeUnits(const AText: string): string;
var
  LChar: Char;
begin
  // the code units one by one: two texts that print the same but differ in a byte do not compare equal
  Result := IntToStr(Length(AText)) + ':';
  for LChar in AText do
    Result := Result + IntToHex(Ord(LChar), 4);
end;

class function TTestDehackedHereticTexts.FirstByValue(const ATexts: TArray<PString>; const AValue: string): Integer;
var
  LIndex: Integer;
begin
  // as ApplyText of TEngineDehackedApplier: the first entry whose value is the old text, then break
  for LIndex := 0 to High(ATexts) do
    if TDehackedText.StringValue(ATexts[LIndex]^) = TDehackedText.StringValue(AValue) then
      Exit(LIndex);
  Result := -1;
end;

function TTestDehackedHereticTexts.LegacyTexts: TArray<PString>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(FLegacyEntries));
  for LIndex := 0 to High(FLegacyEntries) do
    Result[LIndex] := FLegacyEntries[LIndex].Text;
end;

function TTestDehackedHereticTexts.NewTexts: TArray<PString>;
var
  LIndex: Integer;
begin
  SetLength(Result, THereticTexts.EntryCount);
  for LIndex := 0 to THereticTexts.EntryCount - 1 do
    Result[LIndex] := THereticTexts.Entry(LIndex).Text;
end;

procedure TTestDehackedHereticTexts.Setup;
begin
  FLegacyVariables := TLegacyHereticTexts.Variables;
  FLegacyEntries := TLegacyHereticTexts.Entries;
  FNewVariables := NewVariables;
  FLegacySaved := Snapshot(FLegacyVariables);
  FNewSaved := Snapshot(FNewVariables);
end;

procedure TTestDehackedHereticTexts.TearDown;
begin
  // the texts are shared by the whole run: every test leaves them as it found them
  Restore(FLegacyVariables, FLegacySaved);
  Restore(FNewVariables, FNewSaved);
end;

procedure TTestDehackedHereticTexts.DovrebbeAvereLeStesseVariabiliConGliStessiValori;
var
  LIndex: Integer;
begin
  Assert.AreEqual(148, Integer(Length(FLegacyVariables)));
  Assert.AreEqual(Length(FLegacyVariables), Length(FNewVariables));
  for LIndex := 0 to High(FLegacyVariables) do
  begin
    Assert.AreEqual(FLegacyVariables[LIndex].Name, FNewVariables[LIndex].Name);
    Assert.AreEqual(CodeUnits(FLegacyVariables[LIndex].Text^), CodeUnits(FNewVariables[LIndex].Text^),
      FLegacyVariables[LIndex].Name);
  end;
end;

procedure TTestDehackedHereticTexts.DovrebbeAvereSoloTestiAscii;
var
  LVariable: TLegacyHereticTexts.TVariable;
  LChar: Char;
begin
  // they are data of the game at 8 bits kept in string: every default fits in a byte and is ASCII
  for LVariable in FNewVariables do
    for LChar in LVariable.Text^ do
      Assert.IsTrue(Ord(LChar) < 128, LVariable.Name);
end;

procedure TTestDehackedHereticTexts.DovrebbeDareGliStessiNomiNelloStessoOrdineEGruppo;
var
  LIndex: Integer;
  LEntry: THereticTexts.TEntry;
begin
  Assert.AreEqual(149, Integer(Length(FLegacyEntries)));
  Assert.AreEqual(Integer(Length(FLegacyEntries)), THereticTexts.EntryCount);
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    LEntry := THereticTexts.Entry(LIndex);
    Assert.AreEqual(FLegacyEntries[LIndex].Name, LEntry.Name);
    Assert.AreEqual<Integer>(FLegacyEntries[LIndex].Run, Ord(LEntry.Group), LEntry.Name);
  end;
end;

procedure TTestDehackedHereticTexts.DovrebbeLegareOgniNomeAllaStessaVariabile;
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

procedure TTestDehackedHereticTexts.DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerNome;
var
  LIndex: Integer;
  LLegacyChanged: string;
  LNewChanged: string;
begin
  // [STRINGS] NAME = text: ApplyStrings writes DEH_CStringToString(text) through the pointer of the name
  for LIndex := 0 to High(FLegacyEntries) do
  begin
    FLegacyEntries[LIndex].Text^ := TDehackedText.CStringToString(CSentinel);
    THereticTexts.Entry(LIndex).Text^ := TDehackedText.CStringToString(CSentinel);
    LLegacyChanged := Changed(FLegacyVariables, FLegacySaved);
    LNewChanged := Changed(FNewVariables, FNewSaved);
    Assert.IsNotEmpty(LNewChanged, FLegacyEntries[LIndex].Name);
    Assert.AreEqual(LLegacyChanged, LNewChanged, FLegacyEntries[LIndex].Name);
    Restore(FLegacyVariables, FLegacySaved);
    Restore(FNewVariables, FNewSaved);
  end;
end;

procedure TTestDehackedHereticTexts.DovrebbeCambiareLeStesseVariabiliConUnaSostituzionePerTesto;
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

procedure TTestDehackedHereticTexts.DovrebbeSuperareIlControlloDellaTabella;
var
  LMessage: string;
begin
  Assert.IsTrue(THereticTexts.TryCheckEntries(LMessage), LMessage);
  Assert.AreEqual('', LMessage);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDehackedHereticTexts);

end.