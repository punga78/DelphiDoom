{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the light definitions                    }
{                                                                              }
{  Port of idRenderWorldLocal::AddLightDef, UpdateLightDef, FreeLightDef,      }
{  GetRenderLight (RenderWorld.cpp) and R_CreateLightRefs (tr_lightrun.cpp)    }
{  of the Doom 3 GPL Source Code, without shaders, interactions, fog portals,  }
{  prelight models and demos. Copyright (C) 1999-2011 id Software LLC, a       }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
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
  DelphiDoom.D3Render.LightDef, DelphiDoom.D3Render.AreaTree, DelphiDoom.D3Render.AreaRefs;

type
  /// <summary>
  ///   The lights of a render world by handle (lightDefs), with free handles reused. A light whose shape changes
  ///   is derived again and pushed down the tree again; one whose shape stays only keeps the new parameters.
  ///   <para>A point light is pushed as the corners of its box; a projected light has no volume here and is in
  ///   no area. The light portal flow of prelight models (<c>r_useLightPortalFlow</c>) is not ported. The list
  ///   owns (frees) the definitions.</para>
  /// </summary>
  TD3LightDefList = class
  strict private
    FDefs: TList<TD3RenderLightLocal>;
    FTree: TD3AreaTree;
    FRefs: TD3AreaReferences;
    FLog: IIdLibLog;
    procedure Printf(const AMessage: string);
    function FindNull: Integer;
    function SameShape(const AOld, ANew: TD3RenderLightParms): Boolean;
    procedure CreateLightRefs(const ALight: TD3RenderLightLocal);
  public
    /// <summary>A list over the tree and the references of the world (not owned); the log may be nil</summary>
    constructor Create(const ATree: TD3AreaTree; const ARefs: TD3AreaReferences; const ALog: IIdLibLog);
    destructor Destroy; override;
    /// <summary>The number of handles, free ones included</summary>
    function Count: Integer;
    /// <summary>The definition of a handle, nil if free or out of range</summary>
    function Find(const AHandle: Integer): TD3RenderLightLocal;
    /// <summary>AddLightDef: the first free handle, or a new one; then UpdateLightDef</summary>
    function Add(const AParms: TD3RenderLightParms): Integer;
    /// <summary>UpdateLightDef: a handle out of 0..D3_LUDICROUS_INDEX is an error; a new handle grows the list</summary>
    procedure Update(const AHandle: Integer; const AParms: TD3RenderLightParms);
    /// <summary>FreeLightDef: a bad or free handle only prints a message</summary>
    procedure FreeDef(const AHandle: Integer);
    /// <summary>GetRenderLight: false (and a message) for a bad or free handle</summary>
    function GetParms(const AHandle: Integer; out AParms: TD3RenderLightParms): Boolean;
    /// <summary>FreeDefs: frees every light</summary>
    procedure FreeAll;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3;

const
  SBadIndex = 'idRenderWorld::UpdateLightDef: index = %d';
  SFreeOutOfRange = 'idRenderWorld::FreeLightDef: invalid handle %d [0, %d]';
  SFreeNull = 'idRenderWorld::FreeLightDef: handle %d is NULL';
  SGetOutOfRange = 'idRenderWorld::GetRenderLight: handle %d > %d';
  SGetNull = 'idRenderWorld::GetRenderLight: handle %d is NULL';

{ TD3LightDefList }

constructor TD3LightDefList.Create(const ATree: TD3AreaTree; const ARefs: TD3AreaReferences; const ALog: IIdLibLog);
begin
  inherited Create;
  FDefs := TList<TD3RenderLightLocal>.Create;
  FTree := ATree;
  FRefs := ARefs;
  FLog := ALog;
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

function TD3LightDefList.SameShape(const AOld, ANew: TD3RenderLightParms): Boolean;
begin
  Result := ANew.Axis.Compare(AOld.Axis) and ANew.EndPoint.Compare(AOld.EndPoint) and
    ANew.LightCenter.Compare(AOld.LightCenter) and ANew.LightRadius.Compare(AOld.LightRadius) and
    (ANew.NoShadows = AOld.NoShadows) and ANew.Origin.Compare(AOld.Origin) and (ANew.Parallel = AOld.Parallel) and
    (ANew.PointLight = AOld.PointLight) and ANew.Right.Compare(AOld.Right) and ANew.Start.Compare(AOld.Start) and
    ANew.Target.Compare(AOld.Target) and ANew.Up.Compare(AOld.Up) and (ANew.Shader = AOld.Shader);
end;

procedure TD3LightDefList.Update(const AHandle: Integer; const AParms: TD3RenderLightParms);
var
  LLight: TD3RenderLightLocal;
  LJustUpdate: Boolean;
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
    if SameShape(LLight.Parms, AParms) then
      LJustUpdate := True
    else
      FRefs.RemoveLightRefs(LLight);
  end
  else
  begin
    // create a new one
    LLight := TD3RenderLightLocal.Create(AHandle);
    FDefs[AHandle] := LLight;
  end;

  LLight.Parms := AParms;
  if not LJustUpdate then
  begin
    LLight.Derive;
    CreateLightRefs(LLight);
  end;
end;

procedure TD3LightDefList.CreateLightRefs(const ALight: TD3RenderLightLocal);
var
  LCorners: array[0..7] of TGeoVec3;
  LAreas: TList<Integer>;
  LIndex, LArea: Integer;
begin
  // the area of the light origin, which may let us cull the light if it is behind a closed door
  ALight.AreaNum := FTree.PointInArea(ALight.GlobalLightOrigin);
  if ALight.AreaNum = -1 then
    ALight.AreaNum := FTree.PointInArea(ALight.Parms.Origin);

  if not ALight.HasVolume then
    Exit;
  for LIndex := 0 to 7 do
    LCorners[LIndex] := ALight.Corners[LIndex];
  LAreas := TList<Integer>.Create;
  try
    // push these points down the BSP tree into areas
    FTree.PushVolumeIntoTree(LCorners, 8, LAreas);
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
  FRefs.RemoveLightRefs(LLight);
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
