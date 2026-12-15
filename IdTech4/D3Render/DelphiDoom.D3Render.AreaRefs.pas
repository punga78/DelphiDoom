{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the references of the areas              }
{                                                                              }
{  Port of the entityRefs and lightRefs of portalArea_t (RenderWorld_local.h), }
{  idRenderWorldLocal::AddEntityRefToArea, AddLightRefToArea                   }
{  (RenderWorld.cpp) and the unlinking of R_FreeEntityDefDerivedData and      }
{  R_FreeLightDefDerivedData (tr_lightrun.cpp) of the Doom 3 GPL Source Code.  }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This      }
{  unit is derived from the Doom 3 GPL source code and is therefore available  }
{  under the GNU General Public License, version 3 or (at your option) any     }
{  later version, with the additional terms of the Doom 3 Source Code License  }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.AreaRefs;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   The entities and lights of each area. As in the original an entity goes at the <b>end</b> of the list of
  ///   the area and a light at the <b>head</b>: the view meets them in that order. The definitions are not owned;
  ///   every reference is also in the list of areas of its definition.
  /// </summary>
  TD3AreaReferences = class
  strict private
    FEntities: TArray<TList<TD3RenderEntityLocal>>;
    FLights: TArray<TList<TD3RenderLightLocal>>;
  public
    /// <summary>Empty lists for the areas (SetupAreaRefs)</summary>
    constructor Create(const ANumAreas: Integer);
    destructor Destroy; override;
    /// <summary>The number of areas</summary>
    function NumAreas: Integer;
    /// <summary>AddEntityRefToArea: the entity at the end of the area, the area in the list of the entity</summary>
    procedure AddEntityRef(const ADef: TD3RenderEntityLocal; const AAreaNum: Integer);
    /// <summary>AddLightRefToArea: the light at the head of the area, the area in the list of the light</summary>
    procedure AddLightRef(const ALight: TD3RenderLightLocal; const AAreaNum: Integer);
    /// <summary>Takes the entity out of all its areas and empties its list of areas</summary>
    procedure RemoveEntityRefs(const ADef: TD3RenderEntityLocal);
    /// <summary>Takes the light out of all its areas and empties its list of areas</summary>
    procedure RemoveLightRefs(const ALight: TD3RenderLightLocal);
    /// <summary>The entities of an area (the list is this object's: do not change it)</summary>
    function EntitiesOf(const AAreaNum: Integer): TList<TD3RenderEntityLocal>;
    /// <summary>The lights of an area (the list is this object's: do not change it)</summary>
    function LightsOf(const AAreaNum: Integer): TList<TD3RenderLightLocal>;
  end;

implementation

{ TD3AreaReferences }

constructor TD3AreaReferences.Create(const ANumAreas: Integer);
var
  LIndex: Integer;
begin
  inherited Create;
  SetLength(FEntities, ANumAreas);
  SetLength(FLights, ANumAreas);
  for LIndex := 0 to ANumAreas - 1 do
  begin
    FEntities[LIndex] := TList<TD3RenderEntityLocal>.Create;
    FLights[LIndex] := TList<TD3RenderLightLocal>.Create;
  end;
end;

destructor TD3AreaReferences.Destroy;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FEntities) do
  begin
    FLights[LIndex].Free;
    FEntities[LIndex].Free;
  end;
  inherited Destroy;
end;

function TD3AreaReferences.NumAreas: Integer;
begin
  Result := Length(FEntities);
end;

procedure TD3AreaReferences.AddEntityRef(const ADef: TD3RenderEntityLocal; const AAreaNum: Integer);
begin
  // link to end of area list
  FEntities[AAreaNum].Add(ADef);
  ADef.Areas.Add(AAreaNum);
end;

procedure TD3AreaReferences.AddLightRef(const ALight: TD3RenderLightLocal; const AAreaNum: Integer);
begin
  // doubly linked list at the head, so we can free them easily later
  FLights[AAreaNum].Insert(0, ALight);
  ALight.Areas.Add(AAreaNum);
end;

procedure TD3AreaReferences.RemoveEntityRefs(const ADef: TD3RenderEntityLocal);
var
  LArea: Integer;
begin
  for LArea in ADef.Areas do
    FEntities[LArea].Remove(ADef);
  ADef.Areas.Clear;
end;

procedure TD3AreaReferences.RemoveLightRefs(const ALight: TD3RenderLightLocal);
var
  LArea: Integer;
begin
  for LArea in ALight.Areas do
    FLights[LArea].Remove(ALight);
  ALight.Areas.Clear;
end;

function TD3AreaReferences.EntitiesOf(const AAreaNum: Integer): TList<TD3RenderEntityLocal>;
begin
  Result := FEntities[AAreaNum];
end;

function TD3AreaReferences.LightsOf(const AAreaNum: Integer): TList<TD3RenderLightLocal>;
begin
  Result := FLights[AAreaNum];
end;

end.
