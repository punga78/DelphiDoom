{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the palette library - lumps of the custom colormaps    }
{                                                                              }
{  The oracle is the text of the scan of R_InitCustomColormaps                 }
{  (r_colormaps.pas) before the engine asked TCustomColormapLumps, with an     }
{  array of names in place of the lumps of the WAD, a copy of strupper and     }
{  TList in place of TDNumberList                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Palette.CustomColormapLumps;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DUnitX.TestFramework,
  DelphiDoom.Palette.CustomColormapLumps;

type
  [TestFixture]
  [Category('palette')]
  TTestPaletteCustomColormapLumps = class(TObject)
  strict private
    class function OldUpper(const AText: string): string; static;
    class function OldScan(const ANames: TArray<string>): TArray<Integer>; static;
    procedure CheckSelect(const AExpected, ANames: array of string); overload;
  public
    [Test]
    procedure DovrebbeDareVuotoSenzaNomi;
    [Test]
    procedure DovrebbeIgnorareINomiFuoriDaiMarcatori;
    [Test]
    procedure DovrebbeTenereSoloUltimaColormapConLoStessoNomeInFondo;
    [Test]
    procedure DovrebbeRiconoscereMarcatoriENomiSenzaMaiuscole;
    [Test]
    procedure DovrebbeArrivareAllaFineSenzaMarcatoreFinale;
    [Test]
    procedure DovrebbeSommareDueBlocchiEIgnorareIMarcatoriRipetuti;
    [Test]
    procedure DovrebbeDareGliStessiLumpDelVecchioTestoSuDirectoryCasuali;
  end;

implementation

{ TTestPaletteCustomColormapLumps }

class function TTestPaletteCustomColormapLumps.OldUpper(const AText: string): string;
var
  LIndex: Integer;
begin
  Result := AText;
  for LIndex := 1 to Length(Result) do
    if CharInSet(Result[LIndex], ['a'..'z']) then
      Result[LIndex] := Char(Ord(Result[LIndex]) - 32);
end;

class function TTestPaletteCustomColormapLumps.OldScan(
  const ANames: TArray<string>): TArray<Integer>;
var
  LInColormaps: Boolean;
  LIndex: Integer;
  LEntry: Integer;
  LName: string;
  LLumps: TList<Integer>;
begin
  LInColormaps := False;
  LLumps := TList<Integer>.Create;
  try
    for LIndex := 0 to Length(ANames) - 1 do
    begin
      LName := OldUpper(ANames[LIndex]);
      if LName = 'C_START' then
      begin
        LInColormaps := True;
        Continue;
      end;
      if LName = 'C_END' then
      begin
        LInColormaps := False;
        Continue;
      end;
      if LInColormaps then
      begin
        for LEntry := LLumps.Count - 1 downto 0 do
          if OldUpper(ANames[LLumps[LEntry]]) = LName then
            LLumps.Delete(LEntry);
        LLumps.Add(LIndex);
      end;
    end;
    Result := LLumps.ToArray;
  finally
    LLumps.Free;
  end;
end;

procedure TTestPaletteCustomColormapLumps.CheckSelect(const AExpected, ANames: array of string);
var
  LNames: TArray<string>;
  LLumps: TArray<Integer>;
  LIndex: Integer;
begin
  SetLength(LNames, Length(ANames));
  for LIndex := 0 to High(ANames) do
    LNames[LIndex] := ANames[LIndex];

  LLumps := TCustomColormapLumps.Select(LNames);

  Assert.AreEqual<Integer>(Length(AExpected), Length(LLumps));
  for LIndex := 0 to High(AExpected) do
    Assert.AreEqual(AExpected[LIndex], LNames[LLumps[LIndex]]);
end;

procedure TTestPaletteCustomColormapLumps.DovrebbeDareVuotoSenzaNomi;
begin
  Assert.AreEqual<Integer>(0, Length(TCustomColormapLumps.Select(nil)));
end;

procedure TTestPaletteCustomColormapLumps.DovrebbeIgnorareINomiFuoriDaiMarcatori;
begin
  CheckSelect(['WATERMAP'],
    ['PLAYPAL', 'C_END', 'C_START', 'WATERMAP', 'C_END', 'COLORMAP']);
end;

procedure TTestPaletteCustomColormapLumps.DovrebbeTenereSoloUltimaColormapConLoStessoNomeInFondo;
var
  LLumps: TArray<Integer>;
begin
  LLumps := TCustomColormapLumps.Select(
    TArray<string>.Create('C_START', 'RED', 'BLUE', 'RED', 'C_END'));

  Assert.AreEqual<Integer>(2, Length(LLumps));
  Assert.AreEqual<Integer>(2, LLumps[0]);
  Assert.AreEqual<Integer>(3, LLumps[1]);
end;

procedure TTestPaletteCustomColormapLumps.DovrebbeRiconoscereMarcatoriENomiSenzaMaiuscole;
begin
  CheckSelect(['Red'], ['c_start', 'red', 'Red', 'c_End', 'BLUE']);
end;

procedure TTestPaletteCustomColormapLumps.DovrebbeArrivareAllaFineSenzaMarcatoreFinale;
begin
  CheckSelect(['RED', 'BLUE'], ['PLAYPAL', 'C_START', 'RED', 'BLUE']);
end;

procedure TTestPaletteCustomColormapLumps.DovrebbeSommareDueBlocchiEIgnorareIMarcatoriRipetuti;
begin
  CheckSelect(['RED', 'BLUE'],
    ['C_START', 'C_START', 'RED', 'C_END', 'C_END', 'GREEN', 'C_START', 'BLUE', 'C_END']);
end;

procedure TTestPaletteCustomColormapLumps.DovrebbeDareGliStessiLumpDelVecchioTestoSuDirectoryCasuali;
const
  // few names, so that they repeat; bytes above 127 are not letters for the engine
  NAMES: array[0..9] of string = ('C_START', 'c_start', 'C_END', 'c_end', 'RED', 'red',
    'BLUE', 'M'#$E8, 'M'#$C8, '');
var
  LRound: Integer;
  LIndex: Integer;
  LNames: TArray<string>;
  LExpected: TArray<Integer>;
  LActual: TArray<Integer>;
begin
  RandSeed := 266;
  for LRound := 0 to 999 do
  begin
    SetLength(LNames, Random(40));
    for LIndex := 0 to High(LNames) do
      LNames[LIndex] := NAMES[Random(Length(NAMES))];

    LExpected := OldScan(LNames);
    LActual := TCustomColormapLumps.Select(LNames);

    Assert.AreEqual<Integer>(Length(LExpected), Length(LActual), Format('round %d', [LRound]));
    for LIndex := 0 to High(LExpected) do
      Assert.AreEqual<Integer>(LExpected[LIndex], LActual[LIndex], Format('round %d', [LRound]));
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestPaletteCustomColormapLumps);

end.
