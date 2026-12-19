{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the guis of the summary               }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiSystem;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.Gui.Manager,
  DelphiDoom.Gui.UserInterface, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf, DelphiDoom.D3Render.GuiModel, DelphiDoom.D3Render.GuiModelDeviceContext,
  DelphiDoom.D3Render.GuiSurfaceRenderer,
  DelphiDoom.D3Game.Local, DelphiDoom.Doom3.GuiLog, DelphiDoom.Doom3.GuiMaterials, DelphiDoom.Doom3.EntityGuis,
  DelphiDoom.Doom3.GuiDrawing, DelphiDoom.Doom3.GuiDrawing.Types;

type
  /// <summary>
  ///   The composition of the guis of <c>Doom3 -headless</c>: the gui model of the renderer (tr.guiModel, default
  ///   material _default) behind the device context of the guis, the manager of the guis (uiManager) on the file
  ///   system of the game with the cvars at their defaults (sys_lang english), the tables of the declarations and the
  ///   dictionary of strings/english.lang, the guis of the entities of the game
  ///   and the drawing of the gui surfaces of the views. The guis are read when <c>LoadGame</c> is called (the original
  ///   reads them when each entity spawns), so what the game did to them during the frames is not there
  /// </summary>
  TD3GuiSystem = class
  strict private
    FLog: TD3GuiLog;
    FLogRef: IInterface;
    FMaterials: TD3GuiMaterials;
    FMaterialsRef: IInterface;
    FModel: TD3GuiModel;
    FDevice: TD3GuiModelDeviceContext;
    FDeviceRef: IInterface;
    FManager: TGuiUserInterfaceManager;
    FEntityGuis: TD3EntityGuis;
    FRenderer: TD3GuiSurfaceRenderer;
    FDrawing: TD3GuiDrawing;
    FGame: TD3GameLocal;
    FHandles: TDictionary<Integer, Integer>;
    FGlobalGuis: TDictionary<AnsiString, TGuiUserInterface>;
    function Resolve(const ASurface: TD3GuiSurface): TGuiUserInterface;
    function GetStats: TD3GuiDrawStats;
    function GetGuiCount: Integer;
    function GetUniqueGuiCount: Integer;
    function GetQuads: Integer;
  public
    /// <summary>EArgumentNilException when the file system or the declarations are nil</summary>
    constructor Create(const AFiles: IIdLibFileSystem; const ADeclarations: IDeclFinder);
    destructor Destroy; override;
    /// <summary>
    ///   The guis of every entity of the game (in the order of the entity numbers) at the game time, and the entity of
    ///   every render entity the game presented. The game is not owned and must outlive the drawing
    /// </summary>
    procedure LoadGame(const AGame: TD3GameLocal);
    /// <summary>The gui surfaces of a view of the render world of the game drawn (after LoadGame)</summary>
    procedure DrawScene(const AView: TD3RenderView; const AScene: TD3SceneResult);
    /// <summary>The guis in the manager (shared ones once)</summary>
    property GuiCount: Integer read GetGuiCount;
    /// <summary>The guis made unique for an entity (gui_parm keys)</summary>
    property UniqueGuiCount: Integer read GetUniqueGuiCount;
    /// <summary>The entities with a gui key, their gui keys and the keys whose gui could not be read</summary>
    property EntityGuis: TD3EntityGuis read FEntityGuis;
    /// <summary>What the guis printed</summary>
    property Log: TD3GuiLog read FLog;
    /// <summary>The distinct materials the guis asked</summary>
    property Materials: TD3GuiMaterials read FMaterials;
    /// <summary>The counts of the drawing</summary>
    property Stats: TD3GuiDrawStats read GetStats;
    /// <summary>The quads the guis drew (renderSystem->DrawStretchPic calls of idDeviceContext)</summary>
    property Quads: Integer read GetQuads;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings, DelphiDoom.IdLib.Core.Intf, DelphiDoom.Gui.Material.Intf,
  DelphiDoom.Gui.DeviceContext.Intf, DelphiDoom.Gui.Cvars.Intf, DelphiDoom.Gui.Cvars,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityRenderModels.Intf, DelphiDoom.Doom3.GuiLanguage, DelphiDoom.Doom3.GuiTables;

