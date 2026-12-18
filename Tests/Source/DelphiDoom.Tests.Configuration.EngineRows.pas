{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the configuration library - the rows of m_defs with    }
{  typed variables, against the old table with untyped pointers               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Configuration.EngineRows;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Configuration.Intf,
  DelphiDoom.Configuration.ConfigurationWriter.Intf, DelphiDoom.Configuration.ConfigurationTable.Intf, DelphiDoom.Configuration.ConfigurationDocument.Intf, DelphiDoom.Configuration.ConfigurationTableStore.Intf,
  DelphiDoom.Tests.Configuration.Legacy,
  DelphiDoom.Engine.Configuration.Locations.Intf,
  DelphiDoom.Engine.Configuration.Defs.Types;

type
  /// <summary>
  ///   TEngineConfigurationRows (issue #273): the rows of m_defs have a typed field for each kind instead of
  ///   an untyped location. The same random tables built with the typed rows (variables in the fields, in the
  ///   renderer and in the extra keys) and with the copy of the old table must give the same file of defaults
  ///   and the same variables after a file is read; a row whose field is not of its kind is refused
  /// </summary>
  [TestFixture]
  [Category('configuration')]
  TTestConfigurationEngineRows = class(TObject)
  strict private
    FFormat: IConfigurationFormat;
    FRandom: Cardinal;
    FOldIntegers, FNewIntegers: TArray<Integer>;
    FNewCardinals: TArray<Cardinal>;
    FOldBooleans, FNewBooleans: TArray<Boolean>;
    FOldStrings, FNewStrings: TArray<string>;
    FUsesCardinal: TArray<Boolean>;
    FCommands: TStringList;
    FOldLog: TStringList;
    FLegacy: TLegacyDefaults;
    FStore: IConfigurationTableStore;
    function Next(ARange: Integer): Integer;
    function RandomName: string;
    function RandomDocument: IConfigurationDocument;
    function NewInteger(AIndex: Integer): Integer;
    procedure BuildWorld(ACount: Integer);
    procedure CompareState(const AContext: string);
    function Row(const AName: string; AKind: ttype_t): default_t;
    function NoLocations: IEngineConfigurationLocations;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeScrivereEApplicareIlFileComeLaVecchiaTabella;
    [Test]
    procedure DovrebbeSollevareEccezioneSeIlCampoNonEDelTipoDellaRiga;
    [Test]
    procedure DovrebbeSollevareEccezioneSeLaRigaHaDueVariabili;
    [Test]
    procedure DovrebbeSollevareEccezioneSeUnGruppoHaUnaVariabile;
    [Test]
    procedure DovrebbeSollevareEccezioneSeIlRendererDaUnaVariabileDiAltroTipo;
    [Test]
    procedure DovrebbeSollevareEccezioneSeUnaRigaNonHaVariabile;
    [Test]
    procedure DovrebbeSollevareEccezioneSeUnaVariabileDelRendererNonHaRiga;
    [Test]
    procedure DovrebbeLeggereUnCardinalComeIntero;
  end;

implementation

uses
  DelphiDoom.Configuration.Types,
  DelphiDoom.Configuration.Factory,
  DelphiDoom.Engine.Configuration.Locations.Types,
  DelphiDoom.Engine.Configuration.Rows;

type
  /// <summary>The variables of the renderer, given by the test</summary>
  TFakeEngineLocations = class(TInterfacedObject, IEngineConfigurationLocations)
  strict private
    FLocations: TArray<TEngineConfigurationLocation>;
  public
    procedure Add(const AName: string; ALocation: Pointer; AKind: ttype_t);
    function Locations: TArray<TEngineConfigurationLocation>;
  end;

const
  NAME_POOL: array[0..11] of string = ('screenblocks', 'usemouse', 'mouse_sensitivity', 'chatmacro0',
    'Display', 'detaillevel', 'drawfps', 'key_right', 'Sound', 'savegamepath', 'snd_channels', 'gl_fog');
  SCENARIOS = 300;

{ TFakeEngineLocations }

procedure TFakeEngineLocations.Add(const AName: string; ALocation: Pointer; AKind: ttype_t);
var
  LLocation: TEngineConfigurationLocation;
begin
  LLocation.Name := AName;
  LLocation.Location := ALocation;
  LLocation.Kind := AKind;
  FLocations := FLocations + [LLocation];
end;

function TFakeEngineLocations.Locations: TArray<TEngineConfigurationLocation>;
begin
  Result := Copy(FLocations);
end;

{ TTestConfigurationEngineRows }

procedure TTestConfigurationEngineRows.Setup;
begin
  FFormat := TConfigurationFactory.CreateFormat;
  FCommands := TStringList.Create;
  FOldLog := TStringList.Create;
  FRandom := 273;
end;

procedure TTestConfigurationEngineRows.TearDown;
begin
  FreeAndNil(FLegacy);
  FStore := nil;
  FCommands.Free;
  FOldLog.Free;
end;

function TTestConfigurationEngineRows.Next(ARange: Integer): Integer;
begin
  // a small generator of its own: the scenarios do not depend on System.Random
  FRandom := FRandom * 1664525 + 1013904223;
  Result := Integer((FRandom shr 8) mod Cardinal(ARange));
end;

function TTestConfigurationEngineRows.RandomName: string;
begin
  Result := NAME_POOL[Next(Length(NAME_POOL))];
end;

function TTestConfigurationEngineRows.RandomDocument: IConfigurationDocument;
var
  LLines: TArray<string>;
  LIndex: Integer;
begin
  SetLength(LLines, 1 + Next(25));
  LLines[0] := '[Delphi Doom ver 2.07]';
  for LIndex := 1 to High(LLines) do
    case Next(8) of
      0: LLines[LIndex] := '';
      1: LLines[LIndex] := 'unknown_key=' + IntToStr(Next(100));
      2: LLines[LIndex] := RandomName + '=' + IntToStr(Next(2000) - 1000);
      3: LLines[LIndex] := RandomName + '=yes';
      4: LLines[LIndex] := RandomName + '=text' + IntToStr(Next(50));
      5: LLines[LIndex] := 'extra' + IntToStr(Next(3)) + '=' + IntToStr(Next(500));
    else
      LLines[LIndex] := RandomName + '=' + IntToStr(Next(10));
    end;
  Result := FFormat.Parse(LLines);
end;

function TTestConfigurationEngineRows.NewInteger(AIndex: Integer): Integer;
begin
  if FUsesCardinal[AIndex] then
    Result := Integer(FNewCardinals[AIndex])
  else
    Result := FNewIntegers[AIndex];
end;

function TTestConfigurationEngineRows.Row(const AName: string; AKind: ttype_t): default_t;
begin
  Result := Default(default_t);
  Result.name := AName;
  Result._type := AKind;
end;

function TTestConfigurationEngineRows.NoLocations: IEngineConfigurationLocations;
begin
  Result := TFakeEngineLocations.Create;
end;

procedure TTestConfigurationEngineRows.BuildWorld(ACount: Integer);
var
  LIndex: Integer;
  LRows: TArray<default_t>;
  LExtraKeys: TArray<TEngineConfigurationExtraKey>;
  LLocations: TFakeEngineLocations;
  LLocationsIntf: IEngineConfigurationLocations;
  LKind: ttype_t;
  LExtraCount: Integer;
  LTotal: Integer;
  LFromRenderer: Boolean;
begin
  FreeAndNil(FLegacy);
  FStore := nil;
  FOldLog.Clear;
  LExtraCount := Next(3);
  LTotal := ACount + LExtraCount;
  SetLength(FOldIntegers, LTotal);
  SetLength(FNewIntegers, LTotal);
  SetLength(FNewCardinals, LTotal);
  SetLength(FOldBooleans, LTotal);
  SetLength(FNewBooleans, LTotal);
  SetLength(FOldStrings, LTotal);
  SetLength(FNewStrings, LTotal);
  SetLength(FUsesCardinal, LTotal);
  SetLength(LRows, ACount);
  SetLength(LExtraKeys, LExtraCount);
  FLegacy := TLegacyDefaults.Create(FFormat, FCommands, FOldLog);
  SetLength(FLegacy.defaults, LTotal);
  LLocations := TFakeEngineLocations.Create;
  LLocationsIntf := LLocations;
  for LIndex := 0 to LTotal - 1 do
  begin
    FOldIntegers[LIndex] := Next(1000);
    FNewIntegers[LIndex] := FOldIntegers[LIndex];
    FNewCardinals[LIndex] := Cardinal(FOldIntegers[LIndex]);
    FOldBooleans[LIndex] := Next(2) = 0;
    FNewBooleans[LIndex] := FOldBooleans[LIndex];
    FOldStrings[LIndex] := 'v' + IntToStr(Next(1000));
    FNewStrings[LIndex] := FOldStrings[LIndex];
    FUsesCardinal[LIndex] := False;
    if LIndex < ACount then
    begin
      LKind := ttype_t(Next(4));
      LRows[LIndex] := Row(LowerCase(RandomName), LKind);
      if LKind = tGroup then
        LRows[LIndex].name := RandomName;
      LRows[LIndex].setable := Next(4);
      LRows[LIndex].defaultsvalue := 'd' + IntToStr(Next(10));
      LRows[LIndex].defaultivalue := Next(100) - 50;
      LRows[LIndex].defaultbvalue := Next(2) = 0;
      // a row of the renderer has its own name: the renderer finds its variable by the name
      LFromRenderer := (LKind <> tGroup) and (Next(4) = 0);
      if LFromRenderer then
        LRows[LIndex].name := 'renderer' + IntToStr(LIndex);
      case LKind of
        tInteger:
          if LFromRenderer then
            LLocations.Add(LRows[LIndex].name, @FNewIntegers[LIndex], tInteger)
          else if Next(4) = 0 then
          begin
            FUsesCardinal[LIndex] := True;
            LRows[LIndex].cardinallocation := @FNewCardinals[LIndex];
          end
          else
            LRows[LIndex].integerlocation := @FNewIntegers[LIndex];
        tBoolean:
          if LFromRenderer then
            LLocations.Add(LRows[LIndex].name, @FNewBooleans[LIndex], tBoolean)
          else
            LRows[LIndex].booleanlocation := @FNewBooleans[LIndex];
        tString:
          if LFromRenderer then
            LLocations.Add(LRows[LIndex].name, @FNewStrings[LIndex], tString)
          else
            LRows[LIndex].stringlocation := @FNewStrings[LIndex];
      end;
      FLegacy.defaults[LIndex].name := LRows[LIndex].name;
      FLegacy.defaults[LIndex]._type := legacy_ttype_t(Ord(LKind));
      FLegacy.defaults[LIndex].setable := LRows[LIndex].setable;
      FLegacy.defaults[LIndex].defaultsvalue := LRows[LIndex].defaultsvalue;
      FLegacy.defaults[LIndex].defaultivalue := LRows[LIndex].defaultivalue;
      FLegacy.defaults[LIndex].defaultbvalue := LRows[LIndex].defaultbvalue;
    end
    else
    begin
      // an extra key: an integer row after the rows, never set by the network
      LKind := tInteger;
      LExtraKeys[LIndex - ACount].Name := 'extra' + IntToStr(LIndex - ACount);
      LExtraKeys[LIndex - ACount].Location := @FNewIntegers[LIndex];
      LExtraKeys[LIndex - ACount].DefaultValue := Next(100);
      FLegacy.defaults[LIndex].name := LExtraKeys[LIndex - ACount].Name;
      FLegacy.defaults[LIndex]._type := legacy_ttype_t(Ord(tInteger));
      FLegacy.defaults[LIndex].setable := DFS_NEVER;
      FLegacy.defaults[LIndex].defaultsvalue := '';
      FLegacy.defaults[LIndex].defaultivalue := LExtraKeys[LIndex - ACount].DefaultValue;
      FLegacy.defaults[LIndex].defaultbvalue := False;
    end;
    FLegacy.defaults[LIndex].oldlocation := nil;
    case LKind of
      tInteger: FLegacy.defaults[LIndex].location := @FOldIntegers[LIndex];
      tBoolean: FLegacy.defaults[LIndex].location := @FOldBooleans[LIndex];
      tString: FLegacy.defaults[LIndex].location := @FOldStrings[LIndex];
    else
      FLegacy.defaults[LIndex].location := nil;
    end;
  end;
  FStore := TConfigurationFactory.CreateTableStore(TEngineConfigurationRows.Build(LRows, LExtraKeys, LLocationsIntf),
    FFormat);
end;

procedure TTestConfigurationEngineRows.CompareState(const AContext: string);
var
  LIndex: Integer;
  LOldWriter, LNewWriter: IConfigurationWriter;
  LOldLines, LNewLines: TArray<string>;
begin
  for LIndex := 0 to High(FOldIntegers) do
  begin
    if FOldIntegers[LIndex] <> NewInteger(LIndex) then
      Assert.Fail(Format('%s: integer %d: %d <> %d', [AContext, LIndex, FOldIntegers[LIndex], NewInteger(LIndex)]));
    if FOldBooleans[LIndex] <> FNewBooleans[LIndex] then
      Assert.Fail(Format('%s: boolean %d', [AContext, LIndex]));
    if FOldStrings[LIndex] <> FNewStrings[LIndex] then
      Assert.Fail(Format('%s: string %d: "%s" <> "%s"', [AContext, LIndex, FOldStrings[LIndex], FNewStrings[LIndex]]));
  end;
  LOldWriter := FFormat.CreateWriter('[h]');
  LNewWriter := FFormat.CreateWriter('[h]');
  FLegacy.Save(LOldWriter);
  FStore.Write(LNewWriter);
  LOldLines := LOldWriter.Lines;
  LNewLines := LNewWriter.Lines;
  if Length(LOldLines) <> Length(LNewLines) then
    Assert.Fail(Format('%s: %d lines <> %d lines', [AContext, Length(LOldLines), Length(LNewLines)]));
  for LIndex := 0 to High(LOldLines) do
    if LOldLines[LIndex] <> LNewLines[LIndex] then
      Assert.Fail(Format('%s: line %d: "%s" <> "%s"', [AContext, LIndex, LOldLines[LIndex], LNewLines[LIndex]]));
end;

procedure TTestConfigurationEngineRows.DovrebbeScrivereEApplicareIlFileComeLaVecchiaTabella;
var
  LScenario: Integer;
  LDocument: IConfigurationDocument;
begin
  // as M_LoadDefaults then M_SaveDefaults: the defaults written, then a file over them, then the file written
  for LScenario := 1 to SCENARIOS do
  begin
    BuildWorld(1 + Next(60));
    FLegacy.ResetAll;
    FStore.ResetAll;
    CompareState(Format('defaults %d', [LScenario]));
    LDocument := RandomDocument;
    FLegacy.Apply(LDocument);
    FStore.Apply(LDocument);
    CompareState(Format('file %d', [LScenario]));
  end;
  Assert.Pass;
end;

procedure TTestConfigurationEngineRows.DovrebbeSollevareEccezioneSeIlCampoNonEDelTipoDellaRiga;
var
  LBoolean: Boolean;
  LRows: TArray<default_t>;
begin
  // the defect of usegamma seen from the other side: a row of integers with a variable of another kind
  LRows := [Row('usegamma', tInteger)];
  LRows[0].booleanlocation := @LBoolean;
  Assert.WillRaise(
    procedure
    begin
      TEngineConfigurationRows.Build(LRows, [], NoLocations);
    end, EEngineConfigurationException);
end;

procedure TTestConfigurationEngineRows.DovrebbeSollevareEccezioneSeLaRigaHaDueVariabili;
var
  LInteger: Integer;
  LCardinal: Cardinal;
  LRows: TArray<default_t>;
begin
  LRows := [Row('screenblocks', tInteger)];
  LRows[0].integerlocation := @LInteger;
  LRows[0].cardinallocation := @LCardinal;
  Assert.WillRaise(
    procedure
    begin
      TEngineConfigurationRows.Build(LRows, [], NoLocations);
    end, EEngineConfigurationException);
end;

procedure TTestConfigurationEngineRows.DovrebbeSollevareEccezioneSeUnGruppoHaUnaVariabile;
var
  LInteger: Integer;
  LRows: TArray<default_t>;
begin
  LRows := [Row('Display', tGroup)];
  LRows[0].integerlocation := @LInteger;
  Assert.WillRaise(
    procedure
    begin
      TEngineConfigurationRows.Build(LRows, [], NoLocations);
    end, EEngineConfigurationException);
end;

procedure TTestConfigurationEngineRows.DovrebbeSollevareEccezioneSeIlRendererDaUnaVariabileDiAltroTipo;
var
  LBoolean: Boolean;
  LLocations: TFakeEngineLocations;
  LLocationsIntf: IEngineConfigurationLocations;
begin
  LLocations := TFakeEngineLocations.Create;
  LLocationsIntf := LLocations;
  LLocations.Add('soft_fullscreen', @LBoolean, tBoolean);
  Assert.WillRaise(
    procedure
    begin
      TEngineConfigurationRows.Build([Row('soft_fullscreen', tInteger)], [], LLocationsIntf);
    end, EEngineConfigurationException);
end;

procedure TTestConfigurationEngineRows.DovrebbeSollevareEccezioneSeUnaRigaNonHaVariabile;
begin
  Assert.WillRaise(
    procedure
    begin
      TEngineConfigurationRows.Build([Row('screenblocks', tInteger)], [], NoLocations);
    end, EEngineConfigurationException);
end;

procedure TTestConfigurationEngineRows.DovrebbeSollevareEccezioneSeUnaVariabileDelRendererNonHaRiga;
var
  LInteger: Integer;
  LLocations: TFakeEngineLocations;
  LLocationsIntf: IEngineConfigurationLocations;
begin
  LLocations := TFakeEngineLocations.Create;
  LLocationsIntf := LLocations;
  LLocations.Add('gl_nearclip', @LInteger, tInteger);
  Assert.WillRaise(
    procedure
    begin
      TEngineConfigurationRows.Build([Row('Display', tGroup)], [], LLocationsIntf);
    end, EEngineConfigurationException);
end;

procedure TTestConfigurationEngineRows.DovrebbeLeggereUnCardinalComeIntero;
var
  LCardinal: Cardinal;
  LRows: TArray<default_t>;
  LTable: IConfigurationTable;
begin
  LCardinal := 128;
  LRows := [Row('lightboostfactor', tInteger)];
  LRows[0].cardinallocation := @LCardinal;
  LRows[0].defaultivalue := 192;
  LTable := TEngineConfigurationRows.Build(LRows, [], NoLocations);
  Assert.AreEqual(Ord(cikInteger), Ord(LTable.Item(0).Kind));
  Assert.AreEqual(128, LTable.Item(0).GetInteger);
  LTable.Item(0).SetInteger(192);
  Assert.AreEqual(192, Integer(LCardinal));
end;

end.
