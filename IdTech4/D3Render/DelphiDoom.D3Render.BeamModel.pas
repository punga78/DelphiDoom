{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the beam model                            }
{                                                                              }
{  Port of Doom 3 (id Software): renderer\Model_beam.cpp (idRenderModelBeam:   }
{  IsDynamicModel, IsLoaded, InstantiateDynamicModel, Bounds) and the "_BEAM"  }
{  model of idRenderModelManagerLocal::Init (renderer\ModelManager.cpp).       }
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
unit DelphiDoom.D3Render.BeamModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.DynamicModel.Intf,
  DelphiDoom.D3Render.ViewDynamicModel.Intf, DelphiDoom.D3Render.EntityBoundsModel.Intf;

const
  /// <summary>The name of the beam model of the model manager (found in any case)</summary>
  D3_BEAM_MODEL_NAME: AnsiString = '_BEAM';
  /// <summary>SHADERPARM_BEAM_END_X: the end of the beam in the world, then Y and Z</summary>
  D3_SHADERPARM_BEAM_END_X = 8;
  /// <summary>SHADERPARM_BEAM_END_Y</summary>
  D3_SHADERPARM_BEAM_END_Y = 9;
  /// <summary>SHADERPARM_BEAM_END_Z</summary>
  D3_SHADERPARM_BEAM_END_Z = 10;
  /// <summary>SHADERPARM_BEAM_WIDTH: the width of the beam (0: the minor axis is not scaled)</summary>
  D3_SHADERPARM_BEAM_WIDTH = 11;

type
  /// <summary>
  ///   idRenderModelBeam: a continuous dynamic model, a stretched quad from the origin of the entity to the end point
  ///   of its shader parameters that faces the view (the minor axis is the cross product of the beam with the
  ///   direction from the eye to its middle, half of the width long), coloured by the parameters red, green, blue and
  ///   alpha. Outside a view (a trace, a decal) it is an empty model, as the original with a NULL viewDef. The bounds
  ///   for an entity are those of the end point, expanded by half the width; without an entity a box of 8.
  ///   The reuse of the snapshot of the frame before (<c>cachedModel</c>) is not ported: the original deletes it
  ///   first anyway
  /// </summary>
  TD3BeamRenderModel = class(TInterfacedObject, ID3RenderModel, ID3DynamicRenderModel, ID3ViewDynamicRenderModel,
    ID3EntityBoundsRenderModel)
  strict private
    class function LocalTarget(const AParms: TD3RenderEntityParms): TIdVec3; static;
  public
    /// <summary>_BEAM</summary>
    function Name: AnsiString;
    /// <summary>idRenderModelBeam::Bounds( NULL ): zero expanded by 8</summary>
    function Bounds: TGeoBounds;
    /// <summary>False</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>DM_CONTINUOUS: made again for every view</summary>
    function DynamicKind: TD3DynamicModelKind;
    /// <summary>Without a view: nil</summary>
    function InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
    /// <summary>The quad for the eye of the view (a <c>TD3BeamSnapshotModel</c>)</summary>
    function InstantiateForView(const AParms: TD3RenderEntityParms; const AView: TD3RenderView): ID3RenderModel;
    /// <summary>idRenderModelBeam::Bounds( renderEntity ): the end point, expanded by half the width</summary>
    function EntityBounds(const AParms: TD3RenderEntityParms): TGeoBounds;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Models.Static.Types, DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.BeamTriSurface, DelphiDoom.D3Render.BeamSnapshot;

const
  SHADERPARM_RED = 0;
  SHADERPARM_GREEN = 1;
  SHADERPARM_BLUE = 2;
  SHADERPARM_ALPHA = 3;
  HALF: Single = 0.5;
  COLOR_SCALE: Single = 255.0;
  // the bounds of a beam with no entity
  NO_ENTITY_EXPANSION: Single = 8.0;

{ TD3BeamRenderModel }

function TD3BeamRenderModel.Name: AnsiString;
begin
  Result := D3_BEAM_MODEL_NAME;
end;

function TD3BeamRenderModel.Bounds: TGeoBounds;
begin
  Result.Zero;
  Result.ExpandSelf(NO_ENTITY_EXPANSION);
