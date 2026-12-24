{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images of mars_city1          }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1 (the real data, read only  }
{  if they are there), 100 frames, the eight views of the render summary       }
{  through the scene adapter with the table of the images of the renderer:     }
{  every reference of the materials (ImageFromFile) and every image of a file  }
{  of the table loaded with the loading of the program (R_LoadImageProgram,    }
{  R_LoadImage, the TGA, the cube maps), as the lines of the harness of the    }
{  images.                                                                     }
{                                                                              }
{  With DD_D3IMAGEFILES_FOLDER=<folder> (outside the repository: the files are }
{  commercial data) the test writes there the references, the files it read    }
{  and its lines; Build-Harness-ImageFiles.ps1 -NoBuild -External <folder>     }
{  writes the answer of the real C++ and the test compares it at its next run. }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ImageFilesMarsCity;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('D3Backend')]
  [Category('RealData')]
  TTestD3BackendImageFilesMarsCity = class
  strict private
    class function Base: string; static;
    class function AddNormalsBytes(const AFolder, AHeader: string; const APixels: TDictionary<Integer, TBytes>;
      out ABytes, AAbove, ATotal, ALargest: Integer): Boolean; static;
  public
    /// <summary>
    ///   The table and the files of the images of the views of the start of mars_city1, and the comparison with the
    ///   real C++ when its answer is in the folder
    /// </summary>
    [Test]
    procedure DovrebbeCaricareLeImmaginiDelleVisteDellaPartenza;
  end;

implementation

uses
  System.IOUtils,
  System.Math,
  DelphiDoom.Clock.ManualClock,
  DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.Texture.IdImage.Intf,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Doom3.RenderSummary,
  DelphiDoom.Doom3.RenderBackend,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Settings,
  DelphiDoom.D3Backend.GlState,
  DelphiDoom.D3Backend.ImageSettings,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.ImageFileLoader.Intf,
  DelphiDoom.D3Backend.ImageManager,
  DelphiDoom.D3Backend.ImageManager.Types,
  DelphiDoom.D3Backend.GameFiles,
  DelphiDoom.D3Backend.VertexCache,
  DelphiDoom.D3Backend.ShadowCache,
  DelphiDoom.D3Backend.ShadowAdapter,
  DelphiDoom.D3Backend.DynamicStageImages,
  DelphiDoom.D3Backend.DeclMaterials,
  DelphiDoom.D3Backend.SceneAdapter,
  DelphiDoom.Tests.Shared.Fnv,
  DelphiDoom.Tests.D3Backend.FakeRecorder,
  DelphiDoom.Tests.D3Backend.LineLog,
  DelphiDoom.Tests.D3Backend.RecordingResolver,
  DelphiDoom.Tests.D3Backend.KeepingImageSource;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  SFolderVariable = 'DD_D3IMAGEFILES_FOLDER';
  SRefs = 'refs.txt';
  SFiles = 'files';
  SDelphiLines = 'imagefiles.delphi.txt';
  SCppLines = 'imagefiles.cpp.txt';
  START_FRAMES = 100;
  SPixels = 'pixels';
  // the largest distance of a byte of a normal map of addnormals from the one of the C++ (measured: see the test)
  MAX_ADDNORMALS_DELTA = 1;
  MAX_ADDNORMALS_MAPS = 23;
  MAX_ADDNORMALS_BYTES = 39835;

{ TTestD3BackendImageFilesMarsCity }

class function TTestD3BackendImageFilesMarsCity.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

class function TTestD3BackendImageFilesMarsCity.AddNormalsBytes(const AFolder, AHeader: string;
  const APixels: TDictionary<Integer, TBytes>; out ABytes, AAbove, ATotal, ALargest: Integer): Boolean;
var
  LParts: TArray<string>;
  LIndex, LByte: Integer;
  LMine, LTheirs: TBytes;
  LPath: string;
