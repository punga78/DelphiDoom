{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the interactions of a world               }
{                                                                              }
{  Port of idInteraction::AllocAndLink, Unlink, UnlinkAndFree, MakeEmpty       }
{  (Interaction.cpp), of the interaction table of idRenderWorldLocal and of    }
{  the parts of R_FreeEntityDefDerivedData, R_FreeLightDefDerivedData and      }
{  R_ClearEntityDefDynamicModel (tr_lightrun.cpp) that free interactions, of   }
{  the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a      }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Interactions;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.LightDef,
  DelphiDoom.D3Render.Interaction;

type
  /// <summary>
  ///   The interactions of a world: the table by light and entity (interactionTable) and the two chains of every
  ///   definition (firstInteraction, lastInteraction). A new interaction goes at the <b>head</b> of the chain of
  ///   its entity and of its light; an empty one is moved to the <b>tail</b> of both, so that a walk can stop at
  ///   the first empty one. The table owns the interactions
  /// </summary>
  TD3InteractionTable = class
  strict private
    type
      TChain = record
        First: TD3Interaction;
        Last: TD3Interaction;
      end;
      TKey = record
        Light: TD3RenderLightLocal;
        Entity: TD3RenderEntityLocal;
      end;
  strict private
    FTable: TDictionary<TKey, TD3Interaction>;
    FEntityChains: TDictionary<TD3RenderEntityLocal, TChain>;
    FLightChains: TDictionary<TD3RenderLightLocal, TChain>;
    function EntityChain(const AEntity: TD3RenderEntityLocal): TChain;
    function LightChain(const ALight: TD3RenderLightLocal): TChain;
    procedure SetEntityChain(const AEntity: TD3RenderEntityLocal; const AChain: TChain);
    procedure SetLightChain(const ALight: TD3RenderLightLocal; const AChain: TChain);
    procedure Unlink(const AInteraction: TD3Interaction);
    class function MakeKey(const ALight: TD3RenderLightLocal; const AEntity: TD3RenderEntityLocal): TKey; static;
  public
    /// <summary>An empty table</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The number of interactions</summary>
    function Count: Integer;
    /// <summary>The interaction of the light and the entity, nil if none (interactionTable)</summary>
    function Find(const ALight: TD3RenderLightLocal; const AEntity: TD3RenderEntityLocal): TD3Interaction;
    /// <summary>The first interaction of the entity (firstInteraction), nil if none</summary>
    function FirstOfEntity(const AEntity: TD3RenderEntityLocal): TD3Interaction;
    /// <summary>The first interaction of the light, nil if none</summary>
    function FirstOfLight(const ALight: TD3RenderLightLocal): TD3Interaction;
    /// <summary>AllocAndLink: a new untested interaction at the head of both chains</summary>
    function AllocAndLink(const AEntity: TD3RenderEntityLocal; const ALight: TD3RenderLightLocal): TD3Interaction;
    /// <summary>MakeEmpty: no surface, moved to the tail of both chains</summary>
    procedure MakeEmpty(const AInteraction: TD3Interaction);
    /// <summary>UnlinkAndFree: out of the table and the chains, then freed</summary>
    procedure UnlinkAndFree(const AInteraction: TD3Interaction);
    /// <summary>Frees every interaction of the entity (the part of R_FreeEntityDefDerivedData)</summary>
    procedure FreeEntityInteractions(const AEntity: TD3RenderEntityLocal);
    /// <summary>Frees every interaction of the light (the part of R_FreeLightDefDerivedData)</summary>
    procedure FreeLightInteractions(const ALight: TD3RenderLightLocal);
    /// <summary>
    ///   Frees the surfaces of the interactions of the entity up to the first empty one (R_ClearEntityDefDynamicModel)
    /// </summary>
    procedure ClearEntitySurfaces(const AEntity: TD3RenderEntityLocal);
    /// <summary>Frees every interaction</summary>
    procedure Clear;
  end;

