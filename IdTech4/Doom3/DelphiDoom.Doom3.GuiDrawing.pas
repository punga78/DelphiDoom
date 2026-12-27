{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the guis of a view drawn              }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiDrawing;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Gui.UserInterface, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf, DelphiDoom.D3Render.GuiSurfaceRenderer, DelphiDoom.Doom3.GuiDrawing.Types;

type
  /// <summary>
  ///   The gui a gui surface draws (the gui of the entity, or the global gui of the material); nil for none
  /// </summary>
  TD3GuiResolver = reference to function(const ASurface: TD3GuiSurface): TGuiUserInterface;

  /// <summary>
  ///   The guis of the gui surfaces of a view drawn after the frontend (what R_AddDrawSurf does when it meets one):
  ///   the triangles and texture coordinates of the draw surface, the model matrix of its entity, R_RenderGuiSurf at
  ///   the time of the view. The surfaces the gui model emits are counted, not added to the view. The renderer is not
  ///   owned
  /// </summary>
  TD3GuiDrawing = class
  strict private
    FRenderer: TD3GuiSurfaceRenderer;
    FResolver: TD3GuiResolver;
    FStats: TD3GuiDrawStats;
    function FindDrawSurf(const AScene: TD3SceneResult; const AGui: TD3GuiSurface; out ADrawSurf: TD3DrawSurf): Boolean;
    procedure DrawSurface(const AView: TD3RenderView; const ADefs: ID3RenderDefs; const AWorldModelView: TD3Matrix4;
      const AGui: TD3GuiSurface; const ADrawSurf: TD3DrawSurf; const AInterface: TGuiUserInterface);
  public
    /// <summary>EArgumentNilException when the renderer or the resolver are nil</summary>
    constructor Create(const ARenderer: TD3GuiSurfaceRenderer; const AResolver: TD3GuiResolver);
    /// <summary>The gui surfaces of the scene (not of its subviews) drawn; ADefs gives the entities</summary>
    procedure DrawScene(const AView: TD3RenderView; const AScene: TD3SceneResult; const ADefs: ID3RenderDefs);
    /// <summary>The counts so far</summary>
    property Stats: TD3GuiDrawStats read FStats;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Models.Static.Types, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.ViewSetup, DelphiDoom.D3Render.GuiModel.Types,
  DelphiDoom.D3Render.SurfaceTextureCoordinates.Intf, DelphiDoom.Doom3.RenderGuiAdapter;

{ TD3GuiDrawing }

constructor TD3GuiDrawing.Create(const ARenderer: TD3GuiSurfaceRenderer; const AResolver: TD3GuiResolver);
begin
  inherited Create;
  if not Assigned(ARenderer) then
    raise EArgumentNilException.Create('ARenderer');
  if not Assigned(AResolver) then
    raise EArgumentNilException.Create('AResolver');
  FRenderer := ARenderer;
  FResolver := AResolver;
end;

function TD3GuiDrawing.FindDrawSurf(const AScene: TD3SceneResult; const AGui: TD3GuiSurface;
  out ADrawSurf: TD3DrawSurf): Boolean;
var
  LSurface: TD3DrawSurf;
begin
  // a surface of the model first: a decal of the same entity may have the same number
  for LSurface in AScene.DrawSurfs do
    if (LSurface.EntityHandle = AGui.EntityHandle) and (LSurface.SurfaceIndex = AGui.SurfaceIndex) and
      not LSurface.IsDecal then
    begin
      ADrawSurf := LSurface;
      Exit(True);
    end;
  for LSurface in AScene.DrawSurfs do
    if (LSurface.EntityHandle = AGui.EntityHandle) and (LSurface.SurfaceIndex = AGui.SurfaceIndex) then
    begin
      ADrawSurf := LSurface;
      Exit(True);
    end;
  Result := False;
end;