begin
  // the header: image <index> addnormals( ... ) <filter> <repeat> <allowDownSize> <depth> <cube>
  ABytes := 0;
  AAbove := 0;
  ATotal := 0;
  ALargest := 0;
  LParts := AHeader.Split([' ']);
  if (Length(LParts) < 3) or not LParts[2].StartsWith('addnormals') or not TryStrToInt(LParts[1], LIndex) or
    not APixels.TryGetValue(LIndex, LMine) then
    Exit(False);
  LPath := TPath.Combine(TPath.Combine(AFolder, SPixels), IntToStr(LIndex) + '.cpp.raw');
  if not TFile.Exists(LPath) then
    Exit(False);
  LTheirs := TFile.ReadAllBytes(LPath);
  if Length(LTheirs) <> Length(LMine) then
    Exit(False);
  for LByte := 0 to High(LMine) do
    if LMine[LByte] <> LTheirs[LByte] then
    begin
      Inc(ABytes);
      if LMine[LByte] > LTheirs[LByte] then
        Inc(AAbove);
      ALargest := Max(ALargest, Abs(Integer(LMine[LByte]) - Integer(LTheirs[LByte])));
    end;
  ATotal := Integer(Length(LMine));
  Result := True;
end;

procedure TTestD3BackendImageFilesMarsCity.DovrebbeCaricareLeImmaginiDelleVisteDellaPartenza;
var
  LBase, LSave, LFolder, LFilesFolder: string;
  LOutput: TStringBuilder;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LDefs: ID3RenderDefs;
  LSummary: TD3RenderSummary;
  LScenes: TList<TD3SceneResult>;
  LScene: TD3SceneResult;
  LRecorder: TTestD3BackendRecorder;
  LRecorderReference: IInterface;
  LLines, LCpp: TStringList;
  LLog: ILog;
  LDevice: ID3GlDevice;
  LState: ID3GlState;
  LSource: TTestD3BackendKeepingImageSource;
  LSourceReference: IIdImageSource;
  LLoader: ID3ImageFileLoader;
  LManager: TD3ImageManager;
  LManagerReference: IInterface;
  LResolver: TTestD3BackendRecordingResolver;
  LResolverReference: IInterface;
  LCache: TD3VertexCache;
  LCacheReference: IInterface;
  LShadowCache: TD3ShadowCache;
  LShadowCacheReference: IInterface;
  LAdapter: TD3BackendSceneAdapter;
  LInfo: TD3ImageEntryInfo;
  LImage: TImagingRgbaImage;
  LDepth: TMaterialTextureDepth;
  LFaces: TArray<TBytes>;
  LSize, LIndex, LFace, LFailed, LDifferent: Integer;
  LNear, LNearBytes, LLargest, LBytes, LLargestHere, LAbove, LAboveHere, LTotal, LTotalHere: Integer;
  LAddNormals: TDictionary<Integer, TBytes>;
  LLine: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LFolder := GetEnvironmentVariable(SFolderVariable);
  LFilesFolder := '';
  if LFolder <> '' then
    LFilesFolder := TPath.Combine(LFolder, SFiles);
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255imagefiles' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LOutput := TStringBuilder.Create;
  LScenes := TList<TD3SceneResult>.Create;
  LLines := TStringList.Create;
  LCpp := TStringList.Create;
  LAddNormals := TDictionary<Integer, TBytes>.Create;
  LEngine := nil;
  LAdapter := nil;
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        LOutput.Append(AText);
      end;
    LEnvironment.BasePath := LBase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    LEngine.Init(['+set', 'fs_basepath', AnsiString(LBase), '+set', 'fs_savepath', AnsiString(LSave), '+map', SMap]);
    for LIndex := 1 to START_FRAMES do
      LEngine.RunFrame;
    Assert.IsNotNull(LEngine.Game, LOutput.ToString);
    Assert.IsTrue(Supports(LEngine.Game.Game.RenderWorld, ID3RenderDefs, LDefs));
    LSummary := TD3RenderSummary.Create(LEngine.Game.Game, LEngine.Game.Presenter, LEngine.Game.RenderMaterials);
    try
      LSummary.OnScene :=
        procedure(const AView: TD3RenderView; const AScene: TD3SceneResult)
        begin
          LScenes.Add(AScene);
        end;
      LSummary.Run;
    finally
      LSummary.Free;
    end;

    // the table of the renderer, with the loading of the program over files that are kept for the C++
    LRecorder := TTestD3BackendRecorder.Create;
    LRecorderReference := LRecorder;
    LLog := TTestD3BackendLineLog.Create(LRecorder.Lines);
    LDevice := TD3RecordingGlDevice.Create(LRecorder);
    LState := TD3GlState.Create(LDevice, TD3BackendSettings.Create, LLog, TD3GlConfig.Make(640, 480, 8, 16));
    LSource := TTestD3BackendKeepingImageSource.Create(TD3BackendGameFiles.Create(LEngine.Files), LFilesFolder);
    LSourceReference := LSource;
    LLoader := TD3RenderBackend.ImageFileLoader(LSource, LLog);
    LManager := TD3ImageManager.Create(LDevice, LState, TD3ImageSettings.Create, LLog, TD3ImageConfig.Make, LLoader);
    LManagerReference := LManager;
    LResolver := TTestD3BackendRecordingResolver.Create(LManager);
    LResolverReference := LResolver;
    LCache := TD3VertexCache.Create;
    LCacheReference := LCache;
    LShadowCache := TD3ShadowCache.Create;
    LShadowCacheReference := LShadowCache;
    LAdapter := TD3BackendSceneAdapter.Create(TD3BackendDeclMaterials.Create(LEngine.DeclManager, LResolver), LDefs,
      LCache, TD3BackendShadowAdapter.Create(LShadowCache), TD3DynamicStageImages.Create(LManager.GetImage('_scratch'),
      LManager.GetImage('_scratch2')));
    LAdapter.BeginFrame;
    for LScene in LScenes do
      LAdapter.View(LScene);

    // the lines of the harness: the image of every reference, then every image of a file loaded
    for LIndex := 0 to LResolver.Images.Count - 1 do
      LLines.Add(Format('ref %d %d', [LIndex, LManager.IndexOfImage(LResolver.Images[LIndex] as ID3BackendImage)]));
    LFailed := 0;
    for LIndex := 0 to LManager.ImageCount - 1 do
    begin
      LInfo := LManager.EntryInfo(LIndex);
      if not LInfo.IsFile then
        Continue;
      LLines.Add(Format('image %d %s %d %d %d %d %d', [LIndex, string(LInfo.Name), Ord(LInfo.Filter),
        Ord(LInfo.RepeatMode), Ord(LInfo.AllowDownSize), Ord(LInfo.Depth), Ord(LInfo.CubeMap)]));
      if LInfo.CubeMap <> TMaterialCubeMap.Flat2D then
      begin
        if not LLoader.LoadCubeImages(LInfo.Name, LInfo.CubeMap, LFaces, LSize) then
        begin
          LLines.Add('failed');
          Inc(LFailed);
          Continue;
        end;
        LLine := Format('cube %d', [LSize]);
        for LFace := 0 to 5 do
          LLine := LLine + Format(' %.8x', [TTestFnv.Hash32(LFaces[LFace])]).ToLower;
        LLines.Add(LLine);
      end
      else
      begin
        LDepth := LInfo.Depth;
        if not LLoader.LoadImageProgram(LInfo.Name, LImage, LDepth) then
        begin
          LLines.Add('failed');
          Inc(LFailed);
          Continue;
        end;
        if string(LInfo.Name).StartsWith('addnormals') then
          LAddNormals.AddOrSetValue(LIndex, LImage.Pixels);
        LLines.Add(Format('load %d %d %d %s', [LImage.Width, LImage.Height, Ord(LDepth),
          Format('%.8x', [TTestFnv.Hash32(LImage.Pixels)]).ToLower]));
      end;
    end;
    System.Writeln(Format('mars_city1 images: %d references, %d images in the table (%d of files, %d not loaded), %d ' +
      'files read, %d asked and missing', [LResolver.Lines.Count, LManager.ImageCount, LManager.FileImageCount, LFailed,
      LSource.Read, LSource.Missing]));
    Assert.IsTrue(LManager.FileImageCount > 0, 'images of files');

    if LFolder = '' then
      Exit;
    ForceDirectories(LFolder);
    LResolver.Lines.SaveToFile(TPath.Combine(LFolder, SRefs), TEncoding.ASCII);
    LLines.SaveToFile(TPath.Combine(LFolder, SDelphiLines), TEncoding.ASCII);
    if not TFile.Exists(TPath.Combine(LFolder, SCppLines)) then
      Exit;
    LCpp.LoadFromFile(TPath.Combine(LFolder, SCppLines));
    LDifferent := Abs(LCpp.Count - LLines.Count);
    LNear := 0;
    LNearBytes := 0;
    LLargest := 0;
    LAbove := 0;
    LTotal := 0;
    for LIndex := 0 to Min(LCpp.Count, LLines.Count) - 1 do
      if LCpp[LIndex] <> LLines[LIndex] then
      begin
        // a normal map of addnormals: the bytes against the pixels the C++ wrote (sums of products in x87)
        if (LIndex > 0) and LCpp[LIndex].StartsWith('load ') and LLines[LIndex].StartsWith('load ') and
          AddNormalsBytes(LFolder, LLines[LIndex - 1], LAddNormals, LBytes, LAboveHere, LTotalHere, LLargestHere) then
        begin
          Inc(LNear);
          Inc(LNearBytes, LBytes);
          Inc(LAbove, LAboveHere);
          Inc(LTotal, LTotalHere);
          LLargest := Max(LLargest, LLargestHere);
          Continue;
        end;
        if LDifferent = 0 then
          System.Writeln(Format('images: first difference at line %d: [%s] [%s]', [LIndex + 1, LCpp[LIndex],
            LLines[LIndex]]));
        Inc(LDifferent);
      end;
    System.Writeln(Format('images against the real C++: %d and %d lines, %d different; %d normal maps of addnormals ' +
      '(%d bytes) with %d bytes of other value (%d above the C++, %d below; at most %d apart)', [LCpp.Count,
      LLines.Count, LDifferent, LNear, LTotal, LNearBytes, LAbove, LNearBytes - LAbove, LLargest]));
    Assert.AreEqual(0, LDifferent);
    // measured on these data (2026-12-23, Win32 and Win64): the data are fixed, no more maps and bytes than these, and
    // the bytes are one apart at most
    Assert.IsTrue(LNear <= MAX_ADDNORMALS_MAPS, 'more normal maps of addnormals with other bytes');
    Assert.IsTrue(LNearBytes <= MAX_ADDNORMALS_BYTES, 'more bytes of the normal maps of addnormals with other values');
    Assert.IsTrue(LLargest <= MAX_ADDNORMALS_DELTA, 'a byte of a normal map more than one apart');
  finally
    // everything that holds a surface, a material or a declaration of the engine goes before the engine
    LScene := Default(TD3SceneResult);
    LScenes.Free;
    LAdapter.Free;
    LResolverReference := nil;
    LManagerReference := nil;
    LLoader := nil;
    LSourceReference := nil;
    LState := nil;
    LDevice := nil;
    LDefs := nil;
    LEngine.Free;
    LCpp.Free;
    LAddNormals.Free;
    LLines.Free;
    LOutput.Free;
    if TDirectory.Exists(LSave) then
      TDirectory.Delete(LSave, True);
  end;
end;

end.