const
  // tr.defaultMaterial
  DEFAULT_MATERIAL = '_default';

{ TD3GuiSystem }

constructor TD3GuiSystem.Create(const AFiles: IIdLibFileSystem; const ADeclarations: IDeclFinder);
var
  LCvars: IGuiCvars;
  LSurface: IGuiDeviceContext;
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(ADeclarations) then
    raise EArgumentNilException.Create('ADeclarations');
  FLog := TD3GuiLog.Create;
  FLogRef := FLog;
  FMaterials := TD3GuiMaterials.Create;
  FMaterialsRef := FMaterials;
  FModel := TD3GuiModel.Create(FMaterials.FindMaterial(DEFAULT_MATERIAL));
  FDevice := TD3GuiModelDeviceContext.Create(FModel);
  FDeviceRef := FDevice;
  LSurface := FDevice;
  LCvars := TGuiCvarSet.Create;
  FManager := TGuiUserInterfaceManager.Create(AFiles, FLog, LSurface, FMaterials, LCvars, nil, nil,
    TD3GuiLanguage.Create(AFiles, FLog), TD3GuiTables.Create(ADeclarations));
  FManager.Init;
  FEntityGuis := TD3EntityGuis.Create(FManager);
  FRenderer := TD3GuiSurfaceRenderer.Create(FModel);
  FDrawing := TD3GuiDrawing.Create(FRenderer, Resolve);
  FHandles := TDictionary<Integer, Integer>.Create;
  FGlobalGuis := TDictionary<AnsiString, TGuiUserInterface>.Create;
end;

destructor TD3GuiSystem.Destroy;
begin
  FGlobalGuis.Free;
  FHandles.Free;
  FDrawing.Free;
  FRenderer.Free;
  FEntityGuis.Free;
  // the manager frees the guis and their device context, which holds the surface over the model
  FManager.Free;
  FDeviceRef := nil;
  FModel.Free;
  inherited Destroy;
end;

procedure TD3GuiSystem.LoadGame(const AGame: TD3GameLocal);
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LModel: TD3EntityRenderModel;
begin
  FGame := AGame;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := AGame.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    FEntityGuis.AddEntity(LNumber, LEntity.SpawnArgs, AGame.GetTime);
    if Assigned(AGame.EntityRenderModels) and AGame.EntityRenderModels.FindEntityModel(LNumber, LModel) then
      FHandles.AddOrSetValue(LModel.Handle, LNumber);
  end;
end;

function TD3GuiSystem.Resolve(const ASurface: TD3GuiSurface): TGuiUserInterface;
var
  LNumber: Integer;
  LKey: AnsiString;
begin
  Result := nil;
  if ASurface.EntityGui > 0 then
  begin
    if FHandles.TryGetValue(ASurface.EntityHandle, LNumber) then
      Result := FEntityGuis.Gui(LNumber, ASurface.EntityGui - 1);
    Exit;
  end;
  // the global gui of a material: the original reads it once, when the material is parsed
  LKey := System.AnsiStrings.LowerCase(ASurface.GuiName);
  if not FGlobalGuis.TryGetValue(LKey, Result) then
  begin
    Result := FManager.FindGui(ASurface.GuiName, True);
    FGlobalGuis.Add(LKey, Result);
  end;
end;

procedure TD3GuiSystem.DrawScene(const AView: TD3RenderView; const AScene: TD3SceneResult);
begin
  if Assigned(FGame) then
    FDrawing.DrawScene(AView, AScene, FGame.RenderWorld.Defs);
end;

function TD3GuiSystem.GetStats: TD3GuiDrawStats;
begin
  Result := FDrawing.Stats;
end;

function TD3GuiSystem.GetQuads: Integer;
begin
  Result := FDevice.DrawCalls;
end;

function TD3GuiSystem.GetGuiCount: Integer;
begin
  Result := FManager.Count;
end;

function TD3GuiSystem.GetUniqueGuiCount: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to FManager.Count - 1 do
    if FManager.Guis[LIndex].Uniqued then
      Inc(Result);
end;

end.
