{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the kicks and the blobs of idPlayerView   }
{                                                                              }
{  Port of Doom 3 (id Software): game\PlayerView.cpp (GetScreenBlob,          }
{  DamageImpulse, WeaponFireFeedback, AngleOffset). The double vision, the     }
{  blobs and the tunnel vision are only state: nothing draws them.             }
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
unit DelphiDoom.D3Game.PlayerView.Feedback;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.PlayerView.Types;

type
  /// <summary>
  ///   The feedback part of idPlayerView: the kick of the head from the damage and from the recoil of a weapon, the
  ///   double vision time, the blobs and the time of the last damage
  /// </summary>
  TD3PlayerViewFeedback = class
  strict private
    FSettings: TD3PlayerViewSettings;
    FRandomInt: TFunc<Integer>;
    FDvFinishTime: Integer;
    FKickFinishTime: Integer;
    FKickAngles: TIdAngles;
    FLastDamageTime: Single;
    FDamageKicks: Integer;
    FRecoilKicks: Integer;
    FScreenBlobs: array[0..D3_MAX_SCREEN_BLOBS - 1] of TD3ScreenBlob;
    function GetScreenBlob: Integer;
    function GetBlob(const AIndex: Integer): TD3ScreenBlob;
  public
    /// <summary>
    ///   <c>ARandomInt</c> is gameLocal.random.RandomInt(): a number from 0 to MAX_RAND (the blobs draw three)
    /// </summary>
    constructor Create(const ASettings: TD3PlayerViewSettings; const ARandomInt: TFunc<Integer>);
    /// <summary>
    ///   idPlayerView::DamageImpulse: nothing within IMPULSE_DELAY of the last damage; else the double vision
    ///   (<c>dv_time</c>), the kick of the head (<c>kick_time</c>, <c>kick_amplitude</c>) along the direction of the
    ///   force in the space of the player, a blob (<c>blob_time</c>: three random numbers) and the time of the damage
    /// </summary>
    procedure DamageImpulse(const ALocalKickDir: TIdVec3; const ADamageDef: TIdDict; const ATime: Integer);
    /// <summary>
    ///   idPlayerView::WeaponFireFeedback: the recoil (<c>recoilTime</c>, <c>recoilAngles</c>) when no damage kick is
    ///   in progress
    /// </summary>
    procedure WeaponFireFeedback(const AWeaponDef: TIdDict; const ATime: Integer);
    /// <summary>idPlayerView::AngleOffset: the kick at that time, every angle within 70 degrees</summary>
    function AngleOffset(const ATime: Integer): TIdAngles;
    /// <summary>kickFinishTime</summary>
    property KickFinishTime: Integer read FKickFinishTime;
    /// <summary>kickAngles</summary>
    property KickAngles: TIdAngles read FKickAngles;
    /// <summary>dvFinishTime</summary>
    property DvFinishTime: Integer read FDvFinishTime;
    /// <summary>lastDamageTime, in seconds</summary>
    property LastDamageTime: Single read FLastDamageTime;
    /// <summary>The kicks of the head started by a damage (a count for the summaries, not in the original)</summary>
    property DamageKicks: Integer read FDamageKicks;
    /// <summary>The kicks of the recoil of a weapon (a count for the summaries, not in the original)</summary>
    property RecoilKicks: Integer read FRecoilKicks;
    /// <summary>screenBlobs</summary>
    property Blobs[const AIndex: Integer]: TD3ScreenBlob read GetBlob;
    /// <summary>
    ///   idPlayerView::Save for this part: dvFinishTime, kickFinishTime, kickAngles, lastDamageTime, the screen blobs
    ///   (the material by name), then the two counts of the port
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math;

const
  // MS2SEC and SEC2MS of Math.h
  MS_TO_SEC: Single = 0.001;
  SEC_TO_MS: Single = 1000.0;
  KICK_LIMIT: Single = 70.0;

constructor TD3PlayerViewFeedback.Create(const ASettings: TD3PlayerViewSettings; const ARandomInt: TFunc<Integer>);
begin
  inherited Create;
  if not Assigned(ARandomInt) then
    raise EArgumentNilException.Create('ARandomInt');
  FSettings := ASettings;
  FRandomInt := ARandomInt;
