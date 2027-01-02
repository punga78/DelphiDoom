{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the air of the player                     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (the counts of                }
{  idPlayer::UpdateAir, the air of idPlayer::Give, airless, airTics and        }
{  lastAirDamage of Init, Save and Restore).                                   }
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
unit DelphiDoom.D3Game.PlayerAir;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.AirCVar.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>What a frame changes of the place the player is in</summary>
  TD3PlayerAirChange = (acNone, acDecompress, acRecompress);

  /// <summary>
  ///   The air the player has: a tic less for every frame outside, two more for every frame inside, and when it is over
  ///   a damage every few seconds. Where the player is, the sounds, the hud and the damage are of the player
  /// </summary>
  TD3PlayerAir = class
  strict private
    FCVar: ID3AirCVar;
    FAirless: Boolean;
    FTics: Integer;
    FLastDamage: Integer;
    FOutOfAir: Boolean;
    function MaxTics: Integer;
  public
    /// <summary>The cvar may be nil: 1800, the default of pm_air</summary>
    constructor Create(const ACVar: ID3AirCVar);
    /// <summary>idPlayer::Init: all the air, inside</summary>
    procedure Reset;
    /// <summary>
    ///   A frame of idPlayer::UpdateAir in a place without air (or with it); says if the player has just gone out or in
    /// </summary>
    function Update(const AAirless: Boolean): TD3PlayerAirChange;
    /// <summary>
    ///   Out of air, at the time given, more than <c>ADelay</c> milliseconds after the last damage of the air: true
    ///   once, and this is the last damage
    /// </summary>
    function TakeDamage(const ATime, ADelay: Integer): Boolean;
    /// <summary>idPlayer::Give( "air" ): a percentage; false for a player who has all of it</summary>
    function Give(const APercent: Integer): Boolean;
    /// <summary>The state <c>player_air</c> of the hud: 0 to 100</summary>
    function Percent: Integer;
    /// <summary>airless, airTics, lastAirDamage of idPlayer::Save</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>The player is where there is no air</summary>
    property Airless: Boolean read FAirless;
    /// <summary>The frames of air left</summary>
    property Tics: Integer read FTics;
    /// <summary>The last frame wanted a tic that was not there</summary>
    property OutOfAir: Boolean read FOutOfAir;
  end;

implementation

const
  // the default of pm_air (SysCvar.cpp)
  DEFAULT_AIR_TICS = 1800;
  // regain twice as fast as lose
  REGAIN_TICS = 2;

constructor TD3PlayerAir.Create(const ACVar: ID3AirCVar);
begin
  inherited Create;
  FCVar := ACVar;
  Reset;
end;

function TD3PlayerAir.MaxTics: Integer;
begin
  if Assigned(FCVar) then
    Result := FCVar.GetAirTics
  else
    Result := DEFAULT_AIR_TICS;
end;

procedure TD3PlayerAir.Reset;
begin
  FAirless := False;
  FTics := MaxTics;
  FOutOfAir := False;
end;

function TD3PlayerAir.Update(const AAirless: Boolean): TD3PlayerAirChange;
begin
  Result := acNone;
  if AAirless and not FAirless then
    Result := acDecompress
  else if FAirless and not AAirless then
    Result := acRecompress;
  FAirless := AAirless;
  FOutOfAir := False;
  if AAirless then
  begin
    Dec(FTics);
    FOutOfAir := FTics < 0;
    if FOutOfAir then
      FTics := 0;
    Exit;
  end;
  Inc(FTics, REGAIN_TICS);
  if FTics > MaxTics then
    FTics := MaxTics;
end;

function TD3PlayerAir.TakeDamage(const ATime, ADelay: Integer): Boolean;
begin
  Result := FOutOfAir and (ATime > FLastDamage + ADelay);
  if Result then
    FLastDamage := ATime;
end;

function TD3PlayerAir.Give(const APercent: Integer): Boolean;
begin
  Result := FTics < MaxTics;
  if not Result then
    Exit;
  // airTics += atoi( value ) / 100.0 * pm_airTics: the sum in double, then truncated
  FTics := Trunc(FTics + APercent / 100.0 * MaxTics);
  if FTics > MaxTics then
    FTics := MaxTics;
end;

function TD3PlayerAir.Percent: Integer;
begin
  // the original divides by a pm_air of 0
  if MaxTics = 0 then
    Exit(0);
  Result := 100 * FTics div MaxTics;
end;

procedure TD3PlayerAir.SaveTo(const ASave: ID3SaveGame);
begin
  ASave.WriteBool(FAirless);
  ASave.WriteInt(FTics);
  ASave.WriteInt(FLastDamage);
end;

procedure TD3PlayerAir.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FAirless := ARestore.ReadBool;
  FTics := ARestore.ReadInt;
  FLastDamage := ARestore.ReadInt;
  FOutOfAir := False;
end;

end.
