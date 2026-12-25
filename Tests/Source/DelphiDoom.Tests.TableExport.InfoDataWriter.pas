{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the generated tables unit    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.InfoDataWriter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.TableExport.Types,
  DelphiDoom.TableExport.Intf, DelphiDoom.TableExport.Profile, DelphiDoom.Tests.TableExport.Fakes;

type
  /// <summary>
  ///   The Pascal unit with the data of a game (issue #272, slice 4): one record per line, values as numbers,
  ///   fields at zero left out, links as addresses, the shape of each game from its profile
  /// </summary>
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportInfoDataWriter = class(TObject)
  private
    FThings: TFakeThings;
    FThingsIntf: IExportThingSource;
    FStates: TFakeStates;
    FStatesIntf: IExportStateSource;
    FSounds: TFakeSounds;
    FSoundsIntf: IExportSoundSource;
    function Generate(AGame: TExportGame): string;
    function Contains(const AText, APart: string): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestDovrebbeScrivereLeCostantiEIConteggi;
    [Test]
    procedure TestDovrebbeScrivereUnRecordPerRigaConIlNomeDelloStato;
    [Test]
    procedure TestDovrebbeScrivereIlPrimoCampoAnchePerUnRecordTuttoANulla;
    [Test]
    procedure TestDovrebbeOmettereICampiANulla;
    [Test]
    procedure TestDovrebbeScrivereIlProssimoStatoComeEnumerazione;
    [Test]
    procedure TestDovrebbeScrivereIPuntiFissiComeMultipliDiFracunit;
    [Test]
    procedure TestDovrebbeScrivereILinkComeIndirizzoDelSuono;
    [Test]
    procedure TestDovrebbeScrivereLaFormaDeiSuoniDiHexen;
    [Test]
    procedure TestDovrebbeScrivereLAliasDelleMusicheSoloDoveEsiste;
    [Test]
    procedure TestDovrebbeScrivereIFlagDiStrifeSenzaSegno;
    [Test]
    procedure TestDovrebbeRaddoppiareGliApici;
    [Test]
    procedure TestDovrebbeAccettareLAzioneNulla;
    [Test]
    procedure TestDovrebbeScrivereLeAzioniPerNomeInUnaTabellaASe;
    [Test]
    procedure TestDovrebbeScrivereSoloIlConteggioSenzaAzioni;
    [Test]
    procedure TestDovrebbeOmettereLAzioneNulla;
    [Test]
    procedure TestDovrebbeRifiutareUnaAzioneSenzaNome;
    [Test]
    procedure TestDovrebbeRifiutareUnNomeSenzaAzione;
    [Test]
    procedure TestDovrebbeRifiutareIParametri;
    [Test]
    procedure TestDovrebbeRifiutareUnLinkFuoriTabella;
    [Test]
    procedure TestDovrebbeRifiutareUnoSpriteFuoriTabella;
    [Test]
    procedure TestDovrebbeRifiutareUnaSorgenteMancante;
    [Test]
    procedure TestDovrebbeCoprireTuttiICampiDelleCoseDiOgniGioco;
    [Test]
    procedure TestDovrebbeCoprireTuttiICampiDeiSuoniDiOgniGioco;
  end;

implementation

uses
  DelphiDoom.TableExport.Factory, DelphiDoom.TableExport.Profiles, DelphiDoom.TableExport.InfoDataProfile,
  DelphiDoom.TableExport.InfoDataProfiles;

{ TTestTableExportInfoDataWriter }

procedure TTestTableExportInfoDataWriter.Setup;
var
  LThing: TExportThing;
  LSound: TExportSound;
  LMusic: TExportMusic;
begin
  FThings := TFakeThings.Create;
  FThingsIntf := FThings;
  LThing := TFakeThings.Blank('Player');
  LThing.Numbers[tfDoomedNum] := -1;
  LThing.Numbers[tfRadius] := 16 * EXPORT_FRACUNIT;
  LThing.Numbers[tfHeight] := EXPORT_FRACUNIT div 2;
  LThing.Numbers[tfSpawnState] := 1;
  LThing.Numbers[tfRenderStyle] := 2;
  FThings.Items.Add(LThing);
  FStates := TFakeStates.Create;
  FStatesIntf := FStates;
  FStates.Sprites.Add('TROO');
  FStates.Sprites.Add('SHTG');
  FStates.AddState('TROO', 0, -1, 0);
  FStates.AddState('SHTG', 4, 3, 1);
  FStates.Names.Add('S_NULL');
  FStates.Names.Add('S_LIGHTDONE');
  FSounds := TFakeSounds.Create;
  FSoundsIntf := FSounds;
  FSounds.AddSound('none', 0, -1);
  FSounds.AddSound('pistol', 64, -1);
  FSounds.AddSound('chgun', 64, 1);
  LSound := Default(TExportSound);
  LSound.Texts[stName] := 'it''s';
  LSound.Numbers[sdSingularity] := 1;
  LSound.Numbers[sdLink] := -1;
  FSounds.Sounds.Add(LSound);
  LMusic := Default(TExportMusic);
  FSounds.Songs.Add(LMusic);
  LMusic.Texts[mtName] := 'e1m1';
  LMusic.Texts[mtAlias] := 'fmact';
  FSounds.Songs.Add(LMusic);
end;

procedure TTestTableExportInfoDataWriter.TearDown;
begin
  FSoundsIntf := nil;
  FStatesIntf := nil;
  FThingsIntf := nil;
end;

function TTestTableExportInfoDataWriter.Generate(AGame: TExportGame): string;
begin
  Result := TTableExportFactory.CreateInfoDataWriter(AGame, FThingsIntf, FStatesIntf, FSoundsIntf)
    .Write('DelphiDoom.Test.InfoData', 'Test.ddtables');
end;

function TTestTableExportInfoDataWriter.Contains(const AText, APart: string): Boolean;
begin
  Result := Pos(APart, AText) > 0;
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereLeCostantiEIConteggi;
var
  LText: string;
begin
  LText := Generate(TExportGame.Doom);
  Assert.IsTrue(Contains(LText, 'unit DelphiDoom.Test.InfoData;'), 'unit');
  Assert.IsTrue(Contains(LText, 'Generated by GeneraInfoData from Test.ddtables'), 'intestazione');
  Assert.IsTrue(Contains(LText, 'DG_NUMSPRITES = 2;'), 'sprite');
  Assert.IsTrue(Contains(LText, 'DG_NUMSTATES = 2;'), 'stati');
  Assert.IsTrue(Contains(LText, 'DG_NUMMOBJTYPES = 1;'), 'cose');
  Assert.IsTrue(Contains(LText, 'DG_NUMSFX = 4;'), 'suoni');
  Assert.IsTrue(Contains(LText, 'DG_NUMMUSIC = 2;'), 'musiche');
  Assert.IsTrue(Contains(LText, '''TROO'', ''SHTG'''), 'nomi degli sprite');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereUnRecordPerRigaConIlNomeDelloStato;
var
  LText: string;
  LRecords: Integer;
begin
  LText := Generate(TExportGame.Doom);
  Assert.IsTrue(Contains(LText, '    (sprite: 0; tics: -1; tics2: -1), // S_NULL'), 'stato 0');
  Assert.IsTrue(Contains(LText, '// S_LIGHTDONE'), 'nome dello stato 1');
  // two states, one thing, four sounds, two songs: nine records, each on its own line
  LRecords := Length(LText.Split(['    (']) ) - 1;
  Assert.AreEqual(9, LRecords, 'record');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereIlPrimoCampoAnchePerUnRecordTuttoANulla;
var
  LText: string;
begin
  LText := Generate(TExportGame.Doom);
  // the first song has no text at all: a record constant needs one field
  Assert.IsTrue(Contains(LText, '    (name: ''''), // 0'), 'musica vuota');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeOmettereICampiANulla;
var
  LText: string;
begin
  LText := Generate(TExportGame.Doom);
  Assert.IsFalse(Contains(LText, 'misc1'), 'misc1');
  Assert.IsFalse(Contains(LText, 'mbf21bits'), 'mbf21bits');
  Assert.IsFalse(Contains(LText, 'spawnhealth'), 'spawnhealth');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereIlProssimoStatoComeEnumerazione;
begin
  Assert.IsTrue(Contains(Generate(TExportGame.Doom), 'nextstate: statenum_t(1)'), 'nextstate');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereIPuntiFissiComeMultipliDiFracunit;
var
  LText: string;
begin
  LText := Generate(TExportGame.Doom);
  Assert.IsTrue(Contains(LText, 'radius: 16 * FRACUNIT'), 'multiplo');
  Assert.IsTrue(Contains(LText, 'scale: FRACUNIT'), 'uno');
  Assert.IsTrue(Contains(LText, 'height: 32768'), 'non multiplo: il numero');
  Assert.IsTrue(Contains(LText, 'renderstyle: mobjrenderstyle_t(2)'), 'stile');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereILinkComeIndirizzoDelSuono;
begin
  Assert.IsTrue(Contains(Generate(TExportGame.Doom), 'link: @DG_sfx[1]'), 'link');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereLaFormaDeiSuoniDiHexen;
var
  LText: string;
begin
  FSounds.Sounds.Clear;
  FSounds.AddSound('none', 0, -1);
  LText := Generate(TExportGame.Hexen);
  Assert.IsTrue(Contains(LText, 'usefulness: -1'), 'usefulness');
  Assert.IsFalse(Contains(LText, 'link:'), 'Hexen non ha il link');
  Assert.IsFalse(Contains(LText, 'singularity'), 'Hexen non ha la singolarita');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereLAliasDelleMusicheSoloDoveEsiste;
begin
  Assert.IsTrue(Contains(Generate(TExportGame.Doom), 'alias: ''fmact'''), 'Doom');
  Assert.IsTrue(Contains(Generate(TExportGame.Strife), 'alias: ''fmact'''), 'Strife');
  Assert.IsFalse(Contains(Generate(TExportGame.Heretic), 'alias'), 'Heretic');
  Assert.IsFalse(Contains(Generate(TExportGame.Hexen), 'alias'), 'Hexen');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereIFlagDiStrifeSenzaSegno;
var
  LThing: TExportThing;
begin
  LThing := FThings.Items[0];
  LThing.Numbers[tfFlags] := -1;
  LThing.Numbers[tfFlags3Ex] := -1;
  FThings.Items[0] := LThing;
  Assert.IsTrue(Contains(Generate(TExportGame.Strife), 'flags: 4294967295'), 'flags di Strife');
  Assert.IsTrue(Contains(Generate(TExportGame.Strife), 'flags3_ex: -1'), 'flags3_ex di Strife e` un Integer');
  Assert.IsTrue(Contains(Generate(TExportGame.Doom), 'flags: -1'), 'flags di Doom e` un Integer');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeRaddoppiareGliApici;
begin
  Assert.IsTrue(Contains(Generate(TExportGame.Doom), '''it''''s'''), 'apice');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeAccettareLAzioneNulla;
var
  LState: TExportState;
begin
  LState := FStates.Items[0];
  LState.ActionName := 'NULL';
  FStates.Items[0] := LState;
  Assert.IsTrue(Contains(Generate(TExportGame.Doom), 'DG_NUMSTATES = 2;'), 'scritto');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereLeAzioniPerNomeInUnaTabellaASe;
var
  LText: string;
begin
  FStates.AddState('TROO', 0, 1, 0, 'WEAPONREADY');
  FStates.AddState('TROO', 0, 1, 0);
  FStates.AddState('SHTG', 1, 1, 0, 'LIGHT0');
  LText := Generate(TExportGame.Doom);
  Assert.IsTrue(Contains(LText, 'DG_NUMSTATEACTIONS = 2;'), 'conteggio');
  Assert.IsTrue(Contains(LText,
    'DG_stateactions: array[0..DG_NUMSTATEACTIONS - 1] of TInfoDataStateAction = ('), 'tabella');
  Assert.IsTrue(Contains(LText, '    (State: 2; Name: ''WEAPONREADY''), // #2'), 'prima azione');
  Assert.IsTrue(Contains(LText, '    (State: 4; Name: ''LIGHT0'') // #4'), 'ultima azione');
  Assert.IsFalse(Contains(LText, 'State: 3;'), 'lo stato senza azione non c''e''');
  // the record of the state is the same with or without the action
  Assert.IsTrue(Contains(LText, '    (sprite: 0; tics: 1; tics2: 1), // #2'), 'record dello stato');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeScrivereSoloIlConteggioSenzaAzioni;
var
  LText: string;
begin
  LText := Generate(TExportGame.Doom);
  Assert.IsTrue(Contains(LText, 'DG_NUMSTATEACTIONS = 0;'), 'conteggio');
  Assert.IsTrue(Contains(LText, 'TInfoDataStateAction = record'), 'tipo');
  Assert.IsFalse(Contains(LText, 'DG_stateactions'), 'nessuna tabella vuota');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeOmettereLAzioneNulla;
var
  LState: TExportState;
begin
  LState := FStates.Items[1];
  LState.ActionName := 'NULL';
  FStates.Items[1] := LState;
  Assert.IsTrue(Contains(Generate(TExportGame.Doom), 'DG_NUMSTATEACTIONS = 0;'), 'nessuna azione');
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeRifiutareUnaAzioneSenzaNome;
var
  LState: TExportState;
begin
  LState := FStates.Items[1];
  LState.HasAction := True;
  LState.ActionName := 'NULL';
  FStates.Items[1] := LState;
  Assert.WillRaise(
    procedure
    begin
      Generate(TExportGame.Doom);
    end, ETableExportException);
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeRifiutareUnNomeSenzaAzione;
var
  LState: TExportState;
begin
  LState := FStates.Items[1];
  LState.ActionName := 'WEAPONREADY';
  FStates.Items[1] := LState;
  Assert.WillRaise(
    procedure
    begin
      Generate(TExportGame.Doom);
    end, ETableExportException);
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeRifiutareIParametri;
var
  LState: TExportState;
begin
  LState := FStates.Items[1];
  LState.HasAction := True;
  LState.ActionName := 'EXPLODE';
  LState.HasParams := True;
  LState.Params := '128';
  FStates.Items[1] := LState;
  Assert.WillRaise(
    procedure
    begin
      Generate(TExportGame.Doom);
    end, ETableExportException);
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeRifiutareUnLinkFuoriTabella;
begin
  FSounds.AddSound('bad', 0, 99);
  Assert.WillRaise(
    procedure
    begin
      Generate(TExportGame.Doom);
    end, ETableExportException);
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeRifiutareUnoSpriteFuoriTabella;
var
  LState: TExportState;
begin
  LState := FStates.Items[0];
  LState.Numbers[sfSprite] := 7;
  FStates.Items[0] := LState;
  Assert.WillRaise(
    procedure
    begin
      Generate(TExportGame.Doom);
    end, ETableExportException);
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeRifiutareUnaSorgenteMancante;
begin
  Assert.WillRaise(
    procedure
    begin
      TTableExportFactory.CreateInfoDataWriter(TExportGame.Doom, nil, FStatesIntf, FSoundsIntf);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TTableExportFactory.CreateInfoDataWriter(TExportGame.Doom, FThingsIntf, nil, FSoundsIntf);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TTableExportFactory.CreateInfoDataWriter(TExportGame.Doom, FThingsIntf, FStatesIntf, nil);
    end, EArgumentNilException);
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeCoprireTuttiICampiDelleCoseDiOgniGioco;
var
  LGame: TExportGame;
  LProfile: TExportProfile;
  LLine: TExportPascalLine;
  LField: TExportThingField;
  LCovered: set of TExportThingField;
  LMissing: string;
begin
  // every number of the model is written, except flags2 that only Heretic and Hexen have; mbf21bits is
  // written by the writer after the lines of the profile
  for LGame := Low(TExportGame) to High(TExportGame) do
  begin
    LProfile := TExportProfiles.ForGame(LGame);
    LCovered := [tfMbf21Bits];
    for LLine in LProfile.PascalThingLines do
      if LLine.Kind <> pkText then
        Include(LCovered, TExportThingField(LLine.Index));
    LMissing := '';
    for LField := Low(TExportThingField) to High(TExportThingField) do
      if not (LField in LCovered) then
        LMissing := LMissing + ' ' + IntToStr(Ord(LField));
    if LGame in [TExportGame.Doom, TExportGame.Strife] then
      Assert.AreEqual(' ' + IntToStr(Ord(tfFlags2)), LMissing, LProfile.GameName)
    else
      Assert.AreEqual('', LMissing, LProfile.GameName);
  end;
end;

procedure TTestTableExportInfoDataWriter.TestDovrebbeCoprireTuttiICampiDeiSuoniDiOgniGioco;
var
  LGame: TExportGame;
  LProfile: TExportInfoDataProfile;
  LLine: TExportInfoDataLine;
  LCovered: set of TExportSoundField;
  LField: TExportSoundField;
  LCount: Integer;
begin
  for LGame := Low(TExportGame) to High(TExportGame) do
  begin
    LProfile := TExportInfoDataProfiles.ForGame(LGame);
    LCovered := [];
    for LLine in LProfile.SoundLines do
      if LLine.Kind in [idNumber, idBoolean, idLink] then
        Include(LCovered, TExportSoundField(LLine.Index));
    LCount := 0;
    for LField := Low(TExportSoundField) to High(TExportSoundField) do
      if LField in LCovered then
        Inc(LCount);
    if LGame = TExportGame.Hexen then
      Assert.AreEqual(4, LCount, 'Hexen: priority, pitch, numchannels, changePitch')
    else
      Assert.AreEqual(5, LCount, 'gli altri: priority, singularity, link, pitch, volume');
  end;
end;

end.
