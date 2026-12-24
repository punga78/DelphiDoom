//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//    The not so system specific sound interface.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit s_sound;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Audio.Intf,
  p_mobj_h;

type
  /// <summary>Makes the player of the sound effects; false: no sound card, only handles</summary>
  TSfxPlayerFactory = reference to function(AWithDevice: Boolean): ISfxPlayer;

const
  MP3MAGIC = $1A33504D; //"MP3"<EOF>

type
  // The song that S_DoChangeMusic gives to the music player for an external mp3 file
  mp3header_t = packed record
    ID: Cardinal; // MP3MAGIC "MP3" 0x1A
    Stream: TDStream;
    foo: array[0..1] of Cardinal;
  end;
  Pmp3header_t = ^mp3header_t;

const
  MIN_NUMCHANNELS = 8;
  MAX_NUMCHANNELS = 64;

{$IF DEFINED(HERETIC)}
type
  chaninfo_t = record
    id: integer;
    priority: integer;
    name: string;
    mo: Pmobj_t;
    distance: integer;
  end;
  Pchaninfo_t = ^chaninfo_t;

  soundinfo_t = record
    numchannels: integer;
    musicvolume: integer;
    soundvolume: integer;
    chan: array[0..MAX_NUMCHANNELS - 1] of chaninfo_t;
  end;
  Psoundinfo_t = ^soundinfo_t;

{$ELSEIF DEFINED(HEXEN)}
type
  chaninfo_t = record
    id: integer;
    priority: integer;
    name: string;
    mo: Pmobj_t;
    distance: integer;
  end;
  Pchaninfo_t = ^chaninfo_t;

  soundinfo_t = record
    numchannels: integer;
    musicvolume: integer;
    soundvolume: integer;
    chan: array[0..MAX_NUMCHANNELS - 1] of chaninfo_t;
  end;
  Psoundinfo_t = ^soundinfo_t;

{$ENDIF}
//==============================================================================
//
// S_DefaultMusicForMap
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSoundRoutines = class sealed
  public
    // issue #277: the former unit variables first, in their order; the initialized ones as writable typed
    // constants ({$J+} of Doom32.inc)
    const
      // These are not used, but should be (menu).
      // Maximum volume of a sound effect.
      // Internal default is max out of 0-15.
      snd_SfxVolume: integer = 15;
      // Maximum volume of music. Useless so far.
      snd_MusicVolume: integer = 15;
{$IFDEF STRIFE}
      snd_VoiceVolume: integer = 15;
{$ENDIF}
      full_sounds: boolean = true;
    class var
      usemp3: boolean;
      preferemp3namesingamedirectory: boolean;
      useexternalwav: boolean;
      preferewavnamesingamedirectory: boolean;
    // following is set
    //  by the defaults code in M_misc:
    // number of channels available
      numChannels: integer;
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      miditempo: integer = 160;
    class var
{$IFDEF STRIFE}
      disable_voices: boolean;
{$ENDIF}
  public
    //==============================================================================
    //
    // S_ConfigureSound
    //
    // The way to make the player of the sound effects, given by the composition root
    // (ComposeEngine); without it S_InitSoundDevice stops with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Stores the factory that creates the sound effects player; the composition root calls it at start. Without it
    ///   S_InitSoundDevice stops the game with I_Error.
    /// </summary>
    class procedure S_ConfigureSound(const AFactory: TSfxPlayerFactory); static;

    //==============================================================================
    //
    // S_ConfigureMusic
    //
    // The player of the music, given by the composition root (ComposeEngine); without it
    // S_InitMusicDevice stops with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Stores the music player used by the engine; given by the composition root. Without it S_InitMusicDevice
    ///   stops the game with I_Error.
    /// </summary>
    class procedure S_ConfigureMusic(const APlayer: IMusicPlayer); static;

    //==============================================================================
    //
    // S_InitSoundDevice
    //
    // Makes the player of the sound effects (without a device with -nosound). Called by
    // I_Init at program start (it was I_InitSound).
    //
    //==============================================================================
    /// <summary>
    ///   Creates the sound effects player with the configured factory, without an audio device when -nosound is on
    ///   the command line, and resets the data pointer of every S_sfx entry. An audio device error stops the game
    ///   with I_Error. It replaces the old I_InitSound.
    /// </summary>
    class procedure S_InitSoundDevice; static;

    //==============================================================================
    //
    // S_ShutDownSoundDevice
    //
    // Releases the player of the sound effects and the cache of the samples at program
    // termination (it was I_ShutDownSound).
    //
    //==============================================================================
    /// <summary>
    ///   Shuts the sound effects player down, releases it (the cache of the samples goes with it) and then calls
    ///   S_ShutDownSound. Replaces the old I_ShutDownSound at program termination.
    /// </summary>
    class procedure S_ShutDownSoundDevice; static;

    //==============================================================================
    //
    // S_InitMusicDevice
    //
    // Starts the backends of the music (it was I_InitMusic).
    //
    //==============================================================================
    /// <summary>
    ///   Initializes the configured music player (the music backends); stops with I_Error if no player was
    ///   configured. Replaces I_InitMusic.
    /// </summary>
    class procedure S_InitMusicDevice; static;

    //==============================================================================
    //
    // S_ShutDownMusicDevice
    //
    // Stops the backends of the music (it was I_ShutDownMusic).
    //
    //==============================================================================
    /// <summary>
    ///   Shuts the music player down if there is one. Replaces I_ShutDownMusic.
    /// </summary>
    class procedure S_ShutDownMusicDevice; static;

    //==============================================================================
    //
    // S_ProcessMusic
    //
    // Gives the playing song its time, every frame (it was I_ProcessMusic).
    //
    //==============================================================================
    /// <summary>
    ///   Called every frame: lets the music player process the song that is playing (feeding events or buffers). Does
    ///   nothing without a player. Replaces I_ProcessMusic.
    /// </summary>
    class procedure S_ProcessMusic; static;

    //==============================================================================
    //
    // S_ConfigureExternalMusic
    //
    // The cache of the external songs (MOD, S3M, IT, XM next to the WAD) is given by the
    // composition root (ComposeEngine); without it S_Init stops with I_Error.
    //
    //==============================================================================
    /// <summary>
    ///   Stores the cache of external songs (MOD, S3M, IT, XM files next to the WAD), given by the composition root;
    ///   S_Init clears it and S_ShutDownSound clears it again.
    /// </summary>
    class procedure S_ConfigureExternalMusic(const ACache: IExternalMusicCache); static;

    //==============================================================================
    // S_Init
    //
    // Initializes sound stuff, including volume
    // Sets channels, SFX and music volume,
    //  allocates channel buffer, sets S_sfx lookup.
    //
    //==============================================================================
{$IF ((DEFINED(DOOM)))}
    /// <summary>
    ///   Doom version: prints the default volumes, clears the external music cache, sets the sfx and music volumes,
    ///   fills the distance attenuation parameters, allocates the sound channels and the origin objects in zone
    ///   memory (the count limited between MIN and MAX), frees all channels and marks the sounds as not cached.
    ///   Registers the console commands usemp3, useexternalwav and miditempo.
    /// </summary>
    class procedure S_Init(ASfxVolume: integer; AMusicVolume: integer); static;

    //==============================================================================
    //
    // S_InitDEHExtraSounds
    //
    //==============================================================================
    /// <summary>
    ///   Doom only: unless -NODEHEXTRA is given, defines the DEHEXTRA sounds 500 to 699 (names fre000 to fre199,
    ///   priority 127, no lump yet) and sets the number of sounds to 700.
    /// </summary>
    class procedure S_InitDEHExtraSounds; static;

{$ENDIF}
{$IF ((NOT ((DEFINED(DOOM)))) AND (DEFINED(STRIFE)))}
    /// <summary>
    ///   Strife version: same initialization as the Doom one (channels, attenuation, volumes, console commands) but
    ///   it also takes the voice volume and sets it.
    /// </summary>
    class procedure S_Init(ASfxVolume: integer; AMusicVolume: integer; AVoiceVolume: integer); static;

{$ENDIF}
{$IF (NOT ((DEFINED(DOOM))) AND NOT ((NOT ((DEFINED(DOOM)))) AND (DEFINED(STRIFE))))}
    /// <summary>
    ///   Heretic and Hexen version: initializes the sound system with the default sfx and music volumes, the
    ///   attenuation parameters, the channel table and the console commands, like the Doom one but without DEHEXTRA
    ///   or voices.
    /// </summary>
    class procedure S_Init(ASfxVolume: integer; AMusicVolume: integer); static;

