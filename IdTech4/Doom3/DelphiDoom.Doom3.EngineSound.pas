{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the sound system on a null device     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.EngineSound;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Audio.SoundSample.Cache, DelphiDoom.D3Host.Lifecycle.Intf,
  DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Intf, DelphiDoom.D3Sound.NullOutput, DelphiDoom.D3Sound.System,
  DelphiDoom.D3Sound.World, DelphiDoom.Doom3.Files, DelphiDoom.Doom3.DeclSubsystem;

type
  /// <summary>
  ///   <c>soundSystem</c> of a program without a sound card: <c>Init</c> (after the file system and the
  ///   declarations) makes the cache of the samples (WAV and OGG of the game files), the system on a null device of
  ///   two speakers and the playing world (no render world: no portals). The device has no clock of its own: every
  ///   asynchronous tic moves the mixing on by one frame of the game (16 ms), so a run gives the same sounds however
  ///   fast it goes. <c>Shutdown</c> stops the mixing; the cache, the system and the world are released by the
  ///   destructor, after the game that may still hold emitters.
  /// </summary>
  TD3EngineSound = class(TInterfacedObject, ID3SoundSystem)
  strict private
    FFiles: TD3EngineFiles;
    FDeclarations: TD3DeclSubsystem;
    FLog: IIdLibLog;
    FOutput: TD3NullSoundOutput;
    FOutputRef: IInterface;
    FCache: TSoundSampleCache;
    FSystem: TD3SoundSystem;
    FSystemRef: IInterface;
    FWorld: TD3SoundWorld;
    FWorldRef: ID3SoundWorld;
    FTicTime: Integer;
    FRunning: Boolean;
  public
    /// <summary>
    ///   Over the files and the declarations of the engine (not owned); the log gets the warnings of the cache
    /// </summary>
    constructor Create(const AFiles: TD3EngineFiles; const ADeclarations: TD3DeclSubsystem; const ALog: IIdLibLog);
    destructor Destroy; override;
    { ID3SoundSystem }
    /// <summary>idSoundSystemLocal::Init: cache, system, device and world</summary>
    procedure Init;
    /// <summary>idSoundSystemLocal::Shutdown: no more mixing</summary>
    procedure Shutdown;
    /// <summary>Nothing: the null device keeps no sample</summary>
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
    /// <summary>The device: blocks written, blocks with a sound, largest value</summary>
    property Output: TD3NullSoundOutput read FOutput;
    /// <summary>The system (nil before <c>Init</c>)</summary>
    property System: TD3SoundSystem read FSystem;
  end;

implementation

uses
  DelphiDoom.Audio.D3.Types, DelphiDoom.Audio.WaveFile.GameFileSystem, DelphiDoom.Audio.WaveFile.SoundOggDecoder,
  DelphiDoom.D3Sound.Factory, DelphiDoom.Doom3.SoundLog;

const
  // s_numberOfSpeakers
  D3_SPEAKERS = 2;

{ TD3EngineSound }

constructor TD3EngineSound.Create(const AFiles: TD3EngineFiles; const ADeclarations: TD3DeclSubsystem;
  const ALog: IIdLibLog);
begin
  inherited Create;
  FFiles := AFiles;
  FDeclarations := ADeclarations;
  FLog := ALog;
end;

destructor TD3EngineSound.Destroy;
begin
  // the system lets the world go; the world lives on while an emitter of the game is held
  FWorldRef := nil;
  FSystemRef := nil;
  FOutputRef := nil;
  FCache.Free;
  inherited Destroy;
end;

procedure TD3EngineSound.Init;
begin
  if Assigned(FSystem) then
    Exit;
  FCache := TSoundSampleCache.Create(TWaveGameFileSystem.Create(FFiles.FileSystem), TWaveSoundOggDecoder.Create,
    TD3SoundLog.Create(FLog));
  FOutput := TD3NullSoundOutput.Create(D3_SPEAKERS);
  FOutputRef := FOutput as IInterface;
  FSystem := TD3SoundFactory.CreateSystem(FOutput, FDeclarations.Manager, FCache, TD3SoundCvars.Defaults);
  FSystemRef := FSystem as IInterface;
  FWorld := FSystem.AllocSoundWorld(nil);
  FWorldRef := FWorld;
  FSystem.SetPlayingSoundWorld(FWorld);
  FRunning := True;
end;

procedure TD3EngineSound.Shutdown;
begin
  FRunning := False;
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
begin
  if not FRunning then
    Exit;
  Inc(FTicTime, D3_SOUND_FRAME_MSEC);
  FSystem.AsyncUpdateWrite(FTicTime);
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

end.
