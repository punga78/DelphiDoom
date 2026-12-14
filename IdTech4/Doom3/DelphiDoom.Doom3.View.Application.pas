{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the program                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Application;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.Scene, DelphiDoom.Doom3.View.Screen.Intf,
  DelphiDoom.Doom3.View.ImageLoader, DelphiDoom.Decl.Intf, DelphiDoom.MapFile.Map,
  DelphiDoom.Doom3.View.MapEntities, DelphiDoom.Doom3.View.SceneBuilder;

type
  /// <summary>
  ///   <c>Doom3 -viewmap +set fs_basepath folder +map name</c>: shows the static geometry of the .proc file with the
  ///   base image of each material. Only the files are read: no game, no script, no light
  /// </summary>
  TD3ViewApplication = class
  strict private
    FEnvironment: TD3EngineEnvironment;
    FOpener: TD3ViewScreenOpener;
    procedure Print(const AText: string);
    function StartFileSystem(const AOptions: TD3ViewOptions): IGameFileSystem;
    function CreateDecls(const AFileSystem: IGameFileSystem): IDeclManager;
    procedure AddEntityModels(const AFileSystem: IGameFileSystem; const ADecls: IDeclManager;
      const ABuilder: TD3ViewSceneBuilder; const AScene: TD3ViewScene; const AMap: TMapFile;
      const AEntities: TD3ViewMapEntities);
    function LoadScene(const AOptions: TD3ViewOptions; const AFileSystem: IGameFileSystem;
      out APose: TD3ViewPose): TD3ViewScene;
    function LoadTextures(const AScene: TD3ViewScene; const AImages: TD3ViewImageLoader;
      const AScreen: ID3ViewScreen): Boolean;
    procedure PrintSummary(const AScene: TD3ViewScene);
    procedure Fly(const AScene: TD3ViewScene; const APose: TD3ViewPose; const AScreen: ID3ViewScreen);
    function Show(const AOptions: TD3ViewOptions): Integer;
    function Execute(const AArguments: TArray<string>): Integer;
  public
    /// <summary>A program on the given environment and screen; without an opener it refuses to run</summary>
    constructor Create(const AEnvironment: TD3EngineEnvironment; const AOpener: TD3ViewScreenOpener);
    /// <summary>The exit code: 0 done, 1 the map cannot be shown, 2 wrong command line</summary>
    class function Run(const AArguments: TArray<string>; const AEnvironment: TD3EngineEnvironment;
      const AOpener: TD3ViewScreenOpener): Integer; static;
  end;

implementation

uses
  DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Factory, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Types,
  DelphiDoom.Decl.Base, DelphiDoom.Doom3.View.ModelDefs, DelphiDoom.Doom3.View.ModelLibrary,
  DelphiDoom.Doom3.View.EntityModels, DelphiDoom.MapFile.Proc.ProcFile, DelphiDoom.Texture.IdImage.Intf,
  DelphiDoom.Texture.IdImage.Loader, DelphiDoom.Imaging.Rgba.Image, DelphiDoom.Doom3.View.CommandLine,
  DelphiDoom.Doom3.View.LevelFiles, DelphiDoom.Doom3.View.MaterialPicker, DelphiDoom.Doom3.View.ImageSource,
  DelphiDoom.Doom3.View.Camera,
  DelphiDoom.Doom3.View.Loop, DelphiDoom.Doom3.View.Batch;

const
  SUsage = 'usage: Doom3 -viewmap +set fs_basepath <folder> +map <name>';
  SFailure = 'Fatal: %s: %s';
  STitle = 'DelphiDoom - %s';
  SLoading = 'loading %s';
  SEmpty = 'nothing to draw in %s';
  SFlat = 'flat color: %s';
  SSummary = 'materials: %d, textured: %d, flat color: %d, triangles: %d';
  SEntityModels = 'entity models: %d, heads: %d, missing or damaged: %d';
  SNoStart = 'no info_player_start: the camera is in the middle of the level';
  SControls = 'W A S D move, mouse looks, Space up, C down, Shift fast, Esc leaves';

constructor TD3ViewApplication.Create(const AEnvironment: TD3EngineEnvironment; const AOpener: TD3ViewScreenOpener);
begin
  inherited Create;
  FEnvironment := AEnvironment;
  FOpener := AOpener;
end;

class function TD3ViewApplication.Run(const AArguments: TArray<string>; const AEnvironment: TD3EngineEnvironment;
  const AOpener: TD3ViewScreenOpener): Integer;
var
  LApplication: TD3ViewApplication;
begin
  LApplication := TD3ViewApplication.Create(AEnvironment, AOpener);
  try
    Result := LApplication.Execute(AArguments);
  finally
    LApplication.Free;
  end;
end;

procedure TD3ViewApplication.Print(const AText: string);
begin
  FEnvironment.Output(AText + sLineBreak);
end;

function TD3ViewApplication.Execute(const AArguments: TArray<string>): Integer;
var
  LOptions: TD3ViewOptions;
begin
  LOptions := Default(TD3ViewOptions);
  LOptions.BasePath := FEnvironment.BasePath;
  LOptions.SavePath := FEnvironment.SavePath;
  if not Assigned(FOpener) or not TD3ViewCommandLine.TryParse(AArguments, LOptions) then
  begin
    Print(SUsage);
    Exit(D3_EXIT_USAGE);
  end;
  try
    Result := Show(LOptions);
  except
    on E: Exception do
    begin
      Print(Format(SFailure, [E.ClassName, E.Message]));
      Result := D3_EXIT_FAILURE;
    end;
  end;
end;

function TD3ViewApplication.StartFileSystem(const AOptions: TD3ViewOptions): IGameFileSystem;
var
  LSettings: TGameFsSettings;
begin
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := AOptions.BasePath;
  LSettings.SavePath := AOptions.SavePath;
  LSettings.CdPath := AOptions.CdPath;
  LSettings.DevPath := AOptions.DevPath;
  LSettings.Game := AOptions.Game;
  LSettings.GameBase := AOptions.GameBase;
  Result := TGameFileSystemFactory.CreateWithDisk(FEnvironment.Disk, LSettings);
  Result.Startup;
end;

function TD3ViewApplication.CreateDecls(const AFileSystem: IGameFileSystem): IDeclManager;
begin
  Result := TDeclFactory.CreateStandardManagerOnFileSystem(AFileSystem);
  // the entity definitions and the model definitions are what the game adds: both live in def\*.def
  Result.GetRegistry.RegisterDeclType('model', DECL_MODELDEF,
    function: IDecl
    begin
      Result := TDecl.Create;
    end);
  // the "export" blocks of the .def files are not entity definitions
  Result.GetRegistry.RegisterDeclType('export', DECL_MODELEXPORT,
    function: IDecl
    begin
      Result := TDecl.Create;
    end);
  Result.GetRegistry.RegisterDeclFolder('def', '.def', DECL_ENTITYDEF);
end;

procedure TD3ViewApplication.AddEntityModels(const AFileSystem: IGameFileSystem; const ADecls: IDeclManager;
  const ABuilder: TD3ViewSceneBuilder; const AScene: TD3ViewScene; const AMap: TMapFile;
  const AEntities: TD3ViewMapEntities);
var
  LModelDefs: TD3ViewModelDefs;
  LLibrary: TD3ViewModelLibrary;
  LModels: TD3ViewEntityModels;
begin
  LModelDefs := nil;
  LLibrary := nil;
  LModels := nil;
  try
    LModelDefs := TD3ViewModelDefs.Create(ADecls);
    LLibrary := TD3ViewModelLibrary.Create(AFileSystem);
    LModels := TD3ViewEntityModels.Create(ADecls, LModelDefs, LLibrary, Print);
    LModels.AddTo(AScene, ABuilder, AMap, AEntities);
    Print(Format(SEntityModels, [LModels.ModelCount, LModels.HeadCount, LModels.FailureCount]));
  finally
    LModels.Free;
    LLibrary.Free;
    LModelDefs.Free;
  end;
end;

function TD3ViewApplication.LoadScene(const AOptions: TD3ViewOptions; const AFileSystem: IGameFileSystem;
  out APose: TD3ViewPose): TD3ViewScene;
var
  LFiles: TD3ViewLevelFiles;
  LDecls: IDeclManager;
  LProc: TProcFile;
  LMap: TMapFile;
  LEntities: TD3ViewMapEntities;
  LPicker: TD3ViewMaterialPicker;
  LBuilder: TD3ViewSceneBuilder;
  LHasStart: Boolean;
begin
  LFiles := nil;
  LProc := nil;
  LMap := nil;
  LEntities := nil;
  LPicker := nil;
  LBuilder := nil;
  try
    LFiles := TD3ViewLevelFiles.Create(AFileSystem);
    LProc := LFiles.LoadProc(AOptions.MapName);
    LMap := LFiles.LoadMap(AOptions.MapName);
    LEntities := TD3ViewMapEntities.Create(LMap);
    LDecls := CreateDecls(AFileSystem);
    LPicker := TD3ViewMaterialPicker.Create(LDecls);
    LBuilder := TD3ViewSceneBuilder.Create(LPicker);
    LHasStart := LEntities.TryGetStart(APose);
    Result := LBuilder.Build(LProc, LEntities);
    try
      AddEntityModels(AFileSystem, LDecls, LBuilder, Result, LMap, LEntities);
    except
      FreeAndNil(Result);
      raise;
    end;
    if not LHasStart then
    begin
      Print(SNoStart);
      APose := Default(TD3ViewPose);
      APose.Position := Result.Center;
    end;
  finally
    LBuilder.Free;
    LPicker.Free;
    LEntities.Free;
    LMap.Free;
    LProc.Free;
    LFiles.Free;
  end;
end;

function TD3ViewApplication.LoadTextures(const AScene: TD3ViewScene; const AImages: TD3ViewImageLoader;
  const AScreen: ID3ViewScreen): Boolean;
var
  LHandles: TDictionary<string, Integer>;
  LBatch: TD3ViewBatch;
  LImage: TImagingRgbaImage;
  LKey: string;
  LHandle: Integer;
begin
  LHandles := TDictionary<string, Integer>.Create;
  try
    for LBatch in AScene.Batches do
    begin
      // the window answers while the level loads; False when it has been closed
      if not AScreen.Pump then
        Exit(False);
      LKey := LBatch.Material.ImageName.ToLower + '|' + BoolToStr(LBatch.Material.Clamp);
      if not LHandles.TryGetValue(LKey, LHandle) then
      begin
        LHandle := 0;
        if AImages.TryLoad(LBatch.Material.ImageName, LImage) then
          LHandle := AScreen.UploadTexture(LImage, LBatch.Material.Clamp);
        LHandles.Add(LKey, LHandle);
      end;
      LBatch.SetTexture(LHandle);
    end;
    Result := True;
  finally
    LHandles.Free;
  end;
end;

procedure TD3ViewApplication.PrintSummary(const AScene: TD3ViewScene);
var
  LBatch: TD3ViewBatch;
  LTextured: Integer;
begin
  LTextured := 0;
  for LBatch in AScene.Batches do
    if LBatch.Texture <> 0 then
      Inc(LTextured)
    else
      Print(Format(SFlat, [LBatch.Name]));
  Print(Format(SSummary, [AScene.Batches.Count, LTextured, AScene.Batches.Count - LTextured,
    AScene.TriangleCount]));
  Print(SControls);
end;

procedure TD3ViewApplication.Fly(const AScene: TD3ViewScene; const APose: TD3ViewPose;
  const AScreen: ID3ViewScreen);
var
  LCamera: TD3ViewCamera;
  LLoop: TD3ViewLoop;
begin
  AScreen.SetScene(AScene);
  LCamera := TD3ViewCamera.Create(APose);
  try
    LLoop := TD3ViewLoop.Create(AScreen, FEnvironment.Clock);
    try
      LLoop.Run(LCamera);
    finally
      LLoop.Free;
    end;
  finally
    LCamera.Free;
  end;
end;

function TD3ViewApplication.Show(const AOptions: TD3ViewOptions): Integer;
var
  LFileSystem: IGameFileSystem;
  LSource: IIdImageSource;
  LImages: TD3ViewImageLoader;
  LScene: TD3ViewScene;
  LScreen: ID3ViewScreen;
  LPose: TD3ViewPose;
begin
  Print(Format(SLoading, [TD3ViewLevelFiles.MapPath(AOptions.MapName)]));
  LFileSystem := StartFileSystem(AOptions);
  LImages := nil;
  LScene := LoadScene(AOptions, LFileSystem, LPose);
  try
    if LScene.TriangleCount = 0 then
      raise ED3ViewException.CreateFmt(SEmpty, [AOptions.MapName]);
    LScreen := FOpener(Format(STitle, [AOptions.MapName]), D3_VIEW_WIDTH, D3_VIEW_HEIGHT);
    LSource := TD3ViewImageSource.Create(LFileSystem);
    LImages := TD3ViewImageLoader.Create(LSource, TIdImageLoader.Create(LSource));
    if LoadTextures(LScene, LImages, LScreen) then
    begin
      PrintSummary(LScene);
      Fly(LScene, LPose, LScreen);
    end;
    Result := D3_EXIT_OK;
  finally
    // the screen goes first: it draws the scene
    LScreen := nil;
    LImages.Free;
    LScene.Free;
  end;
end;

end.
