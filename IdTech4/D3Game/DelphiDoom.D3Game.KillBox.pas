{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idGameLocal::KillBox                      }
{                                                                              }
{  Port of Doom 3 (id Software): game\Game_local.cpp (idGameLocal::KillBox).   }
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
unit DelphiDoom.D3Game.KillBox;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   idGameLocal::KillBox: what touches the absolute bounds of an entity that has a clip model, with the contents
  ///   of its clip mask, and can take damage is telefragged (unless the teleport is caught) and named in a warning
  /// </summary>
  TD3KillBox = class
  public
    /// <summary>
    ///   Kills anything at the position of <c>AEntity</c>. <c>AClipMask</c> is the clip mask of its physics
    ///   (<c>phys->GetClipMask()</c>). With <c>ACatchTeleport</c> nothing is damaged: the original then only warns
    ///   in single player. The result is the number of entities named in the warnings. Nothing without a clip.
    /// </summary>
    /// <remarks>
    ///   The branch of a player hit while it is in a teleport (<c>TeleportDeath</c>) is not ported: in single
    ///   player the only player is the one that is placed, which is skipped.
    /// </remarks>
    class function Run(const AGame: ID3EntityGame; const AEntity: TD3Entity; const AClipMask: Integer;
      const ACatchTeleport: Boolean): Integer; static;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Vec3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert,
  DelphiDoom.D3Game.Physics.Intf;

const
  // MAX_GENTITIES of Game_local.h
  D3_MAX_GENTITIES = 4096;
  // INVALID_JOINT of Model.h
  D3_INVALID_JOINT = -1;
  SDamageTelefrag: AnsiString = 'damage_telefrag';
  STelefragged = '''%s'' telefragged ''%s''';

class function TD3KillBox.Run(const AGame: ID3EntityGame; const AEntity: TD3Entity; const AClipMask: Integer;
  const ACatchTeleport: Boolean): Integer;
var
  LPhysics: ID3Physics;
  LClip: TD3Clip;
  LModels: TList<TD3ClipModel>;
  LModel: TD3ClipModel;
  LHit: TD3Entity;
  LBounds: TGeoBounds;
  LIndex: Integer;
begin
  Result := 0;
  if not Assigned(AGame) then
    Exit;
  LClip := AGame.GetClip;
  LPhysics := AEntity.GetPhysics;
  if (not Assigned(LClip)) or (LPhysics.GetNumClipModels = 0) then
    Exit;
  LBounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(LPhysics.GetAbsBoundsMin),
    TD3ClipConvert.ToGeo(LPhysics.GetAbsBoundsMax));
  LModels := TList<TD3ClipModel>.Create;
  try
    LClip.ClipModelsTouchingBounds(LBounds, AClipMask, LModels, D3_MAX_GENTITIES);
    for LIndex := 0 to LModels.Count - 1 do
    begin
      LModel := LModels[LIndex];
      // don't check render entities
      if LModel.IsRenderModel then
        Continue;
      LHit := TD3Entity(LModel.Entity);
      if (LHit = AEntity) or (not Assigned(LHit)) or (not LHit.TakeDamage) then
        Continue;
      if LPhysics.ClipContents(LModel) = 0 then
        Continue;
      // nail it
      if not ACatchTeleport then
        LHit.Damage(AEntity, AEntity, TIdVec3.Create(0, 0, 0), SDamageTelefrag, 1.0, D3_INVALID_JOINT);
      if not AGame.IsMultiplayer then
      begin
        // let the mapper know about it
        AGame.Warning(AnsiString(Format(STelefragged, [string(AEntity.GetName), string(LHit.GetName)])));
        Inc(Result);
      end;
    end;
  finally
    LModels.Free;
  end;
end;

end.