{$ENDIF}
    //==============================================================================
    //
    // S_ShutDownSound
    //
    //==============================================================================
    /// <summary>
    ///   Frees the random sound lists and clears the cache of external music. Called at program termination and by
    ///   S_ShutDownSoundDevice.
    /// </summary>
    class procedure S_ShutDownSound; static;

    //==============================================================================
    // S_Start
    //
    // Per level startup code.
    // Kills playing sounds at start of level,
    //  determines music if any, changes music.
    //
    //==============================================================================
    /// <summary>
    ///   Per level start: stops every playing sound channel, clears the music paused flag, chooses the default music
    ///   of the current episode and map (or of the map only in Hexen and Strife) and starts it looping with
    ///   S_ChangeMusic.
    /// </summary>
    class procedure S_Start; static;

    //==============================================================================
    // S_StartSound
    //
    // Start sound for thing at <origin>
    //  using <sound_id> from sounds.h
    //
    //==============================================================================
    /// <summary>
    ///   Plays sound number sfx_id for origin at the current sound effects volume; origin is a mobj or nil for a
    ///   sound heard at full volume everywhere. Calls S_StartSoundAtVolume.
    /// </summary>
    class procedure S_StartSound(AOrigin: pointer; ASfxId: integer); overload; static;

    //==============================================================================
    //
    // S_StartSound
    //
    //==============================================================================
    /// <summary>
    ///   Same as the numeric version but the sound is given by its name in the sounds table (looked up with
    ///   S_GetSoundNumForName), played at the current sfx volume.
    /// </summary>
    class procedure S_StartSound(AOrigin: pointer; const ASndname: string); overload; static;

    //==============================================================================
    // S_StartSoundAtVolume
    //
    // Will start a sound at a given volume.
    //
    //==============================================================================
    /// <summary>
    ///   Core routine that starts a sound: checks the number, applies the link volume and pitch of the sfx, adjusts
    ///   volume and stereo separation from the position of the origin relative to the console player (silent if too
    ///   far), randomizes the pitch in the games that do so, stops the previous sound of the same origin, gets a
    ///   channel and the sample lump, and starts it.
    /// </summary>
    class procedure S_StartSoundAtVolume(AOriginP: pointer; ASfxId: integer; AVolume: integer); static;

{$IF (DEFINED(STRIFE))}
    //==============================================================================
    // S_StartVoice
    //
    // Voice volume
    //
    //==============================================================================
    /// <summary>
    ///   Strife only: plays the voice (speech) sound called sndname with no origin at the voice volume, unless voices
    ///   are disabled or the lump is not in the WAD; it sets the sound priority to 2.
    /// </summary>
    class procedure S_StartVoice(const ASndname: string); static;

    //==============================================================================
    //
    // S_StartVoiceAtVolume
    //
    //==============================================================================
    /// <summary>
    ///   Strife only: like S_StartSoundAtVolume but for voices, limited by the voice volume. Does nothing when voices
    ///   are disabled or in deathmatch, and always stops the previous sound of the same origin.
    /// </summary>
    class procedure S_StartVoiceAtVolume(AOriginP: pointer; ASfxId: integer; AVolume: integer); static;

{$ENDIF}
    //==============================================================================
    //
    // S_UnlinkSound
    //
    //==============================================================================
    /// <summary>
    ///   Detaches the sound of mobj origin from it before the mobj is removed: the channel then uses a copy of the
    ///   position of the mobj (sobjs array), so the sound can finish playing at that place.
    /// </summary>
    class procedure S_UnlinkSound(AOrigin: Pmobj_t); static;

    //==============================================================================
    // S_StopSound
    //
    // Stop sound for thing at <origin>
    //
    //==============================================================================
    /// <summary>
    ///   Stops the first channel that is playing a sound for origin and frees it. Does nothing if there is none.
    /// </summary>
    class procedure S_StopSound(AOrigin: pointer); static;

{$IF (DEFINED(HEXEN))}
    //==============================================================================
    // S_StopAllSounds
    //
    // Stop all sounds
    //
    //==============================================================================
    /// <summary>
    ///   Hexen only: stops and frees every sound channel.
    /// </summary>
    class procedure S_StopAllSounds; static;

{$ENDIF}
    //==============================================================================
    // S_StartMusic
    //
    // Start music using <music_id> from sounds.h
    //
    //==============================================================================
    /// <summary>
    ///   Starts song number music_id once, without looping, through S_ChangeMusic.
    /// </summary>
    class procedure S_StartMusic(AMusicId: integer); static;

    //==============================================================================
    // S_ChangeMusic
    //
    // Start music using <music_id> from sounds.h,
    //  and set whether looping
    //
    //==============================================================================
    /// <summary>
    ///   Changes to song musicnum (looping if asked). Stops with I_Error on a bad number; if the song or one with the
    ///   same name is already playing nothing happens, otherwise the previous song is replaced.
    /// </summary>
    class procedure S_ChangeMusic(AMusicnum: integer; ALooping: boolean); static;

    //==============================================================================
    // S_StopMusic
    //
    // Stops the music fer sure.
    //
    //==============================================================================
    /// <summary>
    ///   Stops the current song: resumes it first if paused, unregisters it from the music player, frees its data
    ///   (zone block or MP3 stream) and clears the playing song. Does nothing if no song plays.
    /// </summary>
    class procedure S_StopMusic; static;

    //==============================================================================
    // S_PauseSound
    //
    // Stop and resume music, during game PAUSE.
    //
    //==============================================================================
    /// <summary>
    ///   Pauses the current song through the music player and sets the paused flag; used while the game is paused.
    ///   Does nothing if no song plays or it is already paused.
    /// </summary>
    class procedure S_PauseSound; static;

    //==============================================================================
    //
    // S_ResumeSound
    //
    //==============================================================================
    /// <summary>
    ///   Resumes the paused song and clears the paused flag. Does nothing if no song is paused.
    /// </summary>
    class procedure S_ResumeSound; static;

    //==============================================================================
    // S_UpdateSounds
    //
    // Updates music & sounds
    //
    //==============================================================================
    /// <summary>
    ///   Called every tic with the listener mobj: for each playing channel it recomputes volume, pitch and stereo
    ///   separation by distance and angle to the listener and updates the player, and frees the channels that
    ///   finished or became inaudible. Hexen also updates the active sound sequences.
    /// </summary>
    class procedure S_UpdateSounds(AListenerP: pointer); static;

    //==============================================================================
    //
    // S_SetMusicVolume
    //
    //==============================================================================
    /// <summary>
    ///   Sets the music volume (0 to 15) on the music player and in snd_MusicVolume; a value out of range is reported
    ///   as a developer error and replaced with 8.
    /// </summary>
    class procedure S_SetMusicVolume(AVolume: integer); static;

    //==============================================================================
    //
    // S_SetSfxVolume
    //
    //==============================================================================
    /// <summary>
    ///   Sets snd_SfxVolume, valid range 0 to 15 in Doom and 0 to 127 in the other games; an out of range value gives
    ///   a warning and the default (15 or 64).
    /// </summary>
    class procedure S_SetSfxVolume(AVolume: integer); static;

{$IF (DEFINED(STRIFE))}
    // S_SetVoiceVolume
    //
    //==============================================================================
    /// <summary>
    ///   Strife only: sets snd_VoiceVolume (0 to 127); an out of range value gives a warning and the default 64.
    /// </summary>
    class procedure S_SetVoiceVolume(AVolume: integer); static;

{$ENDIF}
    // S_PrecacheSounds
    //
    //==============================================================================
    /// <summary>
    ///   Walks the active thinkers, collects the sounds of the info of every mobj (see, attack, pain, death, active,
    ///   melee, custom and rip sounds) and loads those sample lumps in the cache (PU_SOUND), printing the memory
    ///   used.
    /// </summary>
    class procedure S_PrecacheSounds; static;

{$IF ((DEFINED(HERETIC)))}
    //==============================================================================
    //
    // S_GetChannelInfo
    //
    //==============================================================================
    /// <summary>
    ///   Heretic only: fills the sound info record with the number of channels, the music and sound volumes and, for
    ///   each channel, the lump id, priority, name, origin mobj and distance from the view (or empty values for a
    ///   free channel). Used by the sound info screen.
    /// </summary>
    class procedure S_GetChannelInfo(ASoundInfo: Psoundinfo_t); static;

{$ENDIF}
{$IF ((NOT ((DEFINED(HERETIC)))) AND (DEFINED(HEXEN)))}
    //==============================================================================
    //
    // S_GetChannelInfo
    //
    //==============================================================================
    /// <summary>
    ///   Hexen only: fills the sound info record with the channel count, the music and sound volumes and the state of
    ///   each channel (lump, priority, name, origin and distance to the view), for the sound info display.
    /// </summary>
    class procedure S_GetChannelInfo(ASoundInfo: Psoundinfo_t); static;

    //==============================================================================
    //
    // S_GetSoundPlayingInfo
    //
    //==============================================================================
    /// <summary>
    ///   Hexen only: returns True if mobj has a channel that plays sound sound_id and is still audible, which scripts
    ///   and the sound sequences use to avoid restarting the same sound.
    /// </summary>
    class function S_GetSoundPlayingInfo(AMobj: Pmobj_t; ASoundId: integer): boolean; static;

{$ENDIF}
{$IF ((DEFINED(HEXEN) OR DEFINED(STRIFE)))}
    /// <summary>
    ///   Hexen and Strife: returns the number of the default song of map, using the MAPINFO music in Strife and the
    ///   Hexen table.
    /// </summary>
    class function S_DefaultMusicForMap(const AMap: integer): integer; static;

{$ENDIF}
{$IF (NOT ((DEFINED(HEXEN) OR DEFINED(STRIFE))))}
    /// <summary>
    ///   Doom and Heretic: returns the number of the default song of the episode and map, taking the MAPINFO music
    ///   number into account when the map has one, and the commercial or episode tables of the game otherwise.
    /// </summary>
    class function S_DefaultMusicForMap(const AEpisode, AMap: integer): integer; static;

{$ENDIF}
  end;

implementation

