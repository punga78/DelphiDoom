{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - an entity definition                     }
{                                                                              }
{  Port of the part of idRenderEntityLocal (tr_local.h) that the render world  }
{  keeps without models: the parameters, the model matrix, the reference      }
{  bounds and the areas it is in, of the Doom 3 GPL Source Code. Copyright     }
{  (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit is        }
{  derived from the Doom 3 GPL source code and is therefore available under    }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.EntityDef;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.RenderModelDecal, DelphiDoom.D3Render.RenderModelOverlay;

type
  /// <summary>
  ///   An entity in the render world (idRenderEntityLocal): its handle, a copy of the parameters, the model matrix,
  ///   the bounds the references were made from and the areas it has a reference in, in the order they were added
  ///   (the original chains them at the head: <c>entityRefs</c> is this list backwards)
  /// </summary>
  TD3RenderEntityLocal = class
  strict private
    FIndex: Integer;
    FParms: TD3RenderEntityParms;
    FModelMatrix: TD3Matrix4;
    FReferenceBounds: TGeoBounds;
    FNeedsPortalSky: Boolean;
    FIsWorldArea: Boolean;
    FAreas: TList<Integer>;
    FViewCount: Integer;
    FVisibleCount: Integer;
    FDynamicModel: ID3RenderModel;
    FDynamicModelFrameCount: Integer;
    FDecals: TD3RenderModelDecal;
    FOverlay: TD3RenderModelOverlay;
  public
    /// <summary>A definition with this handle</summary>
    constructor Create(const AIndex: Integer);
    destructor Destroy; override;
    /// <summary>The handle (index in the list of the world)</summary>
    property Index: Integer read FIndex;
    /// <summary>The parameters (a copy)</summary>
    property Parms: TD3RenderEntityParms read FParms write FParms;
    /// <summary>The model matrix from the axis and origin of the parameters</summary>
    property ModelMatrix: TD3Matrix4 read FModelMatrix write FModelMatrix;
    /// <summary>The bounds the references were made from (cleared: no reference)</summary>
    property ReferenceBounds: TGeoBounds read FReferenceBounds write FReferenceBounds;
    /// <summary>The model of an area uses the portal sky (AddWorldModelEntities)</summary>
    property NeedsPortalSky: Boolean read FNeedsPortalSky write FNeedsPortalSky;
    /// <summary>The model of an area of the map, put in its area at load time</summary>
    property IsWorldArea: Boolean read FIsWorldArea write FIsWorldArea;
    /// <summary>The areas of the references (owned by the definition; the world keeps it in step with the areas)</summary>
    property Areas: TList<Integer> read FAreas;
    /// <summary>The view count of the last view that has it (viewCount; the frontend sets it)</summary>
    property ViewCount: Integer read FViewCount write FViewCount;
    /// <summary>The view count of the last view that drew one of its surfaces (visibleCount)</summary>
    property VisibleCount: Integer read FVisibleCount write FVisibleCount;
    /// <summary>The model made for this entity (dynamicModel), nil if none or not made yet</summary>
    property DynamicModel: ID3RenderModel read FDynamicModel write FDynamicModel;
    /// <summary>The frame the dynamic model was made in (dynamicModelFrameCount)</summary>
    property DynamicModelFrameCount: Integer read FDynamicModelFrameCount write FDynamicModelFrameCount;
    /// <summary>The head of the chain of decal blocks (decals), nil without; owned (seventh slice)</summary>
    property Decals: TD3RenderModelDecal read FDecals write FDecals;
    /// <summary>The overlays of the entity (overlay), nil without; owned (seventh slice)</summary>
    property Overlay: TD3RenderModelOverlay read FOverlay write FOverlay;
    /// <summary>R_FreeEntityDefDecals and R_FreeEntityDefOverlay</summary>
    procedure FreeDecalsAndOverlay;
  end;

implementation

uses
  System.SysUtils;

{ TD3RenderEntityLocal }

constructor TD3RenderEntityLocal.Create(const AIndex: Integer);
begin
  inherited Create;
  FIndex := AIndex;
  FReferenceBounds.Clear;
  FAreas := TList<Integer>.Create;
end;

destructor TD3RenderEntityLocal.Destroy;
begin
  FreeDecalsAndOverlay;
  FAreas.Free;
  inherited Destroy;
end;

procedure TD3RenderEntityLocal.FreeDecalsAndOverlay;
begin
  TD3RenderModelDecal.FreeChain(FDecals);
  FreeAndNil(FOverlay);
end;

end.
