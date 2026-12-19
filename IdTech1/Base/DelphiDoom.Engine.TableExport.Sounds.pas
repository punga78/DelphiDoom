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
    FSfx: Pointer;
    FSfxCount: Integer;
    FMusic: Pointer;
    FMusicCount: Integer;
    function LinkIndex(ALink: Pointer): Integer;
    function SfxAt(AIndex: Integer): Pointer;
    function MusicAt(AIndex: Integer): Pointer;
  public
    /// <summary>The tables of the engine (S_sfx, S_music)</summary>
    constructor Create; overload;
    /// <summary>
    ///   Tables that are not the ones of the engine (the built in ones, the generated ones): ASfx points to
    ///   ASfxCount records of sfxinfo_t and AMusic to AMusicCount records of musicinfo_t (issue #272, slice 4)
    /// </summary>
    constructor Create(ASfx: Pointer; ASfxCount: Integer; AMusic: Pointer; AMusicCount: Integer); overload;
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
  System.SysUtils,
  sounddata;

const
  /// <summary>The link points out of the table of the sounds</summary>
  LINK_INVALID = -2;

{ TEngineExportSounds }

constructor TEngineExportSounds.Create;
begin
  inherited Create;
end;

constructor TEngineExportSounds.Create(ASfx: Pointer; ASfxCount: Integer; AMusic: Pointer; AMusicCount: Integer);
begin
  inherited Create;
  if not Assigned(ASfx) then
    raise EArgumentNilException.Create('ASfx');
  if not Assigned(AMusic) then
    raise EArgumentNilException.Create('AMusic');
  FSfx := ASfx;
  FSfxCount := ASfxCount;
  FMusic := AMusic;
  FMusicCount := AMusicCount;
end;

function TEngineExportSounds.SfxAt(AIndex: Integer): Pointer;
begin
  if Assigned(FSfx) then
    Result := Pointer(NativeInt(FSfx) + AIndex * SizeOf(sfxinfo_t))
  else
    Result := @S_sfx[AIndex];
end;

function TEngineExportSounds.MusicAt(AIndex: Integer): Pointer;
begin
  if Assigned(FMusic) then
    Result := Pointer(NativeInt(FMusic) + AIndex * SizeOf(musicinfo_t))
  else
    Result := @S_music[AIndex];
end;

function TEngineExportSounds.LinkIndex(ALink: Pointer): Integer;
var
  LOffset: NativeInt;
  LCount: Integer;
begin
  if not Assigned(ALink) then
    Exit(-1);
  if Assigned(FSfx) then
    LCount := FSfxCount
  else
    LCount := Length(S_sfx);
  LOffset := NativeInt(ALink) - NativeInt(SfxAt(0));
  if (LOffset < 0) or (LOffset mod SizeOf(sfxinfo_t) <> 0) or (LOffset div SizeOf(sfxinfo_t) >= LCount) then
    Exit(LINK_INVALID);
  Result := LOffset div SizeOf(sfxinfo_t);
end;

function TEngineExportSounds.SoundCount: Integer;
begin
  if Assigned(FSfx) then
    Result := FSfxCount
  else
    Result := TSoundDataState.numsfx;
end;

function TEngineExportSounds.Sound(AIndex: Integer): TExportSound;
begin
  Result := Default(TExportSound);
  Result.Texts[stName] := Psfxinfo_t(SfxAt(AIndex)).name;
  Result.Numbers[sdPriority] := Psfxinfo_t(SfxAt(AIndex)).priority;
  Result.Numbers[sdPitch] := Psfxinfo_t(SfxAt(AIndex)).pitch;
{$IFDEF HEXEN}
  Result.Texts[stTagName] := Psfxinfo_t(SfxAt(AIndex)).tagname;
  Result.Numbers[sdLink] := -1;
  Result.Numbers[sdNumChannels] := Psfxinfo_t(SfxAt(AIndex)).numchannels;
  Result.Numbers[sdChangePitch] := Ord(Psfxinfo_t(SfxAt(AIndex)).changePitch);
{$ELSE}
  Result.Numbers[sdSingularity] := Ord(Psfxinfo_t(SfxAt(AIndex)).singularity);
  Result.Numbers[sdLink] := LinkIndex(Psfxinfo_t(SfxAt(AIndex)).link);
  Result.Numbers[sdVolume] := Psfxinfo_t(SfxAt(AIndex)).volume;
{$ENDIF}
end;

function TEngineExportSounds.MusicCount: Integer;
begin
  if Assigned(FMusic) then
    Result := FMusicCount
  else
    Result := TSoundDataState.nummusic;
end;

function TEngineExportSounds.Music(AIndex: Integer): TExportMusic;
begin
  Result := Default(TExportMusic);
  Result.Texts[mtName] := Pmusicinfo_t(MusicAt(AIndex)).name;
  Result.Texts[mtMapName] := Pmusicinfo_t(MusicAt(AIndex)).mapname;
{$IFDEF DOOM_OR_STRIFE}
  Result.Texts[mtAlias] := Pmusicinfo_t(MusicAt(AIndex)).alias;
{$ENDIF}
end;

end.
