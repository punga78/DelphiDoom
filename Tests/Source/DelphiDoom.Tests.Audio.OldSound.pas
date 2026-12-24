{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests - the sound rules of s_sound.pas as they were before the  }
{  classes of Framework\Audio                                                  }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Audio.OldSound;

// Angles and seeds wrap around, as in the engine (Doom32.inc has no overflow checks)
{$Q-}
{$R-}

interface

const
  OLD_FRACUNIT = 1 shl 16;
  OLD_S_CLIPPING_DIST = 1200 * $10000;
  OLD_S_CLOSE_DIST = 160 * $10000;
  OLD_S_ATTENUATOR = (OLD_S_CLIPPING_DIST - OLD_S_CLOSE_DIST) div OLD_FRACUNIT;
  OLD_NORM_SEP = 128;
  OLD_S_STEREO_SWING = 96 * $10000;
  OLD_ANGLETOFINESHIFT = 19;

type
  /// <summary>The {$IF DEFINED(DOOM)} / {$ELSEIF DEFINED(HERETIC)} / {$ELSE} of the old code</summary>
  TOldSoundGame = (osgDoom, osgHeretic, osgOther);

  /// <summary>The fields of mobj_t that the old code read</summary>
  TOldMobj = record
    x, y: Integer;
    angle, viewangle: Cardinal;
  end;
  POldMobj = ^TOldMobj;

  /// <summary>The field of sfxinfo_t that the old code read</summary>
  TOldSfxInfo = record
    priority: Integer;
    usefulness: Integer;
  end;
  POldSfxInfo = ^TOldSfxInfo;

  TOldChannel = record
    sfxinfo: POldSfxInfo;
    origin: Pointer;
    handle: Integer;
  end;

  TOldAngleFunction = function(const x1: Integer; const y1: Integer; const x2: Integer;
    const y2: Integer): Cardinal;

  /// <summary>
  ///   Copy of S_AdjustSoundParams, S_GetChannel and of the pitch hacks of
  ///   S_StartSoundAtVolume of IdTech1\Base\s_sound.pas at c4ce14f1 (issue #185). The globals of the
  ///   engine are fields; the three compilations of the game are the Game field; FixedMul is
  ///   written with a floor division; S_StopChannel only frees the channel and counts
  /// </summary>
  TOldSound = class(TObject)
  public
    Game: TOldSoundGame;
    gamemap: Integer;
    NeedsCompatibilityMode: Boolean;
    snd_SfxVolume: Integer;
    finesine: array[0..8191] of Integer;
    R_PointToAngle2: TOldAngleFunction;
    numChannels: Integer;
    channels: array of TOldChannel;
    /// <summary>players[consoleplayer].mo</summary>
    ConsolePlayerMo: Pointer;
    /// <summary>The channels that S_StopChannel was called for, in order</summary>
    Stopped: TArray<Integer>;
    function FixedMul(AA, AB: Integer): Integer;
    procedure S_StopChannel(ACnum: Integer);
    function S_AdjustSoundParams(AListener: POldMobj; ASource: POldMobj; AVol: PInteger;
      ASep: PInteger; APitch: PInteger): Boolean;
    function S_GetChannel(AOrigin: Pointer; ASfxinfo: POldSfxInfo): Integer;
    /// <summary>pitch := pitch + 8 - (M_Random and 15) with its limits</summary>
    function PitchSaw(APitch, ARandom: Integer): Integer;
    /// <summary>pitch := pitch + 16 - (M_Random and 31) with its limits</summary>
    function PitchOther(APitch, ARandom: Integer): Integer;
  end;

implementation

{ TOldSound }

function TOldSound.FixedMul(AA, AB: Integer): Integer;
var
  LProduct: Int64;
begin
  // the asm of m_fixed (imul, shrd 16): the floor of the product divided by 65536
  LProduct := Int64(AA) * Int64(AB);
  if LProduct >= 0 then
    Result := Integer(LProduct div OLD_FRACUNIT)
  else
    Result := Integer(-((-LProduct + (OLD_FRACUNIT - 1)) div OLD_FRACUNIT));
end;

procedure TOldSound.S_StopChannel(ACnum: Integer);
begin
  if Assigned(channels[ACnum].sfxinfo) then
  begin
    SetLength(Stopped, Length(Stopped) + 1);
    Stopped[High(Stopped)] := ACnum;
    channels[ACnum].sfxinfo.usefulness := channels[ACnum].sfxinfo.usefulness - 1;
    channels[ACnum].sfxinfo := nil;
  end;
end;

function TOldSound.S_AdjustSoundParams(AListener: POldMobj; ASource: POldMobj; AVol: PInteger;
  ASep: PInteger; APitch: PInteger): Boolean;
var
  LApprox_dist: Integer;
  LAdx: Integer;
  LAdy: Integer;
  LAd: Integer;
  LSoundAngle: Cardinal;
  LLangle: Cardinal;
  LClipped: Boolean;
