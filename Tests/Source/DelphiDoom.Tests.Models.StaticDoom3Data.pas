{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - the .ase and .lwo models that  }
{  mars_city1 uses, read from the pk4 of Doom 3 through the model manager      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.StaticDoom3Data;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Models.Manager.Intf,
  DelphiDoom.Tests.Models.AnimSupport,
  DelphiDoom.Tests.Models.Q3PakSupport;

type
  /// <summary>
  ///   The pk4 of Doom 3 in Reference\_dati\doom3\base (data of the game, never copied into the repository): the 154
  ///   .ase and .lwo files that the entities of mars_city1 name as model (list in
  ///   Tests\Data\Models\static\mars_city1.models.txt) are loaded by the manager with the standard loaders. A model
  ///   that is not read would be the default cube with a warning. The tests pass without running when the pk4 are not
  ///   there.
  /// </summary>
  [TestFixture]
  [Category('models')]
  TTestModelsStaticDoom3Data = class(TObject)
  strict private
    FPaks: TQ3PakFiles;
    FPaksKeeper: IInterface;
    FLog: TRecordingLog;
    FLogKeeper: IInterface;
    FManager: IRenderModelManager;
    FNames: TStringList;
    function FindBaseFolder: string;
    function FindListFile: string;
    function FindGoldenFile: string;
    function FindData(const ARelative: string): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCaricareTuttiIModelliStaticiDiMarsCity1;
    [Test]
    procedure DovrebbeDareSuperficiConIndiciValidiENormaliFinite;
    [Test]
    procedure DovrebbeDareLeStesseSuperficiDelCppPerIModelliDiMarsCity1;
  end;

implementation

uses
  System.IOUtils,
  System.Math,
  System.Generics.Collections,
  DelphiDoom.Models.Source.Intf,
  DelphiDoom.Models.Static.Types,
  DelphiDoom.Models.Static.Ase.Types,
  DelphiDoom.Models.Static.Intf,
  DelphiDoom.Models.Static.Triangles,
  DelphiDoom.Models.StaticModelLoader.Intf,
  DelphiDoom.Models.Static.Factory,
  DelphiDoom.Models.Manager.Factory;

type
  /// <summary>IModelFileSource over the pak files; the time stamp is 0, as for a file inside a pk4</summary>
  TPakModelSource = class(TInterfacedObject, IModelFileSource)
  strict private
    FPaks: TQ3PakFiles;
  public
    constructor Create(const APaks: TQ3PakFiles);
    function ReadFile(const AName: AnsiString; out AData: AnsiString; out ATimeStamp: Int64): Boolean;
  end;

function ResolveToBase(const ASource: AnsiString): AnsiString;
var
  LText: string;
  LPosition: Integer;
begin
  // OSPathToRelativePath: what follows "base/" or "base\", with forward slashes
  LText := string(ASource).Replace('\', '/');
  LPosition := LText.ToLower.IndexOf('/base/');
  if LPosition >= 0 then
    LText := LText.Substring(LPosition + 6);
  Result := AnsiString(LText);
end;

{ TPakModelSource }

constructor TPakModelSource.Create(const APaks: TQ3PakFiles);
begin
  inherited Create;
  FPaks := APaks;
end;

function TPakModelSource.ReadFile(const AName: AnsiString; out AData: AnsiString; out ATimeStamp: Int64): Boolean;
begin
  ATimeStamp := 0;
  Result := FPaks.FileLength(string(AName)) >= 0;
  if Result then
    AData := FPaks.ReadText(string(AName))
  else
    AData := '';
end;

{ TTestModelsStaticDoom3Data }

function TTestModelsStaticDoom3Data.FindBaseFolder: string;
var
  LFolder, LCandidate: string;
  LLevel: Integer;
begin
  LFolder := TPath.GetDirectoryName(ParamStr(0));
  for LLevel := 0 to 8 do
  begin
    LCandidate := TPath.Combine(LFolder, 'Reference\_dati\doom3\base');
    if TDirectory.Exists(LCandidate) then
      Exit(LCandidate);
    LFolder := TPath.GetDirectoryName(LFolder);
    if LFolder = '' then
      Break;
  end;
  Result := '';
end;

function TTestModelsStaticDoom3Data.FindData(const ARelative: string): string;
var
  LFolder, LCandidate: string;
  LLevel: Integer;
begin
  LFolder := TPath.GetDirectoryName(ParamStr(0));
  for LLevel := 0 to 8 do
  begin
    LCandidate := TPath.Combine(LFolder, ARelative);
    if TFile.Exists(LCandidate) then
      Exit(LCandidate);
    LFolder := TPath.GetDirectoryName(LFolder);
    if LFolder = '' then
      Break;
  end;
  Result := '';
end;

function TTestModelsStaticDoom3Data.FindListFile: string;
begin
  Result := FindData('Tests\Data\Models\static\mars_city1.models.txt');
end;

function TTestModelsStaticDoom3Data.FindGoldenFile: string;
begin
  Result := FindData('Tests\Data\Models\static\mars_city1.golden.txt');
end;

procedure TTestModelsStaticDoom3Data.Setup;
var
  LBase, LList: string;
  LPaks: TArray<string>;
  LSource: IModelFileSource;
begin
  FNames := TStringList.Create;
  LBase := FindBaseFolder;
  LList := FindListFile;
  if (LBase = '') or (LList = '') then
    Exit;
  LPaks := TDirectory.GetFiles(LBase, '*.pk4');
  TArray.Sort<string>(LPaks);
  FPaks := TQ3PakFiles.Create(LPaks);
  FPaksKeeper := FPaks;
  FLog := TRecordingLog.Create;
  FLogKeeper := FLog;
  FNames.LoadFromFile(LList);
  LSource := TPakModelSource.Create(FPaks);
  FManager := TRenderModelManagerFactory.CreateManager(LSource,
    TRenderModelManagerFactory.CreateStandardLoaders(LSource, TStaticLoadOptions.Default, ResolveToBase, nil, FLog),
    FLog);
  FManager.Init;
end;

procedure TTestModelsStaticDoom3Data.TearDown;
begin
  if Assigned(FManager) then
    FManager.Shutdown;
  FManager := nil;
  FLogKeeper := nil;
  FPaksKeeper := nil;
  FNames.Free;
end;

procedure TTestModelsStaticDoom3Data.DovrebbeCaricareTuttiIModelliStaticiDiMarsCity1;
var
  LName: string;
  LModel: IRenderModel;
  LFailed, LLoaded, LSurfaces, LVerts, LIndexes: Integer;
  LFailures: string;
begin
  if not Assigned(FManager) then
    Exit;
  LFailed := 0;
  LLoaded := 0;
  LSurfaces := 0;
  LVerts := 0;
  LIndexes := 0;
  for LName in FNames do
  begin
    if LName.Trim = '' then
      Continue;
    LModel := FManager.FindModel(AnsiString(LName.Trim));
    LModel.LoadModel;
    if LModel.IsDefaultModel then
    begin
      Inc(LFailed);
      LFailures := LFailures + LName + ' ';
      Continue;
    end;
    Inc(LLoaded);
    Inc(LSurfaces, LModel.Static.NumSurfaces);
    Inc(LVerts, LModel.Static.TotalVerts);
    Inc(LIndexes, LModel.Static.TotalIndexes);
  end;
  TDUnitX.CurrentRunner.Log(Format('mars_city1: %d models read, %d default cubes, %d surfaces, %d vertices, ' +
    '%d indexes, %d warnings', [LLoaded, LFailed, LSurfaces, LVerts, LIndexes, FLog.Count]));
  Assert.AreEqual(0, LFailed, 'not read: ' + LFailures);
  Assert.AreEqual(FNames.Count, LLoaded);
end;

procedure TTestModelsStaticDoom3Data.DovrebbeDareSuperficiConIndiciValidiENormaliFinite;
var
  LName: string;
  LModel: IRenderModel;
  LSurface: TStaticSurface;
  LSurfaceIndex, LIndex: Integer;
  LBad: Integer;
begin
  if not Assigned(FManager) then
    Exit;
  LBad := 0;
  for LName in FNames do
  begin
    if LName.Trim = '' then
      Continue;
    LModel := FManager.FindModel(AnsiString(LName.Trim));
    LModel.LoadModel;
    for LSurfaceIndex := 0 to LModel.Static.NumSurfaces - 1 do
    begin
      LSurface := LModel.Static.Surfaces[LSurfaceIndex];
      if not LSurface.HasGeometry then
        Continue;
      for LIndex := 0 to LSurface.Triangles.NumIndexes - 1 do
        if (LSurface.Triangles.Indexes[LIndex] < 0) or
          (LSurface.Triangles.Indexes[LIndex] >= LSurface.Triangles.NumVerts) then
          Inc(LBad);
      for LIndex := 0 to LSurface.Triangles.NumVerts - 1 do
        if IsNan(LSurface.Triangles.Verts[LIndex].Normal.X) or IsNan(LSurface.Triangles.Verts[LIndex].Xyz.X) then
          Inc(LBad);
    end;
  end;
  Assert.AreEqual(0, LBad);
end;

procedure TTestModelsStaticDoom3Data.DovrebbeDareLeStesseSuperficiDelCppPerIModelliDiMarsCity1;
const
  RELATIVE_TOLERANCE = 1E-4;
  ABSOLUTE_TOLERANCE = 1E-3;
var
  LGolden: TStringList;
  LLine, LName: string;
  LParts, LNumbers, LBounds: TArray<string>;
  LOptions: TStaticLoadOptions;
  LLoader: IStaticModelLoader;
  LModel: IStaticModel;
  LSurface: TStaticSurface;
  LVertex: TStaticDrawVert;
  LKey, LSurfaceText: string;
  LSurfaceIndex, LIndex, LItem, LChecked: Integer;
  LHashIndexes, LHashColors: UInt64;
  LSums: array[0..15] of Double;
  LValues: array[0..7] of Single;
  LMins, LMaxs: array[0..2] of Single;
  LBits: Cardinal;
  LExpected, LActual: Double;
  LCounts: TArray<string>;
  LByteData: AnsiString;
  LBytes: TBytes;
begin
  if (not Assigned(FManager)) or (FindGoldenFile = '') then
    Exit;
  LGolden := TStringList.Create;
  try
    LGolden.LoadFromFile(FindGoldenFile);
    LOptions := TStaticLoadOptions.Default;
    LChecked := 0;
    for LLine in LGolden do
    begin
      if LLine.Trim = '' then
        Continue;
      LParts := LLine.Split([' | ']);
      LKey := LParts[0];
      LName := LKey.Substring(0, LKey.LastIndexOf(' '));
      LSurfaceIndex := StrToInt(LKey.Substring(LKey.LastIndexOf(' ') + 2));
      // one model for all its surfaces: the manager reads the file, the loader is the one of the parity harness
      LByteData := FPaks.ReadText(LName);
      SetLength(LBytes, Length(LByteData));
      Move(LByteData[1], LBytes[0], Length(LByteData));
      LLoader := TStaticModelFactory.CreateLoaderFor(LName, LOptions);
      LModel := LLoader.Load(LBytes, LName);
      Assert.IsTrue(LSurfaceIndex < LModel.NumSurfaces, LKey + ': surface missing');
      LSurface := LModel.Surfaces[LSurfaceIndex];
      LSurfaceText := LKey;
      LNumbers := LParts[1].Split([' ']);
      Assert.AreEqual(LNumbers[0], IntToStr(LSurface.Id), LSurfaceText + ': id');
      Assert.AreEqual(LNumbers[1], string(LSurface.MaterialName), LSurfaceText + ': material');
      LCounts := LParts[2].Split([' ']);
      Assert.AreEqual(LCounts[0], IntToStr(LSurface.Triangles.NumVerts), LSurfaceText + ': vertexes');
      Assert.AreEqual(LCounts[1], IntToStr(LSurface.Triangles.NumIndexes), LSurfaceText + ': indexes');
      Assert.AreEqual(LCounts[2], IntToStr(Ord(LSurface.Triangles.GenerateNormals)),
        LSurfaceText + ': generateNormals');
      LHashIndexes := 2166136261;
      for LIndex := 0 to LSurface.Triangles.NumIndexes - 1 do
        LHashIndexes := ((LHashIndexes xor Cardinal(LSurface.Triangles.Indexes[LIndex])) * 16777619) and $FFFFFFFF;
      Assert.AreEqual(LCounts[3], LowerCase(IntToHex(LHashIndexes, 8)), LSurfaceText + ': index list');
      LHashColors := 2166136261;
      FillChar(LSums, SizeOf(LSums), 0);
      for LItem := 0 to 2 do
      begin
        LMins[LItem] := MaxSingle;
        LMaxs[LItem] := -MaxSingle;
      end;
      for LIndex := 0 to LSurface.Triangles.NumVerts - 1 do
      begin
        LVertex := LSurface.Triangles.Verts[LIndex];
        LValues[0] := LVertex.Xyz.X;
        LValues[1] := LVertex.Xyz.Y;
        LValues[2] := LVertex.Xyz.Z;
        LValues[3] := LVertex.St.X;
        LValues[4] := LVertex.St.Y;
        LValues[5] := LVertex.Normal.X;
        LValues[6] := LVertex.Normal.Y;
        LValues[7] := LVertex.Normal.Z;
        for LItem := 0 to 7 do
        begin
          LSums[LItem] := LSums[LItem] + LValues[LItem];
          LSums[8 + LItem] := LSums[8 + LItem] + (LIndex + 1) * Double(LValues[LItem]);
        end;
        for LItem := 0 to 2 do
        begin
          if LValues[LItem] < LMins[LItem] then
            LMins[LItem] := LValues[LItem];
          if LValues[LItem] > LMaxs[LItem] then
            LMaxs[LItem] := LValues[LItem];
        end;
        LHashColors := ((LHashColors xor LVertex.Color.R) * 16777619) and $FFFFFFFF;
        LHashColors := ((LHashColors xor LVertex.Color.G) * 16777619) and $FFFFFFFF;
        LHashColors := ((LHashColors xor LVertex.Color.B) * 16777619) and $FFFFFFFF;
        LHashColors := ((LHashColors xor LVertex.Color.A) * 16777619) and $FFFFFFFF;
      end;
      Assert.AreEqual(LCounts[4], LowerCase(IntToHex(LHashColors, 8)), LSurfaceText + ': colors');
      LBounds := LParts[3].Trim.Split([' ']);
      for LItem := 0 to 5 do
      begin
        LBits := StrToUInt('$' + LBounds[LItem].Substring(1));
        if LItem < 3 then
          LActual := LMins[LItem]
        else
          LActual := LMaxs[LItem - 3];
        LExpected := PSingle(@LBits)^;
        if LSurface.Triangles.NumVerts > 0 then
          Assert.IsTrue(LExpected = LActual,
            Format('%s: bounds[%d] %g <> %g', [LSurfaceText, LItem, LExpected, LActual]));
      end;
      LNumbers := LParts[4].Trim.Split([' ']);
      for LItem := 0 to 15 do
      begin
        LExpected := StrToFloat(LNumbers[LItem], TFormatSettings.Invariant);
        Assert.IsTrue(Abs(LExpected - LSums[LItem]) <= RELATIVE_TOLERANCE * Abs(LExpected) + ABSOLUTE_TOLERANCE,
          Format('%s: sum[%d] %g <> %g', [LSurfaceText, LItem, LExpected, LSums[LItem]]));
      end;
      Inc(LChecked);
    end;
    Assert.AreEqual(LGolden.Count, LChecked);
  finally
    LGolden.Free;
  end;
end;

end.