implementation

{ TD3InteractionTable }

constructor TD3InteractionTable.Create;
begin
  inherited Create;
  FTable := TDictionary<TKey, TD3Interaction>.Create;
  FEntityChains := TDictionary<TD3RenderEntityLocal, TChain>.Create;
  FLightChains := TDictionary<TD3RenderLightLocal, TChain>.Create;
end;

destructor TD3InteractionTable.Destroy;
begin
  Clear;
  FLightChains.Free;
  FEntityChains.Free;
  FTable.Free;
  inherited Destroy;
end;

class function TD3InteractionTable.MakeKey(const ALight: TD3RenderLightLocal;
  const AEntity: TD3RenderEntityLocal): TKey;
begin
  Result.Light := ALight;
  Result.Entity := AEntity;
end;

function TD3InteractionTable.EntityChain(const AEntity: TD3RenderEntityLocal): TChain;
begin
  if not FEntityChains.TryGetValue(AEntity, Result) then
    Result := Default(TChain);
end;

function TD3InteractionTable.LightChain(const ALight: TD3RenderLightLocal): TChain;
begin
  if not FLightChains.TryGetValue(ALight, Result) then
    Result := Default(TChain);
end;

procedure TD3InteractionTable.SetEntityChain(const AEntity: TD3RenderEntityLocal; const AChain: TChain);
begin
  if Assigned(AChain.First) then
    FEntityChains.AddOrSetValue(AEntity, AChain)
  else
    FEntityChains.Remove(AEntity);
end;

procedure TD3InteractionTable.SetLightChain(const ALight: TD3RenderLightLocal; const AChain: TChain);
begin
  if Assigned(AChain.First) then
    FLightChains.AddOrSetValue(ALight, AChain)
  else
    FLightChains.Remove(ALight);
end;

function TD3InteractionTable.Count: Integer;
begin
  Result := FTable.Count;
end;

function TD3InteractionTable.Find(const ALight: TD3RenderLightLocal;
  const AEntity: TD3RenderEntityLocal): TD3Interaction;
begin
  if not FTable.TryGetValue(MakeKey(ALight, AEntity), Result) then
    Result := nil;
end;

function TD3InteractionTable.FirstOfEntity(const AEntity: TD3RenderEntityLocal): TD3Interaction;
begin
  Result := EntityChain(AEntity).First;
end;

function TD3InteractionTable.FirstOfLight(const ALight: TD3RenderLightLocal): TD3Interaction;
begin
  Result := LightChain(ALight).First;
end;

function TD3InteractionTable.AllocAndLink(const AEntity: TD3RenderEntityLocal;
  const ALight: TD3RenderLightLocal): TD3Interaction;
var
  LChain: TChain;
begin
  Result := TD3Interaction.Create(AEntity, ALight);

  // link at the start of the light's list
  LChain := LightChain(ALight);
  Result.LightNext := LChain.First;
  Result.LightPrev := nil;
  LChain.First := Result;
  if Assigned(Result.LightNext) then
    Result.LightNext.LightPrev := Result
  else
    LChain.Last := Result;
  SetLightChain(ALight, LChain);

  // link at the start of the entity's list
  LChain := EntityChain(AEntity);
  Result.EntityNext := LChain.First;
  Result.EntityPrev := nil;
  LChain.First := Result;
  if Assigned(Result.EntityNext) then
    Result.EntityNext.EntityPrev := Result
  else
    LChain.Last := Result;
  SetEntityChain(AEntity, LChain);

  FTable.Add(MakeKey(ALight, AEntity), Result);
end;

procedure TD3InteractionTable.Unlink(const AInteraction: TD3Interaction);
var
  LChain: TChain;