begin
  // haleyjd 08/12/04: we cannot adjust a sound for a NULL listener
  if not Assigned(AListener) then
  begin
    result := true;
    exit;
  end;

  // calculate the distance to sound origin
  //  and clip it if necessary
  LAdx := abs(AListener.x - ASource.x);
  LAdy := abs(AListener.y - ASource.y);

  if LAdx < LAdy then
    LAd := LAdx
  else
    LAd := LAdy;
  // From _GG1_ p.428. Appox. eucledian distance fast.
  LApprox_dist := LAdx + LAdy - LAd div 2;

  // killough 11/98: handle zero-distance as special case
  if LApprox_dist = 0 then
  begin
    ASep^ := OLD_NORM_SEP;
    AVol^ := snd_SfxVolume;
    result := AVol^ > 0;
    exit;
  end;

  case Game of
    osgDoom:
      LClipped := ((gamemap <> 8) or not NeedsCompatibilityMode) and
        (LApprox_dist > OLD_S_CLIPPING_DIST);
    osgHeretic:
      LClipped := (gamemap <> 8) and
        (LApprox_dist > OLD_S_CLIPPING_DIST);
  else
    LClipped := LApprox_dist > OLD_S_CLIPPING_DIST;
  end;
  if LClipped then
  begin
    result := false;
    exit;
  end;

  // angle of source to listener
  LSoundAngle := R_PointToAngle2(AListener.x, AListener.y, ASource.x, ASource.y);

  LLangle := AListener.angle + AListener.viewangle;
  if LSoundAngle > LLangle then
    LSoundAngle := LSoundAngle - LLangle
  else
    LSoundAngle := LSoundAngle + ($ffffffff - LLangle);

  LSoundAngle := LSoundAngle shr OLD_ANGLETOFINESHIFT;

  // stereo separation
  ASep^ := OLD_NORM_SEP - (FixedMul(OLD_S_STEREO_SWING, finesine[LSoundAngle]) div OLD_FRACUNIT);

  // volume calculation
  if LApprox_dist < OLD_S_CLOSE_DIST then
  begin
    AVol^ := snd_SfxVolume;
  end
  else if ((Game = osgDoom) and (gamemap = 8) and NeedsCompatibilityMode) or
    ((Game = osgHeretic) and (gamemap = 8)) then
  begin
    if LApprox_dist > OLD_S_CLIPPING_DIST then
      LApprox_dist := OLD_S_CLIPPING_DIST;

    AVol^ := 15 + ((snd_SfxVolume - 15) *
      ((OLD_S_CLIPPING_DIST - LApprox_dist) div OLD_FRACUNIT)) div OLD_S_ATTENUATOR;
  end
  else
  begin
    // distance effect
    AVol^ := (snd_SfxVolume * ((OLD_S_CLIPPING_DIST - LApprox_dist) div OLD_FRACUNIT)) div
              OLD_S_ATTENUATOR;
  end;

  result := AVol^ > 0;
end;

function TOldSound.S_GetChannel(AOrigin: Pointer; ASfxinfo: POldSfxInfo): Integer;
var
  // channel number to use
  LCnum: integer;
  LListener: pointer;
begin
  // Find an open channel
  LCnum := 0;
  while LCnum < numChannels do
  begin
    if not Assigned(channels[LCnum].sfxinfo) then
      break
    else if (Assigned(AOrigin)) and (channels[LCnum].origin = AOrigin) then
    begin
      S_StopChannel(LCnum);
      break;
    end;
    inc(LCnum);
  end;

  // None available
  if LCnum = numChannels then
  begin
    // Look for lower priority
    LCnum := 0;
    while LCnum < numChannels do
    begin
      if channels[LCnum].sfxinfo.priority > ASfxinfo.priority then
        break;
      inc(LCnum);
    end;

    if LCnum = numChannels then
    begin
      LCnum := 0;
      while LCnum < numChannels do
      begin
        if channels[LCnum].sfxinfo.priority = ASfxinfo.priority then
          break;
        inc(LCnum);
      end;
    end;

    if LCnum = numChannels then
    begin
      LListener := ConsolePlayerMo;
      if (AOrigin = LListener) or (not Assigned(AOrigin)) then
      begin
        LCnum := 0;
        while LCnum < numChannels do
        begin
          if (Assigned(channels[LCnum].origin)) and (channels[LCnum].origin <> LListener) then
            break;
          inc(LCnum);
        end;
      end;
    end;

    if LCnum = numChannels then
    begin
      // FUCK!  No lower priority.  Sorry, Charlie.
      result := -1;
      exit;
    end
    else
    begin
      // Otherwise, kick out lower priority.
      S_StopChannel(LCnum);
    end;
  end;

  // channel is decided to be cnum.
  channels[LCnum].sfxinfo := ASfxinfo;
  channels[LCnum].origin := AOrigin;

  result := LCnum;
end;

function TOldSound.PitchSaw(APitch, ARandom: Integer): Integer;
begin
  APitch := APitch + 8 - (ARandom and 15);

  if APitch < 0 then
    APitch := 0
  else if APitch > 255 then
    APitch := 255;
  Result := APitch;
end;

function TOldSound.PitchOther(APitch, ARandom: Integer): Integer;
begin
  APitch := APitch + 16 - (ARandom and 31);

  if APitch < 0 then
    APitch := 0
  else if APitch > 255 then
    APitch := 255;
  Result := APitch;
end;

end.
