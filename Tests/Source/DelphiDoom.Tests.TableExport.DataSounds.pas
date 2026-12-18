{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - sounds and songs in DDTABLES }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.DataSounds;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf,
  DelphiDoom.Tests.TableExport.Fakes;

type
  /// <summary>
  ///   The sections SOUNDS and MUSIC of the DDTABLES text (issue #272, slice 3) and the MBF21 bits of the
  ///   things: written, read back, compared
  /// </summary>
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportDataSounds = class(TObject)
  private
    FThings: TFakeThings;
    FThingsIntf: IExportThingSource;
    FStates: TFakeStates;
    FStatesIntf: IExportStateSource;
    FSounds: TFakeSounds;
    FSoundsIntf: IExportSoundSource;
    function Write(const ASounds: IExportSoundSource): string;
    function ReadBack(const AText: string; out ASounds: IExportSoundSource): IExportThingSource;
    procedure ExpectError(const AText, AMessagePart: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestDovrebbeScrivereLeSezioniDeiSuoniEDelleMusiche;
    [Test]
    procedure TestDovrebbeNonScrivereLeSezioniSenzaSuoni;
    [Test]
    procedure TestDovrebbeRileggereSuoniEMusicheUgualiCampoPerCampo;
    [Test]
    procedure TestDovrebbeRileggereIMbf21BitsDelleCose;
    [Test]
    procedure TestDovrebbeRileggereUnTestoSenzaSezioniDeiSuoni;
    [Test]
    procedure TestDovrebbeLeggereLeColonneDeiSuoniInUnAltroOrdine;
    [Test]
    procedure TestDovrebbeRifiutareUnaColonnaDeiSuoniSconosciuta;
    [Test]
    procedure TestDovrebbeRifiutareUnSuonoConCampiMancanti;
    [Test]
    procedure TestDovrebbeRifiutareUnaMusicaTroncata;
    [Test]
    procedure TestDovrebbeTrovareUnNumeroDiversoDiUnSuono;
    [Test]
    procedure TestDovrebbeTrovareUnTestoDiversoDiUnSuono;
    [Test]
    procedure TestDovrebbeTrovareIlConteggioDeiSuoni;
    [Test]
    procedure TestDovrebbeTrovareUnTestoDiversoDiUnaMusica;
    [Test]
    procedure TestDovrebbeTrovareIlConteggioDelleMusiche;
    [Test]
    procedure TestDovrebbeTrovareUnMbf21BitsDiversoDiUnaCosa;
    [Test]
    procedure TestDovrebbeDareINomiDelleColonneSenzaPrefisso;
    [Test]
    procedure TestDovrebbeDareSuoniEMusicheDalleTabelle;
    [Test]
    procedure TestDovrebbeRifiutareUnaSorgenteDeiSuoniMancante;
  end;

implementation

uses
  DelphiDoom.TableExport.DataFormat, DelphiDoom.TableExport.DataTables, DelphiDoom.TableExport.DataWriter,
  DelphiDoom.TableExport.DataReader, DelphiDoom.TableExport.DataComparer;

{ TTestTableExportDataSounds }

procedure TTestTableExportDataSounds.Setup;
var
  LSound: TExportSound;
  LMusic: TExportMusic;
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
  FSounds.AddSound('pistol', 64, -1);
  FSounds.AddSound('-pistol', 32, 1);
  // a sound with tab and backslash in the text and every number at an extreme
  LSound := Default(TExportSound);
  LSound.Texts[stName] := 'a'#9'b\c';
  LSound.Texts[stTagName] := 'Player'#13#10'Tag';
  LSound.Numbers[sdPriority] := MaxInt;
  LSound.Numbers[sdSingularity] := 1;
  LSound.Numbers[sdLink] := -2;
  LSound.Numbers[sdPitch] := Low(Integer);
  LSound.Numbers[sdVolume] := 127;
  LSound.Numbers[sdNumChannels] := 2;
  LSound.Numbers[sdChangePitch] := 1;
  FSounds.Sounds.Add(LSound);
  LMusic := Default(TExportMusic);
  FSounds.Songs.Add(LMusic);
  LMusic.Texts[mtName] := 'e1m1';
  LMusic.Texts[mtMapName] := 'E1M1';
  LMusic.Texts[mtAlias] := 'alias'#9'x';
  FSounds.Songs.Add(LMusic);
end;

procedure TTestTableExportDataSounds.TearDown;
begin
  FSoundsIntf := nil;
  FStatesIntf := nil;
  FThingsIntf := nil;
end;

function TTestTableExportDataSounds.Write(const ASounds: IExportSoundSource): string;
var
  LWriter: TExportDataWriter;
begin
  if Assigned(ASounds) then
    LWriter := TExportDataWriter.Create(FThingsIntf, FStatesIntf, ASounds)
  else
    LWriter := TExportDataWriter.Create(FThingsIntf, FStatesIntf);
  try
    Result := LWriter.Write;
  finally
    LWriter.Free;
  end;
end;

function TTestTableExportDataSounds.ReadBack(const AText: string; out ASounds: IExportSoundSource): IExportThingSource;
var
  LReader: TExportDataReader;
  LStates: IExportStateSource;
begin
  LReader := TExportDataReader.Create;
  try
    LReader.Read(AText, Result, LStates, ASounds);
  finally
    LReader.Free;
  end;
end;

procedure TTestTableExportDataSounds.ExpectError(const AText, AMessagePart: string);
var
  LSounds: IExportSoundSource;
  LMessage: string;
begin
  LMessage := '';
  try
    ReadBack(AText, LSounds);
  except
    on LError: ETableExportException do
      LMessage := LError.Message;
  end;
  Assert.IsTrue(Pos(AMessagePart, LMessage) > 0, 'message: ' + LMessage);
end;

procedure TTestTableExportDataSounds.TestDovrebbeScrivereLeSezioniDeiSuoniEDelleMusiche;
var
  LLines: TArray<string>;
  LColumns: TArray<string>;
  LIndex: Integer;
begin
  LLines := Write(FSoundsIntf).Split([sLineBreak]);
  LIndex := 0;
  while (LIndex < Length(LLines)) and (LLines[LIndex] <> 'SOUNDS'#9'4') do
    Inc(LIndex);
  Assert.IsTrue(LIndex < Length(LLines), 'SOUNDS non trovata');
  LColumns := TExportDataFormat.SplitFields(LLines[LIndex + 1]);
  Assert.AreEqual(1 + Ord(High(TExportSoundText)) + 1 + Ord(High(TExportSoundField)) + 1, Integer(Length(LColumns)));
  Assert.AreEqual('pistol'#9'' + #9 + '64', Copy(LLines[LIndex + 3], 1, 10));
  Assert.AreEqual('MUSIC'#9'2', LLines[LIndex + 2 + 4]);
  Assert.AreEqual('END', LLines[LIndex + 2 + 4 + 2 + 2]);
end;

procedure TTestTableExportDataSounds.TestDovrebbeNonScrivereLeSezioniSenzaSuoni;
var
  LText: string;
begin
  LText := Write(nil);
  Assert.AreEqual(0, Pos('SOUNDS', LText));
  Assert.AreEqual(0, Pos('MUSIC', LText));
end;

procedure TTestTableExportDataSounds.TestDovrebbeRileggereSuoniEMusicheUgualiCampoPerCampo;
var
  LSounds: IExportSoundSource;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
  LReader: TExportDataReader;
  LComparer: TExportDataComparer;
  LDifference: string;
begin
  LReader := TExportDataReader.Create;
  LComparer := TExportDataComparer.Create;
  try
    LReader.Read(Write(FSoundsIntf), LThings, LStates, LSounds);
    Assert.AreEqual(4, LSounds.SoundCount);
    Assert.AreEqual(2, LSounds.MusicCount);
    Assert.IsFalse(LComparer.FindDifference(FThingsIntf, FStatesIntf, FSoundsIntf, LThings, LStates, LSounds,
      LDifference), LDifference);
  finally
    LComparer.Free;
    LReader.Free;
  end;
end;

procedure TTestTableExportDataSounds.TestDovrebbeRileggereIMbf21BitsDelleCose;
var
  LThing: TExportThing;
  LSounds: IExportSoundSource;
  LThings: IExportThingSource;
begin
  LThing := FThings.Items[0];
  LThing.Numbers[tfMbf21Bits] := 13;
  FThings.Items[0] := LThing;
  LThings := ReadBack(Write(FSoundsIntf), LSounds);
  Assert.AreEqual(13, LThings.Get(0).Numbers[tfMbf21Bits]);
end;

procedure TTestTableExportDataSounds.TestDovrebbeRileggereUnTestoSenzaSezioniDeiSuoni;
var
  LSounds: IExportSoundSource;
begin
  // a text of the slice 2 (no SOUNDS, no MUSIC) is still valid: the tables are empty
  ReadBack(Write(nil), LSounds);
  Assert.AreEqual(0, LSounds.SoundCount);
  Assert.AreEqual(0, LSounds.MusicCount);
end;

procedure TTestTableExportDataSounds.TestDovrebbeLeggereLeColonneDeiSuoniInUnAltroOrdine;
var
  LSounds: IExportSoundSource;
begin
  ReadBack('DDTABLES'#9'1'#13#10'SPRITES'#9'0'#13#10'STATES'#9'0'#9'0'#13#10'COLUMNS'#13#10'THINGS'#9'0'#13#10'COLUMNS'#13#10 +
    'SOUNDS'#9'1'#13#10'COLUMNS'#9'Volume'#9'Name'#9'Priority'#13#10'80'#9'dsfoo'#9'7'#13#10 +
    'MUSIC'#9'1'#13#10'COLUMNS'#9'MapName'#9'Name'#13#10'MAP01'#9'd_runnin'#13#10'END'#13#10, LSounds);
  Assert.AreEqual('dsfoo', LSounds.Sound(0).Texts[stName]);
  Assert.AreEqual(7, LSounds.Sound(0).Numbers[sdPriority]);
  Assert.AreEqual(80, LSounds.Sound(0).Numbers[sdVolume]);
  Assert.AreEqual(0, LSounds.Sound(0).Numbers[sdLink]);
  Assert.AreEqual('d_runnin', LSounds.Music(0).Texts[mtName]);
  Assert.AreEqual('MAP01', LSounds.Music(0).Texts[mtMapName]);
  Assert.AreEqual('', LSounds.Music(0).Texts[mtAlias]);
end;

procedure TTestTableExportDataSounds.TestDovrebbeRifiutareUnaColonnaDeiSuoniSconosciuta;
begin
  ExpectError('DDTABLES'#9'1'#13#10'SPRITES'#9'0'#13#10'STATES'#9'0'#9'0'#13#10'COLUMNS'#13#10'THINGS'#9'0'#13#10'COLUMNS'#13#10 +
    'SOUNDS'#9'0'#13#10'COLUMNS'#9'Lump'#13#10'END'#13#10, 'unknown column "Lump"');
end;

procedure TTestTableExportDataSounds.TestDovrebbeRifiutareUnSuonoConCampiMancanti;
begin
  ExpectError('DDTABLES'#9'1'#13#10'SPRITES'#9'0'#13#10'STATES'#9'0'#9'0'#13#10'COLUMNS'#13#10'THINGS'#9'0'#13#10'COLUMNS'#13#10 +
    'SOUNDS'#9'1'#13#10'COLUMNS'#9'Name'#9'Priority'#13#10'dsfoo'#13#10'END'#13#10, '1 fields, 2 columns');
end;

procedure TTestTableExportDataSounds.TestDovrebbeRifiutareUnaMusicaTroncata;
begin
  ExpectError('DDTABLES'#9'1'#13#10'SPRITES'#9'0'#13#10'STATES'#9'0'#9'0'#13#10'COLUMNS'#13#10'THINGS'#9'0'#13#10'COLUMNS'#13#10 +
    'MUSIC'#9'2'#13#10'COLUMNS'#9'Name'#13#10'a'#13#10, 'the text ends before END');
end;

procedure TTestTableExportDataSounds.TestDovrebbeTrovareUnNumeroDiversoDiUnSuono;
var
  LActual: TFakeSounds;
  LActualIntf: IExportSoundSource;
  LSound: TExportSound;
  LComparer: TExportDataComparer;
  LDifference: string;
begin
  LActual := TFakeSounds.Create;
  LActualIntf := LActual;
  LActual.Sounds.AddRange(FSounds.Sounds);
  LActual.Songs.AddRange(FSounds.Songs);
  LSound := LActual.Sounds[1];
  LSound.Numbers[sdPriority] := 65;
  LActual.Sounds[1] := LSound;
  LComparer := TExportDataComparer.Create;
  try
    Assert.IsTrue(LComparer.FindDifference(FThingsIntf, FStatesIntf, FSoundsIntf, FThingsIntf, FStatesIntf,
      LActualIntf, LDifference));
    Assert.AreEqual('sound 1, Priority: "64" expected, "65" found', LDifference);
  finally
    LComparer.Free;
  end;
end;

procedure TTestTableExportDataSounds.TestDovrebbeTrovareUnTestoDiversoDiUnSuono;
var
  LActual: TFakeSounds;
  LActualIntf: IExportSoundSource;
  LSound: TExportSound;
  LComparer: TExportDataComparer;
  LDifference: string;
begin
  LActual := TFakeSounds.Create;
  LActualIntf := LActual;
  LActual.Sounds.AddRange(FSounds.Sounds);
  LActual.Songs.AddRange(FSounds.Songs);
  LSound := LActual.Sounds[3];
  LSound.Texts[stTagName] := 'Other';
  LActual.Sounds[3] := LSound;
  LComparer := TExportDataComparer.Create;
  try
    Assert.IsTrue(LComparer.FindDifference(FThingsIntf, FStatesIntf, FSoundsIntf, FThingsIntf, FStatesIntf,
      LActualIntf, LDifference));
    Assert.AreEqual('sound 3, TagName: "Player'#13#10'Tag" expected, "Other" found', LDifference);
  finally
    LComparer.Free;
  end;
end;

procedure TTestTableExportDataSounds.TestDovrebbeTrovareIlConteggioDeiSuoni;
var
  LActual: TFakeSounds;
  LActualIntf: IExportSoundSource;
  LComparer: TExportDataComparer;
  LDifference: string;
begin
  LActual := TFakeSounds.Create;
  LActualIntf := LActual;
  LActual.AddSound('none', 0, -1);
  LComparer := TExportDataComparer.Create;
  try
    Assert.IsTrue(LComparer.FindDifference(FThingsIntf, FStatesIntf, FSoundsIntf, FThingsIntf, FStatesIntf,
      LActualIntf, LDifference));
    Assert.AreEqual('sounds: 4 expected, 1 found', LDifference);
  finally
    LComparer.Free;
  end;
end;

procedure TTestTableExportDataSounds.TestDovrebbeTrovareUnTestoDiversoDiUnaMusica;
var
  LActual: TFakeSounds;
  LActualIntf: IExportSoundSource;
  LMusic: TExportMusic;
  LComparer: TExportDataComparer;
  LDifference: string;
begin
  LActual := TFakeSounds.Create;
  LActualIntf := LActual;
  LActual.Sounds.AddRange(FSounds.Sounds);
  LActual.Songs.AddRange(FSounds.Songs);
  LMusic := LActual.Songs[1];
  LMusic.Texts[mtAlias] := 'other';
  LActual.Songs[1] := LMusic;
  LComparer := TExportDataComparer.Create;
  try
    Assert.IsTrue(LComparer.FindDifference(FThingsIntf, FStatesIntf, FSoundsIntf, FThingsIntf, FStatesIntf,
      LActualIntf, LDifference));
    Assert.AreEqual('song 1, Alias: "alias'#9'x" expected, "other" found', LDifference);
  finally
    LComparer.Free;
  end;
end;

procedure TTestTableExportDataSounds.TestDovrebbeTrovareIlConteggioDelleMusiche;
var
  LActual: TFakeSounds;
  LActualIntf: IExportSoundSource;
  LComparer: TExportDataComparer;
  LDifference: string;
begin
  LActual := TFakeSounds.Create;
  LActualIntf := LActual;
  LActual.Sounds.AddRange(FSounds.Sounds);
  LComparer := TExportDataComparer.Create;
  try
    Assert.IsTrue(LComparer.FindDifference(FThingsIntf, FStatesIntf, FSoundsIntf, FThingsIntf, FStatesIntf,
      LActualIntf, LDifference));
    Assert.AreEqual('songs: 2 expected, 0 found', LDifference);
  finally
    LComparer.Free;
  end;
end;

procedure TTestTableExportDataSounds.TestDovrebbeTrovareUnMbf21BitsDiversoDiUnaCosa;
var
  LActual: TFakeThings;
  LActualIntf: IExportThingSource;
  LThing: TExportThing;
  LComparer: TExportDataComparer;
  LDifference: string;
begin
  LActual := TFakeThings.Create;
  LActualIntf := LActual;
  LThing := FThings.Items[0];
  LThing.Numbers[tfMbf21Bits] := 4;
  LActual.Items.Add(LThing);
  LComparer := TExportDataComparer.Create;
  try
    Assert.IsTrue(LComparer.FindDifference(FThingsIntf, FStatesIntf, LActualIntf, FStatesIntf, LDifference));
    Assert.AreEqual('thing 0, Mbf21Bits: "0" expected, "4" found', LDifference);
  finally
    LComparer.Free;
  end;
end;

procedure TTestTableExportDataSounds.TestDovrebbeDareINomiDelleColonneSenzaPrefisso;
begin
  // the names of the columns are the format: they do not change with the platform
  Assert.AreEqual('Priority', TExportDataFormat.SoundFieldName(sdPriority));
  Assert.AreEqual('Singularity', TExportDataFormat.SoundFieldName(sdSingularity));
  Assert.AreEqual('Link', TExportDataFormat.SoundFieldName(sdLink));
  Assert.AreEqual('Pitch', TExportDataFormat.SoundFieldName(sdPitch));
  Assert.AreEqual('Volume', TExportDataFormat.SoundFieldName(sdVolume));
  Assert.AreEqual('NumChannels', TExportDataFormat.SoundFieldName(sdNumChannels));
  Assert.AreEqual('ChangePitch', TExportDataFormat.SoundFieldName(sdChangePitch));
  Assert.AreEqual('Name', TExportDataFormat.SoundTextName(stName));
  Assert.AreEqual('TagName', TExportDataFormat.SoundTextName(stTagName));
  Assert.AreEqual('Name', TExportDataFormat.MusicTextName(mtName));
  Assert.AreEqual('MapName', TExportDataFormat.MusicTextName(mtMapName));
  Assert.AreEqual('Alias', TExportDataFormat.MusicTextName(mtAlias));
  Assert.AreEqual('Mbf21Bits', TExportDataFormat.ThingFieldName(tfMbf21Bits));
end;

procedure TTestTableExportDataSounds.TestDovrebbeDareSuoniEMusicheDalleTabelle;
var
  LTables: TExportDataTables;
  LSource: IExportSoundSource;
  LMusic: TExportMusic;
begin
  LTables := TExportDataTables.Create;
  LSource := LTables;
  LTables.AddSound(FSounds.Sounds[1]);
  LMusic := FSounds.Songs[1];
  LTables.AddMusic(LMusic);
  Assert.AreEqual(1, LSource.SoundCount);
  Assert.AreEqual('pistol', LSource.Sound(0).Texts[stName]);
  Assert.AreEqual(1, LSource.MusicCount);
  Assert.AreEqual('E1M1', LSource.Music(0).Texts[mtMapName]);
end;

procedure TTestTableExportDataSounds.TestDovrebbeRifiutareUnaSorgenteDeiSuoniMancante;
begin
  Assert.WillRaise(
    procedure
    begin
      TExportDataWriter.Create(FThingsIntf, FStatesIntf, nil).Free;
    end, EArgumentNilException);
end;

end.
