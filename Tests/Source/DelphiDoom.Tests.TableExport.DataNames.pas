{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - names of the enumerations    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.DataNames;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf,
  DelphiDoom.Tests.TableExport.Fakes;

type
  /// <summary>
  ///   The sections NAMES of the DDTABLES text (issue #272, slice 7): the names of the values of the
  ///   enumerations of the engine, written, read back and turned by the generator of the unit of the data
  ///   into the compiler checks of the enumerations of the game
  /// </summary>
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportDataNames = class(TObject)
  strict private
    FThings: TFakeThings;
    FThingsIntf: IExportThingSource;
    FStates: TFakeStates;
    FStatesIntf: IExportStateSource;
    FSounds: TFakeSounds;
    FSoundsIntf: IExportSoundSource;
    FNamesIntf: IExportEnumNames;
    function Write(const AEnums: IExportEnumNames): string;
    function ReadNames(const AText: string): IExportEnumNames;
    function Generate(const AEnums: IExportEnumNames): string;
    procedure ExpectError(const AText, AMessagePart: string);
    function SmallText(const ANames: string): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestDovrebbeScrivereUnaSezionePerOgniEnumerazioneConValori;
    [Test]
    procedure TestDovrebbeNonCambiareIlTestoSenzaNomi;
    [Test]
    procedure TestDovrebbeRileggereINomiUgualiAQuelliScritti;
    [Test]
    procedure TestDovrebbeDareZeroNomiSenzaLeSezioni;
    [Test]
    procedure TestDovrebbeRileggereINomiConTabECaratteriSpeciali;
    [Test]
    procedure TestDovrebbeRifiutareUnaEnumerazioneSconosciuta;
    [Test]
    procedure TestDovrebbeRifiutareUnaEnumerazioneDueVolte;
    [Test]
    procedure TestDovrebbeRifiutareUnConteggioNegativo;
    [Test]
    procedure TestDovrebbeRifiutareNomiTroncati;
    [Test]
    procedure TestDovrebbeRifiutareUnNumeroDiNomiNonValido;
    [Test]
    procedure TestDovrebbeDareIlNomeDiOgniEnumerazioneEIlRitorno;
    [Test]
    procedure TestDovrebbeRifiutareUnNomeFuoriDaiValori;
    [Test]
    procedure TestDovrebbeScrivereINomiConLoStrumento;
    [Test]
    procedure TestDovrebbeConfrontareSenzaGuardareINomi;
    [Test]
    procedure TestDovrebbeScrivereIlControlloDiOgniValoreEDelConteggio;
    [Test]
    procedure TestDovrebbeControllareSoloLeEnumerazioniDeiDati;
    [Test]
    procedure TestDovrebbeNonScrivereControlliSenzaNomi;
    [Test]
    procedure TestDovrebbeSpezzareIControlliLunghiSenzaPerdereValori;
    [Test]
    procedure TestDovrebbeRifiutareINomiMancanti;
  end;

implementation

uses
  System.Classes, DelphiDoom.TableExport.DataFormat, DelphiDoom.TableExport.DataWriter,
  DelphiDoom.TableExport.DataReader, DelphiDoom.TableExport.DataComparer, DelphiDoom.TableExport.Factory,
  DelphiDoom.TableExport.Profile, DelphiDoom.TableExport.DataFiles.Intf, DelphiDoom.TableExport.DataTool.Intf;

type
  /// <summary>Names that the test sets for each enumeration; an enumeration without names has none</summary>
  TFakeEnumNames = class(TInterfacedObject, IExportEnumNames)
  strict private
    FNames: array[TExportEnum] of TArray<string>;
  public
    /// <summary>Sets the names of an enumeration</summary>
    procedure SetNames(AKind: TExportEnum; const ANames: TArray<string>);
    /// <summary>How many names the enumeration has</summary>
    function Count(AKind: TExportEnum): Integer;
    /// <summary>A name of the enumeration</summary>
    function Name(AKind: TExportEnum; AOrdinal: Integer): string;
  end;

procedure TFakeEnumNames.SetNames(AKind: TExportEnum; const ANames: TArray<string>);
begin
  FNames[AKind] := ANames;
end;

function TFakeEnumNames.Count(AKind: TExportEnum): Integer;
begin
  Result := Length(FNames[AKind]);
end;

function TFakeEnumNames.Name(AKind: TExportEnum; AOrdinal: Integer): string;
begin
  Result := FNames[AKind][AOrdinal];
end;

{ TTestTableExportDataNames }

procedure TTestTableExportDataNames.Setup;
var
  LNames: TFakeEnumNames;
begin
  FThings := TFakeThings.Create;
  FThingsIntf := FThings;
  FThings.Items.Add(TFakeThings.Blank('Player'));
  FStates := TFakeStates.Create;
  FStatesIntf := FStates;
  FStates.Sprites.Add('TROO');
  FStates.AddState('TROO', 0, -1, 0);
  FStates.Names.Add('S_NULL');
  FSounds := TFakeSounds.Create;
  FSoundsIntf := FSounds;
  FSounds.AddSound('none', 0, -1);
  FSounds.AddSong('', '');
  LNames := TFakeEnumNames.Create;
  FNamesIntf := LNames;
  LNames.SetNames(eeState, ['S_NULL', 'S_LIGHTDONE', 'S_PUNCH']);
  LNames.SetNames(eeSprite, ['SPR_TROO', 'SPR_SHTG']);
  LNames.SetNames(eeMobj, ['MT_PLAYER']);
  LNames.SetNames(eeSound, ['sfx_None', 'sfx_pistol']);
  LNames.SetNames(eeMusic, ['mus_None', 'mus_e1m1']);
  LNames.SetNames(eeGender, ['gender_Default', 'gender_Male']);
  LNames.SetNames(eeRenderStyle, ['mrs_normal']);
  LNames.SetNames(eeWeapon, ['wp_fist']);
end;

procedure TTestTableExportDataNames.TearDown;
begin
  FNamesIntf := nil;
  FSoundsIntf := nil;
  FStatesIntf := nil;
  FThingsIntf := nil;
end;

function TTestTableExportDataNames.Write(const AEnums: IExportEnumNames): string;
var
  LWriter: TExportDataWriter;
begin
  if Assigned(AEnums) then
    LWriter := TExportDataWriter.Create(FThingsIntf, FStatesIntf, FSoundsIntf, AEnums)
  else
    LWriter := TExportDataWriter.Create(FThingsIntf, FStatesIntf, FSoundsIntf);
  try
    Result := LWriter.Write;
  finally
    LWriter.Free;
  end;
end;

function TTestTableExportDataNames.ReadNames(const AText: string): IExportEnumNames;
var
  LReader: TExportDataReader;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
  LSounds: IExportSoundSource;
begin
  LReader := TExportDataReader.Create;
  try
    LReader.Read(AText, LThings, LStates, LSounds, Result);
  finally
    LReader.Free;
  end;
end;

function TTestTableExportDataNames.Generate(const AEnums: IExportEnumNames): string;
var
  LWriter: IExportInfoDataWriter;
begin
  if Assigned(AEnums) then
    LWriter := TTableExportFactory.CreateInfoDataWriter(TExportGame.Doom, FThingsIntf, FStatesIntf, FSoundsIntf, AEnums)
  else
    LWriter := TTableExportFactory.CreateInfoDataWriter(TExportGame.Doom, FThingsIntf, FStatesIntf, FSoundsIntf);
  Result := LWriter.Write('DelphiDoom.Doom.InfoData', 'Doom.ddtables');
end;

procedure TTestTableExportDataNames.ExpectError(const AText, AMessagePart: string);
var
  LMessage: string;
begin
  LMessage := '';
  try
    ReadNames(AText);
  except
    on LError: ETableExportException do
      LMessage := LError.Message;
  end;
  Assert.IsTrue(Pos(AMessagePart, LMessage) > 0, 'message: ' + LMessage);
end;

function TTestTableExportDataNames.SmallText(const ANames: string): string;
begin
  Result := 'DDTABLES'#9'1'#13#10'SPRITES'#9'0'#13#10'STATES'#9'0'#9'0'#13#10'COLUMNS'#13#10'THINGS'#9'0'#13#10 +
    'COLUMNS'#13#10 + ANames + 'END'#13#10;
end;

procedure TTestTableExportDataNames.TestDovrebbeScrivereUnaSezionePerOgniEnumerazioneConValori;
var
  LText: string;
begin
  LText := Write(FNamesIntf);
  Assert.IsTrue(Pos('NAMES'#9'State'#9'3'#13#10'S_NULL'#13#10'S_LIGHTDONE'#13#10'S_PUNCH'#13#10, LText) > 0);
  Assert.IsTrue(Pos('NAMES'#9'Music'#9'2'#13#10'mus_None'#13#10'mus_e1m1'#13#10, LText) > 0);
  Assert.IsTrue(Pos('NAMES'#9'Weapon'#9'1'#13#10, LText) > 0);
  // an enumeration without values (the player classes of this fake) has no section
  Assert.AreEqual(0, Pos('PlayerClass', LText));
  Assert.AreEqual(0, Pos('Ammo', LText));
  // the sections come after MUSIC, in the order of the enumerations, and END closes the text
  Assert.IsTrue(Pos('MUSIC'#9, LText) < Pos('NAMES'#9'State', LText));
  Assert.IsTrue(Pos('NAMES'#9'State', LText) < Pos('NAMES'#9'Sprite', LText));
  Assert.IsTrue(Pos('NAMES'#9'Ammo', LText) = 0);
  Assert.IsTrue(LText.EndsWith('mus_e1m1'#13#10'END'#13#10));
end;

procedure TTestTableExportDataNames.TestDovrebbeNonCambiareIlTestoSenzaNomi;
var
  LWithout: string;
  LWith: string;
begin
  // the text of the engine checks (-exporttables, -checktables) must stay the one of the slices 2 and 3
  LWithout := Write(nil);
  LWith := Write(FNamesIntf);
  Assert.AreEqual(0, Pos('NAMES', LWithout));
  Assert.AreEqual(Copy(LWithout, 1, Length(LWithout) - Length('END'#13#10)), Copy(LWith, 1,
    Length(LWithout) - Length('END'#13#10)));
end;

procedure TTestTableExportDataNames.TestDovrebbeRileggereINomiUgualiAQuelliScritti;
var
  LRead: IExportEnumNames;
  LKind: TExportEnum;
  LIndex: Integer;
begin
  LRead := ReadNames(Write(FNamesIntf));
  for LKind := Low(TExportEnum) to High(TExportEnum) do
  begin
    Assert.AreEqual(FNamesIntf.Count(LKind), LRead.Count(LKind), TExportDataFormat.EnumKindName(LKind));
    for LIndex := 0 to FNamesIntf.Count(LKind) - 1 do
      Assert.AreEqual(FNamesIntf.Name(LKind, LIndex), LRead.Name(LKind, LIndex));
  end;
end;

procedure TTestTableExportDataNames.TestDovrebbeDareZeroNomiSenzaLeSezioni;
var
  LRead: IExportEnumNames;
  LKind: TExportEnum;
begin
  // the files of the slices 2 to 5 have no names: every enumeration is empty
  LRead := ReadNames(Write(nil));
  for LKind := Low(TExportEnum) to High(TExportEnum) do
    Assert.AreEqual(0, LRead.Count(LKind));
end;

procedure TTestTableExportDataNames.TestDovrebbeRileggereINomiConTabECaratteriSpeciali;
var
  LNames: TFakeEnumNames;
  LNamesIntf: IExportEnumNames;
  LRead: IExportEnumNames;
begin
  LNames := TFakeEnumNames.Create;
  LNamesIntf := LNames;
  LNames.SetNames(eeMobj, ['a'#9'b', 'c\d', '', 'e'#13#10'f', 'NAMES']);
  LRead := ReadNames(Write(LNamesIntf));
  Assert.AreEqual(5, LRead.Count(eeMobj));
  Assert.AreEqual('a'#9'b', LRead.Name(eeMobj, 0));
  Assert.AreEqual('c\d', LRead.Name(eeMobj, 1));
  Assert.AreEqual('', LRead.Name(eeMobj, 2));
  Assert.AreEqual('e'#13#10'f', LRead.Name(eeMobj, 3));
  Assert.AreEqual('NAMES', LRead.Name(eeMobj, 4));
end;

procedure TTestTableExportDataNames.TestDovrebbeRifiutareUnaEnumerazioneSconosciuta;
begin
  ExpectError(SmallText('NAMES'#9'Weather'#9'1'#13#10'rain'#13#10), 'unknown enumeration "Weather"');
end;

procedure TTestTableExportDataNames.TestDovrebbeRifiutareUnaEnumerazioneDueVolte;
begin
  ExpectError(SmallText('NAMES'#9'Mobj'#9'1'#13#10'MT_PLAYER'#13#10'NAMES'#9'mobj'#9'0'#13#10),
    'names of the enumeration "mobj" twice');
end;

procedure TTestTableExportDataNames.TestDovrebbeRifiutareUnConteggioNegativo;
begin
  ExpectError(SmallText('NAMES'#9'Mobj'#9'-1'#13#10), 'negative count -1');
end;

procedure TTestTableExportDataNames.TestDovrebbeRifiutareNomiTroncati;
begin
  // three names announced, one given: END is read as a name and the text ends before its END
  ExpectError(SmallText('NAMES'#9'Sound'#9'3'#13#10'sfx_None'#13#10), 'the text ends before END');
end;

procedure TTestTableExportDataNames.TestDovrebbeRifiutareUnNumeroDiNomiNonValido;
begin
  ExpectError(SmallText('NAMES'#9'Sound'#9'many'#13#10), '"many" is not a number');
  ExpectError(SmallText('NAMES'#9'Sound'#13#10), 'NAMES expected');
end;

procedure TTestTableExportDataNames.TestDovrebbeDareIlNomeDiOgniEnumerazioneEIlRitorno;
var
  LKind: TExportEnum;
  LFound: TExportEnum;
begin
  Assert.AreEqual('RenderStyle', TExportDataFormat.EnumKindName(eeRenderStyle));
  Assert.AreEqual('Music', TExportDataFormat.EnumKindName(eeMusic));
  for LKind := Low(TExportEnum) to High(TExportEnum) do
  begin
    Assert.IsTrue(TExportDataFormat.TryEnumKind(UpperCase(TExportDataFormat.EnumKindName(LKind)), LFound));
    Assert.AreEqual(Ord(LKind), Ord(LFound));
  end;
  Assert.IsFalse(TExportDataFormat.TryEnumKind('eeState', LFound));
end;

procedure TTestTableExportDataNames.TestDovrebbeRifiutareUnNomeFuoriDaiValori;
var
  LRead: IExportEnumNames;
begin
  LRead := ReadNames(Write(FNamesIntf));
  Assert.WillRaise(
    procedure
    begin
      LRead.Name(eeMobj, 1);
    end, EArgumentOutOfRangeException);
end;

procedure TTestTableExportDataNames.TestDovrebbeScrivereINomiConLoStrumento;
var
  LFiles: TFakeDataFiles;
  LFilesIntf: IExportDataFiles;
  LTool: IExportDataTool;
begin
  LFiles := TFakeDataFiles.Create;
  LFilesIntf := LFiles;
  LTool := TTableExportFactory.CreateDataTool(FThingsIntf, FStatesIntf, FSoundsIntf, TFakeActions.Create,
    LFilesIntf, FNamesIntf);
  LTool.SaveTables('b.ddtables');
  Assert.IsTrue(Pos('NAMES'#9'Mobj'#9'1'#13#10'MT_PLAYER'#13#10, LFiles.ReadText('b.ddtables')) > 0);
  Assert.WillRaise(
    procedure
    begin
      TTableExportFactory.CreateDataTool(FThingsIntf, FStatesIntf, FSoundsIntf, TFakeActions.Create, LFilesIntf,
        nil);
    end, EArgumentNilException);
end;

procedure TTestTableExportDataNames.TestDovrebbeConfrontareSenzaGuardareINomi;
var
  LFiles: TFakeDataFiles;
  LFilesIntf: IExportDataFiles;
  LTool: IExportDataTool;
  LDifference: string;
begin
  // the references of Tests\Data\InfoTables have no names: the check of the engine must not see them
  LFiles := TFakeDataFiles.Create;
  LFilesIntf := LFiles;
  LFiles.WriteText('with.ddtables', Write(FNamesIntf));
  LTool := TTableExportFactory.CreateDataTool(FThingsIntf, FStatesIntf, FSoundsIntf, TFakeActions.Create,
    LFilesIntf);
  Assert.IsTrue(LTool.CheckTables('with.ddtables', LDifference), LDifference);
end;

procedure TTestTableExportDataNames.TestDovrebbeScrivereIlControlloDiOgniValoreEDelConteggio;
var
  LText: string;
begin
  LText := Generate(FNamesIntf);
  Assert.IsTrue(Pos('implementation' + sLineBreak, LText) < Pos('{$IF (Ord(S_NULL) <> 0)', LText));
  Assert.IsTrue(Pos('{$IF (Ord(S_NULL) <> 0) or (Ord(S_LIGHTDONE) <> 1) or (Ord(S_PUNCH) <> 2) or ' +
    '(Ord(High(statenum_t)) <> 3)}' + sLineBreak +
    '{$MESSAGE FATAL ''statenum_t is not the enumeration of Doom.ddtables: generate the unit again''}' +
    sLineBreak + '{$IFEND}', LText) > 0, LText);
  Assert.IsTrue(Pos('(Ord(SPR_SHTG) <> 1) or (Ord(High(spritenum_t)) <> 2)}', LText) > 0);
  Assert.IsTrue(Pos('{$IF (Ord(MT_PLAYER) <> 0) or (Ord(High(mobjtype_t)) <> 1)}', LText) > 0);
  Assert.IsTrue(Pos('(Ord(sfx_pistol) <> 1) or (Ord(High(sfxenum_t)) <> 2)}', LText) > 0);
  Assert.IsTrue(Pos('(Ord(mus_e1m1) <> 1) or (Ord(High(musicenum_t)) <> 2)}', LText) > 0);
  Assert.IsTrue(Pos('(Ord(gender_Male) <> 1) or (Ord(High(gender_t)) <> 2)}', LText) > 0);
  Assert.IsTrue(Pos('{$IF (Ord(mrs_normal) <> 0) or (Ord(High(mobjrenderstyle_t)) <> 1)}', LText) > 0);
  Assert.IsTrue(LText.EndsWith('{$IFEND}' + sLineBreak + sLineBreak + 'end.' + sLineBreak));
end;

procedure TTestTableExportDataNames.TestDovrebbeControllareSoloLeEnumerazioniDeiDati;
var
  LText: string;
begin
  // the weapons are not in the data of the unit (and weapontype_t is not in its uses)
  LText := Generate(FNamesIntf);
  Assert.AreEqual(0, Pos('wp_fist', LText));
  Assert.AreEqual(0, Pos('weapontype_t', LText));
end;

procedure TTestTableExportDataNames.TestDovrebbeNonScrivereControlliSenzaNomi;
var
  LText: string;
begin
  LText := Generate(nil);
  Assert.AreEqual(0, Pos('{$IF', LText));
  Assert.IsTrue(LText.EndsWith('implementation' + sLineBreak + sLineBreak + 'end.' + sLineBreak));
end;

procedure TTestTableExportDataNames.TestDovrebbeSpezzareIControlliLunghiSenzaPerdereValori;
var
  LNames: TFakeEnumNames;
  LNamesIntf: IExportEnumNames;
  LStates: TArray<string>;
  LLines: TStringList;
  LText: string;
  LIndex: Integer;
  LLine: string;
begin
  SetLength(LStates, 500);
  for LIndex := 0 to High(LStates) do
    LStates[LIndex] := 'S_A_RATHER_LONG_STATE_NAME_' + IntToStr(LIndex);
  LNames := TFakeEnumNames.Create;
  LNamesIntf := LNames;
  LNames.SetNames(eeState, LStates);
  LText := Generate(LNamesIntf);
  for LIndex := 0 to High(LStates) do
    Assert.IsTrue(Pos('(Ord(' + LStates[LIndex] + ') <> ' + IntToStr(LIndex) + ')', LText) > 0, LStates[LIndex]);
  Assert.IsTrue(Pos('(Ord(High(statenum_t)) <> 500)}', LText) > 0);
  LLines := TStringList.Create;
  try
    LLines.Text := LText;
    for LLine in LLines do
      if (Pos('(Ord(', LLine) > 0) then
      begin
        Assert.IsTrue(Length(LLine) <= 116, LLine);
        // a line of the check is the start of the directive or goes on with two spaces, at column 0 for S04
        Assert.IsTrue(LLine.StartsWith('{$IF (Ord(') or LLine.StartsWith('  (Ord('), LLine);
      end;
  finally
    LLines.Free;
  end;
end;

procedure TTestTableExportDataNames.TestDovrebbeRifiutareINomiMancanti;
begin
  Assert.WillRaise(
    procedure
    begin
      TExportDataWriter.Create(FThingsIntf, FStatesIntf, FSoundsIntf, nil).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TTableExportFactory.CreateInfoDataWriter(TExportGame.Doom, FThingsIntf, FStatesIntf, FSoundsIntf, nil);
    end, EArgumentNilException);
end;

end.
