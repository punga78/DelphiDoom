{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the flag guard of info.pas   }
{  covers the flags of the data of each game (issue #272)                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.FlagGuard;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Dehacked.GameData,
  DelphiDoom.TableExport.Types;

type
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportFlagGuard = class(TObject)
  strict private
    function GameData(const AGame: string): TDehackedGameData;
    function ReadSource(const AGame, AFileName: string): string;
    function UncoveredOf(const AFlagBits, AStateBits: Cardinal; const AGuard: string): TArray<string>;
  public
    [Test]
    [TestCase('Doom', 'Doom')]
    [TestCase('Heretic', 'Heretic')]
    [TestCase('Hexen', 'Hexen')]
    [TestCase('Strife', 'Strife')]
    procedure DovrebbeCoprireOgniFlagUsatoDaiDati(const AGame: string);
    [Test]
    procedure DovrebbeNonSegnalareNullaSeLaGuardiaCopreIBit;
    [Test]
    procedure DovrebbeSegnalareUnBitDiUnaCosaNonControllato;
    [Test]
    procedure DovrebbeSegnalareUnBitDiUnoStatoNonControllato;
    [Test]
    procedure DovrebbeSegnalareUnBitControllatoConUnAltroValore;
    [Test]
    procedure DovrebbeFallireSeLaGuardiaNonCe;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Dehacked.Data.Doom, DelphiDoom.Dehacked.Data.Heretic,
  DelphiDoom.Dehacked.Data.Hexen, DelphiDoom.Dehacked.Data.Strife, DelphiDoom.TableExport.Intf,
  DelphiDoom.TableExport.DataTables, DelphiDoom.TableExport.DataReader,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.TableExport.FlagCoverage;

const
  SFileMissing = 'file %s not found';
  SUnknownGame = 'unknown game %s';
  GUARD = '{$IF (MF_SPECIAL <> $1) or (MF_SOLID <> $2) or (STATEF_SKILL5FAST <> $1)}'#13#10 +
    '{$MESSAGE FATAL ''a flag that the data of X uses has another value''}'#13#10 + '{$IFEND}';

{ TTestTableExportFlagGuard }

function TTestTableExportFlagGuard.GameData(const AGame: string): TDehackedGameData;
begin
  if AGame = 'Doom' then
    Result := TDehackedDoomData.Build
  else if AGame = 'Heretic' then
    Result := TDehackedHereticData.Build
  else if AGame = 'Hexen' then
    Result := TDehackedHexenData.Build
  else if AGame = 'Strife' then
    Result := TDehackedStrifeData.Build
  else
    raise EArgumentException.CreateFmt(SUnknownGame, [AGame]);
end;

function TTestTableExportFlagGuard.ReadSource(const AGame, AFileName: string): string;
var
  LRelative: string;
  LPath: string;
begin
  LRelative := 'IdTech1\' + AGame + '\' + AFileName;
  LPath := TTestFiles.FindFileUp(LRelative);
  Assert.AreNotEqual('', LPath, Format(SFileMissing, [LRelative]));
  Result := TFile.ReadAllText(LPath);
end;

function TTestTableExportFlagGuard.UncoveredOf(const AFlagBits, AStateBits: Cardinal;
  const AGuard: string): TArray<string>;
var
  LTables: TExportDataTables;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
  LThing: TExportThing;
  LState: TExportState;
begin
  LTables := TExportDataTables.Create;
  LThings := LTables;
  LStates := LTables;
  LThing := Default(TExportThing);
  LThing.Numbers[tfFlags] := Integer(AFlagBits);
  LTables.AddThing(LThing);
  LState := Default(TExportState);
  LState.Numbers[sfMbf21Bits] := Integer(AStateBits);
  LTables.AddState(LState, 'S_NULL');
  Result := TFlagCoverage.Uncovered(TDehackedDoomData.Build, LThings, LStates, AGuard);
end;

procedure TTestTableExportFlagGuard.DovrebbeCoprireOgniFlagUsatoDaiDati(const AGame: string);
var
  LReader: TExportDataReader;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
begin
  LReader := TExportDataReader.Create;
  try
    LReader.Read(ReadSource(AGame, AGame + '.ddtables'), LThings, LStates);
  finally
    LReader.Free;
  end;
  Assert.IsTrue((LThings.Count > 0) and (LStates.Count > 0));
  Assert.AreEqual('', string.Join(sLineBreak,
    TFlagCoverage.Uncovered(GameData(AGame), LThings, LStates, ReadSource(AGame, 'info.pas'))));
end;

procedure TTestTableExportFlagGuard.DovrebbeNonSegnalareNullaSeLaGuardiaCopreIBit;
begin
  Assert.AreEqual(0, Integer(Length(UncoveredOf($3, $1, GUARD))));
end;

procedure TTestTableExportFlagGuard.DovrebbeSegnalareUnBitDiUnaCosaNonControllato;
var
  LUncovered: TArray<string>;
begin
  LUncovered := UncoveredOf($80000002, 0, GUARD);
  Assert.AreEqual(1, Integer(Length(LUncovered)));
  Assert.AreEqual('Flags bit 31: the guard does not check (MF_TRANSLUCENT <> $80000000)', LUncovered[0]);
end;

procedure TTestTableExportFlagGuard.DovrebbeSegnalareUnBitDiUnoStatoNonControllato;
var
  LUncovered: TArray<string>;
begin
  LUncovered := UncoveredOf(0, $2, GUARD);
  Assert.AreEqual(1, Integer(Length(LUncovered)));
  Assert.AreEqual('state Mbf21Bits bit 1 has no name', LUncovered[0]);
end;

procedure TTestTableExportFlagGuard.DovrebbeSegnalareUnBitControllatoConUnAltroValore;
begin
  Assert.AreEqual(1, Integer(Length(UncoveredOf($2, 0, GUARD.Replace('(MF_SOLID <> $2)', '(MF_SOLID <> $4)')))));
end;

procedure TTestTableExportFlagGuard.DovrebbeFallireSeLaGuardiaNonCe;
begin
  Assert.WillRaise(
    procedure
    begin
      UncoveredOf($1, 0, 'unit info;');
    end, EArgumentException);
end;

end.
