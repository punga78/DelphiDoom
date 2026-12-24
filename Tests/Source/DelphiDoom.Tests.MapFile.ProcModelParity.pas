{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the MapFile library - parity of the .proc models       }
{                                                                              }
{  ParseModel and ParseShadowModel of Doom 3 (RenderWorld_load.cpp, real code  }
{  on the real idLexer, bcc32c; Tools\Verifica\251, proc_model.golden.txt).    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.MapFile.ProcModelParity;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.IOUtils, System.Classes, System.Generics.Collections, DUnitX.TestFramework,
  DelphiDoom.IdLib.Text.Lexer;

type
  [TestFixture]
  [Category('MapFile')]
  TTestProcModelParity = class
  strict private
    FCases: TDictionary<string, string>;
    FGolden: TDictionary<string, string>;
    function Golden(const AKey: string): string;
    function Words(const AKey: string): TArray<string>;
    procedure CheckFloat(const AExpected: string; const AActual: Single; const AMessage: string);
    procedure CheckNext(const ALexer: TIdLexer; const AName: string);
    procedure CheckModel(const ALexer: TIdLexer; const AName: string);
    procedure CheckShadowModel(const ALexer: TIdLexer; const AName: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [TestCase('due superfici', 'model')]
    [TestCase('su piu righe con commenti', 'modellines')]
    [TestCase('nessuna superficie', 'empty')]
    [TestCase('percorso senza virgolette', 'unquoted')]
    [TestCase('precisione dei numeri', 'precision')]
    [TestCase('numero di superfici mancante', 'nosurfacecount')]
    [TestCase('numero di superfici negativo', 'negativesurfaces')]
    [TestCase('vertice corto', 'shortvertex')]
    [TestCase('indice non numerico', 'badindex')]
    [TestCase('indice con la virgola', 'floatindex')]
    [TestCase('superficie non chiusa', 'missingsurfaceclose')]
    [TestCase('modello non chiuso', 'missingclose')]
    [TestCase('modello non aperto', 'missingopen')]
    procedure DovrebbeLeggereUnModelloComeIlCpp(const AName: string);
    [TestCase('volume d ombra', 'shadow')]
    [TestCase('volume vuoto', 'shadowempty')]
    [TestCase('vertice corto', 'shadowshort')]
    [TestCase('graffa mancante', 'shadownoclose')]
    [TestCase('numero non valido', 'shadowbadcount')]
    [TestCase('indice mancante', 'shadowmissingindex')]
    procedure DovrebbeLeggereUnVolumeDOmbraComeIlCpp(const AName: string);
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Token, DelphiDoom.MapFile.Proc.Types, DelphiDoom.MapFile.Proc.Model,
  DelphiDoom.MapFile.Proc.Surface, DelphiDoom.MapFile.Proc.ShadowModel, DelphiDoom.MapFile.Proc.ModelReader,
  DelphiDoom.MapFile.Proc.ShadowModelReader;

const
  DATA_FOLDER = '..\..\..\..\Tests\Data\MapFile\';

procedure TTestProcModelParity.Setup;
var
  LLines: TStringList;
  LFolder, LLine: string;
  LPos: Integer;
  LParts: TArray<string>;
begin
  FCases := TDictionary<string, string>.Create;
  FGolden := TDictionary<string, string>.Create;
  LFolder := TPath.Combine(TPath.GetDirectoryName(ParamStr(0)), DATA_FOLDER);
  LLines := TStringList.Create;
  try
    LLines.LoadFromFile(TPath.GetFullPath(LFolder + 'proc_model_cases.txt'));
    for LLine in LLines do
    begin
      LParts := LLine.Split(['|']);
      if (Length(LParts) = 3) and not LLine.StartsWith('#') then
        FCases.Add(LParts[0], LParts[2].Replace('\n', #10));
    end;
    LLines.LoadFromFile(TPath.GetFullPath(LFolder + 'proc_model.golden.txt'));
    for LLine in LLines do
    begin
      LPos := Pos(' |', LLine);
      if LPos > 0 then
        FGolden.Add(Copy(LLine, 1, LPos - 1), Trim(Copy(LLine, LPos + 2, MaxInt)));
    end;
  finally
    LLines.Free;
  end;
end;

procedure TTestProcModelParity.TearDown;
begin
  FCases.Free;
  FGolden.Free;
end;

function TTestProcModelParity.Golden(const AKey: string): string;
begin
  Assert.IsTrue(FGolden.TryGetValue('MODEL ' + AKey, Result), 'missing golden key ' + AKey);
end;

function TTestProcModelParity.Words(const AKey: string): TArray<string>;
begin
  Result := Golden(AKey).Split([' '], TStringSplitOptions.ExcludeEmpty);
end;

procedure TTestProcModelParity.CheckFloat(const AExpected: string; const AActual: Single; const AMessage: string);
var
  LBits: Cardinal;
begin
  LBits := PCardinal(@AActual)^;
  Assert.AreEqual(AExpected, '#' + LowerCase(IntToHex(LBits, 8)), AMessage);
end;

procedure TTestProcModelParity.CheckNext(const ALexer: TIdLexer; const AName: string);
var
  LToken: TIdToken;
  LText: string;
begin
  // the reader must stop where the original stops
  LToken := TIdToken.Create;
  if ALexer.ReadToken(LToken) then
    LText := string(LToken.Text)
  else
    LText := '<end>';
  Assert.AreEqual(Golden(AName + ' next'), LText, AName + ': next token');
end;

procedure TTestProcModelParity.CheckModel(const ALexer: TIdLexer; const AName: string);
var
  LModel: TProcModel;
  LSurface: TProcSurface;
  LVertex: TProcVertex;
  LExpected: TArray<string>;
  LSurfaceIndex, LIndex: Integer;
  LKey, LIndexes: string;
begin
  LModel := TProcModelReader.Parse(ALexer);
  try
    Assert.AreEqual(Golden(AName + ' head'), Format('[%s] %d', [string(LModel.Name), LModel.NumSurfaces]));
    for LSurfaceIndex := 0 to LModel.NumSurfaces - 1 do
    begin
      LSurface := LModel.Surfaces[LSurfaceIndex];
      LKey := Format('%s s%d', [AName, LSurfaceIndex]);
      Assert.AreEqual(Golden(LKey),
        Format('[%s] %d %d', [string(LSurface.Material), LSurface.NumVertices, LSurface.NumIndexes]));
      for LIndex := 0 to LSurface.NumVertices - 1 do
      begin
        LVertex := LSurface.Vertices[LIndex];
        LExpected := Words(Format('%sv%d', [LKey, LIndex]));
        CheckFloat(LExpected[0], LVertex.Position.X, LKey + ' x');
        CheckFloat(LExpected[1], LVertex.Position.Y, LKey + ' y');
        CheckFloat(LExpected[2], LVertex.Position.Z, LKey + ' z');
        CheckFloat(LExpected[3], LVertex.S, LKey + ' s');
        CheckFloat(LExpected[4], LVertex.T, LKey + ' t');
        CheckFloat(LExpected[5], LVertex.Normal.X, LKey + ' nx');
        CheckFloat(LExpected[6], LVertex.Normal.Y, LKey + ' ny');
        CheckFloat(LExpected[7], LVertex.Normal.Z, LKey + ' nz');
      end;
      LIndexes := '';
      for LIndex in LSurface.Indexes do
        LIndexes := LIndexes + ' ' + IntToStr(LIndex);
      Assert.AreEqual(Golden(LKey + 'i'), Trim(LIndexes));
    end;
  finally
    LModel.Free;
  end;
end;

procedure TTestProcModelParity.CheckShadowModel(const ALexer: TIdLexer; const AName: string);
var
  LModel: TProcShadowModel;
  LExpected: TArray<string>;
  LIndex: Integer;
  LKey, LIndexes: string;
begin
  LModel := TProcShadowModelReader.Parse(ALexer);
  try
    Assert.AreEqual(Golden(AName + ' head'), Format('[%s] 1', [string(LModel.Name)]));
    LKey := AName + ' s0';
    // the surface of the original has the default material, which the library does not keep
    Assert.AreEqual(Golden(LKey), Format('[] %d %d %d %d %d', [Length(LModel.Vertices), Length(LModel.Indexes),
      LModel.NumShadowIndexesNoCaps, LModel.NumShadowIndexesNoFrontCaps, LModel.ShadowCapPlaneBits]));
    for LIndex := 0 to High(LModel.Vertices) do
    begin
      LExpected := Words(Format('%sv%d', [LKey, LIndex]));
      CheckFloat(LExpected[0], LModel.Vertices[LIndex].X, LKey + ' x');
      CheckFloat(LExpected[1], LModel.Vertices[LIndex].Y, LKey + ' y');
      CheckFloat(LExpected[2], LModel.Vertices[LIndex].Z, LKey + ' z');
    end;
    LIndexes := '';
    for LIndex in LModel.Indexes do
      LIndexes := LIndexes + ' ' + IntToStr(LIndex);
    Assert.AreEqual(Golden(LKey + 'i'), Trim(LIndexes));
    LExpected := Words(LKey + 'b');
    CheckFloat(LExpected[0], LModel.Bounds.Mins.X, 'min x');
    CheckFloat(LExpected[1], LModel.Bounds.Mins.Y, 'min y');
    CheckFloat(LExpected[2], LModel.Bounds.Mins.Z, 'min z');
    CheckFloat(LExpected[3], LModel.Bounds.Maxs.X, 'max x');
    CheckFloat(LExpected[4], LModel.Bounds.Maxs.Y, 'max y');
    CheckFloat(LExpected[5], LModel.Bounds.Maxs.Z, 'max z');
  finally
    LModel.Free;
  end;
end;

procedure TTestProcModelParity.DovrebbeLeggereUnModelloComeIlCpp(const AName: string);
var
  LLexer: TIdLexer;
begin
  LLexer := TIdLexer.Create(PROC_LEXER_FLAGS);
  try
    LLexer.LoadMemory(AnsiString(FCases[AName]), AnsiString(AName));
    if FGolden.ContainsKey('MODEL ' + AName + ' error') then
      Assert.WillRaise(
        procedure
        begin
          CheckModel(LLexer, AName);
        end)
    else
    begin
      CheckModel(LLexer, AName);
      CheckNext(LLexer, AName);
    end;
  finally
    LLexer.Free;
  end;
end;

procedure TTestProcModelParity.DovrebbeLeggereUnVolumeDOmbraComeIlCpp(const AName: string);
var
  LLexer: TIdLexer;
begin
  LLexer := TIdLexer.Create(PROC_LEXER_FLAGS);
  try
    LLexer.LoadMemory(AnsiString(FCases[AName]), AnsiString(AName));
    if FGolden.ContainsKey('MODEL ' + AName + ' error') then
      Assert.WillRaise(
        procedure
        begin
          CheckShadowModel(LLexer, AName);
        end)
    else
    begin
      CheckShadowModel(LLexer, AName);
      CheckNext(LLexer, AName);
    end;
  finally
    LLexer.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestProcModelParity);

end.
