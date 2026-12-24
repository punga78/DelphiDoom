{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the logged accelerations of idPlayer      }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (the log of the movement      }
{  changes of Think, GunAcceleratingOffset).                                   }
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
unit DelphiDoom.D3Game.PlayerView.Accels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.PlayerView.Types;

type
  /// <summary>
  ///   loggedAccel and currentLoggedAccel of idPlayer: the last changes of the forward and side moves, that make the
  ///   gun lag behind as the player changes direction
  /// </summary>
  TD3PlayerViewAccels = class
  strict private
    FLoggedAccel: array[0..D3_NUM_LOGGED_ACCELS - 1] of TD3LoggedAccel;
    FCurrentLoggedAccel: Integer;
  public
    /// <summary>The log movement changes for weapon bobbing effects of idPlayer::Think</summary>
    procedure LogMovement(const AOldCmd, ANewCmd: TD3ViewUsercmd; const ATime: Integer);
    /// <summary>The jump of idPlayer::Move (AI_JUMP): bounce the view weapon</summary>
    procedure LogJump(const ATime: Integer);
    /// <summary>idPlayer::GunAcceleratingOffset: the offset of the gun from the recent changes</summary>
    function GunAcceleratingOffset(const ATime: Integer; const AOffsets: TD3WeaponViewOffsets): TIdVec3;
    /// <summary>currentLoggedAccel</summary>
    property CurrentLoggedAccel: Integer read FCurrentLoggedAccel;
    /// <summary>The part of idPlayer::Save: every loggedAccel (time and direction), then currentLoggedAccel</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

const
  // idMath::PI is a float
  D3_PI: Single = 3.14159265358979323846;

procedure TD3PlayerViewAccels.LogMovement(const AOldCmd, ANewCmd: TD3ViewUsercmd; const ATime: Integer);
var
  LIndex: Integer;
begin
  if ANewCmd.ForwardMove <> AOldCmd.ForwardMove then
  begin
    LIndex := FCurrentLoggedAccel and (D3_NUM_LOGGED_ACCELS - 1);
    Inc(FCurrentLoggedAccel);
    FLoggedAccel[LIndex].Time := ATime;
    FLoggedAccel[LIndex].Dir.X := ANewCmd.ForwardMove - AOldCmd.ForwardMove;
    FLoggedAccel[LIndex].Dir.Y := 0;
    FLoggedAccel[LIndex].Dir.Z := 0;
  end;
  if ANewCmd.RightMove <> AOldCmd.RightMove then
  begin
    LIndex := FCurrentLoggedAccel and (D3_NUM_LOGGED_ACCELS - 1);
    Inc(FCurrentLoggedAccel);
    FLoggedAccel[LIndex].Time := ATime;
    FLoggedAccel[LIndex].Dir.Y := ANewCmd.RightMove - AOldCmd.RightMove;
    FLoggedAccel[LIndex].Dir.X := 0;
    FLoggedAccel[LIndex].Dir.Z := 0;
  end;
end;

procedure TD3PlayerViewAccels.LogJump(const ATime: Integer);
var
  LIndex: Integer;
begin
  LIndex := FCurrentLoggedAccel and (D3_NUM_LOGGED_ACCELS - 1);
  Inc(FCurrentLoggedAccel);
  FLoggedAccel[LIndex].Time := ATime;
  FLoggedAccel[LIndex].Dir.Z := 200;
  FLoggedAccel[LIndex].Dir.X := 0;
  FLoggedAccel[LIndex].Dir.Y := 0;
end;

procedure TD3PlayerViewAccels.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  for LIndex := 0 to D3_NUM_LOGGED_ACCELS - 1 do
  begin
    ASave.WriteInt(FLoggedAccel[LIndex].Time);
    ASave.WriteVec3(FLoggedAccel[LIndex].Dir);
  end;
  ASave.WriteInt(FCurrentLoggedAccel);
end;

procedure TD3PlayerViewAccels.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
begin
  for LIndex := 0 to D3_NUM_LOGGED_ACCELS - 1 do
  begin
    FLoggedAccel[LIndex].Time := ARestore.ReadInt;
    FLoggedAccel[LIndex].Dir := ARestore.ReadVec3;
  end;
  FCurrentLoggedAccel := ARestore.ReadInt;
end;

function TD3PlayerViewAccels.GunAcceleratingOffset(const ATime: Integer;
  const AOffsets: TD3WeaponViewOffsets): TIdVec3;
var
  LStop: Integer;
  LIndex: Integer;
  LAccel: TD3LoggedAccel;
  LFraction: Single;
  LElapsed: Single;
  LArgument: Single;
  LCosine: Single;
begin
  Result.Zero;

  LStop := FCurrentLoggedAccel - D3_NUM_LOGGED_ACCELS;
  if LStop < 0 then
    LStop := 0;
  LIndex := FCurrentLoggedAccel - 1;
  while LIndex > LStop do
  begin
    LAccel := FLoggedAccel[LIndex and (D3_NUM_LOGGED_ACCELS - 1)];
    LElapsed := ATime - LAccel.Time;
    if LElapsed >= AOffsets.OffsetTime then
      // remainder are too old to care about
      Break;
    LFraction := LElapsed / AOffsets.OffsetTime;
    // cos( float ): the x87 fcos of a float, rounded to a float
    LArgument := LFraction * 2.0 * D3_PI;
    LCosine := System.Cos(Double(LArgument));
    LFraction := (LCosine - 1.0) * 0.5;
    Result := Result + LFraction * AOffsets.OffsetScale * LAccel.Dir;
    Dec(LIndex);
  end;
end;

end.