uses
  DelphiDoom.Console.Numbers,
  c_cmds,
  d_player,
  d_think,
  g_game,
  i_system,
  info_h,
  DelphiDoom.Audio.Types,
  DelphiDoom.MapInfo.DefaultMusic,
  DelphiDoom.Audio.SfxAttenuation,
  DelphiDoom.Audio.ChannelPicker,
  DelphiDoom.Audio.ExternalMusicNames,
  m_argv,
  m_fixed,
  m_rnd,
  m_misc,
  p_mobj,
  p_tick,
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  p_local,
  p_maputl,
{$ENDIF}
  r_defs,
  sounddata,
  sounds,
{$IFDEF HEXEN}
  s_sndseq,
{$ENDIF}
  z_zone,
  w_folders,
  w_wad,
  w_pak,
  doomdef,
  r_main,
  tables,
  doomstat;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TSoundServicesData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root (S_ConfigureExternalMusic)
      sound_externalmusic: IExternalMusicCache = nil;
      // given by the composition root (S_ConfigureSound, S_ConfigureMusic)
      sound_sfxfactory: TSfxPlayerFactory = nil;
      sound_music: IMusicPlayer = nil;
      // made by S_InitSoundDevice
      sound_sfx: ISfxPlayer = nil;
  end;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 12): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSoundLocalRoutines = class sealed
  public
    class function S_RegisterSong(AData: pointer; ASize: integer): integer; static;
    class function S_GetSfxLumpNum(ASfxinfo: Psfxinfo_t): integer; static;
    class function S_StartSfx(AId: integer; AVol: integer; ASep: integer; APitch: integer;
      APriority: integer): integer; static;
    class function S_SfxIsPlaying(AHandle: integer): boolean; static; inline;
    class procedure S_SetUseExternalWav(const ANewu: boolean); static;
    class function S_ExternalMusicCache: IExternalMusicCache; static;
    class function S_TryLoadExternalMusic(AMusic: Pmusicinfo_t): boolean; static;
    class procedure S_CmdUseMP3(const AParm1: string = ''); static;
    class procedure S_CmdUseExternalWav(const AParm: string = ''); static;
    class procedure S_CmdMidiTempo(const AParm1: string = ''); static;
    class procedure S_DoChangeMusic(AMusic: Pmusicinfo_t; ALooping: boolean); static;
    class procedure S_StopChannel(ACnum: integer); static;
    class function S_AdjustSoundParams(AListener: Pmobj_t; ASource: Pmobj_t;
      AVol: Pinteger; ASep: Pinteger; APitch: Pinteger): boolean; static;
    class function S_ChannelPriority(ASound: pointer): integer; static;
    class function S_GetChannel(AOrigin: pointer; ASfxinfo: Psfxinfo_t): integer; static;
  end;

//==============================================================================
//
// S_ConfigureSound
//
//==============================================================================
class procedure TSoundRoutines.S_ConfigureSound(const AFactory: TSfxPlayerFactory);
begin
  TSoundServicesData.sound_sfxfactory := AFactory;
end;

//==============================================================================
//
// S_ConfigureMusic
//
//==============================================================================
class procedure TSoundRoutines.S_ConfigureMusic(const APlayer: IMusicPlayer);
begin
  TSoundServicesData.sound_music := APlayer;
end;

//==============================================================================
//
// S_InitSoundDevice
//
//==============================================================================
class procedure TSoundRoutines.S_InitSoundDevice;
var
  LI: integer;
begin
  if not Assigned(TSoundServicesData.sound_sfxfactory) then
    I_Error('I_InitSound(): the sound was not configured');

  try
    TSoundServicesData.sound_sfx := TSoundServicesData.sound_sfxfactory(TArgvRoutines.M_CheckParm('-nosound') = 0);
  except
    on E: EAudioDeviceException do
      I_Error('%s', [E.Message]);
  end;

  for LI := 0 to TSoundDataState.numsfx - 1 do
    S_sfx[LI].data := nil;
end;

//==============================================================================
//
// S_ShutDownSoundDevice
//
//==============================================================================
class procedure TSoundRoutines.S_ShutDownSoundDevice;
begin
  if Assigned(TSoundServicesData.sound_sfx) then
  begin
    TSoundServicesData.sound_sfx.Shutdown;
    // the cache of the samples goes with the player
    TSoundServicesData.sound_sfx := nil;
  end;

  S_ShutDownSound;
end;

//==============================================================================
//
// S_InitMusicDevice
//
//==============================================================================
class procedure TSoundRoutines.S_InitMusicDevice;
begin
  if not Assigned(TSoundServicesData.sound_music) then
    I_Error('I_InitMusic(): the music was not configured');
  TSoundServicesData.sound_music.Initialize;
end;

//==============================================================================
//
// S_ShutDownMusicDevice
//
//==============================================================================
class procedure TSoundRoutines.S_ShutDownMusicDevice;
begin
  if Assigned(TSoundServicesData.sound_music) then
    TSoundServicesData.sound_music.Shutdown;
end;

//==============================================================================
//
// S_ProcessMusic
//
//==============================================================================
class procedure TSoundRoutines.S_ProcessMusic;
begin
  if Assigned(TSoundServicesData.sound_music) then
    TSoundServicesData.sound_music.Process;
end;

//==============================================================================
//
// S_RegisterSong
//
// The handle of a song; 0 before the music is configured (as I_RegisterSong did)
//
//==============================================================================
class function TSoundLocalRoutines.S_RegisterSong(AData: pointer; ASize: integer): integer;
begin
  if Assigned(TSoundServicesData.sound_music) then
    result := TSoundServicesData.sound_music.Register(AData, ASize)
  else
    result := 0;
end;

//==============================================================================
//
// S_GetSfxLumpNum
//
// Retrieve the raw data lump index for a given SFX name (it was I_GetSfxLumpNum).
//
//==============================================================================
class function TSoundLocalRoutines.S_GetSfxLumpNum(ASfxinfo: Psfxinfo_t): integer;
var
  LNamebuf: string;
begin
{$IFNDEF HEXEN}
  // JVAL: 20171216 - Fix links
  if Assigned(ASfxinfo.link) then
    ASfxinfo := ASfxinfo.link;
{$ENDIF}

  result := -1;

  TDelphiRoutines.sprintf(LNamebuf, 'ds%s', [ASfxinfo.name]);
  if Length(LNamebuf) <= 8 then
    result := TWadRoutines.W_CheckNumForName(LNamebuf);

  if result = -1 then // JVAL, search without the ds prefix
    result := TWadRoutines.W_CheckNumForName(ASfxinfo.name);
end;

//==============================================================================
//
// S_StartSfx
//
// Starts a sound in a channel of the player (it was I_StartSound): a problem of the
// developer is a I_DevError, an impossible state of the player a I_Error. Pitch and
// priority are not used by the mixing, as before.
//
//==============================================================================
class function TSoundLocalRoutines.S_StartSfx(AId: integer; AVol: integer; ASep: integer; APitch: integer;
  APriority: integer): integer;
begin
  result := 0;
  if not Assigned(TSoundServicesData.sound_sfx) then
    exit;

  try
    result := TSoundServicesData.sound_sfx.Start(AId, AVol, ASep);
  except
    on E: ESfxStartException do
    begin
      I_DevError('%s', [E.Message]);
      result := 0;
    end;
    on E: ESfxFatalException do
      I_Error('%s', [E.Message]);
  end;
end;

//==============================================================================
//
// S_SfxIsPlaying
//
//==============================================================================
class function TSoundLocalRoutines.S_SfxIsPlaying(AHandle: integer): boolean;
begin
  result := (Assigned(TSoundServicesData.sound_sfx)) and TSoundServicesData.sound_sfx.IsPlaying(AHandle);
end;

//==============================================================================
//
// S_SetUseExternalWav
//
// The samples that were read change source: all of them are read again
//
//==============================================================================
class procedure TSoundLocalRoutines.S_SetUseExternalWav(const ANewu: boolean);
var
  LI: integer;
begin
  if ANewu <> TSoundRoutines.useexternalwav then
  begin
    TSoundRoutines.useexternalwav := ANewu;
    for LI := 0 to TSoundDataState.numsfx - 1 do
      if Assigned(S_sfx[LI].data) then
      begin
        TZoneRoutines.Z_Free(S_sfx[LI].data);
        S_sfx[LI].data := nil;
      end;
    if Assigned(TSoundServicesData.sound_sfx) then
      TSoundServicesData.sound_sfx.ForgetSounds;
  end;
end;

//==============================================================================
//
// S_ConfigureExternalMusic
//
//==============================================================================
class procedure TSoundRoutines.S_ConfigureExternalMusic(const ACache: IExternalMusicCache);
begin
  TSoundServicesData.sound_externalmusic := ACache;
end;

//==============================================================================
//
// S_ExternalMusicCache
//
//==============================================================================
class function TSoundLocalRoutines.S_ExternalMusicCache: IExternalMusicCache;
begin
  if not Assigned(TSoundServicesData.sound_externalmusic) then
    I_Error('S_ConfigureExternalMusic() was not called: the external music cannot be loaded');
  result := TSoundServicesData.sound_externalmusic;
end;

//==============================================================================
//
// S_TryLoadExternalMusic
//
// A MOD, S3M, IT or XM file with the name of the lump: the cache finds it and keeps it
//
//==============================================================================
class function TSoundLocalRoutines.S_TryLoadExternalMusic(AMusic: Pmusicinfo_t): boolean;
var
  LClip: IExternalMusicClip;
begin
  LClip := S_ExternalMusicCache.Find(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(AMusic.lumpnum)));
  if not Assigned(LClip) then
  begin
    result := false;
    exit;
  end;

  AMusic.data := LClip.Data;
  AMusic.handle := S_RegisterSong(AMusic.data, LClip.Size);
  result := true;