begin
  // unlink from the entity's list
  LChain := EntityChain(AInteraction.Entity);
  if Assigned(AInteraction.EntityPrev) then
    AInteraction.EntityPrev.EntityNext := AInteraction.EntityNext
  else
    LChain.First := AInteraction.EntityNext;
  if Assigned(AInteraction.EntityNext) then
    AInteraction.EntityNext.EntityPrev := AInteraction.EntityPrev
  else
    LChain.Last := AInteraction.EntityPrev;
  AInteraction.EntityNext := nil;
  AInteraction.EntityPrev := nil;
  SetEntityChain(AInteraction.Entity, LChain);

  // unlink from the light's list
  LChain := LightChain(AInteraction.Light);
  if Assigned(AInteraction.LightPrev) then
    AInteraction.LightPrev.LightNext := AInteraction.LightNext
  else
    LChain.First := AInteraction.LightNext;
  if Assigned(AInteraction.LightNext) then
    AInteraction.LightNext.LightPrev := AInteraction.LightPrev
  else
    LChain.Last := AInteraction.LightPrev;
  AInteraction.LightNext := nil;
  AInteraction.LightPrev := nil;
  SetLightChain(AInteraction.Light, LChain);
end;

procedure TD3InteractionTable.MakeEmpty(const AInteraction: TD3Interaction);
var
  LChain: TChain;
begin
  // an empty interaction has no surfaces
  AInteraction.NumSurfaces := 0;
  Unlink(AInteraction);

  // relink at the end of the entity's list
  LChain := EntityChain(AInteraction.Entity);
  AInteraction.EntityNext := nil;
  AInteraction.EntityPrev := LChain.Last;
  LChain.Last := AInteraction;
  if Assigned(AInteraction.EntityPrev) then
    AInteraction.EntityPrev.EntityNext := AInteraction
  else
    LChain.First := AInteraction;
  SetEntityChain(AInteraction.Entity, LChain);

  // relink at the end of the light's list
  LChain := LightChain(AInteraction.Light);
  AInteraction.LightNext := nil;
  AInteraction.LightPrev := LChain.Last;
  LChain.Last := AInteraction;
  if Assigned(AInteraction.LightPrev) then
    AInteraction.LightPrev.LightNext := AInteraction
  else
    LChain.First := AInteraction;
  SetLightChain(AInteraction.Light, LChain);
end;

procedure TD3InteractionTable.UnlinkAndFree(const AInteraction: TD3Interaction);
begin
  FTable.Remove(MakeKey(AInteraction.Light, AInteraction.Entity));
  Unlink(AInteraction);
  AInteraction.Free;
end;

procedure TD3InteractionTable.FreeEntityInteractions(const AEntity: TD3RenderEntityLocal);
var
  LInteraction: TD3Interaction;
begin
  LInteraction := FirstOfEntity(AEntity);
  while Assigned(LInteraction) do
  begin
    UnlinkAndFree(LInteraction);
    LInteraction := FirstOfEntity(AEntity);
  end;
end;

procedure TD3InteractionTable.FreeLightInteractions(const ALight: TD3RenderLightLocal);
var
  LInteraction: TD3Interaction;
begin
  LInteraction := FirstOfLight(ALight);
  while Assigned(LInteraction) do
  begin
    UnlinkAndFree(LInteraction);
    LInteraction := FirstOfLight(ALight);
  end;
end;

procedure TD3InteractionTable.ClearEntitySurfaces(const AEntity: TD3RenderEntityLocal);
var
  LInteraction: TD3Interaction;
begin
  LInteraction := FirstOfEntity(AEntity);
  while Assigned(LInteraction) and not LInteraction.IsEmpty do
  begin
    LInteraction.FreeSurfaces;
    LInteraction := LInteraction.EntityNext;
  end;
end;

procedure TD3InteractionTable.Clear;
var
  LInteractions: TArray<TD3Interaction>;
  LInteraction: TD3Interaction;
begin
  LInteractions := FTable.Values.ToArray;
  FTable.Clear;
  FEntityChains.Clear;
  FLightChains.Clear;
  for LInteraction in LInteractions do
    LInteraction.Free;
end;

end.
