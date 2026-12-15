{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - a rig                         }
{                                                                              }
{  A system on a device that keeps the last block, the shaders of the test     }
{  and a playing world. No data of the game.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.Support;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Audio.WaveFile.Intf,
  DelphiDoom.Audio.SoundSample.Cache, DelphiDoom.D3Sound.ShaderSource.Intf, DelphiDoom.D3Sound.Output.Intf,
  DelphiDoom.D3Sound.System, DelphiDoom.D3Sound.World, DelphiDoom.Tests.D3Sound.MemoryFiles,
  DelphiDoom.Tests.D3Sound.FakeShaders, DelphiDoom.Tests.D3Sound.CaptureOutput;

type
  /// <summary>
  ///   A system with a capture device, the shaders of the test and a playing world with no portals; the listener is
  ///   at the origin and looks along x. <c>Advance</c> moves the time of the mixing on by frames of 16 ms
  /// </summary>
  TD3SoundRig = class
  strict private
    FFiles: TD3SoundMemoryFiles;
    FFilesRef: IWaveFileSystem;
    FCache: TSoundSampleCache;
    FShaders: TD3FakeShaderSource;
    FShadersRef: ID3SoundShaderSource;
    FOutput: TD3CaptureOutput;
    FOutputRef: ID3SoundOutput;
    FSystem: TD3SoundSystem;
    FSystemRef: IInterface;
    FWorld: TD3SoundWorld;
    FWorldRef: IInterface;
    FTime: Integer;
    FListenerOrigin: TIdVec3;
    FListenerId: Integer;
  public
    /// <summary>On the files of the memory, or on the files and the OGG decoder given</summary>
    constructor Create(const AFiles: IWaveFileSystem = nil; const ADecoder: IWaveOggDecoder = nil);
    destructor Destroy; override;
    /// <summary>
    ///   The next frame of 16 ms, as the engine runs it: the system mixes when a block starts, then the listener is
    ///   placed again (the sounds that are over end there)
    /// </summary>
    procedure Advance(const AFrames: Integer = 1);
    /// <summary>Advances until one more block has been mixed</summary>
    procedure MixNextBlock;
    /// <summary>
    ///   The listener at that place, looking along x, with that id, at the time of the rig; <c>Advance</c> keeps it
    ///   there (at the start: the origin, id 1)
    /// </summary>
    procedure PlaceListener(const AOrigin: TIdVec3; const AListenerId: Integer = 1);
    /// <summary>The files of the samples (nil with the files of the constructor)</summary>
    property Files: TD3SoundMemoryFiles read FFiles;
    /// <summary>The cache</summary>
    property Cache: TSoundSampleCache read FCache;
    /// <summary>The shaders</summary>
    property Shaders: TD3FakeShaderSource read FShaders;
    /// <summary>The device</summary>
    property Output: TD3CaptureOutput read FOutput;
    /// <summary>The system</summary>
    property System: TD3SoundSystem read FSystem;
    /// <summary>The world</summary>
    property World: TD3SoundWorld read FWorld;
    /// <summary>The milliseconds given to the system so far</summary>
    property Time: Integer read FTime;
  end;

implementation

uses
  DelphiDoom.Audio.D3.Types, DelphiDoom.D3Sound.Types;

{ TD3SoundRig }

constructor TD3SoundRig.Create(const AFiles: IWaveFileSystem; const ADecoder: IWaveOggDecoder);
begin
  inherited Create;
  if Assigned(AFiles) then
    FFilesRef := AFiles
  else
  begin
    FFiles := TD3SoundMemoryFiles.Create;
    FFilesRef := FFiles;
  end;
  FCache := TSoundSampleCache.Create(FFilesRef, ADecoder);
  FShaders := TD3FakeShaderSource.Create(FCache);
  FShadersRef := FShaders;
  FOutput := TD3CaptureOutput.Create;
  FOutputRef := FOutput;
  FSystem := TD3SoundSystem.Create(FOutputRef, TD3SoundCvars.Defaults, FShadersRef);
  FSystemRef := FSystem as IInterface;
  FWorld := FSystem.AllocSoundWorld(nil);
  FWorldRef := FWorld as IInterface;
  FSystem.SetPlayingSoundWorld(FWorld);
  // the first block of the mixing, at the time 0
  FSystem.AsyncUpdateWrite(0);
  FListenerOrigin := TIdVec3.Create(0, 0, 0);
  FListenerId := 1;
  PlaceListener(FListenerOrigin, FListenerId);
end;

destructor TD3SoundRig.Destroy;
begin
  FWorldRef := nil;
  FSystemRef := nil;
  FOutputRef := nil;
  FShadersRef := nil;
  FCache.Free;
  FFilesRef := nil;
  inherited Destroy;
end;

procedure TD3SoundRig.Advance(const AFrames: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to AFrames do
  begin
    Inc(FTime, D3_SOUND_FRAME_MSEC);
    FSystem.AsyncUpdateWrite(FTime);
    PlaceListener(FListenerOrigin, FListenerId);
  end;
end;

procedure TD3SoundRig.MixNextBlock;
var
  LBlocks: Integer;
begin
  LBlocks := FSystem.BlocksMixed;
  while FSystem.BlocksMixed = LBlocks do
    Advance;
end;

procedure TD3SoundRig.PlaceListener(const AOrigin: TIdVec3; const AListenerId: Integer);
begin
  FListenerOrigin := AOrigin;
  FListenerId := AListenerId;
  FWorld.PlaceListener(AOrigin, TIdMat3.Identity, AListenerId, FTime, 'test');
end;

end.
