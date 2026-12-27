{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the portals closed by fog lights          }
{                                                                              }
{  Port of WindingCompletelyInsideLight, R_CreateLightDefFogPortals, the fog   }
{  part of R_FreeLightDefDerivedData (tr_lightrun.cpp) and                     }
{  idRenderWorldLocal::PortalIsFoggedOut (RenderWorld_portals.cpp) of the Doom }
{  3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.PortalFog;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Winding, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Portal,
  DelphiDoom.D3Render.PortalGraph, DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   The fog light of every double portal (doublePortal_t::fogLight): a fog light that wholly encloses a portal
  ///   closes it for the view when the fog is thick enough at every point of the portal. A portal has at most one
  ///   fog light, the first that encloses it. The graph and the lights are not owned; a light keeps its list of
  ///   fogged portals and gives them back with <c>FreeLightDefFogPortals</c> before it changes or goes away.
  /// </summary>
  TD3PortalFog = class
  strict private
    FGraph: TD3PortalGraph;
    FFogLights: TArray<TD3RenderLightLocal>;
  public
    /// <summary>Over the portals of a graph (not owned), none fogged</summary>
    constructor Create(const AGraph: TD3PortalGraph);
    /// <summary>WindingCompletelyInsideLight: every point of the winding on the inner side of the six planes</summary>
    class function WindingCompletelyInsideLight(const AWinding: TGeoWinding;
      const ALight: TD3RenderLightLocal): Boolean; static;
    /// <summary>
    ///   R_CreateLightDefFogPortals: a fog light (unless its material says MF_NOPORTALFOG) takes every portal of
    ///   the areas it is in that it wholly encloses and that has no fog light yet. The light must have its areas
    /// </summary>
    procedure CreateLightDefFogPortals(const ALight: TD3RenderLightLocal);
    /// <summary>The portals of the light have no fog light any more (R_FreeLightDefDerivedData)</summary>
    procedure FreeLightDefFogPortals(const ALight: TD3RenderLightLocal);
    /// <summary>The fog light of a double portal by index, nil if none</summary>
    function FogLightOf(const ADoublePortal: Integer): TD3RenderLightLocal;
    /// <summary>
    ///   PortalIsFoggedOut: the portal has a fog light and every point of its winding is at least as far from the
    ///   eye as the fog is opaque (the alpha of the first stage of the light, or 500 units when it is 1 or less).
    ///   <c>AModelViewMatrix</c> is the world to eye matrix of the view, <c>ATime</c> its time in seconds
    /// </summary>
    function PortalIsFoggedOut(const APortal: TD3Portal; const AModelViewMatrix: TD3Matrix4;
      const ATime: Single): Boolean;
    /// <summary>The test of PortalIsFoggedOut for a winding and the fog light that closes it</summary>
    class function WindingIsFoggedOut(const AWinding: TGeoWinding; const ALight: TD3RenderLightLocal;
      const AModelViewMatrix: TD3Matrix4; const ATime: Single): Boolean; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.FogMaterial.Intf;

const
  // DEFAULT_FOG_DISTANCE of tr_local.h
  DEFAULT_FOG_DISTANCE: Single = 500.0;

{ TD3PortalFog }

constructor TD3PortalFog.Create(const AGraph: TD3PortalGraph);
begin
  inherited Create;
  FGraph := AGraph;
  SetLength(FFogLights, FGraph.NumPortals);
end;

class function TD3PortalFog.WindingCompletelyInsideLight(const AWinding: TGeoWinding;
  const ALight: TD3RenderLightLocal): Boolean;
var
  LPoint, LPlane: Integer;
  LDistance: Single;
  LPlaneValue: TGeoPlane;
begin
  for LPoint := 0 to AWinding.NumPoints - 1 do
    for LPlane := 0 to 5 do
    begin
      LPlaneValue := ALight.FrustumPlanes[LPlane];
      LDistance := (AWinding[LPoint] * LPlaneValue.Normal) + LPlaneValue.D;
      if LDistance > 0 then
        Exit(False);
    end;
  Result := True;
end;

procedure TD3PortalFog.CreateLightDefFogPortals(const ALight: TD3RenderLightLocal);
var
  LAreaIndex: Integer;
  LPortal: TD3Portal;
  LInfo: TD3MaterialInfo;
begin
  ALight.FoggedPortals.Clear;
  if not Assigned(ALight.LightShader) then
    Exit;
  LInfo := ALight.LightShader.Info;
  if not LInfo.IsFogLight then
    Exit;
  // some fog lights will explicitly disallow portal fogging
  if LInfo.NoPortalFog then
    Exit;
  // the references of the light are linked at the head: the last area added first
  for LAreaIndex := ALight.Areas.Count - 1 downto 0 do
    for LPortal in FGraph.PortalsOfArea(ALight.Areas[LAreaIndex]) do
    begin
      // we only handle a single fog volume covering a portal; this will never cause incorrect drawing, but it may
      // fail to cull a portal
      if Assigned(FFogLights[LPortal.DoublePortal]) then
        Continue;
      if WindingCompletelyInsideLight(LPortal.Winding, ALight) then
      begin
        FFogLights[LPortal.DoublePortal] := ALight;
        ALight.FoggedPortals.Insert(0, LPortal.DoublePortal);
      end;
    end;
end;

procedure TD3PortalFog.FreeLightDefFogPortals(const ALight: TD3RenderLightLocal);
var
  LDoublePortal: Integer;
begin
  for LDoublePortal in ALight.FoggedPortals do
    if FFogLights[LDoublePortal] = ALight then
      FFogLights[LDoublePortal] := nil;
  ALight.FoggedPortals.Clear;
end;

function TD3PortalFog.FogLightOf(const ADoublePortal: Integer): TD3RenderLightLocal;
begin
  Result := FFogLights[ADoublePortal];
end;

function TD3PortalFog.PortalIsFoggedOut(const APortal: TD3Portal; const AModelViewMatrix: TD3Matrix4;
  const ATime: Single): Boolean;
var
  LLight: TD3RenderLightLocal;
begin
  LLight := FFogLights[APortal.DoublePortal];
  if not Assigned(LLight) then
    Exit(False);
  Result := WindingIsFoggedOut(APortal.Winding, LLight, AModelViewMatrix, ATime);
end;

class function TD3PortalFog.WindingIsFoggedOut(const AWinding: TGeoWinding; const ALight: TD3RenderLightLocal;
  const AModelViewMatrix: TD3Matrix4; const ATime: Single): Boolean;
var
  LFog: ID3RenderFogMaterial;
  LAlpha, LScale: Single;
  LForward: TGeoPlane;
  LPoint: Integer;
begin
  // find the current density of the fog
  if Supports(ALight.LightShader, ID3RenderFogMaterial, LFog) then
    LAlpha := LFog.FogAlpha(ALight.Parms.ShaderParms, ATime)
  else
    LAlpha := 1;

  // if they left the default value on, set a fog distance of 500, otherwise distance = alpha color
  if LAlpha <= 1.0 then
    LScale := -0.5 / DEFAULT_FOG_DISTANCE
  else
    LScale := -0.5 / LAlpha;

  LForward.A := LScale * AModelViewMatrix[2];
  LForward.B := LScale * AModelViewMatrix[6];
  LForward.C := LScale * AModelViewMatrix[10];
  LForward.D := LScale * AModelViewMatrix[14];

  for LPoint := 0 to AWinding.NumPoints - 1 do
    // a point not clipped off
    if LForward.Distance(AWinding[LPoint]) < 0.5 then
      Exit(False);
  Result := True;
end;

end.
