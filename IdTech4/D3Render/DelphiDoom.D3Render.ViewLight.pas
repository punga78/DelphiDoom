{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a light in a view                         }
{                                                                              }
{  Port of viewLight_t (tr_local.h) and R_LinkLightSurf (tr_light.cpp)         }
{  without the registers and the caches, of the Doom 3 GPL Source Code.        }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This      }
{  unit is derived from the Doom 3 GPL source code and is therefore available  }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version, with the additional terms of the Doom 3 Source Code License  }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ViewLight;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   A light in a view (viewLight_t): the definition, the scissor, whether the eye is inside the light and sees
  ///   its origin, and the five lists of surfaces. The original links every surface at the head of its list; the
  ///   lists here keep the order of linking and <c>ToScene</c> gives them head first. <c>Removed</c> stands for a
  ///   light taken off the list of the view. The definition is not owned
  /// </summary>
  TD3ViewLight = class
  strict private
    FDef: TD3RenderLightLocal;
    FLocalInteractions: TList<TD3DrawSurf>;
    FGlobalInteractions: TList<TD3DrawSurf>;
    FTranslucentInteractions: TList<TD3DrawSurf>;
    FLocalShadows: TList<TD3DrawSurf>;
    FGlobalShadows: TList<TD3DrawSurf>;
    class function HeadFirst(const AList: TList<TD3DrawSurf>): TArray<TD3DrawSurf>; static;
  public
    /// <summary>The scissor, widened by the portal stacks that see the light, then cut to the light</summary>
    ScissorRect: TD3ScreenRect;
    /// <summary>The eye is inside the volume of the light, with 32 units of slop (R_TestPointInViewLight)</summary>
    ViewInsideLight: Boolean;
    /// <summary>The origin of the light is in the four sides of the view frustum (R_PointInFrustum)</summary>
    ViewSeesGlobalLightOrigin: Boolean;
    /// <summary>
    ///   The shadow planes the eye sees (R_SetLightDefViewLight): a bit per shadow frustum, 63 inside the light
    /// </summary>
    ViewSeesShadowPlaneBits: Integer;
    /// <summary>Taken off the list of the view (turned off, suppressed)</summary>
    Removed: Boolean;
    /// <summary>shaderRegisters: the registers of the light material for this view (empty with no registers)</summary>
    ShaderRegisters: TArray<Single>;
    /// <summary>A light of the view with an empty scissor</summary>
    constructor Create(const ADef: TD3RenderLightLocal);
    destructor Destroy; override;
    /// <summary>The definition</summary>
    property Def: TD3RenderLightLocal read FDef;
    /// <summary>localInteractions</summary>
    property LocalInteractions: TList<TD3DrawSurf> read FLocalInteractions;
    /// <summary>globalInteractions</summary>
    property GlobalInteractions: TList<TD3DrawSurf> read FGlobalInteractions;
    /// <summary>translucentInteractions</summary>
    property TranslucentInteractions: TList<TD3DrawSurf> read FTranslucentInteractions;
    /// <summary>localShadows</summary>
    property LocalShadows: TList<TD3DrawSurf> read FLocalShadows;
    /// <summary>globalShadows</summary>
    property GlobalShadows: TList<TD3DrawSurf> read FGlobalShadows;
    /// <summary>The light for the result of the view, the lists head first</summary>
    function ToScene: TD3SceneLight;
  end;

implementation

{ TD3ViewLight }

constructor TD3ViewLight.Create(const ADef: TD3RenderLightLocal);
begin
  inherited Create;
  FDef := ADef;
  // the scissorRect will be expanded as the light bounds is accepted into visible portal chains
  ScissorRect.Clear;
  FLocalInteractions := TList<TD3DrawSurf>.Create;
  FGlobalInteractions := TList<TD3DrawSurf>.Create;
  FTranslucentInteractions := TList<TD3DrawSurf>.Create;
  FLocalShadows := TList<TD3DrawSurf>.Create;
  FGlobalShadows := TList<TD3DrawSurf>.Create;
end;

destructor TD3ViewLight.Destroy;
begin
  FGlobalShadows.Free;
  FLocalShadows.Free;
  FTranslucentInteractions.Free;
  FGlobalInteractions.Free;
  FLocalInteractions.Free;
  inherited Destroy;
end;

class function TD3ViewLight.HeadFirst(const AList: TList<TD3DrawSurf>): TArray<TD3DrawSurf>;
var
  LIndex: Integer;
begin
  SetLength(Result, AList.Count);
  for LIndex := 0 to AList.Count - 1 do
    Result[LIndex] := AList[AList.Count - 1 - LIndex];
end;

function TD3ViewLight.ToScene: TD3SceneLight;
begin
  Result.Handle := FDef.Index;
  Result.ScissorRect := ScissorRect;
  Result.ViewInsideLight := ViewInsideLight;
  Result.ViewSeesGlobalLightOrigin := ViewSeesGlobalLightOrigin;
  Result.ViewSeesShadowPlaneBits := ViewSeesShadowPlaneBits;
  Result.GlobalLightOrigin := FDef.GlobalLightOrigin;
  Result.ProjectedLight := not FDef.Parms.PointLight;
  Result.ShaderRegisters := ShaderRegisters;
  Result.FogLight := Assigned(FDef.LightShader) and FDef.LightShader.Info.IsFogLight;
  Result.BlendLight := Assigned(FDef.LightShader) and FDef.LightShader.Info.IsBlendLight;
  Result.FogPlane := FDef.FrustumPlanes[5];
  Result.FrustumVerts := FDef.FrustumVerts;
  Result.FrustumIndexes := FDef.FrustumIndexes;
  Result.LocalInteractions := HeadFirst(FLocalInteractions);
  Result.GlobalInteractions := HeadFirst(FGlobalInteractions);
  Result.TranslucentInteractions := HeadFirst(FTranslucentInteractions);
  Result.LocalShadows := HeadFirst(FLocalShadows);
  Result.GlobalShadows := HeadFirst(FGlobalShadows);
end;

end.
