{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - a fade of a channel or of a sound class    }
{                                                                              }
{  Port of Doom 3 (id Software): idSoundFade (sound\snd_local.h,               }
{  sound\snd_emitter.cpp: Clear, FadeDbAt44kHz).                               }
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
unit DelphiDoom.D3Sound.Fade;

{$I DelphiDoom.D3Sound.inc}

interface

type
  /// <summary>idSoundFade: a level in dB that goes from one value to another between two times of the mixing</summary>
  TD3SoundFade = record
    /// <summary>fadeStart44kHz</summary>
    FadeStart44kHz: Integer;
    /// <summary>fadeEnd44kHz</summary>
    FadeEnd44kHz: Integer;
    /// <summary>fadeStartVolume, in dB</summary>
    FadeStartVolume: Single;
    /// <summary>fadeEndVolume, in dB</summary>
    FadeEndVolume: Single;
    /// <summary>idSoundFade::Clear: no fade (0 dB)</summary>
    procedure Clear;
    /// <summary>idSoundFade::FadeDbAt44kHz: the level at that time, in a straight line between the two ends</summary>
    function FadeDbAt44kHz(const ACurrent44kHz: Integer): Single;
  end;

implementation

{ TD3SoundFade }

procedure TD3SoundFade.Clear;
begin
  FadeStart44kHz := 0;
  FadeEnd44kHz := 0;
  FadeStartVolume := 0;
  FadeEndVolume := 0;
end;

function TD3SoundFade.FadeDbAt44kHz(const ACurrent44kHz: Integer): Single;
var
  LFraction: Single;
  LOver: Single;
  LStep: Single;
begin
  if ACurrent44kHz >= FadeEnd44kHz then
    Result := FadeEndVolume
  else if ACurrent44kHz > FadeStart44kHz then
  begin
    // every operation in single precision, as the float of the original
    LFraction := FadeEnd44kHz - FadeStart44kHz;
    LOver := ACurrent44kHz - FadeStart44kHz;
    LStep := FadeEndVolume - FadeStartVolume;
    LStep := LStep * LOver;
    LStep := LStep / LFraction;
    Result := FadeStartVolume + LStep;
  end
  else
    Result := FadeStartVolume;
end;

end.