end;

function TD3PlayerViewFeedback.GetBlob(const AIndex: Integer): TD3ScreenBlob;
begin
  Result := FScreenBlobs[AIndex];
end;

procedure TD3PlayerViewFeedback.SaveTo(const ASave: ID3SaveGame);
var
  LIndex: Integer;
begin
  ASave.WriteInt(FDvFinishTime);
  ASave.WriteInt(FKickFinishTime);
  ASave.WriteAngles(FKickAngles);
  ASave.WriteFloat(FLastDamageTime);
  for LIndex := 0 to D3_MAX_SCREEN_BLOBS - 1 do
  begin
    ASave.WriteMaterial(FScreenBlobs[LIndex].MaterialName);
    ASave.WriteFloat(FScreenBlobs[LIndex].X);
    ASave.WriteFloat(FScreenBlobs[LIndex].Y);
    ASave.WriteFloat(FScreenBlobs[LIndex].W);
    ASave.WriteFloat(FScreenBlobs[LIndex].H);
    ASave.WriteFloat(FScreenBlobs[LIndex].S1);
    ASave.WriteFloat(FScreenBlobs[LIndex].T1);
    ASave.WriteFloat(FScreenBlobs[LIndex].S2);
    ASave.WriteFloat(FScreenBlobs[LIndex].T2);
    ASave.WriteInt(FScreenBlobs[LIndex].FinishTime);
    ASave.WriteInt(FScreenBlobs[LIndex].StartFadeTime);
    ASave.WriteFloat(FScreenBlobs[LIndex].DriftAmount);
  end;
  ASave.WriteInt(FDamageKicks);
  ASave.WriteInt(FRecoilKicks);
end;

procedure TD3PlayerViewFeedback.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
begin
  FDvFinishTime := ARestore.ReadInt;
  FKickFinishTime := ARestore.ReadInt;
  FKickAngles := ARestore.ReadAngles;
  FLastDamageTime := ARestore.ReadFloat;
  for LIndex := 0 to D3_MAX_SCREEN_BLOBS - 1 do
  begin
    FScreenBlobs[LIndex].MaterialName := ARestore.ReadMaterial;
    FScreenBlobs[LIndex].X := ARestore.ReadFloat;
    FScreenBlobs[LIndex].Y := ARestore.ReadFloat;
    FScreenBlobs[LIndex].W := ARestore.ReadFloat;
    FScreenBlobs[LIndex].H := ARestore.ReadFloat;
    FScreenBlobs[LIndex].S1 := ARestore.ReadFloat;
    FScreenBlobs[LIndex].T1 := ARestore.ReadFloat;
    FScreenBlobs[LIndex].S2 := ARestore.ReadFloat;
    FScreenBlobs[LIndex].T2 := ARestore.ReadFloat;
    FScreenBlobs[LIndex].FinishTime := ARestore.ReadInt;
    FScreenBlobs[LIndex].StartFadeTime := ARestore.ReadInt;
    FScreenBlobs[LIndex].DriftAmount := ARestore.ReadFloat;
  end;
  FDamageKicks := ARestore.ReadInt;
  FRecoilKicks := ARestore.ReadInt;
end;

function TD3PlayerViewFeedback.GetScreenBlob: Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 1 to D3_MAX_SCREEN_BLOBS - 1 do
    if FScreenBlobs[LIndex].FinishTime < FScreenBlobs[Result].FinishTime then
      Result := LIndex;
end;

procedure TD3PlayerViewFeedback.DamageImpulse(const ALocalKickDir: TIdVec3; const ADamageDef: TIdDict;
  const ATime: Integer);
var
  LDvTime: Single;
  LKickTime: Single;
  LKickAmplitude: Single;
  LBlobTime: Single;
  LSum: Single;
  LScale: Single;
  LBlob: Integer;