end;

// Purpose?
const
  snd_prefixen: array[0..11] of AnsiChar =
    ('P', 'P', 'A', 'S', 'S', 'S', 'M', 'M', 'M', 'S', 'S', 'S' );

  S_MAX_VOLUME = 127;

// when to clip out sounds
// Does not fit the large outdoor areas.
  S_CLIPPING_DIST = 1200 * $10000;

// Distance tp origin when sounds should be maxed out.
// This should relate to movement clipping resolution
// (see BLOCKMAP handling).
// Originally: (200*0x10000).
  S_CLOSE_DIST = 160 * $10000;
//  S_CLOSE_DIST = 200 * $10000;

  S_ATTENUATOR = (S_CLIPPING_DIST - S_CLOSE_DIST) div FRACUNIT;

// Adjustable by menu.
  NORM_PITCH = 128;
  NORM_PRIORITY = 64;
  NORM_SEP = 128;

{$IFDEF STRIFE}
  S_PITCH_PERTURB = 1;
{$ENDIF}
  S_STEREO_SWING = 96 * $10000;

type
  channel_t = record
    // sound information (if null, channel avail.)
    sfxinfo: Psfxinfo_t;

    // origin of sound
    origin: pointer;

    // handle of the sound being played
    handle: integer;
  end;
  Pchannel_t = ^channel_t;
  channel_tArray = packed array[0..$FFFF] of channel_t;
  Pchannel_tArray = ^channel_tArray;

// TSfxChannelPicker of Framework\Audio reads the channels as TSfxChannelSlot
{$IF SizeOf(channel_t) <> SizeOf(TSfxChannelSlot)}
  {$MESSAGE ERROR 'channel_t and TSfxChannelSlot must have the same layout'}
{$IFEND}

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSoundData = class sealed
  public
    class var
      // The constants and the tables of S_AdjustSoundParams, for TSfxAttenuation
      // (filled by S_Init)
      sound_attenuation: TSfxAttenuationRules;
      channels: Pchannel_tArray;
      // From Woof: [FG] removed map objects may finish their sounds
      sobjs: Pdegenmobj_tArray;
      // whether songs are mus_paused
      mus_paused: boolean;
      // music currently being played
      mus_playing: Pmusicinfo_t;
      looping_playing: boolean;
  end;

// the set of channels available

//==============================================================================
// S_GetChannel
//
// Internals.
//
//==============================================================================

//==============================================================================
//
// S_AdjustSoundParams
//
//==============================================================================

//==============================================================================
//
// S_StopChannel
//
//==============================================================================

//==============================================================================
//
// S_DoChangeMusic
//
//==============================================================================

//==============================================================================
//
// S_CmdUseMP3
//
//==============================================================================
class procedure TSoundLocalRoutines.S_CmdUseMP3(const AParm1: string = '');
var
  LNewu: boolean;
