{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the drawing of the guis  }
{  of the game                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.GuiSystem;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.Doom3.HudGuis, DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>
  ///   TD3GuiSystem on a synthetic map whose script writes into the gui of a panel: the drawing shows the gui the
  ///   entity has (with the states of setGuiParm), and the global gui of a material comes from the same manager
  /// </summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3GuiSystem = class
  strict private
    FRig: TD3MapRig;
    FGuis: TD3HudGuis;
    FGuisRef: ID3HudGuis;
    procedure LoadMap(const AScript: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The window shown by <c>gui::show</c> is drawn only after <c>setGuiParm( "show", "1" )</c>: the drawing reads
    ///   the gui of the entity, not a copy read again (before, the box was never drawn)
    /// </summary>
    [Test]
    procedure DovrebbeDisegnareGliStatiScrittiDalCopioneNellaGuiDellEntita;
    /// <summary>Without setGuiParm the box stays hidden: one surface, the desktop</summary>
    [Test]
    procedure SenzaSetGuiParmLaFinestraDovrebbeRestareNascosta;
    /// <summary>The keys of the entities and the global gui of a material, found in the manager of the entities</summary>
    [Test]
    procedure DovrebbeContareLeChiaviETrovareLaGuiGlobaleNelloStessoGestore;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.TexturedTriSurface,
  DelphiDoom.D3Game.EntityRenderModels.Intf, DelphiDoom.Doom3.GuiSystem;

const
  SMapName = 'panels';
  SPanelGui = 'windowDef Desktop {'#10'  rect 0, 0, 640, 480'#10'  backcolor 1, 0, 0, 1'#10 +
    '  windowDef box {'#10'    rect 10, 10, 100, 50'#10'    visible "gui::show"'#10'    backcolor 0, 1, 0, 1'#10 +
    '  }'#10'}'#10;
  SPlainGui = 'windowDef Desktop {'#10'  rect 0, 0, 640, 480'#10'  backcolor 0, 0, 1, 1'#10'}'#10;
  SEntities = '{'#10'"classname" "func_static"'#10'"name" "panel"'#10'"origin" "0 64 16"'#10 +
    '"gui" "guis/panel.gui"'#10'"gui_parm1" "0"'#10'}'#10 +
    '{'#10'"classname" "func_static"'#10'"name" "broken"'#10'"origin" "0 -64 16"'#10 +
    '"gui" "guis/missing.gui"'#10'"gui2" "guis/plain.gui"'#10'}'#10;
  SShowScript = 'scriptEvent void setGuiParm( string key, string value );'#10 +
    'void main() { $panel.setGuiParm( "show", "1" ); }'#10;
  SQuietScript = 'void main() { }'#10;
  PANEL_HANDLE = 7;

type
  /// <summary>The entity definitions of the presentation: the panel has the handle PANEL_HANDLE</summary>
  TFakeEntityRenderModels = class(TInterfacedObject, ID3EntityRenderModels)
  strict private
    FPanelNumber: Integer;
  public
    constructor Create(const APanelNumber: Integer);
    function FindEntityModel(const AEntityNumber: Integer; out AModel: TD3EntityRenderModel): Boolean;
  end;

constructor TFakeEntityRenderModels.Create(const APanelNumber: Integer);
begin
  inherited Create;
  FPanelNumber := APanelNumber;
end;

function TFakeEntityRenderModels.FindEntityModel(const AEntityNumber: Integer;
  out AModel: TD3EntityRenderModel): Boolean;
begin
  AModel := Default(TD3EntityRenderModel);
  AModel.Handle := PANEL_HANDLE;
  Result := AEntityNumber = FPanelNumber;
end;

function WallScene(const AEntityGui: Integer; const AGuiName: AnsiString): TD3SceneResult;
var
  LGui: TD3GuiSurface;
  LSurface: TD3DrawSurf;
  LVerts: TArray<TIdVec3>;
  LIndexes: TArray<Integer>;
begin
  // a wall in the plane x = 100 with st from 0 to 1, the surface 0 of the panel
  LVerts := [TIdVec3.Create(100, -32, 64), TIdVec3.Create(100, 32, 64), TIdVec3.Create(100, 32, 16),
    TIdVec3.Create(100, -32, 16)];
  LIndexes := [0, 1, 2, 0, 2, 3];
  LSurface := Default(TD3DrawSurf);
  LSurface.EntityHandle := PANEL_HANDLE;
  LSurface.SurfaceIndex := 0;
  LSurface.HasGeometry := True;
  LSurface.Ambient := TD3TexturedTriSurface.Create(LVerts, [TIdVec2.Create(0, 0), TIdVec2.Create(1, 0),
    TIdVec2.Create(1, 1), TIdVec2.Create(0, 1)], LIndexes, Copy(LIndexes), nil, False);
  LGui := Default(TD3GuiSurface);
  LGui.EntityHandle := PANEL_HANDLE;
  LGui.SurfaceIndex := 0;
  LGui.EntityGui := AEntityGui;
  LGui.GuiName := AGuiName;
  Result := Default(TD3SceneResult);
  Result.DrawSurfs := [LSurface];
  Result.GuiSurfaces := [LGui];
end;

function WallView: TD3RenderView;
begin
  Result := Default(TD3RenderView);
  Result.ViewAxis := TIdMat3.Identity;
  Result.FovX := 90;
  Result.FovY := 90;
  Result.ZNear := 3;
  Result.Time := 1500;
end;

{ TTestDoom3GuiSystem }

procedure TTestDoom3GuiSystem.Setup;
begin
  FRig := TD3MapRig.Create(nil, True);
  FRig.Scripts.Files.SetFile('guis/panel.gui', SPanelGui);
  FRig.Scripts.Files.SetFile('guis/plain.gui', SPlainGui);
  FGuis := TD3HudGuis.Create(FRig.Scripts.Files, FRig.Declarations);
  FGuisRef := FGuis;
  FRig.Game.EntityGuis := FGuisRef;
end;

procedure TTestDoom3GuiSystem.TearDown;
begin
  FreeAndNil(FRig);
  FGuis := nil;
  FGuisRef := nil;
end;

procedure TTestDoom3GuiSystem.LoadMap(const AScript: AnsiString);
begin
  FRig.AddMap(SMapName, AScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + SEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
  FRig.Game.EntityRenderModels := TFakeEntityRenderModels.Create(FRig.Game.FindEntity('panel').EntityNumber);
end;

procedure TTestDoom3GuiSystem.DovrebbeDisegnareGliStatiScrittiDalCopioneNellaGuiDellEntita;
var
  LSystem: TD3GuiSystem;
begin
  LoadMap(SShowScript);
  Assert.AreEqual('1', string(FRig.Game.FindEntity('panel').Guis.Guis[0].GetStateString('show')), 'the script ran');
  LSystem := TD3GuiSystem.Create(FGuis);
  try
    LSystem.LoadGame(FRig.Game);
    LSystem.DrawScene(WallView, WallScene(1, 'guis/panel.gui'));
    Assert.AreEqual(1, LSystem.Stats.Drawn);
    // the back colors of the desktop and of the box shown by the state
    Assert.AreEqual(2, LSystem.Stats.EmittedSurfaces);
    Assert.AreEqual(8, LSystem.Stats.EmittedVerts);
    Assert.AreEqual(2, LSystem.Quads, 'the quads of this drawing');
    Assert.AreEqual(0, FGuis.Model.NumVerts, 'the gui model is cleared after the gui');
  finally
    LSystem.Free;
  end;
end;

procedure TTestDoom3GuiSystem.SenzaSetGuiParmLaFinestraDovrebbeRestareNascosta;
var
  LSystem: TD3GuiSystem;
begin
  LoadMap(SQuietScript);
  LSystem := TD3GuiSystem.Create(FGuis);
  try
    LSystem.LoadGame(FRig.Game);
    LSystem.DrawScene(WallView, WallScene(1, 'guis/panel.gui'));
    Assert.AreEqual(1, LSystem.Stats.Drawn);
    Assert.AreEqual(1, LSystem.Stats.EmittedSurfaces, 'the desktop only');
  finally
    LSystem.Free;
  end;
end;

procedure TTestDoom3GuiSystem.DovrebbeContareLeChiaviETrovareLaGuiGlobaleNelloStessoGestore;
var
  LSystem: TD3GuiSystem;
  LBefore: Integer;
begin
  LoadMap(SQuietScript);
  LSystem := TD3GuiSystem.Create(FGuis);
  try
    LSystem.LoadGame(FRig.Game);
    Assert.AreEqual(3, LSystem.Keys, 'gui of the panel, gui and gui2 of the broken one');
    Assert.AreEqual(2, LSystem.EntityCount);
    // InitFromFile of a file that is not there gives a gui all the same (as idUserInterfaceLocal::InitFromFile)
    Assert.AreEqual(0, LSystem.Failed, 'guis/missing.gui');
    // guis/plain.gui is the shared gui of the broken entity: the material finds the same one
    LBefore := LSystem.GuiCount;
    LSystem.DrawScene(WallView, WallScene(0, 'guis/plain.gui'));
    Assert.AreEqual(LBefore, LSystem.GuiCount, 'no gui read again');
    Assert.AreEqual(1, LSystem.Stats.Drawn);
    Assert.AreEqual(1, LSystem.Stats.EmittedSurfaces);
    LSystem.DrawScene(WallView, WallScene(2, ''));
    Assert.AreEqual(1, LSystem.Stats.WithoutGui, 'the panel has no gui2');
    Assert.WillRaise(
      procedure
      begin
        TD3GuiSystem.Create(nil).Free;
      end, EArgumentNilException);
  finally
    LSystem.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3GuiSystem);

end.