begin
  // double vision effect
  if (FLastDamageTime > 0.0) and (TIdMath.FtoiFast(FLastDamageTime * SEC_TO_MS) + D3_IMPULSE_DELAY > ATime) then
    // keep shotgun from obliterating the view
    Exit;

  LDvTime := ADamageDef.GetFloat('dv_time');
  if LDvTime <> 0 then
  begin
    if FDvFinishTime < ATime then
      FDvFinishTime := ATime;
    // int += float: the sum is a float, truncated
    LSum := FDvFinishTime + FSettings.DvTime * LDvTime;
    FDvFinishTime := Trunc(LSum);
    // don't let it add up too much in god mode
    if FDvFinishTime > ATime + 5000 then
      FDvFinishTime := ATime + 5000;
  end;

  // head angle kick
  LKickTime := ADamageDef.GetFloat('kick_time');
  if LKickTime <> 0 then
  begin
    LSum := ATime + FSettings.KickTime * LKickTime;
    FKickFinishTime := Trunc(LSum);
    Inc(FDamageKicks);
    // forward / back kick will pitch view
    FKickAngles.Pitch := ALocalKickDir.X;
    // side kick will yaw view
    FKickAngles.Yaw := ALocalKickDir.Y * 0.5;
    // up / down kick will pitch view
    FKickAngles.Pitch := FKickAngles.Pitch + ALocalKickDir.Z;
    // roll will come from  side
    FKickAngles.Roll := ALocalKickDir.Y;
    LKickAmplitude := ADamageDef.GetFloat('kick_amplitude');
    if LKickAmplitude <> 0 then
      FKickAngles := FKickAngles * LKickAmplitude;
  end;

  // screen blob
  LBlobTime := ADamageDef.GetFloat('blob_time');
  if LBlobTime <> 0 then
  begin
    LBlob := GetScreenBlob;
    FScreenBlobs[LBlob].StartFadeTime := ATime;
    LSum := ATime + LBlobTime * FSettings.BlobTime;
    FScreenBlobs[LBlob].FinishTime := Trunc(LSum);
    FScreenBlobs[LBlob].MaterialName := ADamageDef.GetString('mtr_blob');
    FScreenBlobs[LBlob].X := ADamageDef.GetFloat('blob_x');
    FScreenBlobs[LBlob].X := FScreenBlobs[LBlob].X + ((FRandomInt() and 63) - 32);
    FScreenBlobs[LBlob].Y := ADamageDef.GetFloat('blob_y');
    FScreenBlobs[LBlob].Y := FScreenBlobs[LBlob].Y + ((FRandomInt() and 63) - 32);
    LScale := (256 + ((FRandomInt() and 63) - 32)) / 256.0;
    FScreenBlobs[LBlob].W := ADamageDef.GetFloat('blob_width') * FSettings.BlobSize * LScale;
    FScreenBlobs[LBlob].H := ADamageDef.GetFloat('blob_height') * FSettings.BlobSize * LScale;
    FScreenBlobs[LBlob].S1 := 0;
    FScreenBlobs[LBlob].T1 := 0;
    FScreenBlobs[LBlob].S2 := 1;
    FScreenBlobs[LBlob].T2 := 1;
  end;

  // save lastDamageTime for tunnel vision accentuation
  FLastDamageTime := ATime * MS_TO_SEC;
end;

procedure TD3PlayerViewFeedback.WeaponFireFeedback(const AWeaponDef: TIdDict; const ATime: Integer);
var
  LRecoilTime: Integer;
  LSum: Single;
begin
  LRecoilTime := AWeaponDef.GetInt('recoilTime');
  // don't shorten a damage kick in progress
  if (LRecoilTime <> 0) and (FKickFinishTime < ATime) then
  begin
    FKickAngles := AWeaponDef.GetAngles('recoilAngles', '5 0 0');
    LSum := ATime + FSettings.KickTime * LRecoilTime;
    FKickFinishTime := Trunc(LSum);
    Inc(FRecoilKicks);
  end;
end;

function TD3PlayerViewFeedback.AngleOffset(const ATime: Integer): TIdAngles;
var
  LOffset: Single;
  LIndex: Integer;
begin
  Result.Zero;
  if ATime < FKickFinishTime then
  begin
    LOffset := FKickFinishTime - ATime;
    Result := FKickAngles * LOffset * LOffset * FSettings.KickAmplitude;
    for LIndex := 0 to 2 do
      if Result[LIndex] > KICK_LIMIT then
        Result[LIndex] := KICK_LIMIT
      else if Result[LIndex] < -KICK_LIMIT then
        Result[LIndex] := -KICK_LIMIT;
  end;
end;

end.
