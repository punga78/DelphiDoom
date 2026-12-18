{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the sounds and the songs for the table exports         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.Sounds;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TableExport.Types,
  DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   The table of the sounds (S_sfx) and of the songs (S_music) of the game (issue #272). The
  ///   entries are the ones that the game has when the tables start, 0 up to numsfx and nummusic:
  ///   the data that the game fills at run time (lump number, usefulness, data, random lists) is not
  ///   part of the table
  /// </summary>
  TEngineExportSounds = class(TInterfacedObject, IExportSoundSource)
  strict private
    class function LinkIndex(ALink: Pointer): Integer; static;
  public
    /// <summary>How many sounds the game has (numsfx)</summary>
    function SoundCount: Integer;
    /// <summary>The sound AIndex of S_sfx, the link as an index</summary>
    function Sound(AIndex: Integer): TExportSound;
    /// <summary>How many songs the game has (nummusic)</summary>
    function MusicCount: Integer;
    /// <summary>The song AIndex of S_music</summary>
    function Music(AIndex: Integer): TExportMusic;
  end;

implementation

uses
  sounddata;

const
  /// <summary>The link points out of the table of the sounds</summary>
  LINK_INVALID = -2;

{ TEngineExportSounds }

class function TEngineExportSounds.LinkIndex(ALink: Pointer): Integer;
var
  LOffset: NativeInt;
begin
  if not Assigned(ALink) then
    Exit(-1);
  LOffset := NativeInt(ALink) - NativeInt(@S_sfx[0]);
  if (LOffset < 0) or (LOffset mod SizeOf(sfxinfo_t) <> 0) or (LOffset div SizeOf(sfxinfo_t) >= Length(S_sfx)) then
    Exit(LINK_INVALID);
  Result := LOffset div SizeOf(sfxinfo_t);
end;

function TEngineExportSounds.SoundCount: Integer;
begin
  Result := TSoundDataState.numsfx;
end;

function TEngineExportSounds.Sound(AIndex: Integer): TExportSound;
begin
  Result := Default(TExportSound);
  Result.Texts[stName] := S_sfx[AIndex].name;
  Result.Numbers[sdPriority] := S_sfx[AIndex].priority;
  Result.Numbers[sdPitch] := S_sfx[AIndex].pitch;
{$IFDEF HEXEN}
  Result.Texts[stTagName] := S_sfx[AIndex].tagname;
  Result.Numbers[sdLink] := -1;
  Result.Numbers[sdNumChannels] := S_sfx[AIndex].numchannels;
  Result.Numbers[sdChangePitch] := Ord(S_sfx[AIndex].changePitch);
{$ELSE}
  Result.Numbers[sdSingularity] := Ord(S_sfx[AIndex].singularity);
  Result.Numbers[sdLink] := LinkIndex(S_sfx[AIndex].link);
  Result.Numbers[sdVolume] := S_sfx[AIndex].volume;
{$ENDIF}
end;

function TEngineExportSounds.MusicCount: Integer;
begin
  Result := TSoundDataState.nummusic;
end;

function TEngineExportSounds.Music(AIndex: Integer): TExportMusic;
begin
  Result := Default(TExportMusic);
  Result.Texts[mtName] := S_music[AIndex].name;
  Result.Texts[mtMapName] := S_music[AIndex].mapname;
{$IFDEF DOOM_OR_STRIFE}
  Result.Texts[mtAlias] := S_music[AIndex].alias;
{$ENDIF}
end;

end.
