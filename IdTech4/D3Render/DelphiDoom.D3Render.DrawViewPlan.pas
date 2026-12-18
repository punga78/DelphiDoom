{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the passes of a view for the backend      }
{                                                                              }
{  Port of the order of RB_STD_DrawView, RB_ARB2_DrawInteractions,             }
{  RB_STD_DrawShaderPasses and RB_STD_FogAllLights (draw_common.cpp,           }
{  draw_arb2.cpp) without OpenGL, of the Doom 3 GPL Source Code. Copyright     }
{  (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit is        }
{  derived from the Doom 3 GPL source code and is therefore available under    }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DrawViewPlan;

{$I DelphiDoom.D3Render.inc}
{$SCOPEDENUMS ON}

interface

uses
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.DrawPass.Types;

type
  /// <summary>
  ///   The draw command of a view (R_AddDrawViewCmd) as the backend runs it (RB_STD_DrawView with the ARB2 path and
  ///   r_useShadowVertexProgram), without drawing: the decisions and the lists, in order.
  ///   <para>The depth is filled with every ambient surface (nothing without view entities). Every light that is
  ///   neither a fog nor a blend light and has lit surfaces gets, in this order, the stencil cleared (if it has
  ///   shadows), the global shadows, the local interactions, the local shadows, the global interactions and the
  ///   translucent interactions (a list that is empty gives no pass). Then the light scale, the shader passes up to
  ///   the first post processing surface (sort 100 or more; all of them if the first one is), every fog and blend
  ///   light in the order of the view (even without surfaces: a fog light also draws its volume), and the post
  ///   processing passes left.</para>
  ///   <para>The subviews of the view (seventh slice) come first, one pass each, in their order; their own passes are
  ///   not planned (the views of the subviews are not made). The guis (R_RenderGuiSurf adds the surfaces of the gui
  ///   to the view) are not passes: they need idUserInterface.</para>
  ///   <para>Not decided here (per surface, in the backend): <c>SuppressInSubview</c>, the stages of a material,
  ///   the xray views, r_skip* cvars.</para>
  /// </summary>
  TD3DrawViewPlan = class sealed
  strict private
    class procedure Add(var APasses: TArray<TD3DrawPass>; var ACount: Integer; const AKind: TD3DrawPassKind;
      const ALightIndex: Integer; const AList: TD3DrawPassList; const AFirst, ANumber: Integer); static;
  public
    /// <summary>The passes of the view, in the order the backend draws them</summary>
    class function Plan(const AScene: TD3SceneResult): TArray<TD3DrawPass>; static;
    /// <summary>
    ///   The number of shader passes before the fog lights (the result of the first RB_STD_DrawShaderPasses)
    /// </summary>
    class function ProcessedBeforeFog(const AScene: TD3SceneResult): Integer; static;
  end;

implementation

{ TD3DrawViewPlan }

class procedure TD3DrawViewPlan.Add(var APasses: TArray<TD3DrawPass>; var ACount: Integer;
  const AKind: TD3DrawPassKind; const ALightIndex: Integer; const AList: TD3DrawPassList;
  const AFirst, ANumber: Integer);
begin
  if ACount = Length(APasses) then
    SetLength(APasses, ACount * 2 + 8);
  APasses[ACount].Kind := AKind;
  APasses[ACount].LightIndex := ALightIndex;
  APasses[ACount].List := AList;
  APasses[ACount].ClearStencil := False;
  APasses[ACount].FirstSurface := AFirst;
  APasses[ACount].NumSurfaces := ANumber;
  APasses[ACount].SubviewIndex := -1;
  Inc(ACount);
end;

class function TD3DrawViewPlan.ProcessedBeforeFog(const AScene: TD3SceneResult): Integer;
var
  LIndex: Integer;
begin
  Result := Length(AScene.DrawSurfs);
  // the first surface that needs the rendering in a texture copies it, and then every surface is drawn
  if (Result = 0) or (AScene.DrawSurfs[0].Sort >= D3_SS_POST_PROCESS) then
    Exit;
  // we need to draw the post process shaders after we have drawn the fog lights
  for LIndex := 0 to High(AScene.DrawSurfs) do
    if AScene.DrawSurfs[LIndex].Sort >= D3_SS_POST_PROCESS then
      Exit(LIndex);
end;

class function TD3DrawViewPlan.Plan(const AScene: TD3SceneResult): TArray<TD3DrawPass>;
var
  LCount, LIndex, LTotal, LProcessed: Integer;
  LLight: TD3SceneLight;
begin
  Result := nil;
  LCount := 0;
  LTotal := Length(AScene.DrawSurfs);

  // the subviews are rendered first (R_GenerateSubViews before R_AddDrawViewCmd): one draw command each, for those
  // whose view was made (SubviewScenes: not a remote camera without a remoteRenderView, nor a stage already rendered
  // in the frame); the guis are not passes here
  for LIndex := 0 to High(AScene.Subviews) do
    if AScene.Subviews[LIndex].SceneIndex >= 0 then
    begin
      Add(Result, LCount, TD3DrawPassKind.SubviewView, -1, TD3DrawPassList.None, 0, 0);
      Result[LCount - 1].SubviewIndex := LIndex;
    end;

  // fill the depth buffer and clear color buffer to black except on subviews
  if Length(AScene.ViewEntities) > 0 then
    Add(Result, LCount, TD3DrawPassKind.FillDepth, -1, TD3DrawPassList.None, 0, LTotal);

  // main light renderer: for each light, perform adding and shadowing
  for LIndex := 0 to High(AScene.ViewLights) do
  begin
    LLight := AScene.ViewLights[LIndex];
    // do fogging later
    if LLight.FogLight or LLight.BlendLight then
      Continue;
    if Length(LLight.LocalInteractions) + Length(LLight.GlobalInteractions) +
      Length(LLight.TranslucentInteractions) = 0 then
      Continue;
    // clear the stencil buffer if needed
    Add(Result, LCount, TD3DrawPassKind.BeginLight, LIndex, TD3DrawPassList.None, 0, 0);
    Result[LCount - 1].ClearStencil := Length(LLight.GlobalShadows) + Length(LLight.LocalShadows) > 0;
    if Length(LLight.GlobalShadows) > 0 then
      Add(Result, LCount, TD3DrawPassKind.StencilShadows, LIndex, TD3DrawPassList.GlobalShadows, 0,
        Length(LLight.GlobalShadows));
    if Length(LLight.LocalInteractions) > 0 then
      Add(Result, LCount, TD3DrawPassKind.Interactions, LIndex, TD3DrawPassList.LocalInteractions, 0,
        Length(LLight.LocalInteractions));
    if Length(LLight.LocalShadows) > 0 then
      Add(Result, LCount, TD3DrawPassKind.StencilShadows, LIndex, TD3DrawPassList.LocalShadows, 0,
        Length(LLight.LocalShadows));
    if Length(LLight.GlobalInteractions) > 0 then
      Add(Result, LCount, TD3DrawPassKind.Interactions, LIndex, TD3DrawPassList.GlobalInteractions, 0,
        Length(LLight.GlobalInteractions));
    // translucent surfaces never get stencil shadowed
    if Length(LLight.TranslucentInteractions) > 0 then
      Add(Result, LCount, TD3DrawPassKind.TranslucentInteractions, LIndex,
        TD3DrawPassList.TranslucentInteractions, 0, Length(LLight.TranslucentInteractions));
  end;

  // uplight the entire screen to crutch up not having better blending range
  Add(Result, LCount, TD3DrawPassKind.LightScale, -1, TD3DrawPassList.None, 0, 0);

  // now draw any non-light dependent shading passes
  LProcessed := ProcessedBeforeFog(AScene);
  if LTotal > 0 then
    Add(Result, LCount, TD3DrawPassKind.ShaderPasses, -1, TD3DrawPassList.None, 0, LProcessed);

  // fog and blend lights
  for LIndex := 0 to High(AScene.ViewLights) do
  begin
    LLight := AScene.ViewLights[LIndex];
    if LLight.FogLight then
      Add(Result, LCount, TD3DrawPassKind.FogLight, LIndex, TD3DrawPassList.FogAndBlend, 0,
        Length(LLight.GlobalInteractions) + Length(LLight.LocalInteractions))
    else if LLight.BlendLight then
      Add(Result, LCount, TD3DrawPassKind.BlendLight, LIndex, TD3DrawPassList.FogAndBlend, 0,
        Length(LLight.GlobalInteractions) + Length(LLight.LocalInteractions));
  end;

  // now draw any post-processing effects using _currentRender
  if LProcessed < LTotal then
    Add(Result, LCount, TD3DrawPassKind.ShaderPasses, -1, TD3DrawPassList.None, LProcessed, LTotal - LProcessed);
  SetLength(Result, LCount);
end;

end.
