{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the hits of the projectiles of the player }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.h, Player.cpp (the members        }
{  lastHitTime, lastHitToggle and numProjectileHits of idPlayer,               }
{  AddProjectileHits, SetLastHitTime in single player, and their part of Save  }
{  and Restore).                                                               }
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
unit DelphiDoom.D3Game.PlayerHits;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   What idPlayer keeps of the hits of its projectiles: the number of hits on actors (the <c>projectilepct</c> of
  ///   the hud), the time of the last hit and the toggle that changes at every new time. The named event
  ///   <c>hitTime</c> of the cursor is the procedure of the constructor. The sound <c>snd_hit_feedback</c> and the
  ///   aim of the hud are of the multiplayer and are not ported
  /// </summary>
  TD3PlayerHits = class
  strict private
    FLastHitTime: Integer;
    FLastHitToggle: Boolean;
    FProjectileHits: Integer;
    FHitTime: TProc;
  public
    /// <summary>The hits of a player; AHitTime (may be nil) sends <c>hitTime</c> to the cursor</summary>
    constructor Create(const AHitTime: TProc);
    /// <summary>idPlayer::AddProjectileHits</summary>
    procedure AddProjectileHits(const ACount: Integer);
    /// <summary>
    ///   idPlayer::SetLastHitTime: a time that is not 0 and not the last one changes the toggle; 0 (the level start)
    ///   only clears the time; any other time sends <c>hitTime</c> to the cursor
    /// </summary>
    procedure SetLastHitTime(const ATime: Integer);
    /// <summary>lastHitTime</summary>
    property LastHitTime: Integer read FLastHitTime;
    /// <summary>lastHitToggle</summary>
    property LastHitToggle: Boolean read FLastHitToggle;
    /// <summary>numProjectileHits</summary>
    property ProjectileHits: Integer read FProjectileHits;
    /// <summary>lastHitTime, lastHitToggle and numProjectileHits of idPlayer::Save</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

constructor TD3PlayerHits.Create(const AHitTime: TProc);
begin
  inherited Create;
  FHitTime := AHitTime;
end;

procedure TD3PlayerHits.AddProjectileHits(const ACount: Integer);
begin
  Inc(FProjectileHits, ACount);
end;

procedure TD3PlayerHits.SetLastHitTime(const ATime: Integer);
begin
  if (ATime <> 0) and (FLastHitTime <> ATime) then
    FLastHitToggle := not FLastHitToggle;
  FLastHitTime := ATime;
  // level start and inits
  if ATime = 0 then
    Exit;
  if Assigned(FHitTime) then
    FHitTime();
end;

procedure TD3PlayerHits.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteInt(FLastHitTime);
  ASave.WriteBool(FLastHitToggle);
  ASave.WriteInt(FProjectileHits);
end;

procedure TD3PlayerHits.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FLastHitTime := ARestore.ReadInt;
  FLastHitToggle := ARestore.ReadBool;
  FProjectileHits := ARestore.ReadInt;
end;

end.
