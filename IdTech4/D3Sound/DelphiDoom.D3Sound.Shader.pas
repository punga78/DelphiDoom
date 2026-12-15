{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - a sound shader with its samples            }
{                                                                              }
{  Port of Doom 3 (id Software): the part of idSoundShader (sound\sound.h,     }
{  snd_shader.cpp) that the emitters read: parms, speaker mask, lead-in        }
{  volume, the lead-ins and the entries as samples of the cache.               }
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
unit DelphiDoom.D3Sound.Shader;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, DelphiDoom.Decl.Sound.Types, DelphiDoom.Audio.SoundSample.Types,
  DelphiDoom.Audio.SoundSample.Cache;

type
  /// <summary>
  ///   A sound shader as the world plays it. The samples are found in the cache the first time an emitter picks them
  ///   (the original loads them all when the declaration is read: here a shader that never plays reads no file). The
  ///   cache owns the samples and must outlive the shader. There is one object for each name, so an emitter can tell
  ///   two shaders apart by the object, as the original does with the pointer
  /// </summary>
  TD3SoundShader = class
  strict private
    FName: AnsiString;
    FParms: TSoundShaderParms;
    FSpeakerMask: Integer;
    FLeadinVolume: Single;
    FLeadinNames: TArray<AnsiString>;
    FEntryNames: TArray<AnsiString>;
    FLeadins: TArray<TSoundSample>;
    FEntries: TArray<TSoundSample>;
    FCache: TSoundSampleCache;
    function GetNumEntries: Integer;
  public
    /// <summary>The shader of that name; the cache is not owned</summary>
    constructor Create(const AName: AnsiString; const AParms: TSoundShaderParms; const ASpeakerMask: Integer;
      const ALeadinVolume: Single; const ALeadinNames, AEntryNames: TArray<AnsiString>;
      const ACache: TSoundSampleCache);
    /// <summary>leadins[ AIndex ]: nil when there is no lead-in at that index</summary>
    function Leadin(const AIndex: Integer): TSoundSample;
    /// <summary>entries[ AIndex ]: nil outside the list</summary>
    function Entry(const AIndex: Integer): TSoundSample;
    /// <summary>The name of the declaration</summary>
    property Name: AnsiString read FName;
    /// <summary>parms</summary>
    property Parms: TSoundShaderParms read FParms;
    /// <summary>speakerMask: 0 means every speaker</summary>
    property SpeakerMask: Integer read FSpeakerMask;
    /// <summary>leadinVolume, in dB</summary>
    property LeadinVolume: Single read FLeadinVolume;
    /// <summary>numEntries</summary>
    property NumEntries: Integer read GetNumEntries;
  end;

implementation

{ TD3SoundShader }

constructor TD3SoundShader.Create(const AName: AnsiString; const AParms: TSoundShaderParms;
  const ASpeakerMask: Integer; const ALeadinVolume: Single; const ALeadinNames, AEntryNames: TArray<AnsiString>;
  const ACache: TSoundSampleCache);
begin
  inherited Create;
  FName := AName;
  FParms := AParms;
  FSpeakerMask := ASpeakerMask;
  FLeadinVolume := ALeadinVolume;
  FLeadinNames := ALeadinNames;
  FEntryNames := AEntryNames;
  FCache := ACache;
  SetLength(FLeadins, Length(FLeadinNames));
  SetLength(FEntries, Length(FEntryNames));
end;

function TD3SoundShader.GetNumEntries: Integer;
begin
  Result := Length(FEntryNames);
end;

function TD3SoundShader.Leadin(const AIndex: Integer): TSoundSample;
begin
  if (AIndex < 0) or (AIndex >= Length(FLeadinNames)) then
    Exit(nil);
  if not Assigned(FLeadins[AIndex]) then
    FLeadins[AIndex] := FCache.FindSound(string(FLeadinNames[AIndex]));
  Result := FLeadins[AIndex];
end;

function TD3SoundShader.Entry(const AIndex: Integer): TSoundSample;
begin
  if (AIndex < 0) or (AIndex >= Length(FEntryNames)) then
    Exit(nil);
  if not Assigned(FEntries[AIndex]) then
    FEntries[AIndex] := FCache.FindSound(string(FEntryNames[AIndex]));
  Result := FEntries[AIndex];
end;

end.