end;

function TD3BeamRenderModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3BeamRenderModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3BeamRenderModel.DynamicKind: TD3DynamicModelKind;
begin
  Result := TD3DynamicModelKind.ContinuousModel;
end;

function TD3BeamRenderModel.InstantiateDynamicModel(const AParms: TD3RenderEntityParms): ID3RenderModel;
begin
  Result := nil;
end;

class function TD3BeamRenderModel.LocalTarget(const AParms: TD3RenderEntityParms): TIdVec3;
var
  LTarget: TIdVec3;
begin
  LTarget := TIdVec3.Create(AParms.ShaderParms[D3_SHADERPARM_BEAM_END_X], AParms.ShaderParms[D3_SHADERPARM_BEAM_END_Y],
    AParms.ShaderParms[D3_SHADERPARM_BEAM_END_Z]);
  Result := TD3Transform.GlobalPointToLocal(TD3Transform.AxisToModelMatrix(AParms.Axis, AParms.Origin), LTarget);
end;

function TD3BeamRenderModel.InstantiateForView(const AParms: TD3RenderEntityParms;
  const AView: TD3RenderView): ID3RenderModel;
var
  LVerts: TD3BeamVerts;
  LLocalView, LLocalTarget, LMinor, LMid, LDir: TIdVec3;
  LColor: TStaticColor;
  LIndex: Integer;
begin
  // we need the view direction to project the minor axis of the tube as the view changes
  LLocalView := TD3Transform.GlobalPointToLocal(TD3Transform.AxisToModelMatrix(AParms.Axis, AParms.Origin),
    AView.ViewOrigin);
  LLocalTarget := LocalTarget(AParms);

  LMid := LLocalTarget * HALF;
  LDir := LMid - LLocalView;
  LMinor := LLocalTarget.Cross(LDir);
  LMinor.Normalize;
  if AParms.ShaderParms[D3_SHADERPARM_BEAM_WIDTH] <> 0.0 then
    LMinor := LMinor * (AParms.ShaderParms[D3_SHADERPARM_BEAM_WIDTH] * HALF);

  // idMath::FtoiFast of each colour, kept in a byte
  LColor.R := Byte(TIdMath.FtoiFast(AParms.ShaderParms[SHADERPARM_RED] * COLOR_SCALE) and $FF);
  LColor.G := Byte(TIdMath.FtoiFast(AParms.ShaderParms[SHADERPARM_GREEN] * COLOR_SCALE) and $FF);
  LColor.B := Byte(TIdMath.FtoiFast(AParms.ShaderParms[SHADERPARM_BLUE] * COLOR_SCALE) and $FF);
  LColor.A := Byte(TIdMath.FtoiFast(AParms.ShaderParms[SHADERPARM_ALPHA] * COLOR_SCALE) and $FF);

  for LIndex := 0 to D3_BEAM_NUM_VERTS - 1 do
  begin
    LVerts[LIndex].Clear;
    LVerts[LIndex].Color := LColor;
  end;
  LVerts[0].St.X := 0;
  LVerts[0].St.Y := 0;
  LVerts[1].St.X := 0;
  LVerts[1].St.Y := 1;
  LVerts[2].St.X := 1;
  LVerts[2].St.Y := 0;
  LVerts[3].St.X := 1;
  LVerts[3].St.Y := 1;
  LVerts[0].Xyz := LMinor;
  LVerts[1].Xyz := -LMinor;
  LVerts[2].Xyz := LLocalTarget + LMinor;
  LVerts[3].Xyz := LLocalTarget - LMinor;

  Result := TD3BeamSnapshotModel.Create(LVerts);
end;

function TD3BeamRenderModel.EntityBounds(const AParms: TD3RenderEntityParms): TGeoBounds;
begin
  Result.Zero;
  Result.AddPoint(LocalTarget(AParms));
  if AParms.ShaderParms[D3_SHADERPARM_BEAM_WIDTH] <> 0.0 then
    Result.ExpandSelf(AParms.ShaderParms[D3_SHADERPARM_BEAM_WIDTH] * HALF);
end;

end.