procedure TD3GuiDrawing.DrawSurface(const AView: TD3RenderView; const ADefs: ID3RenderDefs;
  const AWorldModelView: TD3Matrix4; const AGui: TD3GuiSurface; const ADrawSurf: TD3DrawSurf;
  const AInterface: TGuiUserInterface);
var
  LCoordinates: ID3SurfaceTextureCoordinates;
  LTextureCoordinates: TArray<TIdVec2>;
  LPositions: TArray<TIdVec3>;
  LVerts: TArray<TStaticDrawVert>;
  LIndex: Integer;
  LParms: TD3RenderEntityParms;
  LModelMatrix: TD3Matrix4;
  LEmitted: TArray<TD3GuiEmittedSurface>;
  LSurface: TD3GuiEmittedSurface;
begin
  if ADrawSurf.IsDecal then
  begin
    // the decals keep their own vertexes; R_RenderGuiSurf of them is not done here
    Inc(FStats.Decals);
    Exit;
  end;
  if not Assigned(ADrawSurf.Ambient) or not Supports(ADrawSurf.Ambient, ID3SurfaceTextureCoordinates, LCoordinates) then
  begin
    Inc(FStats.WithoutTextureCoordinates);
    Exit;
  end;
  LPositions := ADrawSurf.Ambient.Verts;
  LTextureCoordinates := LCoordinates.TextureCoordinates;
  SetLength(LVerts, Length(LPositions));
  for LIndex := 0 to High(LPositions) do
  begin
    LVerts[LIndex].Clear;
    LVerts[LIndex].Xyz.X := LPositions[LIndex].X;
    LVerts[LIndex].Xyz.Y := LPositions[LIndex].Y;
    LVerts[LIndex].Xyz.Z := LPositions[LIndex].Z;
    LVerts[LIndex].St := LTextureCoordinates[LIndex];
  end;
  if ADefs.GetRenderEntity(AGui.EntityHandle, LParms) then
    LModelMatrix := TD3Transform.AxisToModelMatrix(LParms.Axis, LParms.Origin)
  else
    LModelMatrix := TD3Transform.AxisToModelMatrix(TIdMat3.Identity, TIdVec3.Create(0, 0, 0));
  LEmitted := FRenderer.Render(TD3RenderGuiAdapter.Create(AInterface), LVerts, ADrawSurf.Ambient.Indexes,
    LModelMatrix, AWorldModelView, False, AView.Time);
  for LSurface in LEmitted do
  begin
    Inc(FStats.EmittedSurfaces);
    Inc(FStats.EmittedVerts, Length(LSurface.Verts));
    Inc(FStats.EmittedIndexes, Length(LSurface.Indexes));
  end;
end;

procedure TD3GuiDrawing.DrawScene(const AView: TD3RenderView; const AScene: TD3SceneResult;
  const ADefs: ID3RenderDefs);
var
  LGui: TD3GuiSurface;
  LInterface: TGuiUserInterface;
  LDrawSurf: TD3DrawSurf;
  LSetup: TD3ViewSetup;
  LWorldModelView: TD3Matrix4;
  LBefore: Integer;
begin
  if Length(AScene.GuiSurfaces) = 0 then
    Exit;
  LSetup := TD3ViewSetup.Create(AView);
  try
    LWorldModelView := LSetup.ModelViewMatrix;
  finally
    LSetup.Free;
  end;
  for LGui in AScene.GuiSurfaces do
  begin
    Inc(FStats.Surfaces);
    LInterface := FResolver(LGui);
    if not Assigned(LInterface) then
    begin
      Inc(FStats.WithoutGui);
      Continue;
    end;
    if not FindDrawSurf(AScene, LGui, LDrawSurf) then
    begin
      Inc(FStats.WithoutTextureCoordinates);
      Continue;
    end;
    LBefore := FRenderer.GuiSurfaces;
    DrawSurface(AView, ADefs, LWorldModelView, LGui, LDrawSurf, LInterface);
    Inc(FStats.Drawn, FRenderer.GuiSurfaces - LBefore);
  end;
end;

end.
