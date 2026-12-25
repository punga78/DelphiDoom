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
  System.Generics.Collections, DelphiDoom.Gui.UserInterface, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.GuiSurfaceRenderer, DelphiDoom.D3Game.Local,
  DelphiDoom.Doom3.GuiLog, DelphiDoom.Doom3.GuiMaterials, DelphiDoom.Doom3.HudGuis, DelphiDoom.Doom3.GuiDrawing,
  DelphiDoom.Doom3.GuiDrawing.Types;

type
  /// <summary>
  ///   The drawing of the gui surfaces of the views of <c>Doom3 -headless</c> with the guis of the game: the gui of
  ///   an entity is the one the entity found when it spawned (renderEntity.gui, with the states the scripts wrote with
  ///   <c>setGuiParm</c>), the global gui of a material is found in the same manager (one uiManager, as in the
  ///   original), and both draw into the gui model of that manager, the one the renderer of the gui surfaces empties
  ///   and emits. The guis and the game are not owned and must outlive the drawing
  /// </summary>
  TD3GuiSystem = class
  strict private
    FGuis: TD3HudGuis;
    FRenderer: TD3GuiSurfaceRenderer;
    FDrawing: TD3GuiDrawing;
    FGame: TD3GameLocal;
    FHandles: TDictionary<Integer, Integer>;
    FGlobalGuis: TDictionary<AnsiString, TGuiUserInterface>;
    FQuadsBefore: Integer;
    FKeys: Integer;
    FEntityCount: Integer;
    FFailed: Integer;
    function Resolve(const ASurface: TD3GuiSurface): TGuiUserInterface;
    function EntityGui(const AEntityNumber, ASlot: Integer): TGuiUserInterface;
    procedure CountEntityGuis(const AEntityNumber: Integer);
    function GetStats: TD3GuiDrawStats;
    function GetGuiCount: Integer;
    function GetUniqueGuiCount: Integer;
    function GetQuads: Integer;
    function GetLog: TD3GuiLog;
    function GetMaterials: TD3GuiMaterials;
  public
    /// <summary>EArgumentNilException when the guis of the entities are nil</summary>
    constructor Create(const AGuis: TD3HudGuis);
    destructor Destroy; override;
    /// <summary>
    ///   The entity of every render entity the game presented and the counts of the gui keys of its entities. The
    ///   game is not owned and must outlive the drawing
    /// </summary>
    procedure LoadGame(const AGame: TD3GameLocal);
    /// <summary>The gui surfaces of a view of the render world of the game drawn (after LoadGame)</summary>
    procedure DrawScene(const AView: TD3RenderView; const AScene: TD3SceneResult);
    /// <summary>The guis in the manager (shared ones once)</summary>
    property GuiCount: Integer read GetGuiCount;
    /// <summary>The guis made unique for an entity (gui_parm keys)</summary>
    property UniqueGuiCount: Integer read GetUniqueGuiCount;
    /// <summary>The keys gui, gui2, gui3 of the entities of the game</summary>
    property Keys: Integer read FKeys;
    /// <summary>The entities with at least one gui key</summary>
    property EntityCount: Integer read FEntityCount;
    /// <summary>The gui keys of the entities whose gui could not be read</summary>
    property Failed: Integer read FFailed;
    /// <summary>What the guis printed</summary>
    property Log: TD3GuiLog read GetLog;
    /// <summary>The distinct materials the guis asked</summary>
    property Materials: TD3GuiMaterials read GetMaterials;
    /// <summary>The counts of the drawing</summary>
    property Stats: TD3GuiDrawStats read GetStats;
    /// <summary>The quads the guis drew since LoadGame (renderSystem->DrawStretchPic calls of idDeviceContext)</summary>
    property Quads: Integer read GetQuads;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityGuiSet, DelphiDoom.D3Game.HudGui.Intf, DelphiDoom.D3Game.EntityRenderModels.Intf,
  DelphiDoom.Doom3.HudGuiAdapter;

{ TD3GuiSystem }

constructor TD3GuiSystem.Create(const AGuis: TD3HudGuis);
begin
  inherited Create;
  if not Assigned(AGuis) then
    raise EArgumentNilException.Create('AGuis');
  FGuis := AGuis;
  // the renderer empties and emits the model the device context of the manager draws into
  FRenderer := TD3GuiSurfaceRenderer.Create(FGuis.Model);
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
  inherited Destroy;
end;

procedure TD3GuiSystem.CountEntityGuis(const AEntityNumber: Integer);
var
  LEntity: TD3Entity;
  LSlot: Integer;
  LAny: Boolean;
begin
  LEntity := FGame.Entities[AEntityNumber];
  LAny := False;
  for LSlot := 0 to D3_ENTITY_GUI_SLOTS - 1 do
  begin
    if LEntity.SpawnArgs.GetString(TD3EntityGuiSet.GuiKey(LSlot)) = '' then
      Continue;
    LAny := True;
    Inc(FKeys);
    if not Assigned(EntityGui(AEntityNumber, LSlot)) then
      Inc(FFailed);
  end;
  if LAny then
    Inc(FEntityCount);
end;

procedure TD3GuiSystem.LoadGame(const AGame: TD3GameLocal);
var
  LNumber: Integer;
  LModel: TD3EntityRenderModel;
begin
  FGame := AGame;
  FQuadsBefore := FGuis.Device.DrawCalls;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    if not Assigned(AGame.Entities[LNumber]) then
      Continue;
    CountEntityGuis(LNumber);
    if Assigned(AGame.EntityRenderModels) and AGame.EntityRenderModels.FindEntityModel(LNumber, LModel) then
      FHandles.AddOrSetValue(LModel.Handle, LNumber);
  end;
end;

function TD3GuiSystem.EntityGui(const AEntityNumber, ASlot: Integer): TGuiUserInterface;
var
  LEntity: TD3Entity;
  LGui: ID3HudGui;
begin
  Result := nil;
  LEntity := FGame.Entities[AEntityNumber];
  if not Assigned(LEntity) or not Assigned(LEntity.Guis) then
    Exit;
  LGui := LEntity.Guis.Guis[ASlot];
  // the guis of the entities come from the manager of FGuis, whose adapter holds the gui of IdTech4\Gui
  if Assigned(LGui) and ((LGui as TObject) is TD3HudGuiAdapter) then
    Result := TD3HudGuiAdapter(LGui as TObject).Gui;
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
      Result := EntityGui(LNumber, ASurface.EntityGui - 1);
    Exit;
  end;
  // the global gui of a material: the original reads it once, when the material is parsed
  LKey := System.AnsiStrings.LowerCase(ASurface.GuiName);
  if not FGlobalGuis.TryGetValue(LKey, Result) then
  begin
    Result := FGuis.Manager.FindGui(ASurface.GuiName, True);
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
  Result := FGuis.Device.DrawCalls - FQuadsBefore;
end;

function TD3GuiSystem.GetLog: TD3GuiLog;
begin
  Result := FGuis.Log;
end;

function TD3GuiSystem.GetMaterials: TD3GuiMaterials;
begin
  Result := FGuis.Materials;
end;

function TD3GuiSystem.GetGuiCount: Integer;
begin
  Result := FGuis.Manager.Count;
end;

function TD3GuiSystem.GetUniqueGuiCount: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to FGuis.Manager.Count - 1 do
    if FGuis.Manager.Guis[LIndex].Uniqued then
      Inc(Result);
end;

end.
