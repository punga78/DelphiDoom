{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the shadows of a light for the backend         }
{                                                                              }
{  Port of the shadow cache part of R_AddLightSurfaces (tr_light.cpp: the      }
{  prelight shadows) and of idInteraction::AddActiveInteraction                }
{  (Interaction.cpp: the shadows of the entities): the shadow vertexes put in  }
{  the shadow cache of the frame, a surface without them skipped, of the Doom  }
{  3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShadowAdapter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.SpaceMap.Intf,
  DelphiDoom.D3Backend.ShadowCacheAllocator.Intf,
  DelphiDoom.D3Backend.ShadowAdapter.Intf;

type
  /// <summary>
  ///   The shadows of a light of the frontend in the light of the backend (2026-12-20): every shadow of
  ///   TD3SceneLight.GlobalShadows and LocalShadows, in its order, with its space, scissor, DSF_VIEW_INSIDE_SHADOW and
  ///   volume, and its vertexes in the shadow cache: a turbo shadow on the vertexes of its ambient surface
  ///   (R_CreateVertexProgramShadowCache, once a frame for the surface: the shadows of every light share the handle
  ///   until BeginFrame), a volume with vertexes of its own (static, prelight, CPU turbo) with them
  ///   (R_CreatePrivateShadowCache). A shadow without a volume or without vertexes is skipped, as the original skips
  ///   an interaction whose shadow cache it cannot make (Skipped counts them)
  /// </summary>
  TD3BackendShadowAdapter = class(TInterfacedObject, ID3BackendShadowAdapter)
  strict private
    FCache: ID3ShadowCacheAllocator;
    FTurboCaches: TDictionary<NativeInt, Integer>;
    FKeptSurfaces: TList<ID3TriSurface>;
    FSkipped: Integer;
    function TurboCache(const ASurface: ID3TriSurface): Integer;
    function ShadowSurface(const ASurface: TD3DrawSurf; const ASpaces: ID3BackendSpaceMap;
      out AShadow: TD3BackendShadowSurface): Boolean;
    function ShadowSurfaces(const ASurfaces: TArray<TD3DrawSurf>;
      const ASpaces: ID3BackendSpaceMap): TArray<TD3BackendShadowSurface>;
  public
    /// <summary>The adapter on the shadow cache of the frame (EArgumentNilException if nil)</summary>
    constructor Create(const ACache: ID3ShadowCacheAllocator);
    destructor Destroy; override;
    /// <summary>
    ///   The global and local shadows of ASceneLight in ALight.Shadows, with the shadow planes the view sees
    /// </summary>
    procedure AdaptShadows(const ASceneLight: TD3SceneLight; const ASpaces: ID3BackendSpaceMap;
      var ALight: TD3BackendLight);
    /// <summary>A new frame: the handles of the turbo shadows of the frame before are forgotten</summary>
    procedure BeginFrame;
    /// <summary>The shadows left out: no volume, or a volume without vertexes</summary>
    property Skipped: Integer read FSkipped;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SShadowAdapterCacheNil = 'The shadows of the scene adapter need the shadow cache';

{ TD3BackendShadowAdapter }

constructor TD3BackendShadowAdapter.Create(const ACache: ID3ShadowCacheAllocator);
begin
  inherited Create;
  if not Assigned(ACache) then
    raise EArgumentNilException.Create(SShadowAdapterCacheNil);
  FCache := ACache;
  FTurboCaches := TDictionary<NativeInt, Integer>.Create;
  FKeptSurfaces := TList<ID3TriSurface>.Create;
end;

destructor TD3BackendShadowAdapter.Destroy;
begin
  FKeptSurfaces.Free;
  FTurboCaches.Free;
  inherited Destroy;
end;

procedure TD3BackendShadowAdapter.BeginFrame;
begin
  FTurboCaches.Clear;
  FKeptSurfaces.Clear;
end;

function TD3BackendShadowAdapter.TurboCache(const ASurface: ID3TriSurface): Integer;
var
  LKey: NativeInt;
begin
  // sint->ambientTris->shadowCache: once for the triangles; the surface is kept until BeginFrame, so its address
  // names it for the whole frame
  LKey := NativeInt(Pointer(ASurface));
  if FTurboCaches.TryGetValue(LKey, Result) then
    Exit;
  Result := FCache.CreateVertexProgramShadowCache(ASurface.Verts);
  FTurboCaches.Add(LKey, Result);
  FKeptSurfaces.Add(ASurface);
end;

function TD3BackendShadowAdapter.ShadowSurface(const ASurface: TD3DrawSurf; const ASpaces: ID3BackendSpaceMap;
  out AShadow: TD3BackendShadowSurface): Boolean;
begin
  AShadow := Default(TD3BackendShadowSurface);
  if not ASurface.HasGeometry then
    Exit(False);
  // shadowTris->shadowVertexes NULL: the vertexes of the ambient surface, doubled for the vertex program
  if ASurface.ShadowVolume.UsesAmbientVertexes then
  begin
    if not Assigned(ASurface.Ambient) then
      Exit(False);
    AShadow.Geometry.ShadowCache := TurboCache(ASurface.Ambient);
  end
  else
    AShadow.Geometry.ShadowCache := FCache.CreatePrivateShadowCache(ASurface.ShadowVolume.Verts);
  // if we are out of vertex cache space, skip the interaction
  if AShadow.Geometry.ShadowCache = D3_NO_SHADOW_CACHE then
    Exit(False);
  AShadow.Space := ASpaces.SpaceOf(ASurface.EntityHandle);
  AShadow.ScissorRect := ASurface.ScissorRect;
  AShadow.ViewInsideShadow := ASurface.ViewInsideShadow;
  AShadow.Geometry.Indexes := ASurface.ShadowVolume.Indexes;
  AShadow.Geometry.NumShadowIndexesNoCaps := ASurface.ShadowVolume.NumShadowIndexesNoCaps;
  AShadow.Geometry.NumShadowIndexesNoFrontCaps := ASurface.ShadowVolume.NumShadowIndexesNoFrontCaps;
  AShadow.Geometry.ShadowCapPlaneBits := ASurface.ShadowVolume.ShadowCapPlaneBits;
  Result := True;
end;

function TD3BackendShadowAdapter.ShadowSurfaces(const ASurfaces: TArray<TD3DrawSurf>;
  const ASpaces: ID3BackendSpaceMap): TArray<TD3BackendShadowSurface>;
var
  LSurface: TD3DrawSurf;
  LShadow: TD3BackendShadowSurface;
  LCount: Integer;
begin
  SetLength(Result, Length(ASurfaces));
  LCount := 0;
  for LSurface in ASurfaces do
    if ShadowSurface(LSurface, ASpaces, LShadow) then
    begin
      Result[LCount] := LShadow;
      Inc(LCount);
    end
    else
      Inc(FSkipped);
  SetLength(Result, LCount);
end;

procedure TD3BackendShadowAdapter.AdaptShadows(const ASceneLight: TD3SceneLight; const ASpaces: ID3BackendSpaceMap;
  var ALight: TD3BackendLight);
begin
  ALight.Shadows.ViewSeesShadowPlaneBits := ASceneLight.ViewSeesShadowPlaneBits;
  ALight.Shadows.GlobalShadows := ShadowSurfaces(ASceneLight.GlobalShadows, ASpaces);
  ALight.Shadows.LocalShadows := ShadowSurfaces(ASceneLight.LocalShadows, ASpaces);
end;

end.
