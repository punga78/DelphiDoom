{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the sound system and its devices      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EngineSound;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Audio.SoundSample.Cache, DelphiDoom.Audio.SoundSample.Statistics,
  DelphiDoom.Decl.Sound.Intf, DelphiDoom.D3Host.Lifecycle.Intf, DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Intf,
  DelphiDoom.D3Sound.NullOutput, DelphiDoom.D3Sound.DigestOutput, DelphiDoom.D3Sound.WaveFileOutput,
  DelphiDoom.D3Sound.PcmDeviceOutput, DelphiDoom.D3Sound.System, DelphiDoom.D3Sound.World, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Files, DelphiDoom.Doom3.DeclSubsystem;

type
  /// <summary>
  ///   <c>soundSystem</c> of the program. The cache of the samples (WAV and OGG of the game files) is made with the
  ///   object, so that the declarations load the samples of a sound shader when they read it, as
  ///   <c>idSoundShader::Parse</c> does (<c>SampleCatalog</c>). <c>Init</c> (after the file system and the
  ///   declarations) makes the system and the playing world (no render world: no portals) on its devices: always the
  ///   counter of the summary and the digest of the mixing; with the options also a WAV file and the sound card. The
  ///   time of the mixing moves on by one frame of the game (16 ms) at every asynchronous tic, so a run gives the same
  ///   blocks however fast it goes; with the sound card the queue of the card holds a faster run back to real time,
  ///   and a slower one mixes the blocks the card needs ahead of the tics (three blocks ahead of what it plays), so
  ///   the sound has no holes (the blocks then follow the card, not the tics).
  ///   <c>Shutdown</c> stops the mixing, lets the card play its queue and finishes the WAV file; the cache, the system
  ///   and the world are released by the destructor, after the game that may still hold emitters.
  /// </summary>
  TD3EngineSound = class(TInterfacedObject, ID3SoundSystem)
  strict private
    FFiles: TD3EngineFiles;
    FDeclarations: TD3DeclSubsystem;
    FLog: IIdLibLog;
    FOptions: TD3SoundOptions;
    FDeviceFactory: TD3SoundDeviceFactory;
    FCache: TSoundSampleCache;
    FCatalog: ISoundSampleCatalog;
    FProbe: ISoundFileProbe;
    FOutput: TD3NullSoundOutput;
    FDigest: TD3DigestSoundOutput;
    FRecorder: TD3WaveFileSoundOutput;
    FDevice: TD3PcmDeviceSoundOutput;
    FOutputRefs: TArray<IInterface>;
    FSystem: TD3SoundSystem;
    FSystemRef: IInterface;
    FWorld: TD3SoundWorld;
    FWorldRef: ID3SoundWorld;
    FTicTime: Integer;
    FRunning: Boolean;
    procedure BuildOutputs;
    procedure CloseOutputs;
  public
    /// <summary>
    ///   Over the files and the declarations of the engine (not owned); the log gets the warnings of the cache. The
    ///   options say where the mixing goes; the factory makes the sound card when <c>AOptions.Device</c> asks for it
    ///   (raises <c>ED3SoundException</c> at <c>Init</c> if it is nil then)
    /// </summary>
    constructor Create(const AFiles: TD3EngineFiles; const ADeclarations: TD3DeclSubsystem; const ALog: IIdLibLog;
      const AOptions: TD3SoundOptions; const ADeviceFactory: TD3SoundDeviceFactory);
    destructor Destroy; override;
    { ID3SoundSystem }
    /// <summary>idSoundSystemLocal::Init: system, devices and world</summary>
    procedure Init;
    /// <summary>idSoundSystemLocal::Shutdown: no more mixing; the sound card plays its queue and closes</summary>
    procedure Shutdown;
    /// <summary>Nothing: the devices keep no sample to clear</summary>
    procedure ClearBuffer;
    /// <summary>There is a world while the system runs</summary>
    function HasPlayingSoundWorld: Boolean;
    /// <summary>StopAllSounds of the world</summary>
    procedure StopAllSounds;
    /// <summary>com_asyncSound 1: one more frame of the game (the time of the machine is not followed)</summary>
    procedure AsyncUpdate(const ATime: Integer);
    /// <summary>com_asyncSound 3: as <c>AsyncUpdate</c></summary>
    procedure AsyncUpdateWrite(const ATime: Integer);
    /// <summary>The world of the game (nil before <c>Init</c>)</summary>
    function World: ID3SoundWorld;
    /// <summary>The emitters and the sounds that are on now</summary>
    function Statistics: TD3SoundWorldStatistics;
    /// <summary>The totals of the cache of the samples (listSounds)</summary>
    function SampleStatistics: TSoundSampleStatistics;
    /// <summary>idSoundCache::FindSound for the sound shaders of the declarations (the cache of this object)</summary>
    property SampleCatalog: ISoundSampleCatalog read FCatalog;
    /// <summary>The files of the language folders for the sound shaders</summary>
    property FileProbe: ISoundFileProbe read FProbe;
    /// <summary>The counter of the blocks: blocks written, blocks with a sound, largest value</summary>
    property Output: TD3NullSoundOutput read FOutput;
    /// <summary>The digest of every block mixed (nil before <c>Init</c>)</summary>
    property Digest: TD3DigestSoundOutput read FDigest;
    /// <summary>The WAV file of <c>-soundrecord</c> (nil without it)</summary>
    property Recorder: TD3WaveFileSoundOutput read FRecorder;
    /// <summary>The sound card of <c>-sound</c> (nil without it)</summary>
    property Device: TD3PcmDeviceSoundOutput read FDevice;
    /// <summary>The system (nil before <c>Init</c>)</summary>
    property System: TD3SoundSystem read FSystem;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Audio.D3.Types, DelphiDoom.Audio.WaveFile.SoundOggDecoder,
  DelphiDoom.Decl.Sound.CacheCatalog, DelphiDoom.D3Sound.Output.Intf, DelphiDoom.D3Sound.SplitOutput,
  DelphiDoom.D3Sound.Factory, DelphiDoom.Doom3.SoundLog, DelphiDoom.Doom3.SoundFiles;

const
  // s_numberOfSpeakers
  D3_SPEAKERS = 2;
  // the queue of the card (blocks of 4096 frames, about 93 ms): it is kept one block short of full, three blocks ahead
  D3_DEVICE_QUEUE_BLOCKS = 4;
  // a bound to the blocks mixed for the card in one tic (the lead is three)
  D3_DEVICE_MOST_BLOCKS_PER_TIC = D3_DEVICE_QUEUE_BLOCKS;
  SNoSoundDevice = 'this program has no sound card to play on';
  SDeviceNotOpened = 'the sound card could not be opened: the run goes on without it';

{ TD3EngineSound }

constructor TD3EngineSound.Create(const AFiles: TD3EngineFiles; const ADeclarations: TD3DeclSubsystem;
  const ALog: IIdLibLog; const AOptions: TD3SoundOptions; const ADeviceFactory: TD3SoundDeviceFactory);
var
  LSoundFiles: TD3SoundFiles;
begin
  inherited Create;
  FFiles := AFiles;
  FDeclarations := ADeclarations;
  FLog := ALog;
  FOptions := AOptions;
  FDeviceFactory := ADeviceFactory;
  LSoundFiles := TD3SoundFiles.Create(AFiles);
  FCache := TSoundSampleCache.Create(LSoundFiles, TWaveSoundOggDecoder.Create, TD3SoundLog.Create(FLog));
  FCatalog := TSoundCacheCatalog.Create(FCache);
  FProbe := TSoundFileSystemProbe.Create(LSoundFiles);
end;

destructor TD3EngineSound.Destroy;
begin
  CloseOutputs;
  // the system lets the world go; the world lives on while an emitter of the game is held
  FWorldRef := nil;
  FSystemRef := nil;
  FOutputRefs := nil;
  // the declarations that hold the catalog are gone with the game
  FCatalog := nil;
  FProbe := nil;
  FCache.Free;
  inherited Destroy;
end;

procedure TD3EngineSound.BuildOutputs;
var
  LOutputs: TArray<ID3SoundOutput>;
  LOutput: ID3SoundOutput;
begin
  FOutput := TD3NullSoundOutput.Create(D3_SPEAKERS);
  FDigest := TD3DigestSoundOutput.Create(D3_SPEAKERS);
  LOutputs := [FOutput, FDigest];
  if FOptions.RecordPath <> '' then
  begin
    FRecorder := TD3WaveFileSoundOutput.Create(TFileStream.Create(FOptions.RecordPath, fmCreate), True,
      D3_SPEAKERS);
    LOutputs := LOutputs + [FRecorder];
  end;
  if FOptions.Device then
  begin
    if not Assigned(FDeviceFactory) then
      raise ED3SoundException.Create(SNoSoundDevice);
    FDevice := TD3PcmDeviceSoundOutput.Create(FDeviceFactory(), D3_DEVICE_QUEUE_BLOCKS);
    LOutputs := LOutputs + [FDevice];
    if not FDevice.Open then
      FLog.Warning(SDeviceNotOpened);
  end;
  // the interfaces keep the devices alive; the split one gives each block to all of them
  FOutputRefs := [];
  for LOutput in LOutputs do
    FOutputRefs := FOutputRefs + [LOutput as IInterface];
  FSystem := TD3SoundFactory.CreateSystem(TD3SplitSoundOutput.Create(LOutputs), FDeclarations.Manager, FCache,
    TD3SoundCvars.Defaults);
end;

procedure TD3EngineSound.CloseOutputs;
begin
  if Assigned(FDevice) then
    FDevice.Close;
  if Assigned(FRecorder) then
    FRecorder.Finish;
end;

procedure TD3EngineSound.Init;
begin
  if Assigned(FSystem) then
    Exit;
  BuildOutputs;
  FSystemRef := FSystem as IInterface;
  FWorld := FSystem.AllocSoundWorld(nil);
  FWorldRef := FWorld;
  FSystem.SetPlayingSoundWorld(FWorld);
  FRunning := True;
end;

procedure TD3EngineSound.Shutdown;
begin
  FRunning := False;
  CloseOutputs;
end;

procedure TD3EngineSound.ClearBuffer;
begin
end;

function TD3EngineSound.HasPlayingSoundWorld: Boolean;
begin
  Result := FRunning and Assigned(FWorld);
end;

procedure TD3EngineSound.StopAllSounds;
begin
  if Assigned(FSystem) then
    FSystem.StopAllSounds;
end;

procedure TD3EngineSound.AsyncUpdate(const ATime: Integer);
var
  LBlocks: Integer;
begin
  if not FRunning then
    Exit;
  Inc(FTicTime, D3_SOUND_FRAME_MSEC);
  FSystem.AsyncUpdateWrite(FTicTime);
  // a frame longer than a tic would leave the card without sound: the blocks it needs go ahead of the tics, as the
  // original mixes ahead of the position of the card (idSoundSystemLocal::AsyncUpdate); without the card nothing
  // changes (the digest of the mixing follows the tics only)
  LBlocks := 0;
  while Assigned(FDevice) and FDevice.NeedsBlock and (LBlocks < D3_DEVICE_MOST_BLOCKS_PER_TIC) do
  begin
    FSystem.WriteNextBlock;
    Inc(LBlocks);
  end;
end;

procedure TD3EngineSound.AsyncUpdateWrite(const ATime: Integer);
begin
  AsyncUpdate(ATime);
end;

function TD3EngineSound.World: ID3SoundWorld;
begin
  Result := FWorldRef;
end;

function TD3EngineSound.Statistics: TD3SoundWorldStatistics;
begin
  if Assigned(FWorld) then
    Result := FWorld.GetStatistics
  else
    Result := Default(TD3SoundWorldStatistics);
end;

function TD3EngineSound.SampleStatistics: TSoundSampleStatistics;
begin
  Result := TSoundSampleStatistics.Collect(FCache);
end;

end.
