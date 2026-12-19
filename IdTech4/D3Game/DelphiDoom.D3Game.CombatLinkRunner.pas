{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the frame that links the combat models    }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (idActor::SetCombatModel,      }
{  LinkCombat, UnlinkCombat) and game\AFEntity.cpp (the same of                }
{  idAFAttachment), called after the presentation of the frame.                }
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
unit DelphiDoom.D3Game.CombatLinkRunner;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityRenderModels.Intf;

type
  /// <summary>
  ///   Runs a frame of the game (with its presentation) and then links the combat model of every actor that is not
  ///   hidden and does not use its box for the damage (<c>use_combat_bbox</c>), and of its head, at the entity
  ///   definition the presentation made: the projectiles of the next frame hit their triangles.
  ///   <para>Difference: idAI::Think links the combat model right after its own Present, in the frame; here the
  ///   presentation is after the frame, so the link is too (what an actor does in a frame is hit from the next one, the
  ///   joints and the bounds are those just presented). An entity with no definition (hidden, gone, not presented)
  ///   has its combat model unlinked.</para>
  /// </summary>
  TD3CombatLinkRunner = class(TInterfacedObject, ID3GameRunner)
  strict private
    FRunner: ID3GameRunner;
    FGame: ID3EntityGame;
    FModels: ID3EntityRenderModels;
    FRenderWorld: ID3RenderWorld;
    procedure LinkCombat(const AEntity, AOwner: TD3Entity);
    procedure UnlinkCombat(const AEntity: TD3Entity);
  public
    /// <summary>Over the runner of the game, the game, the entity definitions of the presentation and its world</summary>
    constructor Create(const ARunner: ID3GameRunner; const AGame: ID3EntityGame; const AModels: ID3EntityRenderModels;
      const ARenderWorld: ID3RenderWorld);
    /// <summary>The frame of the inner runner, then the links of the combat models</summary>
    procedure RunFrame(const ATicNumber: Integer);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AnimatedEntity,
  DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.AFAttachment, DelphiDoom.D3Game.CombatModel;

constructor TD3CombatLinkRunner.Create(const ARunner: ID3GameRunner; const AGame: ID3EntityGame;
  const AModels: ID3EntityRenderModels; const ARenderWorld: ID3RenderWorld);
begin
  inherited Create;
  if not Assigned(ARunner) then
    raise EArgumentNilException.Create('ARunner');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  if not Assigned(AModels) then
    raise EArgumentNilException.Create('AModels');
  if not Assigned(ARenderWorld) then
    raise EArgumentNilException.Create('ARenderWorld');
  FRunner := ARunner;
  FGame := AGame;
  FModels := AModels;
  FRenderWorld := ARenderWorld;
end;

procedure TD3CombatLinkRunner.UnlinkCombat(const AEntity: TD3Entity);
var
  LCombat: TD3CombatModel;
begin
  LCombat := TD3AnimatedEntity(AEntity).CombatModel;
  if Assigned(LCombat) then
    LCombat.Unlink;
end;

procedure TD3CombatLinkRunner.LinkCombat(const AEntity, AOwner: TD3Entity);
var
  LCombat: TD3CombatModel;
  LModel: TD3EntityRenderModel;
  LParms: TD3RenderEntityParms;
begin
  LCombat := TD3AnimatedEntity(AEntity).CombatModel;
  if not Assigned(LCombat) then
    Exit;
  if AEntity.IsHidden or not FModels.FindEntityModel(AEntity.EntityNumber, LModel) or
    not FRenderWorld.Defs.GetRenderEntity(LModel.Handle, LParms) then
  begin
    LCombat.Unlink;
    Exit;
  end;
  LCombat.Link(FGame.GetClip, AEntity, AOwner, LModel.Handle, LModel.Origin, LModel.Axis, LParms.Bounds);
end;

procedure TD3CombatLinkRunner.RunFrame(const ATicNumber: Integer);
var
  LNumber: Integer;
  LEntity: TD3Entity;
  LActor: TD3Actor;
  LHead: TD3AFAttachment;
begin
  FRunner.RunFrame(ATicNumber);
  if not Assigned(FGame.GetClip) then
    Exit;
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FGame.GetEntityByNumber(LNumber);
    if not (LEntity is TD3Actor) then
      Continue;
    LActor := TD3Actor(LEntity);
    LHead := LActor.GetHead;
    // idActor::LinkCombat: nothing for a hidden actor or one that uses its box
    if LActor.IsHidden or LActor.UseCombatBounds then
    begin
      UnlinkCombat(LActor);
      if Assigned(LHead) then
        UnlinkCombat(LHead);
      Continue;
    end;
    LinkCombat(LActor, nil);
    // idAFAttachment::SetCombatModel: the owner of the combat model of the head is the body
    if Assigned(LHead) then
      LinkCombat(LHead, LActor);
  end;
end;

end.
