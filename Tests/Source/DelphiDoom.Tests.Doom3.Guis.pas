{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the guis of the Doom 3 headless program                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.Guis;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.Gui.Manager, DelphiDoom.Doom3.GuiLog,
  DelphiDoom.Doom3.GuiMaterials, DelphiDoom.D3Render.GuiModel;

type
  /// <summary>
  ///   The guis of the entities (AddRenderGui, UpdateGuiParms), the materials, the tables, the log and the drawing of
  ///   the gui surfaces of a view, with guis in memory and a fake render world (no data of the game)
  /// </summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3Guis = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IInterface;
    FLog: TD3GuiLog;
    FLogRef: IInterface;
    FMaterials: TD3GuiMaterials;
    FMaterialsRef: IInterface;
    FManager: TGuiUserInterfaceManager;
    FModel: TD3GuiModel;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IMaterialiDovrebberoEssereGliStessiSenzaGuardareLeMaiuscole;
    [Test]
    procedure DovrebbeCaricareLeGuiDiUnEntitaConIParametri;
    [Test]
    procedure DovrebbeCondividereUnaGuiSenzaParametri;
    [Test]
    procedure DovrebbeIgnorareUnEntitaSenzaGui;
    [Test]
    procedure IlLogDovrebbeContareGliAvvisiETenerliUnaVolta;
    [Test]
    procedure DovrebbeTrovareUnaTabellaDelleDichiarazioni;
    [Test]
    procedure DovrebbeDisegnareLaGuiDiUnaSuperficie;
    [Test]
    procedure DovrebbeContareLeSuperficiSenzaGuiOSenzaCoordinate;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.Geometry.Vec3,
  DelphiDoom.Geometry.Mat3, DelphiDoom.Scanner.IdDict, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Factory,
  DelphiDoom.Gui.Material.Intf, DelphiDoom.Gui.DeviceContext.Intf, DelphiDoom.Gui.Cvars, DelphiDoom.Gui.Regs.Intf,
  DelphiDoom.Gui.UserInterface, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf, DelphiDoom.D3Render.TriSurface, DelphiDoom.D3Render.TexturedTriSurface,
  DelphiDoom.D3Render.GuiModelDeviceContext, DelphiDoom.D3Render.GuiSurfaceRenderer,
  DelphiDoom.Doom3.EntityGuis, DelphiDoom.Doom3.GuiTables, DelphiDoom.Doom3.GuiDrawing,
  DelphiDoom.Doom3.GuiDrawing.Types, DelphiDoom.Tests.Wad.MemoryDisk, DelphiDoom.Tests.Doom3.View.Data;

const
  SPlainGui = 'windowDef Desktop {'#10'  rect 0, 0, 640, 480'#10'  backcolor 0, 0, 1, 1'#10'}'#10;
  SScreenGui = 'windowDef Desktop {'#10'  rect 0, 0, 640, 480'#10'  backcolor 1, 0, 0, 1'#10 +
    '  windowDef box {'#10'    rect 10, 10, 100, 50'#10'    backcolor 0, 1, 0, 1'#10'  }'#10'}'#10;
  ENTITY_HANDLE = 7;

type
  /// <summary>The render world with one entity at the origin, not turned</summary>
  TFakeDefs = class(TInterfacedObject, ID3RenderDefs)
  public
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    procedure FreeEntityDef(const AHandle: Integer);
    function GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
    function EntityAreas(const AHandle: Integer): TArray<Integer>;
    function NumEntityDefs: Integer;
    function AddLightDef(const AParms: TD3RenderLightParms): Integer;
    procedure UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
    procedure FreeLightDef(const AHandle: Integer);
    function GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
    function LightAreas(const AHandle: Integer): TArray<Integer>;
    function LightArea(const AHandle: Integer): Integer;
    function NumLightDefs: Integer;
  end;

{ TFakeDefs }

function TFakeDefs.AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
begin
  Result := ENTITY_HANDLE;
end;

procedure TFakeDefs.UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
end;

procedure TFakeDefs.FreeEntityDef(const AHandle: Integer);
begin
end;

function TFakeDefs.GetRenderEntity(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
begin
  AParms := Default(TD3RenderEntityParms);
  AParms.Axis := TGeoMat3.Identity;
  AParms.Origin := TGeoVec3.Make(0, 0, 0);
  Result := AHandle = ENTITY_HANDLE;
end;

function TFakeDefs.EntityAreas(const AHandle: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TFakeDefs.NumEntityDefs: Integer;
begin
  Result := ENTITY_HANDLE + 1;
end;

function TFakeDefs.AddLightDef(const AParms: TD3RenderLightParms): Integer;
begin
  Result := -1;
end;

procedure TFakeDefs.UpdateLightDef(const AHandle: Integer; const AParms: TD3RenderLightParms);
begin
end;

procedure TFakeDefs.FreeLightDef(const AHandle: Integer);
begin
end;

function TFakeDefs.GetRenderLight(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
begin
  AParms := Default(TD3RenderLightParms);
  Result := False;
end;

function TFakeDefs.LightAreas(const AHandle: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TFakeDefs.LightArea(const AHandle: Integer): Integer;
begin
  Result := -1;
end;

function TFakeDefs.NumLightDefs: Integer;
begin
  Result := 0;
end;

function WallScene(const ATextured: Boolean): TD3SceneResult;
var
  LGui: TD3GuiSurface;
  LSurface: TD3DrawSurf;
  LVerts: TArray<TGeoVec3>;
  LIndexes: TArray<Integer>;
begin
  // a wall in the plane x = 100 with st from 0 to 1, the surface 0 of the entity
  LVerts := [TGeoVec3.Make(100, -32, 64), TGeoVec3.Make(100, 32, 64), TGeoVec3.Make(100, 32, 16),
    TGeoVec3.Make(100, -32, 16)];
  LIndexes := [0, 1, 2, 0, 2, 3];
  LSurface := Default(TD3DrawSurf);
  LSurface.EntityHandle := ENTITY_HANDLE;
  LSurface.SurfaceIndex := 0;
  LSurface.HasGeometry := True;
  if ATextured then
    LSurface.Ambient := TD3TexturedTriSurface.Create(LVerts, [TIdVec2.Create(0, 0), TIdVec2.Create(1, 0),
      TIdVec2.Create(1, 1), TIdVec2.Create(0, 1)], LIndexes, Copy(LIndexes), nil, False)
  else
    LSurface.Ambient := TD3TriSurface.Create(LVerts, LIndexes, Copy(LIndexes), nil, False);
  LGui := Default(TD3GuiSurface);
  LGui.EntityHandle := ENTITY_HANDLE;
  LGui.SurfaceIndex := 0;
  LGui.EntityGui := 1;
  LGui.GuiName := 'guis/screen.gui';
  Result := Default(TD3SceneResult);
  Result.DrawSurfs := [LSurface];
  Result.GuiSurfaces := [LGui];
end;

function WallView: TD3RenderView;
begin
  Result := Default(TD3RenderView);
  Result.ViewAxis := TGeoMat3.Identity;
  Result.FovX := 90;
  Result.FovY := 90;
  Result.ZNear := 3;
  Result.Time := 1500;
end;

{ TTestDoom3Guis }

procedure TTestDoom3Guis.Setup;
var
  LSurface: IGuiDeviceContext;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('guis/plain.gui', SPlainGui);
  FFiles.SetFile('guis/screen.gui', SScreenGui);
  FLog := TD3GuiLog.Create;
  FLogRef := FLog;
  FMaterials := TD3GuiMaterials.Create;
  FMaterialsRef := FMaterials;
  // the device context is made by the manager; this one draws nowhere the tests look
  FModel := TD3GuiModel.Create(nil);
  LSurface := TD3GuiModelDeviceContext.Create(FModel);
  FManager := TGuiUserInterfaceManager.Create(FFiles, FLog, LSurface, FMaterials, TGuiCvarSet.Create);
  FManager.Init;
end;

procedure TTestDoom3Guis.TearDown;
begin
  FreeAndNil(FManager);
  FreeAndNil(FModel);
  FMaterialsRef := nil;
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestDoom3Guis.IMaterialiDovrebberoEssereGliStessiSenzaGuardareLeMaiuscole;
var
  LFirst, LSecond: IGuiMaterial;
  LBefore: Integer;
begin
  // the device context of the manager has asked its own materials already
  LBefore := FMaterials.Count;
  LFirst := FMaterials.FindMaterial('guis/t/Plate.tga');
  LSecond := FMaterials.FindMaterial('GUIS/t/plate.tga');
  Assert.IsTrue(LFirst = LSecond, 'the same object for the same name');
  Assert.AreEqual('guis/t/Plate.tga', string(LFirst.GetName), 'the name as it was first asked');
  Assert.AreEqual(0, LFirst.GetImageWidth);
  Assert.AreEqual(LBefore + 1, FMaterials.Count);
end;

procedure TTestDoom3Guis.DovrebbeCaricareLeGuiDiUnEntitaConIParametri;
var
  LGuis: TD3EntityGuis;
  LArgs: TIdDict;
begin
  LGuis := TD3EntityGuis.Create(FManager);
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('gui', 'guis/plain.gui');
    LArgs.SetValue('gui3', 'guis/screen.gui');
    LArgs.SetValue('gui_parm1', 'hello');
    LArgs.SetValue('gui_noninteractive', '1');
    LGuis.AddEntity(12, LArgs, 100);
    Assert.AreEqual(2, LGuis.Keys);
    Assert.AreEqual(1, LGuis.EntityCount);
    Assert.AreEqual(0, LGuis.Failed);
    Assert.IsNotNull(LGuis.Gui(12, 0));
    Assert.IsNull(LGuis.Gui(12, 1), 'no gui2');
    Assert.IsNotNull(LGuis.Gui(12, 2));
    Assert.IsTrue(LGuis.Gui(12, 0).Uniqued, 'a gui_parm makes the gui unique');
    Assert.AreEqual('hello', string(LGuis.Gui(12, 0).GetStateString('gui_parm1')));
    Assert.IsTrue(LGuis.Gui(12, 2).GetStateBool('noninteractive'));
  finally
    LArgs.Free;
    LGuis.Free;
  end;
end;

procedure TTestDoom3Guis.DovrebbeCondividereUnaGuiSenzaParametri;
var
  LGuis: TD3EntityGuis;
  LArgs: TIdDict;
begin
  LGuis := TD3EntityGuis.Create(FManager);
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('gui', 'guis/plain.gui');
    LGuis.AddEntity(1, LArgs, 0);
    LGuis.AddEntity(2, LArgs, 0);
    Assert.IsTrue(LGuis.Gui(1, 0) = LGuis.Gui(2, 0), 'a gui that is not interactive is shared');
    Assert.AreEqual(1, FManager.Count);
    Assert.IsFalse(LGuis.Gui(1, 0).Uniqued);
  finally
    LArgs.Free;
    LGuis.Free;
  end;
end;

procedure TTestDoom3Guis.DovrebbeIgnorareUnEntitaSenzaGui;
var
  LGuis: TD3EntityGuis;
  LArgs: TIdDict;
begin
  LGuis := TD3EntityGuis.Create(FManager);
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', 'func_static');
    LGuis.AddEntity(3, LArgs, 0);
    Assert.AreEqual(0, LGuis.Keys);
    Assert.AreEqual(0, LGuis.EntityCount);
    Assert.IsNull(LGuis.Gui(3, 0));
    Assert.IsNull(LGuis.Gui(3, 5), 'an index out of the three guis');
  finally
    LArgs.Free;
    LGuis.Free;
  end;
end;

procedure TTestDoom3Guis.IlLogDovrebbeContareGliAvvisiETenerliUnaVolta;
var
  LLog: IIdLibLog;
begin
  LLog := TD3GuiLog.Create;
  LLog.Warning('a');
  LLog.Warning('b');
  LLog.Warning('a');
  LLog.Printf('message');
  Assert.AreEqual(3, (LLog as TD3GuiLog).WarningCount);
  Assert.AreEqual(2, (LLog as TD3GuiLog).Warnings.Count);
  Assert.AreEqual(1, (LLog as TD3GuiLog).MessageCount);
end;

procedure TTestDoom3Guis.DovrebbeTrovareUnaTabellaDelleDichiarazioni;
var
  LDisk: TMemoryGameDisk;
  LDecls: IDeclManager;
  LTables: IGuiTables;
  LIndex: Integer;
begin
  LDisk := TD3ViewTestData.CreateDisk;
  LDisk.AddText(TD3ViewTestData.GAME_FOLDER + 'materials\t.mtr', 'table ramp { clamp { 0, 1 } }'#10);
  LDecls := TDeclFactory.CreateStandardManagerOnFileSystem(TD3ViewTestData.CreateFileSystem(LDisk));
  LTables := TD3GuiTables.Create(LDecls);
  Assert.IsTrue(LTables.FindTable('ramp', LIndex));
  Assert.AreEqual(Single(0), LTables.Lookup(LIndex, 0), 0.0001);
  Assert.AreEqual(Single(1), LTables.Lookup(LIndex, 5), 0.0001, 'a clamped table stops at its last value');
  Assert.IsFalse(LTables.FindTable('nothing', LIndex));
  Assert.AreEqual(Single(0), LTables.Lookup(12345, 1), 'an index never found');
end;

procedure TTestDoom3Guis.DovrebbeDisegnareLaGuiDiUnaSuperficie;
var
  LModel: TD3GuiModel;
  LManager: TGuiUserInterfaceManager;
  LRenderer: TD3GuiSurfaceRenderer;
  LDrawing: TD3GuiDrawing;
  LGui: TGuiUserInterface;
  LStats: TD3GuiDrawStats;
begin
  // the manager of this test draws into the model the renderer uses, as the program does
  LModel := TD3GuiModel.Create(FMaterials.FindMaterial('_default'));
  LManager := TGuiUserInterfaceManager.Create(FFiles, FLog, TD3GuiModelDeviceContext.Create(LModel), FMaterials,
    TGuiCvarSet.Create);
  LRenderer := TD3GuiSurfaceRenderer.Create(LModel);
  LDrawing := nil;
  try
    LManager.Init;
    LGui := LManager.FindGui('guis/screen.gui', True);
    LDrawing := TD3GuiDrawing.Create(LRenderer,
      function(const ASurface: TD3GuiSurface): TGuiUserInterface
      begin
        Result := LGui;
      end);
    LDrawing.DrawScene(WallView, WallScene(True), TFakeDefs.Create);
    LStats := LDrawing.Stats;
    Assert.AreEqual(1, LStats.Surfaces);
    Assert.AreEqual(1, LStats.Drawn);
    // the back colors of the desktop and of the box: two colors, the same white image
    Assert.AreEqual(2, LStats.EmittedSurfaces);
    Assert.AreEqual(8, LStats.EmittedVerts);
    Assert.AreEqual(12, LStats.EmittedIndexes);
    Assert.AreEqual(0, LModel.NumVerts, 'the gui model is cleared after the gui');
  finally
    LDrawing.Free;
    LRenderer.Free;
    LManager.Free;
    LModel.Free;
  end;
end;

procedure TTestDoom3Guis.DovrebbeContareLeSuperficiSenzaGuiOSenzaCoordinate;
var
  LModel: TD3GuiModel;
  LRenderer: TD3GuiSurfaceRenderer;
  LDrawing: TD3GuiDrawing;
  LGui: TGuiUserInterface;
begin
  LModel := TD3GuiModel.Create(nil);
  LRenderer := TD3GuiSurfaceRenderer.Create(LModel);
  LGui := nil;
  LDrawing := TD3GuiDrawing.Create(LRenderer,
    function(const ASurface: TD3GuiSurface): TGuiUserInterface
    begin
      Result := LGui;
    end);
  try
    LDrawing.DrawScene(WallView, WallScene(True), TFakeDefs.Create);
    Assert.AreEqual(1, LDrawing.Stats.WithoutGui);
    LGui := FManager.FindGui('guis/plain.gui', True);
    LDrawing.DrawScene(WallView, WallScene(False), TFakeDefs.Create);
    Assert.AreEqual(1, LDrawing.Stats.WithoutTextureCoordinates, 'triangles without st');
    Assert.AreEqual(2, LDrawing.Stats.Surfaces);
    Assert.AreEqual(0, LDrawing.Stats.Drawn);
    Assert.WillRaise(
      procedure
      begin
        TD3GuiDrawing.Create(LRenderer, nil).Free;
      end, EArgumentNilException);
  finally
    LDrawing.Free;
    LRenderer.Free;
    LModel.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3Guis);

end.
