{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the spaces of a view                           }
{                                                                              }
{  Port of the matrices of a viewEntity_t (R_SetEntityDefViewEntity,          }
{  tr_light.cpp: the model matrix of the definition, R_AxisToModelMatrix, and  }
{  myGlMultMatrix with the world space of the view) and of the world space of  }
{  R_SetViewMatrix (tr_main.cpp), of the Doom 3 GPL Source Code. Copyright (C) }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,   }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ViewSpaces;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.SpaceMap.Intf;

type
  /// <summary>
  ///   The spaces of a view: one for every view entity, in the order of the view (an entity is its own space even
  ///   when its matrices are those of another one: the backend loads the matrix whenever the space changes), and the
  ///   world space of the view, added after them the first time a surface asks for it. The weapon and model depth
  ///   hacks are not in the parameters of the entities (TD3RenderEntityParms): they stay off
  /// </summary>
  TD3BackendViewSpaces = class(TInterfacedObject, ID3BackendSpaceMap)
  strict private
    FSpaces: TList<TD3BackendSpace>;
    FIndexes: TDictionary<Integer, Integer>;
    FWorldModelView: TD3Matrix4;
    FWorldSpace: Integer;
  public
    /// <summary>
    ///   The spaces of the view entities (their model matrix from ADefs.GetRenderEntity: EArgumentNilException if
    ///   ADefs is nil, ED3BackendException for a handle that is not an entity), with AWorldModelView the
    ///   modelViewMatrix of the world space of the view (R_SetViewMatrix)
    /// </summary>
    constructor Create(const ADefs: ID3RenderDefs; const AViewEntities: TArray<TD3ViewDef>;
      const AWorldModelView: TD3Matrix4);
    destructor Destroy; override;
    /// <summary>The index of the space of the entity; D3_WORLD_SPACE the world space</summary>
    function SpaceOf(const AEntityHandle: Integer): Integer;
    /// <summary>The spaces, in the order of their indexes</summary>
    function Spaces: TArray<TD3BackendSpace>;
    /// <summary>The index of the world space, D3_NO_SPACE if no surface asked for it</summary>
    function WorldSpace: Integer;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.MatrixProduct,
  DelphiDoom.D3Backend.Types;

resourcestring
  SViewSpacesDefsNil = 'The spaces of a view need the definitions of the world';
  SViewSpacesNoEntity = 'The view entity %d is not an entity of the world';
  SViewSpacesNotInView = 'The entity %d is not in the view';

{ TD3BackendViewSpaces }

constructor TD3BackendViewSpaces.Create(const ADefs: ID3RenderDefs; const AViewEntities: TArray<TD3ViewDef>;
  const AWorldModelView: TD3Matrix4);
var
  LEntity: TD3ViewDef;
  LParms: TD3RenderEntityParms;
  LSpace: TD3BackendSpace;
begin
  inherited Create;
  if not Assigned(ADefs) then
    raise EArgumentNilException.Create(SViewSpacesDefsNil);
  FSpaces := TList<TD3BackendSpace>.Create;
  FIndexes := TDictionary<Integer, Integer>.Create;
  FWorldModelView := AWorldModelView;
  FWorldSpace := D3_NO_SPACE;
  for LEntity in AViewEntities do
  begin
    if not ADefs.GetRenderEntity(LEntity.Handle, LParms) then
      raise ED3BackendException.CreateFmt(SViewSpacesNoEntity, [LEntity.Handle]);
    LSpace := Default(TD3BackendSpace);
    LSpace.ModelMatrix := TD3Transform.AxisToModelMatrix(LParms.Axis, LParms.Origin);
    LSpace.ModelViewMatrix := TD3MatrixProduct.Multiply(LSpace.ModelMatrix, FWorldModelView);
    // the xray subviews draw only the entities of index 2 (slice 6)
    LSpace.HasEntityDef := True;
    LSpace.XrayIndex := LParms.XrayIndex;
    FIndexes.AddOrSetValue(LEntity.Handle, FSpaces.Count);
    FSpaces.Add(LSpace);
  end;
end;

destructor TD3BackendViewSpaces.Destroy;
begin
  FIndexes.Free;
  FSpaces.Free;
  inherited Destroy;
end;

function TD3BackendViewSpaces.SpaceOf(const AEntityHandle: Integer): Integer;
var
  LSpace: TD3BackendSpace;
begin
  if AEntityHandle = D3_WORLD_SPACE then
  begin
    if FWorldSpace = D3_NO_SPACE then
    begin
      // R_SetViewMatrix: "the model matrix is an identity" with [15] left 0 by the memset (kept), and the view matrix
      // as it is (not multiplied by the model matrix)
      LSpace := Default(TD3BackendSpace);
      LSpace.ModelMatrix[0] := 1;
      LSpace.ModelMatrix[5] := 1;
      LSpace.ModelMatrix[10] := 1;
      LSpace.ModelViewMatrix := FWorldModelView;
      FWorldSpace := FSpaces.Count;
      FSpaces.Add(LSpace);
    end;
    Exit(FWorldSpace);
  end;
  if not FIndexes.TryGetValue(AEntityHandle, Result) then
    raise ED3BackendException.CreateFmt(SViewSpacesNotInView, [AEntityHandle]);
end;

function TD3BackendViewSpaces.Spaces: TArray<TD3BackendSpace>;
begin
  Result := FSpaces.ToArray;
end;

function TD3BackendViewSpaces.WorldSpace: Integer;
begin
  Result := FWorldSpace;
end;

end.
