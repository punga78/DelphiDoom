{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the trace against the gui surfaces of an  }
{  entity                                                                      }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\RenderWorld.cpp                      }
{  (idRenderWorldLocal::GuiTrace).                                             }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.GuiTrace;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.GuiTrace.Intf;

type
  /// <summary>
  ///   idRenderWorldLocal::GuiTrace over the entity definitions of a render world: the model of the definition (only
  ///   a static one, with no callback) is traced in model space, surface by surface, against the surfaces whose
  ///   material (the one of the skin of the entity) has a gui; the first surface hit gives the point in the texture
  ///   space of the surface (R_SurfaceToTextureAxis) and the gui of the material.
  ///   <para>Differences: a handle out of the definitions prints the message of the original; a free handle prints
  ///   the one of GetRenderEntity (idRenderWorld::GetRenderEntity: handle N is NULL). A surface whose triangles have
  ///   no texture coordinates is skipped (the original always has them). As in the original a first triangle with
  ///   no area in texture space divides by zero (the program masks the floating point exceptions).</para>
  /// </summary>
  TD3RenderGuiTrace = class(TInterfacedObject, ID3RenderGuiTrace)
  strict private
    FDefs: ID3RenderDefs;
    FMaterials: ID3RenderMaterials;
    FLog: IIdLibLog;
    class function SurfacePoint(const ASurface: ID3TriSurface; const ALocalPoint: TGeoVec3; out AX,
      AY: Single): Boolean; static;
  public
    /// <summary>
    ///   Over the definitions and the materials of a render world; the log (nil: nothing printed) gets the messages of
    ///   a bad handle. EArgumentNilException when the definitions or the materials are nil
    /// </summary>
    constructor Create(const ADefs: ID3RenderDefs; const AMaterials: ID3RenderMaterials; const ALog: IIdLibLog = nil);
    /// <inheritdoc/>
    function GuiTrace(const AEntityHandle: Integer; const AStart, AEnd: TGeoVec3): TD3GuiPoint;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.Models.Static.Types, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf, DelphiDoom.D3Render.DynamicModel.Intf,
  DelphiDoom.D3Render.SurfaceTextureCoordinates.Intf, DelphiDoom.D3Render.SkinRemap, DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.LocalTrace, DelphiDoom.D3Render.GuiSurfaceAxis;

const
  SInvalidHandle = 'idRenderWorld::GuiTrace: invalid handle %d'#10;

{ TD3RenderGuiTrace }

constructor TD3RenderGuiTrace.Create(const ADefs: ID3RenderDefs; const AMaterials: ID3RenderMaterials;
  const ALog: IIdLibLog);
begin
  inherited Create;
  if not Assigned(ADefs) then
    raise EArgumentNilException.Create('ADefs');
  if not Assigned(AMaterials) then
    raise EArgumentNilException.Create('AMaterials');
  FDefs := ADefs;
  FMaterials := AMaterials;
  FLog := ALog;
end;

class function TD3RenderGuiTrace.SurfacePoint(const ASurface: ID3TriSurface; const ALocalPoint: TGeoVec3; out AX,
  AY: Single): Boolean;
var
  LCoordinates: ID3SurfaceTextureCoordinates;
  LTextureCoordinates: TArray<TIdVec2>;
  LPositions: TArray<TGeoVec3>;
  LVerts: TArray<TStaticDrawVert>;
  LIndex: Integer;
  LOrigin, LCursor: TGeoVec3;
  LAxis: TD3GuiTextureAxis;
  LAxisLength0, LAxisLength1, LDot0, LDot1: Single;
begin
  AX := -1;
  AY := -1;
  if not Supports(ASurface, ID3SurfaceTextureCoordinates, LCoordinates) then
    Exit(False);
  // the idDrawVert of the surface, as R_RenderGuiSurf reads them (TD3GuiDrawing builds them the same way)
  LPositions := ASurface.Verts;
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
  LOrigin := TGeoVec3.Make(0, 0, 0);
  TD3GuiSurfaceAxis.SurfaceToTextureAxis(LVerts, ASurface.Indexes, LOrigin, LAxis);
  LCursor := ALocalPoint - LOrigin;

  LAxisLength0 := LAxis[0].Length;
  LAxisLength1 := LAxis[1].Length;
  LDot0 := LCursor.Dot(LAxis[0]);
  LDot1 := LCursor.Dot(LAxis[1]);
  AX := LDot0 / (LAxisLength0 * LAxisLength0);
  AY := LDot1 / (LAxisLength1 * LAxisLength1);
  Result := True;
end;

function TD3RenderGuiTrace.GuiTrace(const AEntityHandle: Integer; const AStart, AEnd: TGeoVec3): TD3GuiPoint;
var
  LParms: TD3RenderEntityParms;
  LDynamic: ID3DynamicRenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LTri: ID3TriSurface;
  LShader: ID3RenderMaterial;
  LInfo: TD3MaterialInfo;
  LMatrix: TD3Matrix4;
  LLocalStart, LLocalEnd: TGeoVec3;
  LLocal: TD3LocalTraceResult;
  LIndex: Integer;
  LX, LY: Single;
begin
  Result := TD3GuiPoint.Miss;

  if (AEntityHandle < 0) or (AEntityHandle >= FDefs.NumEntityDefs) then
  begin
    if Assigned(FLog) then
      FLog.Printf(Format(SInvalidHandle, [AEntityHandle]));
    Exit;
  end;
  if not FDefs.GetRenderEntity(AEntityHandle, LParms) then
    Exit;

  if LParms.HasCallback or not Assigned(LParms.Model) then
    Exit;
  if Supports(LParms.Model, ID3DynamicRenderModel, LDynamic) and
    (LDynamic.DynamicKind <> TD3DynamicModelKind.StaticModel) then
    Exit;
  if not Supports(LParms.Model, ID3RenderModelSurfaces, LSurfaces) or
    not Supports(LParms.Model, ID3RenderModelGeometry, LGeometry) then
    Exit;

  // transform the points into local space
  LMatrix := TD3Transform.AxisToModelMatrix(LParms.Axis, LParms.Origin);
  LLocalStart := TD3Transform.GlobalPointToLocal(LMatrix, AStart);
  LLocalEnd := TD3Transform.GlobalPointToLocal(LMatrix, AEnd);

  for LIndex := 0 to LSurfaces.NumSurfaces - 1 do
  begin
    LTri := LGeometry.SurfaceGeometry(LIndex);
    if not Assigned(LTri) then
      Continue;

    LShader := TD3SkinRemap.ShaderFor(FMaterials, LSurfaces.Surface(LIndex).MaterialName, LParms);
    if not Assigned(LShader) then
      Continue;
    // only trace against gui surfaces (idMaterial::HasGui: a gui of the entity or a global one)
    LInfo := LShader.Info;
    if (LInfo.EntityGui = 0) and not LInfo.HasGlobalGui then
      Continue;

    LLocal := TD3LocalTrace.Trace(LLocalStart, LLocalEnd, 0.0, LTri);
    if (LLocal.Fraction < 1.0) and SurfacePoint(LTri, LLocal.Point, LX, LY) then
    begin
      Result.X := LX;
      Result.Y := LY;
      Result.GuiId := LInfo.EntityGui;
      Exit;
    end;
  end;
end;

end.
