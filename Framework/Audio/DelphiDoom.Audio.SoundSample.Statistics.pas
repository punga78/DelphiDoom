{******************************************************************************}
{                                                                              }
{  DelphiDoom: audio library - the totals of the sound cache of Doom 3         }
{                                                                              }
{  Port of the totals of ListSounds_f and of SamplesToMilliseconds             }
{  (sound\snd_system.cpp). Based on the Doom 3 GPL Source Code (id Software).  }
{  This unit is derived from it and is therefore available under the GNU       }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later. Copyright (C)    }
{  1999-2011 id Software LLC.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Audio.SoundSample.Statistics;

{$I DelphiDoom.Audio.inc}

interface

uses
  DelphiDoom.Audio.SoundSample.Types, DelphiDoom.Audio.SoundSample.Cache;

type
  /// <summary>
  ///   What <c>listSounds</c> sums up of the sound cache, and what a run can compare: the samples asked for (one per
  ///   name), those loaded from a file and those that became the default sound, the stereo ones, the 16-bit samples
  ///   (<c>objectSize</c>), the memory in bytes, the length as <c>listSounds</c> prints it and the length that is heard
  /// </summary>
  TSoundSampleStatistics = record
    /// <summary>totalSounds: the names in the cache</summary>
    Sounds: Integer;
    /// <summary>The samples read from a file (not the default sound)</summary>
    Loaded: Integer;
    /// <summary>defaultSound: a missing or refused file</summary>
    Defaulted: Integer;
    /// <summary>The loaded samples with two channels</summary>
    Stereo: Integer;
    /// <summary>totalSamples: objectSize of every sample (both channels of a stereo one; the defaults too)</summary>
    TotalSamples: Int64;
    /// <summary>objectMemSize of every sample, in bytes</summary>
    MemoryBytes: Int64;
    /// <summary>
    ///   The sum of the lengths that <c>listSounds</c> prints: <c>LengthIn44kHzSamples / 44</c> of every sample (a
    ///   stereo sample counts both channels, so it is twice its length, as in the original)
    /// </summary>
    ListedMilliseconds: Int64;
    /// <summary>The time the loaded samples last when played once (frames at 44100 Hz), in milliseconds</summary>
    LoadedMilliseconds: Int64;
    /// <summary>The totals of the samples now in the cache</summary>
    class function Collect(const ACache: TSoundSampleCache): TSoundSampleStatistics; static;
  end;

implementation

const
  // PRIMARYFREQ
  SOUND_PRIMARY_FREQUENCY = 44100;

{ TSoundSampleStatistics }

class function TSoundSampleStatistics.Collect(const ACache: TSoundSampleCache): TSoundSampleStatistics;
var
  LIndex: Integer;
  LSample: TSoundSample;
  LFrames: Int64;
begin
  Result := Default(TSoundSampleStatistics);
  if not Assigned(ACache) then
    Exit;
  for LIndex := 0 to ACache.Count - 1 do
  begin
    LSample := ACache.Samples[LIndex];
    Inc(Result.Sounds);
    Inc(Result.TotalSamples, LSample.SizeInSamples);
    Inc(Result.MemoryBytes, LSample.MemorySize);
    // SamplesToMilliseconds: samples / ( PRIMARYFREQ / 1000 ), integer division
    Inc(Result.ListedMilliseconds, LSample.Length44kHzSamples div (SOUND_PRIMARY_FREQUENCY div 1000));
    if LSample.IsDefault then
    begin
      Inc(Result.Defaulted);
      Continue;
    end;
    Inc(Result.Loaded);
    LFrames := LSample.Length44kHzSamples;
    if LSample.Format.Channels = 2 then
    begin
      Inc(Result.Stereo);
      LFrames := LFrames div 2;
    end;
    Inc(Result.LoadedMilliseconds, LFrames * 1000 div SOUND_PRIMARY_FREQUENCY);
  end;
end;

end.