begin
  if AParm1 = '' then
  begin
    TDelphiRoutines.printf('Current setting: usemp3 = %s.'#13#10, [TMiscState.truefalseStrings[TSoundRoutines.usemp3]]);
    exit;
  end;

  LNewu := TConsoleNumbers.EvaluateBoolean(AParm1, TSoundRoutines.usemp3);
  if LNewu <> TSoundRoutines.usemp3 then
  begin
    TSoundRoutines.usemp3 := LNewu;
    if Assigned(TSoundData.mus_playing) then
      S_DoChangeMusic(TSoundData.mus_playing, TSoundData.looping_playing);
  end;
  S_CmdUseMP3;
end;

//==============================================================================
//
// S_CmdUseExternalWav
//
//==============================================================================
class procedure TSoundLocalRoutines.S_CmdUseExternalWav(const AParm: string = '');
begin
  if AParm = '' then
  begin
    TDelphiRoutines.printf('Current setting: useexternalwav = %s.'#13#10, [TMiscState.truefalseStrings[TSoundRoutines.useexternalwav]]);
    exit;
  end;

  S_SetUseExternalWav(TConsoleNumbers.EvaluateBoolean(AParm, TSoundRoutines.useexternalwav));
  S_CmdUseExternalWav;
end;

//==============================================================================
//
// S_CmdMidiTempo
//
//==============================================================================
class procedure TSoundLocalRoutines.S_CmdMidiTempo(const AParm1: string = '');
var
  LNewt: integer;
begin
  if AParm1 = '' then
  begin
    TDelphiRoutines.printf('Current setting: miditempo = %d'#13#10, [TSoundRoutines.miditempo]);
    exit;
  end;

  LNewt := TDelphiRoutines.atoi(AParm1);
  if (LNewt > 0) and (LNewt < 256) then
  begin
    if LNewt <> TSoundRoutines.miditempo then
    begin
      TSoundRoutines.miditempo := LNewt;
      if Assigned(TSoundData.mus_playing) then
        S_DoChangeMusic(TSoundData.mus_playing, TSoundData.looping_playing);
    end;
    S_CmdMidiTempo;
  end
  else
    TDelphiRoutines.printf('Specify an integer number in [1..255]'#13#10);

end;

//==============================================================================
// S_Init
//
// Initializes sound stuff, including volume
// Sets channels, SFX and music volume,
//  allocates channel buffer, sets S_sfx lookup.
//
//==============================================================================
{$IFDEF STRIFE}
class procedure TSoundRoutines.S_Init(ASfxVolume: integer; AMusicVolume: integer; AVoiceVolume: integer);
{$ELSE}
class procedure TSoundRoutines.S_Init(ASfxVolume: integer; AMusicVolume: integer);
{$ENDIF}
var
  LI: integer;
begin
{$IF DEFINED(DOOM)}
  TDelphiRoutines.printf('S_Init: default sfx volume %d'#13#10, [ASfxVolume]);
{$ELSEIF DEFINED(STRIFE)}
  TDelphiRoutines.printf('S_Init:'#13#10);
  TDelphiRoutines.printf('  default sfx volume %d'#13#10, [ASfxVolume]);
  TDelphiRoutines.printf('  default voice volume %d'#13#10, [AVoiceVolume]);
  TDelphiRoutines.printf('  default music volume %d'#13#10, [AMusicVolume]);
{$ELSE}
  TDelphiRoutines.printf('S_Init:'#13#10);
  TDelphiRoutines.printf('  default sfx volume %d'#13#10, [ASfxVolume]);
  TDelphiRoutines.printf('  default music volume %d'#13#10, [AMusicVolume]);
{$ENDIF}

  TSoundLocalRoutines.S_ExternalMusicCache.Clear;

  S_SetSfxVolume(ASfxVolume);
  // No music with Linux - another dummy.
  S_SetMusicVolume(AMusicVolume);
{$IFDEF STRIFE}

  S_SetVoiceVolume(AVoiceVolume);
{$ENDIF}

  TSoundData.sound_attenuation.ClippingDistance := S_CLIPPING_DIST;
  TSoundData.sound_attenuation.CloseDistance := S_CLOSE_DIST;
  TSoundData.sound_attenuation.Attenuator := S_ATTENUATOR;
  TSoundData.sound_attenuation.NormalSeparation := NORM_SEP;
  TSoundData.sound_attenuation.StereoSwing := S_STEREO_SWING;
  TSoundData.sound_attenuation.PointToAngle := @TRendererMain.R_PointToAngle2;
  TSoundData.sound_attenuation.FineSine := PSfxSineTable(TEngineTableRoutines.finesine);

  // Allocating the internal channels for mixing
  // (the maximum numer of sounds rendered
  // simultaneously) within zone memory.
  if numChannels < MIN_NUMCHANNELS then
    numChannels := MIN_NUMCHANNELS; // JVAL: Set the minimum number of channels

  if numChannels > MAX_NUMCHANNELS then
    numChannels := MAX_NUMCHANNELS; // JVAL: Set the maximum number of channels

  TSoundData.channels := TZoneRoutines.Z_Malloc(numChannels * SizeOf(channel_t), PU_STATIC, nil);
  // From Woof: [FG] removed map objects may finish their sounds
  TSoundData.sobjs := TZoneRoutines.Z_Malloc(numChannels * SizeOf(degenmobj_t), PU_STATIC, nil);

  // Free all channels for use
  for LI := 0 to numChannels - 1 do
{$IFDEF HEXEN}
  begin
{$ENDIF}
    TSoundData.channels[LI].sfxinfo := nil;
{$IFDEF HEXEN}
    TSoundData.channels[LI].origin := nil;
  end;
{$ENDIF}

  // no sounds are playing, and they are not mus_paused
  TSoundData.mus_paused := false;

  // Note that sounds have not been cached (yet).
  for LI := 1 to TSoundDataState.numsfx - 1 do
  begin
    S_sfx[LI].lumpnum := -1;
    S_sfx[LI].usefulness := -1;
  end;

  TConsoleCommandRoutines.C_AddCmd('usemp3', @TSoundLocalRoutines.S_CmdUseMP3);
  TConsoleCommandRoutines.C_AddCmd('useexternalwav', @TSoundLocalRoutines.S_CmdUseExternalWav);
  TConsoleCommandRoutines.C_AddCmd('miditempo', @TSoundLocalRoutines.S_CmdMidiTempo);
end;

//==============================================================================
//
{$IFDEF DOOM}
// S_InitDEHExtraSounds
//
//==============================================================================
class procedure TSoundRoutines.S_InitDEHExtraSounds;
var
  LI: integer;
begin
  // JVAL: 20210109 - DEHEXTRA sounds 500-699
  if TArgvRoutines.M_CheckParm('-NODEHEXTRA') = 0 then
  begin
    for LI := 500 to 699 do
    begin
      S_sfx[LI].name := 'fre' + TDelphiRoutines.IntToStrZfill(3, LI - 500);
      S_sfx[LI].priority := 127;
      S_sfx[LI].lumpnum := -1;
    end;
    TSoundDataState.numsfx := 700;
  end;
end;

//==============================================================================
//
{$ENDIF}
// S_ShutDownSound
//
//==============================================================================
class procedure TSoundRoutines.S_ShutDownSound;
begin
  TSoundsRoutines.S_FreeRandomSoundLists;
  if Assigned(TSoundServicesData.sound_externalmusic) then
    TSoundServicesData.sound_externalmusic.Clear;
end;

//==============================================================================
//
// S_DefaultMusicForMap
//
//==============================================================================
{$IF DEFINED(HEXEN) OR DEFINED(STRIFE)}
class function TSoundRoutines.S_DefaultMusicForMap(const AMap: integer): integer;
{$ELSE}
class function TSoundRoutines.S_DefaultMusicForMap(const AEpisode, AMap: integer): integer;
{$ENDIF}
{$IFNDEF HEXEN}
var
  LMapinfomusic: integer;
{$ENDIF}
begin
{$IFNDEF HEXEN}
  LMapinfomusic := 0;
  if Assigned(TGameSession.GameMapInfo) then
    LMapinfomusic := TGameSession.GameMapInfo.musicnum;
{$ENDIF}
{$IF DEFINED(HERETIC)}
  result := TDefaultMusic.Heretic(LMapinfomusic, AEpisode, AMap, Ord(mus_e1m1));
{$ELSEIF DEFINED(HEXEN)}
  result := TDefaultMusic.Hexen(AMap, Ord(mus_map01));
{$ELSEIF DEFINED(STRIFE)}
  result := TDefaultMusic.Strife(LMapinfomusic, AMap);
{$ELSE}
  result := TDefaultMusic.Doom(LMapinfomusic, TGameStatState.gamemode = commercial, AEpisode, AMap, Ord(mus_e1m1), Ord(mus_runnin),
    [Ord(mus_e3m4), Ord(mus_e3m2), Ord(mus_e3m3), Ord(mus_e1m5), Ord(mus_e2m7),
     Ord(mus_e2m4), Ord(mus_e2m6), Ord(mus_e2m5), Ord(mus_e1m9)]);
{$ENDIF}end;

//==============================================================================
// S_Start
//
// Per level startup code.
// Kills playing sounds at start of level,
//  determines music if any, changes music.
//
//==============================================================================
class procedure TSoundRoutines.S_Start;
var
  LCnum: integer;
  LMnum: integer;
begin
  // kill all playing sounds at start of level
  //  (trust me - a good idea)
  for LCnum := 0 to numChannels - 1 do
    if Assigned(TSoundData.channels[LCnum].sfxinfo) then
      TSoundLocalRoutines.S_StopChannel(LCnum);

  // start new music for the level
  TSoundData.mus_paused := false;

{$IF DEFINED(HEXEN) OR DEFINED(STRIFE)}
  LMnum := S_DefaultMusicForMap(TGameSession.GameMap);
{$ELSE}
  LMnum := S_DefaultMusicForMap(TGameSession.GameEpisode, TGameSession.GameMap);
{$ENDIF}

  S_ChangeMusic(LMnum, true);
end;

//==============================================================================
//
// S_StartSoundAtVolume
//
//==============================================================================
class procedure TSoundRoutines.S_StartSoundAtVolume(AOriginP: pointer; ASfxId: integer; AVolume: integer);
var
  LRc: boolean;
  LSep: integer;
  LPitch: integer;
  LPriority: integer;
  LSfx: Psfxinfo_t;
  LCnum: integer;
  LOrigin: Pmobj_t;
begin
  LOrigin := Pmobj_t(AOriginP);

  // check for bogus sound #
  if (ASfxId < 1) or (ASfxId > TSoundDataState.numsfx) then
  begin
    I_DevWarning('S_StartSoundAtVolume(): Bad sfx #: %d'#13#10, [ASfxId]);
    exit;
  end;

  LSfx := @S_sfx[ASfxId];

  // Initialize sound parameters
{$IFDEF HEXEN}
  LPitch := NORM_PITCH;
  LPriority := LSfx.priority;
{$ELSE}
  if Assigned(LSfx.link) then
  begin
    LPitch := LSfx.pitch;
    LPriority := LSfx.priority;
    AVolume := AVolume + LSfx.volume;

    if AVolume < 1 then
      exit;

    if AVolume > TSoundRoutines.snd_SfxVolume then
      AVolume := TSoundRoutines.snd_SfxVolume;
  end
  else
  begin
    LPitch := NORM_PITCH;
    LPriority := NORM_PRIORITY;
  end;
{$ENDIF}

  // Check to see if it is audible,
  //  and if not, modify the params
  if (Assigned(LOrigin)) and (LOrigin <> TGameSession.Players[TGameSession.ConsolePlayer].mo) then
  begin
    LRc := TSoundLocalRoutines.S_AdjustSoundParams(TGameSession.Players[TGameSession.ConsolePlayer].mo, LOrigin,
           @AVolume,
           @LSep,
           @LPitch);

    if (LOrigin.x = TGameSession.Players[TGameSession.ConsolePlayer].mo.x) and
       (LOrigin.y = TGameSession.Players[TGameSession.ConsolePlayer].mo.y) then
      LSep := NORM_SEP;

    if not LRc then
      exit;
  end
  else
    LSep := NORM_SEP;
{$IF DEFINED(DOOM)}

  // hacks to vary the sfx pitches
  if (ASfxId >= Ord(sfx_sawup)) and
     (ASfxId <= Ord(sfx_sawhit)) then
  begin
    LPitch := TSfxAttenuation.PerturbPitch(LPitch, TEngineRandomRoutines.M_Random, 15);
  end
  else if (ASfxId <> Ord(sfx_itemup)) and
          (ASfxId <> Ord(sfx_tink)) then
  begin
    LPitch := TSfxAttenuation.PerturbPitch(LPitch, TEngineRandomRoutines.M_Random, 31);
  end;

  // kill old sound
  S_StopSound(LOrigin);
{$ELSEIF DEFINED(STRIFE)}

  if ASfxId <> Ord(sfx_itemup) then
  begin
    LPitch := TSfxAttenuation.PerturbPitch(LPitch, TEngineRandomRoutines.M_Random, 31);
  end;

  // kill old sound  [STRIFE] - nope!
//  S_StopSound(origin);
{$ELSE}

  // kill old sound
  S_StopSound(LOrigin);
{$ENDIF}

  // try to find a channel
  LCnum := TSoundLocalRoutines.S_GetChannel(LOrigin, LSfx);

  if LCnum < 0 then
  begin
    I_DevWarning('S_StartSoundAtVolume(): Can not find channel for sfx=%d'#13#10, [ASfxId]);
    exit;
  end;

  //
  // This is supposed to handle the loading/caching.
  // For some odd reason, the caching is done nearly
  //  each time the sound is needed?
  //

  // get lumpnum if necessary
  if LSfx.lumpnum < 0 then
  begin
    LSfx.lumpnum := TSoundLocalRoutines.S_GetSfxLumpNum(LSfx);

    // JVAL
    // Prevent crash, simply don't play the sound
    if LSfx.lumpnum < 0 then
    begin
      I_Warning('S_StartSoundAtVolume(): Sfx #: %d not found.'#13#10, [ASfxId]);
      exit;
    end;
  end;

  // increase the usefulness
  if LSfx.usefulness < 0 then
    LSfx.usefulness := 0; // JVAL ??? original was := 1
  LSfx.usefulness := LSfx.usefulness + 1;

  // Assigns the handle to one of the channels in the
  //  mix/output buffer.
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
  LPitch := 127 - (TEngineRandomRoutines.M_Random and 3) + (TEngineRandomRoutines.M_Random and 3);
{$ENDIF}
  TSoundData.channels[LCnum].handle := TSoundLocalRoutines.S_StartSfx(ASfxId, AVolume, LSep, LPitch, LPriority);
end;

//==============================================================================
//
// S_StartSound
//
//==============================================================================
class procedure TSoundRoutines.S_StartSound(AOrigin: pointer; ASfxId: integer);
begin
  S_StartSoundAtVolume(AOrigin, ASfxId, TSoundRoutines.snd_SfxVolume);
end;

//==============================================================================
//
// S_StartSound
//
//==============================================================================
class procedure TSoundRoutines.S_StartSound(AOrigin: pointer; const ASndname: string);
begin
  S_StartSoundAtVolume(AOrigin, TSoundsRoutines.S_GetSoundNumForName(ASndname), TSoundRoutines.snd_SfxVolume);
{$IFDEF STRIFE}
end;

//==============================================================================
//
// S_StartVoiceAtVolume
//
//==============================================================================
class procedure TSoundRoutines.S_StartVoiceAtVolume(AOriginP: pointer; ASfxId: integer; AVolume: integer);
var
  LRc: boolean;
  LSep: integer;
  LPitch: integer;
  LPriority: integer;
  LSfx: Psfxinfo_t;
  LCnum: integer;
  LOrigin: Pmobj_t;
begin
  if TSoundRoutines.disable_voices then
    exit;

// Disable voices in net game
  if TGameSession.DeathMatch <> 0 then
    exit;

  LOrigin := Pmobj_t(AOriginP);

  // check for bogus sound #
  if (ASfxId < 1) or (ASfxId > TSoundDataState.numsfx) then
  begin
    I_DevWarning('S_StartVoiceAtVolume(): Bad sfx #: %d'#13#10, [ASfxId]);
    exit;
  end;

  LSfx := @S_sfx[ASfxId];

  // Initialize sound parameters
  if Assigned(LSfx.link) then
  begin
    LPitch := LSfx.pitch;
    LPriority := LSfx.priority;
    AVolume := AVolume + LSfx.volume;

    if AVolume < 1 then
      exit;

    if AVolume > TSoundRoutines.snd_VoiceVolume then
      AVolume := TSoundRoutines.snd_VoiceVolume;
  end
  else
  begin
    LPitch := NORM_PITCH;
    LPriority := LSfx.priority;
  end;

  // Check to see if it is audible,
  //  and if not, modify the params
  if (Assigned(LOrigin)) and (LOrigin <> TGameSession.Players[TGameSession.ConsolePlayer].mo) then
  begin
    LRc := TSoundLocalRoutines.S_AdjustSoundParams(TGameSession.Players[TGameSession.ConsolePlayer].mo, LOrigin,
           @AVolume,
           @LSep,
           @LPitch);

    if (LOrigin.x = TGameSession.Players[TGameSession.ConsolePlayer].mo.x) and
       (LOrigin.y = TGameSession.Players[TGameSession.ConsolePlayer].mo.y) then
      LSep := NORM_SEP;

    if not LRc then
      exit;
  end
  else
    LSep := NORM_SEP;

  // kill old sound
  S_StopSound(LOrigin);

  // try to find a channel
  LCnum := TSoundLocalRoutines.S_GetChannel(LOrigin, LSfx);

  if LCnum < 0 then
    exit;

  //
  // This is supposed to handle the loading/caching.
  // For some odd reason, the caching is done nearly
  //  each time the sound is needed?
  //

  // get lumpnum if necessary
  if LSfx.lumpnum < 0 then
  begin
    LSfx.lumpnum := TSoundLocalRoutines.S_GetSfxLumpNum(LSfx);

    // JVAL
    // Prevent crash, simply don't play the sound
    if LSfx.lumpnum < 0 then
    begin
      I_Warning('S_StartVoiceAtVolume(): Sfx #: %d not found.'#13#10, [ASfxId]);
      exit;
    end;
  end;

  // increase the usefulness
  if LSfx.usefulness < 0 then
    LSfx.usefulness := 0; // JVAL ??? original was := 1
  LSfx.usefulness := LSfx.usefulness + 1;

  // Assigns the handle to one of the channels in the
  //  mix/output buffer.
  TSoundData.channels[LCnum].handle := TSoundLocalRoutines.S_StartSfx(ASfxId, AVolume, LSep, LPitch, LPriority);
end;

//==============================================================================
//
// S_StartVoice
//
//==============================================================================
class procedure TSoundRoutines.S_StartVoice(const ASndname: string);
var
  LId: integer;
begin
  if TSoundRoutines.disable_voices then
    exit;

  LId := TSoundsRoutines.S_GetSoundNumForName(ASndname);
  if (LId < 0) or (LId > TSoundDataState.numsfx) then
    exit;

  if TWadRoutines.W_CheckNumForName(S_sfx[LId].name) < 0 then
    exit;

  S_sfx[LId].priority := 2;

  S_StartSoundAtVolume(nil, LId, TSoundRoutines.snd_voiceVolume);
{$ENDIF}
end;

//==============================================================================
// S_UnlinkSound
//
// From Woof: [FG] removed map objects may finish their sounds
//
//==============================================================================
class procedure TSoundRoutines.S_UnlinkSound(AOrigin: Pmobj_t);
var
  LCnum: integer;
begin
  if not Assigned(AOrigin) then
    exit;

  for LCnum := 0 to numChannels - 1 do
    if (Assigned(TSoundData.channels[LCnum].sfxinfo)) and (TSoundData.channels[LCnum].origin = AOrigin) then
    begin
      TSoundData.sobjs[LCnum].x := AOrigin.x;
      TSoundData.sobjs[LCnum].y := AOrigin.y;
      TSoundData.sobjs[LCnum].z := AOrigin.z;
      TSoundData.channels[LCnum].origin := @TSoundData.sobjs[LCnum];
      exit;
    end;
end;

//==============================================================================
//
// S_StopSound
//
//==============================================================================
class procedure TSoundRoutines.S_StopSound(AOrigin: pointer);
var
  LCnum: integer;
begin
  for LCnum := 0 to numChannels - 1 do
  begin
    if (Assigned(TSoundData.channels[LCnum].sfxinfo)) and (TSoundData.channels[LCnum].origin = AOrigin) then
    begin
      TSoundLocalRoutines.S_StopChannel(LCnum);
      break;
    end;
  end;
end;

//==============================================================================
{$IFDEF HEXEN}
//
// S_StopAllSounds
//
//==============================================================================
class procedure TSoundRoutines.S_StopAllSounds;
var
  LI: integer;
begin
  for LI := 0 to numChannels - 1 do
    TSoundLocalRoutines.S_StopChannel(LI);
end;

//==============================================================================
{$ENDIF}
// S_PauseSound
//
// Stop and resume music, during game PAUSE.
//
//==============================================================================
class procedure TSoundRoutines.S_PauseSound;
begin
  if (Assigned(TSoundData.mus_playing)) and not TSoundData.mus_paused then
  begin
    if Assigned(TSoundServicesData.sound_music) then
      TSoundServicesData.sound_music.Pause(TSoundData.mus_playing.handle);
    TSoundData.mus_paused := true;
  end;
end;

//==============================================================================
//
// S_ResumeSound
//
//==============================================================================
class procedure TSoundRoutines.S_ResumeSound;
begin
  if (Assigned(TSoundData.mus_playing)) and TSoundData.mus_paused then
  begin
    if Assigned(TSoundServicesData.sound_music) then
      TSoundServicesData.sound_music.Resume(TSoundData.mus_playing.handle);
    TSoundData.mus_paused := false;
  end;
end;

//==============================================================================
// S_UpdateSounds
//
// Updates music & sounds
//
//==============================================================================
class procedure TSoundRoutines.S_UpdateSounds(AListenerP: pointer);
var
  LAudible: boolean;
  LCnum: integer;
  LVolume: integer;
  LSep: integer;
  LPitch: integer;
{$IFNDEF HEXEN}
  LSfx: Psfxinfo_t;
{$ENDIF}
  LC: Pchannel_t;
  LListener: Pmobj_t;
begin
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_UpdateActiveSequences;

{$ENDIF}
  LListener := Pmobj_t(AListenerP);

  for LCnum := 0 to numChannels - 1 do
  begin
    LC := @TSoundData.channels[LCnum];
{$IFNDEF HEXEN}
    LSfx := LC.sfxinfo;
{$ENDIF}

{$IFDEF HEXEN}
    if Assigned(LC.sfxinfo) then
{$ELSE}
    if Assigned(LSfx) then
{$ENDIF}
    begin
      if TSoundLocalRoutines.S_SfxIsPlaying(LC.handle) then
      begin
        // initialize parameters
        LVolume := TSoundRoutines.snd_SfxVolume;
        LPitch := NORM_PITCH;
        LSep := NORM_SEP;
{$IFNDEF HEXEN}

        if Assigned(LSfx.link) then
        begin
          LPitch := LSfx.pitch;
          LVolume := LVolume + LSfx.volume;
          if LVolume < 1 then
          begin
            TSoundLocalRoutines.S_StopChannel(LCnum);
            continue;
          end
          else if LVolume > TSoundRoutines.snd_SfxVolume then
          begin
            LVolume := TSoundRoutines.snd_SfxVolume;
          end;
        end;
{$ENDIF}

        // check non-local sounds for distance clipping
        //  or modify their params
        if (Assigned(LC.origin)) and (NativeInt(AListenerP) <> NativeInt(LC.origin)) then
        begin
          LAudible := TSoundLocalRoutines.S_AdjustSoundParams(LListener, LC.origin, @LVolume, @LSep, @LPitch);

          if not LAudible then
          begin
            TSoundLocalRoutines.S_StopChannel(LCnum);
          end
          else
            TSoundServicesData.sound_sfx.UpdateParams(LC.handle, LVolume, LSep);
        end
      end
      else
      begin
        // if channel is allocated but sound has stopped,
        //  free it
        TSoundLocalRoutines.S_StopChannel(LCnum);
      end;
    end;
  end;
end;

//==============================================================================
//
// S_SetMusicVolume
//
//==============================================================================
class procedure TSoundRoutines.S_SetMusicVolume(AVolume: integer);
begin
  if (AVolume < 0) or (AVolume > 15) then
  begin
    I_DevError('S_SetMusicVolume(): Attempt to set music volume at %d', [AVolume]);
    AVolume := 8;
  end;

  if Assigned(TSoundServicesData.sound_music) then
    TSoundServicesData.sound_music.SetVolume(AVolume);
  TSoundRoutines.snd_MusicVolume := AVolume;
end;

//==============================================================================
//
// S_SetSfxVolume
//
//==============================================================================
class procedure TSoundRoutines.S_SetSfxVolume(AVolume: integer);
begin
{$IFDEF DOOM}
  if (AVolume < 0) or (AVolume > 15) then
{$ELSE}
  if (AVolume < 0) or (AVolume > 127) then
{$ENDIF}
  begin
    I_Warning('S_SetSfxVolume(): Attempt to set sfx volume at %d', [AVolume]);
{$IFDEF DOOM}
    TSoundRoutines.snd_SfxVolume := 15;
{$ELSE}
    TSoundRoutines.snd_SfxVolume := 64;
{$ENDIF}
  end
  else
    TSoundRoutines.snd_SfxVolume := AVolume;
{$IFDEF STRIFE}
end;

//==============================================================================
//
// S_SetVoiceVolume
//
//==============================================================================
class procedure TSoundRoutines.S_SetVoiceVolume(AVolume: integer);
begin
  if (AVolume < 0) or (AVolume > 127) then
  begin
    I_Warning('S_SetVoiceVolume(): Attempt to set voice volume at %d', [AVolume]);
    TSoundRoutines.snd_VoiceVolume := 64;
  end
  else
    TSoundRoutines.snd_VoiceVolume := AVolume;
{$ENDIF}
end;

//==============================================================================
// S_StartMusic
//
// Starts some music with the music id found in sounds.h.
//
//==============================================================================
class procedure TSoundRoutines.S_StartMusic(AMusicId: integer);
begin
  S_ChangeMusic(AMusicId, false);
end;

//==============================================================================
//
// S_DoChangeMusic
//
//==============================================================================
class procedure TSoundLocalRoutines.S_DoChangeMusic(AMusic: Pmusicinfo_t; ALooping: boolean);
var
  LI: integer;
  LNamebuf: char8_t;
  LMp3filename: string;
  LMp3header: Pmp3header_t;
  LExternalmusicfilenames: TArray<string>;
  LMp3error: boolean;
begin
  // shutdown old music
  TSoundRoutines.S_StopMusic;

  // get lumpnum if neccessary
{$IFDEF HEXEN}
  if AMusic.lumpnum <= 0 then
{$ELSE}
  if AMusic.lumpnum = 0 then
{$ENDIF}
  begin
{$IF DEFINED(HERETIC)}
    LNamebuf := TWadRoutines.stringtochar8('MUS_' + AMusic.name);
    AMusic.lumpnum := TWadRoutines.W_CheckNumForName(string(LNamebuf));
{$ELSEIF DEFINED(HEXEN)}
    if Length(AMusic.name) <= 4 then
    begin
      LNamebuf := TWadRoutines.stringtochar8('MUS_' + AMusic.name);
      AMusic.lumpnum := TWadRoutines.W_CheckNumForName(string(LNamebuf));
    end;
{$ELSE}
    LNamebuf := TWadRoutines.stringtochar8('d_' + AMusic.name);
    AMusic.lumpnum := TWadRoutines.W_CheckNumForName(string(LNamebuf));
{$ENDIF}
    if AMusic.lumpnum <= 0 then
    begin
{$IF DEFINED(HERETIC)}
      LNamebuf := TWadRoutines.stringtochar8(AMusic.name);
      AMusic.lumpnum := TWadRoutines.W_GetNumForName(string(LNamebuf));
{$ELSEIF DEFINED(HEXEN)}
      LNamebuf := TWadRoutines.stringtochar8(AMusic.name);
      AMusic.lumpnum := TWadRoutines.W_CheckNumForName(string(LNamebuf));
    end;
    if AMusic.lumpnum <= 0 then
    begin
      I_Warning('S_DoChangeMusic(): Can not find music lump for %s, using default'#13#10, [AMusic.mapname]);
      AMusic.name := S_music[Ord(mus_map01)].name;
      AMusic.mapname := S_music[Ord(mus_map01)].mapname;
      AMusic.lumpnum := S_music[Ord(mus_map01)].lumpnum;
      if AMusic.lumpnum <= 0 then
      begin
        LNamebuf :=  TWadRoutines.stringtochar8(AMusic.name);
        AMusic.lumpnum := TWadRoutines.W_GetNumForName(string(LNamebuf));
      end;
{$ELSE}
      LNamebuf := TWadRoutines.stringtochar8('d_' + AMusic.alias);
      AMusic.lumpnum := TWadRoutines.W_CheckNumForName(string(LNamebuf));
      if AMusic.lumpnum <= 0 then
      begin
        LNamebuf := TWadRoutines.stringtochar8(AMusic.name);
        AMusic.lumpnum := TWadRoutines.W_CheckNumForName(string(LNamebuf));
      end;
    end;

    if AMusic.lumpnum <= 0 then
    begin
      LNamebuf := TWadRoutines.stringtochar8(AMusic.alias);
      AMusic.lumpnum := TWadRoutines.W_GetNumForName(string(LNamebuf));
{$ENDIF}
    end;
  end;

  if TSoundRoutines.usemp3 then
  begin
    if not Assigned(AMusic.mp3stream) then
    begin

    // JVAL: Create a list with external mp3 filenames to check
    // (TExternalMusicNames of Framework\Audio: map name, song name and aliases)
{$IF DEFINED(HERETIC) OR DEFINED(HEXEN)}
      LExternalmusicfilenames := TExternalMusicNames.Candidates(AMusic.mapname, AMusic.name,
        '', 'MUS_', false);
{$ELSE}
      LExternalmusicfilenames := TExternalMusicNames.Candidates(AMusic.mapname, AMusic.name,
        AMusic.alias, 'd_', true);
{$ENDIF}

      for LI := 0 to Length(LExternalmusicfilenames) - 1 do
      begin
        LMp3filename := LExternalmusicfilenames[LI];
        if TSoundRoutines.preferemp3namesingamedirectory then
          AMusic.mp3stream := TPakStream.Create(LMp3filename, pm_prefered, TGameDefState.gamedirectories)
        else
          AMusic.mp3stream := TPakStream.Create(LMp3filename, pm_short, '', FOLDER_MUSIC);
        AMusic.mp3stream.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;
        LMp3error := AMusic.mp3stream.IOResult <> 0;
        if LMp3error then
          FreeAndNil(AMusic.mp3stream)
        else
          break;
      end;

    end;
  end;

  if TSoundRoutines.usemp3 and (Assigned(AMusic.mp3stream)) then
  begin
    LMp3header := TZoneRoutines.Z_Malloc(SizeOf(mp3header_t), PU_MUSIC, nil);
    LMp3header.ID := MP3MAGIC;
    LMp3header.Stream := AMusic.mp3stream;
    AMusic.data := LMp3header;
    AMusic.handle := S_RegisterSong(AMusic.data, TWadRoutines.W_LumpLength(AMusic.lumpnum));
  end
  else
  begin
    if not S_TryLoadExternalMusic(AMusic) then
    begin
      // load & register it
      AMusic.data := TWadRoutines.W_CacheLumpNum(AMusic.lumpnum, PU_MUSIC);
      AMusic.handle := S_RegisterSong(AMusic.data, TWadRoutines.W_LumpLength(AMusic.lumpnum));
    end;
  end;

  // play it
  if Assigned(TSoundServicesData.sound_music) then
    TSoundServicesData.sound_music.Play(AMusic.handle, ALooping);

  TSoundData.mus_playing := AMusic;
  TSoundData.looping_playing := ALooping;
end;

//==============================================================================
//
// S_ChangeMusic
//
//==============================================================================
class procedure TSoundRoutines.S_ChangeMusic(AMusicnum: integer; ALooping: boolean);
var
  LMusic: Pmusicinfo_t;
begin
  if (AMusicnum <= Ord(mus_None)) or
     (AMusicnum >= TSoundDataState.nummusic) then
    I_Error('S_ChangeMusic(): Bad music number %d', [AMusicnum]);

  LMusic := @S_music[AMusicnum];

  if TSoundData.mus_playing = LMusic then
    exit;

  if Assigned(TSoundData.mus_playing) then
    if LMusic.name = TSoundData.mus_playing.name then
      exit;

  TSoundLocalRoutines.S_DoChangeMusic(LMusic, ALooping);
end;

//==============================================================================
//
// S_StopMusic
//
//==============================================================================
class procedure TSoundRoutines.S_StopMusic;
begin
  if Assigned(TSoundData.mus_playing) then
  begin
    if TSoundData.mus_paused then
      if Assigned(TSoundServicesData.sound_music) then
        TSoundServicesData.sound_music.Resume(TSoundData.mus_playing.handle);

    if Assigned(TSoundServicesData.sound_music) then
      TSoundServicesData.sound_music.Unregister(TSoundData.mus_playing.handle);
    if Assigned(TSoundData.mus_playing.mp3stream) then
    begin
      FreeAndNil(TSoundData.mus_playing.mp3stream);
      TZoneRoutines.Z_Free(TSoundData.mus_playing.data);
    end
    else
      TZoneRoutines.Z_ChangeTag(TSoundData.mus_playing.data, PU_CACHE);

    TSoundData.mus_playing.data := nil;
    TSoundData.mus_playing := nil;
  end;
end;

//==============================================================================
//
// S_StopChannel
//
//==============================================================================
class procedure TSoundLocalRoutines.S_StopChannel(ACnum: integer);
var
  LI: integer;
  LC: Pchannel_t;
begin
  LC := @TSoundData.channels[ACnum];

  if Assigned(LC.sfxinfo) then
  begin
    // stop the sound playing
    if S_SfxIsPlaying(LC.handle) then
    begin
      TSoundServicesData.sound_sfx.Stop(LC.handle);
    end;

    // check to see
    //  if other channels are playing the sound
    for LI := 0 to TSoundRoutines.numChannels - 1 do
    begin
      if (ACnum <> LI) and
         (LC.sfxinfo = TSoundData.channels[LI].sfxinfo) then
        break;
    end;

    // degrade usefulness of sound data
    LC.sfxinfo.usefulness := LC.sfxinfo.usefulness - 1;

    LC.sfxinfo := nil;
  end;
end;

//==============================================================================
// S_AdjustSoundParams
//
// Changes volume, stereo-separation, and pitch variables
//  from the norm of a sound effect to be played.
// If the sound is not audible, returns a 0.
// Otherwise, modifies parameters and returns 1.
//
//==============================================================================
class function TSoundLocalRoutines.S_AdjustSoundParams(AListener: Pmobj_t; ASource: Pmobj_t;
  AVol: Pinteger; ASep: Pinteger; APitch: Pinteger): boolean;
var
  LFullvolumelevel: boolean;
begin
  // haleyjd 08/12/04: we cannot adjust a sound for a NULL listener
  if not Assigned(AListener) then
  begin
    result := true;
    exit;
  end;

  // The level of the last boss: nothing is too far to be heard
{$IF DEFINED(DOOM)}
  LFullvolumelevel := (TGameSession.GameMap = 8) and TGameRoutines.G_NeedsCompatibilityMode;
{$ELSEIF DEFINED(HERETIC)}
  LFullvolumelevel := TGameSession.GameMap = 8;
{$ELSE}
  LFullvolumelevel := false;
{$ENDIF}

  // The rule (distance, clipping, stereo separation, volume) is
  // TSfxAttenuation of Framework\Audio
  result := TSfxAttenuation.Adjust(TSoundData.sound_attenuation, AListener.x, AListener.y,
    AListener.angle + AListener.viewangle, ASource.x, ASource.y, TSoundRoutines.snd_SfxVolume,
    LFullvolumelevel, AVol^, ASep^);
end;

//==============================================================================
//
// S_ChannelPriority
// The priority of the sound of a channel, for TSfxChannelPicker
//
//==============================================================================
class function TSoundLocalRoutines.S_ChannelPriority(ASound: pointer): integer;
begin
  result := Psfxinfo_t(ASound).priority;
end;

//==============================================================================
//
// S_GetChannel :
//   If none available, return -1.  Otherwise channel #.
//
//==============================================================================
class function TSoundLocalRoutines.S_GetChannel(AOrigin: pointer; ASfxinfo: Psfxinfo_t): integer;
var
  LChoice: TSfxChannelChoice;
  LC: Pchannel_t;
begin
  // The choice is TSfxChannelPicker of Framework\Audio: a free channel, the one
  // of the same origin, or one that matters less
  LChoice := TSfxChannelPicker.Pick(PSfxChannelSlot(TSoundData.channels), TSoundRoutines.numChannels, AOrigin,
    TGameSession.Players[TGameSession.ConsolePlayer].mo, ASfxinfo.priority, @S_ChannelPriority);

  if LChoice.Channel < 0 then
  begin
    // FUCK!  No lower priority.  Sorry, Charlie.
    result := -1;
    exit;
  end;

  if LChoice.MustStop then
    S_StopChannel(LChoice.Channel);

  LC := @TSoundData.channels[LChoice.Channel];

  // channel is decided to be cnum.
  LC.sfxinfo := ASfxinfo;
  LC.origin := AOrigin;

  result := LChoice.Channel;
end;

//==============================================================================
//
{$IF DEFINED(HERETIC)}
// S_GetChannelInfo
//
//==============================================================================
class procedure TSoundRoutines.S_GetChannelInfo(ASoundInfo: Psoundinfo_t);
var
  LI: integer;
  LC: Pchaninfo_t;
begin
  ASoundInfo.numchannels := numChannels;
  ASoundInfo.musicVolume := TSoundRoutines.snd_MusicVolume;
  ASoundInfo.soundVolume := TSoundRoutines.snd_SfxVolume;
  for LI := 0 to numChannels - 1 do
  begin
    LC := @ASoundInfo.chan[LI];
    if Assigned(TSoundData.channels[LI].sfxinfo) then
    begin
      LC.id := TSoundData.channels[LI].sfxinfo.lumpnum;  // JVAL: check!
      LC.priority := TSoundData.channels[LI].sfxinfo.priority;
      LC.name := TSoundData.channels[LI].sfxinfo.name;
      LC.mo := TSoundData.channels[LI].origin;
      if Assigned(LC.mo) then
        LC.distance := TMapUtilRoutines.P_AproxDistance(LC.mo.x - TRendererMain.viewx, LC.mo.y - TRendererMain.viewy) div FRACUNIT
      else
        LC.distance := 0;
      end
    else
    begin
      LC.id := 0;
      LC.priority := 0;
      LC.name := '(NULL)';
      LC.mo := nil;
      LC.distance := 0;
    end;
  end;
end;

//==============================================================================
//
{$ELSEIF DEFINED(HEXEN)}
// S_GetChannelInfo
//
//==============================================================================
class procedure TSoundRoutines.S_GetChannelInfo(ASoundInfo: Psoundinfo_t);
var
  LI: integer;
  LC: Pchaninfo_t;
begin
  ASoundInfo.numchannels := numChannels;
  ASoundInfo.musicVolume := TSoundRoutines.snd_MusicVolume;
  ASoundInfo.soundVolume := TSoundRoutines.snd_SfxVolume;
  for LI := 0 to numChannels - 1 do
  begin
    LC := @ASoundInfo.chan[LI];
    if Assigned(TSoundData.channels[LI].sfxinfo) then
    begin
      LC.id := TSoundData.channels[LI].sfxinfo.lumpnum;  // JVAL: check!
      LC.priority := TSoundData.channels[LI].sfxinfo.priority;
      LC.name := TSoundData.channels[LI].sfxinfo.name;
      LC.mo := TSoundData.channels[LI].origin;
      if Assigned(LC.mo) then
        LC.distance := TMapUtilRoutines.P_AproxDistance(LC.mo.x - TRendererMain.viewx, LC.mo.y - TRendererMain.viewy) div FRACUNIT
      else
        LC.distance := 0;
      end
    else
    begin
      LC.id := 0;
      LC.priority := 0;
      LC.name := '(NULL)';
      LC.mo := nil;
      LC.distance := 0;
    end;
  end;
end;

//==============================================================================
//
// S_GetSoundPlayingInfo
//
//==============================================================================
class function TSoundRoutines.S_GetSoundPlayingInfo(AMobj: Pmobj_t; ASoundId: integer): boolean;
var
  LI: integer;
  LCId: integer;
begin
  for LI := 0 to numChannels - 1 do
  begin
    if TSoundData.channels[LI].origin = AMobj then
    begin
      LCId := (NativeInt(TSoundData.channels[LI].sfxinfo) - NativeInt(@S_sfx[0])) div SizeOf(sfxinfo_t); // JVAL SOS
      if LCId = ASoundId then
        if TSoundLocalRoutines.S_SfxIsPlaying(TSoundData.channels[LI].handle) then
        begin
          result := true;
          exit;
        end;
    end;
  end;
  result := false;
end;

//==============================================================================
//
{$ENDIF}
// S_PrecacheSounds
//
//==============================================================================
class procedure TSoundRoutines.S_PrecacheSounds;
var
  LHitlist: PBooleanArray;
  LI: integer;
  LTh: Pthinker_t;
  LInf: Pmobjinfo_t;
  LSndmem: integer;

  procedure Add1(const AId: integer);
  begin
    if AId > 0 then
      LHitlist[AId] := true;
  end;

begin
  TDelphiRoutines.printf('S_PrecacheSounds()'#13#10);

  LHitlist := TDelphiRoutines.mallocz(TSoundDataState.numsfx * SizeOf(boolean));

  LTh := TTickState.ThinkerCap.next;
  while (Assigned(LTh)) and (LTh <> @TTickState.ThinkerCap) do
  begin
    if @LTh._function.acp1 = @TMobjBaseRoutines.P_MobjThinker then
    begin
      LInf := Pmobj_t(LTh).info;
      Add1(LInf.seesound);
      Add1(LInf.attacksound);
      Add1(LInf.painsound);
      Add1(LInf.deathsound);
      Add1(LInf.activesound);
      Add1(LInf.meleesound);
      Add1(LInf.customsound1);
      Add1(LInf.customsound2);
      Add1(LInf.customsound3);
      Add1(LInf.ripsound);
    end;
    LTh := LTh.next;
  end;

  LSndmem := 0;
  for LI := 1 to TSoundDataState.numsfx - 1 do
    if LHitlist[LI] then
    begin
      S_sfx[LI].lumpnum := TSoundLocalRoutines.S_GetSfxLumpNum(@S_sfx[LI]);
      if S_sfx[LI].lumpnum >= 0 then
      begin
        TWadRoutines.W_CacheLumpNum(S_sfx[LI].lumpnum, PU_SOUND);
        LSndmem := LSndmem + TWadRoutines.W_LumpLength(S_sfx[LI].lumpnum);
      end;
    end;
  TDelphiRoutines.printf('%6d KB memory usage for sound cache'#13#10, [LSndmem div 1024]);

  TDelphiRoutines.memfree(pointer(LHitlist), TSoundDataState.numsfx * SizeOf(boolean));
end;

end.

