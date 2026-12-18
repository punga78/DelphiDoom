{******************************************************************************}
{                                                                              }
{  DelphiDoom: audio library - the contracts of the sound effects               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Audio.Intf;

interface

uses
  DelphiDoom.Audio.Types;

type
  /// <summary>One sound effect loaded in a buffer of the device, that can be played again and again</summary>
  IAudioVoice = interface
    ['{7C3A91E5-4D28-4B06-A1F9-E5B20D87C346}']
    /// <summary>Copies the bytes of the sample in the buffer; 0 when done, else the code of the device</summary>
    function Load(const ASample: TSfxSample): Integer;
    /// <summary>Starts the sound from the position where the buffer is (from the beginning after a Rewind)</summary>
    procedure Play;
    /// <summary>Stops the sound; the position is kept</summary>
    procedure Stop;
    /// <summary>The next Play starts from the first sample</summary>
    procedure Rewind;
    /// <summary>Sets the pan in the units of the device (<c>AUDIO_PAN_LEFT</c> to <c>AUDIO_PAN_RIGHT</c>, 0 is the centre)</summary>
    procedure SetPan(APan: Integer);
    /// <summary>Sets the attenuation in the units of the device (<c>AUDIO_VOLUME_MIN</c> to <c>AUDIO_VOLUME_MAX</c>, 0 is the loudest)</summary>
    procedure SetVolume(AVolume: Integer);
    /// <summary>True while the sound is being played; false once it reached the end or was stopped</summary>
    function IsPlaying: Boolean;
  end;

  ISoundDevice = interface
    ['{1E8F5B27-C096-4A3D-8D74-92A0F6C1B53E}']
    /// <summary>
    ///   False when there is no device and the game goes on without sound (the device told why);
    ///   raises EAudioDeviceException when it cannot be used at all
    /// </summary>
    function Initialize: Boolean;
    /// <summary>Releases the device and what was taken from it; the voices already made must not be used after this</summary>
    procedure Shutdown;
    /// <summary>A buffer for a sample; 0 when done, else the code of the device (AVoice is nil)</summary>
    function CreateVoice(const ASample: TSfxSample; out AVoice: IAudioVoice): Integer;
  end;

  /// <summary>Where the samples come from: the engine finds them in the WAD, or outside it</summary>
  ISfxSampleSource = interface
    ['{B5D2074A-3F9E-4C81-A6E3-0D41C97F8B25}']
    /// <summary>The sample of a sound effect, loaded if it was not</summary>
    function Load(ASoundId: Integer): TSfxSample;
    /// <summary>The external sample of this sound caused a problem: it is not used again</summary>
    procedure DiscardExternal(ASoundId: Integer);
    /// <summary>The average bytes per second that the device accepted</summary>
    procedure StoreAverageBytes(ASoundId: Integer; AAverageBytes: Cardinal);
    /// <summary>The name of the sound effect, for the messages of the log</summary>
    function NameOf(ASoundId: Integer): string;
  end;

  ISfxPlayer = interface
    ['{F40B6C18-92D7-4E53-B1A4-6A5E3D07C892}']
    /// <summary>Stops every channel and releases the voices</summary>
    procedure Shutdown;
    /// <summary>
    ///   Plays a sound effect and gives its handle. Volume is 0..15, separation 0..255.
    ///   Without a device it only gives handles
    /// </summary>
    function Start(ASoundId, AVolume, ASeparation: Integer): Integer;
    /// <summary>Stops the sound of that handle if it is still playing; an unknown handle is ignored</summary>
    procedure Stop(AHandle: Integer);
    /// <summary>True if the sound of that handle is still playing; false for a finished or unknown handle</summary>
    function IsPlaying(AHandle: Integer): Boolean;
    /// <summary>Changes volume (0..15) and separation (0..255) of the sound of that handle while it plays; an unknown handle is ignored</summary>
    procedure UpdateParams(AHandle, AVolume, ASeparation: Integer);
    /// <summary>The channels do not remember what they played: the samples were released</summary>
    procedure ForgetSounds;
  end;

  /// <summary>One way of playing music: a format of songs and what plays them</summary>
  IMusicBackend = interface
    ['{5E91B3D8-A247-4C06-9F5A-3D80E1C72B94}']
    /// <summary>Starts the device of the backend, if it has one</summary>
    procedure Initialize;
    /// <summary>Stops what the backend plays and releases its device</summary>
    procedure Shutdown;
    /// <summary>
    ///   Looks at the bytes. If they are a song of this backend it prepares it (some backends
    ///   start to play at once, the others at Play). AContext is the song, for the next calls
    /// </summary>
    function Register(AData: Pointer; ASize: Integer; out AContext: NativeInt): TMusicRegisterResult;
    /// <summary>Starts the registered song; ALooping makes it start again when it ends</summary>
    procedure Play(AContext: NativeInt; ALooping: Boolean);
    /// <summary>Stops the song; it can be played again from the start</summary>
    procedure Stop(AContext: NativeInt);
    /// <summary>Holds the song at the point it has reached</summary>
    procedure Pause(AContext: NativeInt);
    /// <summary>Goes on with a song held by <c>Pause</c></summary>
    procedure Resume(AContext: NativeInt);
    /// <summary>The song is not needed any more</summary>
    procedure Unregister(AContext: NativeInt);
    /// <summary>Sets the volume of the music (the scale of the game, 0..15)</summary>
    procedure SetVolume(AVolume: Integer);
    /// <summary>Called every tic</summary>
    procedure Process;
    /// <summary>A new song is coming: what this backend is playing has to stop</summary>
    procedure PrepareForNewSong;
  end;

  /// <summary>
  ///   Songs are given by their handle, a number that is never 0 and never used twice. The
  ///   backends are asked in order, the first one that recognizes the song plays it
  /// </summary>
  IMusicPlayer = interface
    ['{C2A760F4-8B3D-4E19-A5C7-91D4E3B08F62}']
    /// <summary>Starts every backend, in order</summary>
    procedure Initialize;
    /// <summary>Shuts every backend down and forgets which one was playing</summary>
    procedure Shutdown;
    /// <summary>The handle of the song, 0 if it cannot be played</summary>
    function Register(AData: Pointer; ASize: Integer): Integer;
    /// <summary>Plays the song of that handle with its backend; an unknown handle is ignored</summary>
    procedure Play(AHandle: Integer; ALooping: Boolean);
    /// <summary>Pauses the backend that plays the current song</summary>
    procedure Pause(AHandle: Integer);
    /// <summary>Resumes the backend that plays the current song</summary>
    procedure Resume(AHandle: Integer);
    /// <summary>Stops the song of that handle, lets its backend release it and forgets the handle; an unknown handle is ignored</summary>
    procedure Unregister(AHandle: Integer);
    /// <summary>Sets the volume on the backend that plays the current song</summary>
    procedure SetVolume(AVolume: Integer);
    /// <summary>Called every tic: lets the backend that plays the current song do its periodic work</summary>
    procedure Process;
  end;

  /// <summary>
  ///   A song that is in a file outside the WAD (a module), loaded in memory. The memory may be
  ///   taken back by the engine (the zone): then IsLoaded is false and Data is nil
  /// </summary>
  IExternalMusicClip = interface
    ['{6E1A94B8-D207-4C5F-83A1-F40B7C29D615}']
    /// <summary>Read access of <c>Data</c></summary>
    function GetData: Pointer;
    /// <summary>Read access of <c>Size</c></summary>
    function GetSize: Integer;
    /// <summary>Read access of <c>IsLoaded</c></summary>
    function GetIsLoaded: Boolean;
    /// <summary>The bytes of the file; nil when the memory was taken back</summary>
    property Data: Pointer read GetData;
    /// <summary>The number of bytes of the file</summary>
    property Size: Integer read GetSize;
    /// <summary>False once the engine took the memory back, so the clip has to be loaded again</summary>
    property IsLoaded: Boolean read GetIsLoaded;
  end;

  /// <summary>Where the files of the external songs are: the engine looks in its directories and PAKs</summary>
  IExternalMusicSource = interface
    ['{0D83F5A2-91C6-4B7E-A4D0-3E58B6C1F972}']
    /// <summary>Loads the file in memory; nil when there is no such file</summary>
    function TryLoad(const AFileName: string): IExternalMusicClip;
  end;

  /// <summary>The songs found outside the WAD, kept so the files are searched once</summary>
  IExternalMusicCache = interface
    ['{A4C7E219-5B03-4D86-9F1A-72D0E8B3C564}']
    /// <summary>
    ///   The clip that replaces the song of this name (the lump name), or nil. The file is the
    ///   name plus one of the extensions, in order; a clip already found is given again, and
    ///   searched again if its memory was taken back
    /// </summary>
    function Find(const AMusicName: string): IExternalMusicClip;
    /// <summary>Forgets everything that was found</summary>
    procedure Clear;
  end;

implementation

end.
