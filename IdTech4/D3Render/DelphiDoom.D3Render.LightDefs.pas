{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the light definitions                    }
{                                                                              }
{  Port of idRenderWorldLocal::AddLightDef, UpdateLightDef, FreeLightDef,      }
{  GetRenderLight (RenderWorld.cpp) and R_CreateLightRefs (tr_lightrun.cpp)    }
{  of the Doom 3 GPL Source Code, without the demos. Copyright (C) 1999-2011   }
{  id Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightDefs;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Core.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.LightDef, DelphiDoom.D3Render.AreaTree, DelphiDoom.D3Render.AreaRefs,
  DelphiDoom.D3Render.Interactions, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.PortalFog,
  DelphiDoom.D3Render.LightPortalFlow;

type
  /// <summary>
  ///   The lights of a render world by handle (lightDefs), with free handles reused. A light whose shape changes
  ///   is derived again and pushed down the tree again; one whose shape stays only keeps the new parameters.
  ///   <para>A point light is pushed as the corners of its box, a projected light as the vertices of its
  ///   polytope (R_CreateLightRefs); a shadow casting light with a prelight model flows through the portals
  ///   instead (with <c>Flow</c>: <c>r_useLightPortalFlow</c> 1; an area may then be referenced twice); a fog
  ///   light then takes the portals it encloses (with <c>Fog</c>). The list owns (frees) the definitions.</para>
  ///   <para>The light material is the one named by the parameters, else the one the light already had, else
  ///   the default material of a point or projected light. As in the original the shape test compares the new
  ///   shader with the material of the light, so a light without a shader is always derived again. A light
  ///   whose shape changes loses its interactions and, from then on, its prelight model.</para>
  /// </summary>
  TD3LightDefList = class
  strict private
    FDefs: TList<TD3RenderLightLocal>;
    FTree: TD3AreaTree;
    FRefs: TD3AreaReferences;
    FInteractions: TD3InteractionTable;
    FMaterials: ID3RenderMaterials;
    FLog: IIdLibLog;
    FFog: TD3PortalFog;
    FFlow: TD3LightPortalFlow;
    procedure Printf(const AMessage: string);
    function FindNull: Integer;
    function SameShape(const ALight: TD3RenderLightLocal; const ANew: TD3RenderLightParms): Boolean;
    procedure DeriveLightShader(const ALight: TD3RenderLightLocal);
    procedure CreateLightRefs(const ALight: TD3RenderLightLocal);
    procedure FreeDerivedData(const ALight: TD3RenderLightLocal);
  public
    /// <summary>
    ///   A list over the tree, the references and the interactions of the world (not owned), with the materials
    ///   of the lights; the log may be nil
    /// </summary>
    constructor Create(const ATree: TD3AreaTree; const ARefs: TD3AreaReferences;
      const AInteractions: TD3InteractionTable; const AMaterials: ID3RenderMaterials; const ALog: IIdLibLog);
    destructor Destroy; override;
    /// <summary>The number of handles, free ones included</summary>
    function Count: Integer;
    /// <summary>The definition of a handle, nil if free or out of range</summary>
    function Find(const AHandle: Integer): TD3RenderLightLocal;
    /// <summary>AddLightDef: the first free handle, or a new one; then UpdateLightDef</summary>
    function Add(const AParms: TD3RenderLightParms): Integer;
    /// <summary>
    ///   UpdateLightDef: a handle out of 0..D3_LUDICROUS_INDEX is an error; a new handle grows the list
    /// </summary>
    procedure Update(const AHandle: Integer; const AParms: TD3RenderLightParms);
    /// <summary>FreeLightDef: a bad or free handle only prints a message</summary>
    procedure FreeDef(const AHandle: Integer);
    /// <summary>GetRenderLight: false (and a message) for a bad or free handle</summary>
    function GetParms(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
    /// <summary>FreeDefs: frees every light</summary>
    procedure FreeAll;
    /// <summary>The fog of the portals (not owned; nil: no fog light closes a portal)</summary>
    property Fog: TD3PortalFog read FFog write FFog;
    /// <summary>
    ///   The flow through the portals of the lights with a prelight model (not owned; nil: r_useLightPortalFlow 0,
    ///   every light is pushed down the tree)
    /// </summary>
    property Flow: TD3LightPortalFlow read FFlow write FFlow;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Frontend.Types;

const
  SBadIndex = 'idRenderWorld::UpdateLightDef: index = %d';
  SFreeOutOfRange = 'idRenderWorld::FreeLightDef: invalid handle %d [0, %d]';
  SFreeNull = 'idRenderWorld::FreeLightDef: handle %d is NULL';
  SGetOutOfRange = 'idRenderWorld::GetRenderLight: handle %d > %d';
  SGetNull = 'idRenderWorld::GetRenderLight: handle %d is NULL';
  STooManyPoints = 'R_CreateLightRefs: %d points in frustumTris!';
  MAX_LIGHT_VERTS = 40;

{ TD3LightDefList }

constructor TD3LightDefList.Create(const ATree: TD3AreaTree; const ARefs: TD3AreaReferences;
  const AInteractions: TD3InteractionTable; const AMaterials: ID3RenderMaterials; const ALog: IIdLibLog);
begin
  inherited Create;
  FDefs := TList<TD3RenderLightLocal>.Create;
  FTree := ATree;
  FRefs := ARefs;
  FInteractions := AInteractions;
  FMaterials := AMaterials;
  FLog := ALog;
end;

procedure TD3LightDefList.FreeDerivedData(const ALight: TD3RenderLightLocal);
begin
  // remove any portal fog references
  if Assigned(FFog) then
    FFog.FreeLightDefFogPortals(ALight);
  // free all the interactions
  FInteractions.FreeLightInteractions(ALight);
  // free all the references to the light
  FRefs.RemoveLightRefs(ALight);
end;

procedure TD3LightDefList.DeriveLightShader(const ALight: TD3RenderLightLocal);
begin
  // decide which light shader we are going to use
  if ALight.Parms.Shader <> '' then
    ALight.LightShader := FMaterials.FindMaterial(ALight.Parms.Shader);
  if not Assigned(ALight.LightShader) then
  begin
    if ALight.Parms.PointLight then
      ALight.LightShader := FMaterials.FindMaterial(D3_DEFAULT_POINT_LIGHT)
    else
      ALight.LightShader := FMaterials.FindMaterial(D3_DEFAULT_PROJECTED_LIGHT);
  end;
end;

destructor TD3LightDefList.Destroy;
begin
  FreeAll;
  FDefs.Free;
  inherited Destroy;
end;

procedure TD3LightDefList.Printf(const AMessage: string);
begin
  if Assigned(FLog) then
    FLog.Printf(AMessage + #10);
end;

function TD3LightDefList.Count: Integer;
begin
  Result := FDefs.Count;
end;

function TD3LightDefList.Find(const AHandle: Integer): TD3RenderLightLocal;
begin
  if (AHandle < 0) or (AHandle >= FDefs.Count) then
    Exit(nil);
  Result := FDefs[AHandle];
end;

function TD3LightDefList.FindNull: Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FDefs.Count - 1 do
    if not Assigned(FDefs[LIndex]) then
      Exit(LIndex);
  Result := -1;
end;

function TD3LightDefList.Add(const AParms: TD3RenderLightParms): Integer;
begin
  // try and reuse a free spot
  Result := FindNull;
  if Result = -1 then
    Result := FDefs.Add(nil);
  Update(Result, AParms);
end;

function TD3LightDefList.SameShape(const ALight: TD3RenderLightLocal; const ANew: TD3RenderLightParms): Boolean;
var
  LOld: TD3RenderLightParms;
begin
  LOld := ALight.Parms;
  // the new shader is compared with the material of the light (rlight->shader == light->lightShader)
  Result := ANew.Axis.Compare(LOld.Axis) and ANew.EndPoint.Compare(LOld.EndPoint) and
    ANew.LightCenter.Compare(LOld.LightCenter) and ANew.LightRadius.Compare(LOld.LightRadius) and
    (ANew.NoShadows = LOld.NoShadows) and ANew.Origin.Compare(LOld.Origin) and (ANew.Parallel = LOld.Parallel) and
    (ANew.PointLight = LOld.PointLight) and ANew.Right.Compare(LOld.Right) and ANew.Start.Compare(LOld.Start) and
    ANew.Target.Compare(LOld.Target) and ANew.Up.Compare(LOld.Up) and (ANew.Shader = ALight.LightShaderName) and
    (ANew.PrelightModel = LOld.PrelightModel);
end;

procedure TD3LightDefList.Update(const AHandle: Integer; const AParms: TD3RenderLightParms);
var
  LLight: TD3RenderLightLocal;
  LJustUpdate: Boolean;
  LParms: TD3RenderLightParms;
begin
  // create new slots if needed
  if (AHandle < 0) or (AHandle > D3_LUDICROUS_INDEX) then
    raise ED3RenderException.CreateFmt(SBadIndex, [AHandle]);
  while AHandle >= FDefs.Count do
    FDefs.Add(nil);

  LJustUpdate := False;
  LLight := FDefs[AHandle];
  if Assigned(LLight) then
  begin
    // if the shape of the light stays the same, we don't need to dump any of our derived data
    if SameShape(LLight, AParms) then
      LJustUpdate := True
    else
    begin
      // if we are updating shadows, the prelight model is no longer valid
      LLight.LightHasMoved := True;
      FreeDerivedData(LLight);
    end;
  end
  else
  begin
    // create a new one
    LLight := TD3RenderLightLocal.Create(AHandle);
    FDefs[AHandle] := LLight;
  end;

  LParms := AParms;
  if LLight.LightHasMoved then
    LParms.PrelightModel := nil;
  LLight.Parms := LParms;
  if not LJustUpdate then
  begin
    DeriveLightShader(LLight);
    LLight.Derive;
    CreateLightRefs(LLight);
    if Assigned(FFog) then
      FFog.CreateLightDefFogPortals(LLight);
  end;
end;

procedure TD3LightDefList.CreateLightRefs(const ALight: TD3RenderLightLocal);
var
  LPoints: TArray<TIdVec3>;
  LAreas: TList<Integer>;
  LArea: Integer;
begin
  LPoints := ALight.FrustumVerts;
  // because a light frustum is made of only six intersecting planes, we should never be able to get a stupid number
  // of points...
  if Length(LPoints) > MAX_LIGHT_VERTS then
    raise ED3RenderException.CreateFmt(STooManyPoints, [Length(LPoints)]);

  // the area of the light origin, which may let us cull the light if it is behind a closed door
  ALight.AreaNum := FTree.PointInArea(ALight.GlobalLightOrigin);
  if ALight.AreaNum = -1 then
    ALight.AreaNum := FTree.PointInArea(ALight.Parms.Origin);

  // with a prelight model that includes all the shadows for the major world occluders, the area references can be
  // limited to those visible through the portals from the light center; not in the normal case, because shadows are
  // cast from back facing triangles, which may be in areas not directly visible to the light projection center
  if Assigned(ALight.Parms.PrelightModel) and Assigned(FFlow) and ALight.LightCastsShadows then
  begin
    FFlow.FlowLightThroughPortals(ALight);
    Exit;
  end;

  if Length(LPoints) = 0 then
    Exit;
  LAreas := TList<Integer>.Create;
  try
    // push these points down the BSP tree into areas
    FTree.PushVolumeIntoTree(LPoints, Length(LPoints), LAreas);
    for LArea in LAreas do
      FRefs.AddLightRef(ALight, LArea);
  finally
    LAreas.Free;
  end;
end;

procedure TD3LightDefList.FreeDef(const AHandle: Integer);
var
  LLight: TD3RenderLightLocal;
begin
  if (AHandle < 0) or (AHandle >= FDefs.Count) then
  begin
    Printf(Format(SFreeOutOfRange, [AHandle, FDefs.Count]));
    Exit;
  end;
  LLight := FDefs[AHandle];
  if not Assigned(LLight) then
  begin
    Printf(Format(SFreeNull, [AHandle]));
    Exit;
  end;
  FreeDerivedData(LLight);
  FDefs[AHandle] := nil;
  LLight.Free;
end;

function TD3LightDefList.GetParms(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
begin
  AParms := Default(TD3RenderLightParms);
  if (AHandle < 0) or (AHandle >= FDefs.Count) then
  begin
    Printf(Format(SGetOutOfRange, [AHandle, FDefs.Count]));
    Exit(False);
  end;
  if not Assigned(FDefs[AHandle]) then
  begin
    Printf(Format(SGetNull, [AHandle]));
    Exit(False);
  end;
  AParms := FDefs[AHandle].Parms;
  Result := True;
end;

procedure TD3LightDefList.FreeAll;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FDefs.Count - 1 do
    if Assigned(FDefs[LIndex]) then
      FreeDef(LIndex);
end;

end.
