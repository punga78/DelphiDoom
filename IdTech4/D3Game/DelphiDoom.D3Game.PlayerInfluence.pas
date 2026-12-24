{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the influences on the player              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.h, Player.cpp (influenceActive,   }
{  influenceFov, influenceMaterial, influenceEntity, influenceRadius,          }
{  influenceSkin, the state part of SetInfluenceLevel, SetInfluenceView and    }
{  SetInfluenceFov, GetInfluence*, and their Save and Restore). The materials  }
{  and the skins are kept by name (no render system draws them).              }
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
unit DelphiDoom.D3Game.PlayerInfluence;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveGame.Intf;

const
  /// <summary>INFLUENCE_NONE: no influence</summary>
  D3_INFLUENCE_NONE = 0;
  /// <summary>INFLUENCE_LEVEL1: no gun or hud</summary>
  D3_INFLUENCE_LEVEL1 = 1;
  /// <summary>INFLUENCE_LEVEL2: no gun, hud, movement</summary>
  D3_INFLUENCE_LEVEL2 = 2;
  /// <summary>INFLUENCE_LEVEL3: slow player movement</summary>
  D3_INFLUENCE_LEVEL3 = 3;

type
  /// <summary>
  ///   What a phantasm does to the player (idTarget_SetInfluence, the teleport of idPlayerStart): the level
  ///   (<c>influenceActive</c>), the material and skin of the view, the entity whose distance fades the material
  ///   within the radius, and the field of view it imposes (0: none)
  /// </summary>
  TD3PlayerInfluence = class
  strict private
    FGame: ID3EntityGame;
    FLevel: Integer;
    FFov: Single;
    FMaterial: AnsiString;
    FSkin: AnsiString;
    FRadius: Single;
    FEntity: TD3EntityPtr;
  public
    /// <summary>No influence; the entity is referenced in <c>AGame</c> (nil: it is never kept)</summary>
    constructor Create(const AGame: ID3EntityGame);
    /// <summary>
    ///   The state of idPlayer::SetInfluenceView: the material and the skin (empty: none), the radius, and the entity
    ///   only for a radius above 0
    /// </summary>
    procedure SetView(const AMaterial, ASkin: AnsiString; const ARadius: Single; const AEntity: TD3Entity);
    /// <summary>The entity of the view (influenceEntity); nil if none or gone</summary>
    function Entity: TD3Entity;
    /// <summary>idPlayer::Save: influenceActive, influenceFov, the material, the entity, the radius, the skin</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>influenceActive (D3_INFLUENCE_*); the player changes it with SetInfluenceLevel</summary>
    property Level: Integer read FLevel write FLevel;
    /// <summary>influenceFov (idPlayer::SetInfluenceFov; 0: none)</summary>
    property Fov: Single read FFov write FFov;
    /// <summary>The name of influenceMaterial, empty for none</summary>
    property Material: AnsiString read FMaterial;
    /// <summary>The name of influenceSkin, empty for none</summary>
    property Skin: AnsiString read FSkin;
    /// <summary>influenceRadius</summary>
    property Radius: Single read FRadius;
  end;

implementation

uses
  System.SysUtils;

const
  SSaveLevel = 'idPlayer::Restore: invalid influence level (%d)';

constructor TD3PlayerInfluence.Create(const AGame: ID3EntityGame);
begin
  inherited Create;
  FGame := AGame;
end;

procedure TD3PlayerInfluence.SetView(const AMaterial, ASkin: AnsiString; const ARadius: Single;
  const AEntity: TD3Entity);
begin
  FMaterial := AMaterial;
  FSkin := ASkin;
  FEntity := TD3EntityPtr.FromValue(0);
  FRadius := ARadius;
  if (ARadius > 0.0) and Assigned(FGame) then
    FEntity := TD3EntityPtr.Make(FGame, AEntity);
end;

function TD3PlayerInfluence.Entity: TD3Entity;
begin
  Result := nil;
  if Assigned(FGame) then
    Result := FEntity.GetEntity(FGame);
end;

procedure TD3PlayerInfluence.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteInt(FLevel);
  ASave.WriteFloat(FFov);
  ASave.WriteMaterial(FMaterial);
  ASave.WriteInt(FEntity.Value);
  ASave.WriteFloat(FRadius);
  ASave.WriteString(FSkin);
end;

procedure TD3PlayerInfluence.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FLevel := ARestore.ReadInt;
  // the level picks the rules of movement, view and hud: a damaged save is refused, not played with another one
  if (FLevel < D3_INFLUENCE_NONE) or (FLevel > D3_INFLUENCE_LEVEL3) then
    ARestore.Error(AnsiString(Format(SSaveLevel, [FLevel])));
  FFov := ARestore.ReadFloat;
  FMaterial := ARestore.ReadMaterial;
  FEntity := TD3EntityPtr.FromValue(ARestore.ReadInt);
  FRadius := ARestore.ReadFloat;
  FSkin := ARestore.ReadString;
end;

end.
