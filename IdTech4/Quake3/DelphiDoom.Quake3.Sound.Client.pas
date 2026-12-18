{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the sound of the client                     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_main.c and   }
{  snd_dma.c. Copyright (C) 1999-2005 Id Software, Inc.                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Sound.Client;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Audio.Q3.SoundSystem, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Quake3.Sound.Intf;

type
  /// <summary>
  ///   What cl_main.c does with the sound system: S_BeginRegistration (with the default sound that takes the
  ///   handle 0), S_Update once per frame with the s_* variables, S_DisableSounds at a new level, S_Shutdown and the
  ///   "music" command.
  ///   It owns the sound system and closes its device before freeing it
  /// </summary>
  TQ3ClientSound = class(TInterfacedObject, IQ3ClientSound, IQ3ClientRawSound)
  strict private
    FSystem: TQ3SoundSystem;
    FDevice: IQ3OutputSoundDevice;
    FClock: IQ3ClientSoundClock;
    FCVars: IQ3CVarSystem;
    FHost: IQ3HostSound;
    FCommands: IQ3CommandRegistry;
    FArguments: IQ3CommandArguments;
    FPrint: IQ3HostConsole;
    procedure ReadVariables;
    // S_Music_f
    procedure MusicCommand;
  public
    /// <summary>s_volume, s_mixahead, s_mixPreStep, s_doppler and the other archived variables of S_Init</summary>
    class procedure RegisterVariables(const ACVars: IQ3CVarSystem); static;
    /// <summary>
    ///   ASystem (which becomes owned here) is on ADevice, already open, and on AClock; AHost is the IQ3HostSound
    ///   of ASystem; ACVars have the variables of RegisterVariables. The system is initialised here
    /// </summary>
    constructor Create(ASystem: TQ3SoundSystem; const ADevice: IQ3OutputSoundDevice;
      const AClock: IQ3ClientSoundClock; const ACVars: IQ3CVarSystem; const AHost: IQ3HostSound);
    destructor Destroy; override;
    /// <summary>
    ///   "music &lt;musicfile&gt; [loopfile]": with one name the file is played once. The command is removed when this
    ///   object is destroyed (Cmd_RemoveCommand of S_Shutdown)
    /// </summary>
    procedure RegisterCommands(const ACommands: IQ3CommandRegistry; const AArguments: IQ3CommandArguments;
      const APrint: IQ3HostConsole);
    /// <inheritdoc/>
    function GetHost: IQ3HostSound;
    /// <inheritdoc/>
    procedure BeginLevel;
    /// <inheritdoc/>
    procedure Update;
    /// <inheritdoc/>
    procedure Shutdown;
    /// <inheritdoc/>
    function Startup: Boolean;
    /// <inheritdoc/>
    procedure RawSamples(const ASamples: TArray<SmallInt>; AChannels, ASampleRate: Integer);
    /// <inheritdoc/>
    procedure StopAllSounds;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Console.Q3.Types;

const
  // the first sound of S_BeginRegistration: handle 0, which is also "no sound" for cgame
  DEFAULT_SOUND = 'sound/feedback/hit.wav';
  SMusicUsage: AnsiString = 'music <musicfile> [loopfile]'#10;

{ TQ3ClientSound }

class procedure TQ3ClientSound.RegisterVariables(const ACVars: IQ3CVarSystem);
begin
  ACVars.Get('s_volume', '0.8', Q3_CVAR_ARCHIVE);
  ACVars.Get('s_musicvolume', '0.25', Q3_CVAR_ARCHIVE);
  ACVars.Get('s_separation', '0.5', Q3_CVAR_ARCHIVE);
  ACVars.Get('s_doppler', '1', Q3_CVAR_ARCHIVE);
  ACVars.Get('s_khz', '22', Q3_CVAR_ARCHIVE);
  ACVars.Get('s_mixahead', '0.2', Q3_CVAR_ARCHIVE);
  ACVars.Get('s_mixPreStep', '0.05', Q3_CVAR_ARCHIVE);
end;

constructor TQ3ClientSound.Create(ASystem: TQ3SoundSystem; const ADevice: IQ3OutputSoundDevice;
  const AClock: IQ3ClientSoundClock; const ACVars: IQ3CVarSystem; const AHost: IQ3HostSound);
begin
  inherited Create;
  // first, so that the system is freed with this object even if something below raises
  FSystem := ASystem;
  if not Assigned(ASystem) then
    raise EArgumentNilException.Create('ASystem');
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create('ADevice');
  if not Assigned(AClock) then
    raise EArgumentNilException.Create('AClock');
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  if not Assigned(AHost) then
    raise EArgumentNilException.Create('AHost');
  FDevice := ADevice;
  FClock := AClock;
  FCVars := ACVars;
  FHost := AHost;
  ReadVariables;
  FSystem.Init;
  FSystem.BeginRegistration;
  FSystem.RegisterSound(DEFAULT_SOUND);
end;

destructor TQ3ClientSound.Destroy;
begin
  // the output stops reading the buffer before anything goes; the host of cgame points into the system
  Shutdown;
  if Assigned(FCommands) then
    FCommands.RemoveCommand('music');
  FHost := nil;
  FSystem.Free;
  inherited Destroy;
end;

procedure TQ3ClientSound.ReadVariables;
begin
  FSystem.State.Volume := FCVars.VariableValue('s_volume');
  FSystem.State.MusicVolume := FCVars.VariableValue('s_musicvolume');
  FSystem.State.MixAhead := FCVars.VariableValue('s_mixahead');
  FSystem.State.MixPreStep := FCVars.VariableValue('s_mixPreStep');
  FSystem.State.Doppler := FCVars.VariableIntegerValue('s_doppler');
end;

procedure TQ3ClientSound.RegisterCommands(const ACommands: IQ3CommandRegistry;
  const AArguments: IQ3CommandArguments; const APrint: IQ3HostConsole);
begin
  if not Assigned(ACommands) then
    raise EArgumentNilException.Create('ACommands');
  if not Assigned(AArguments) then
    raise EArgumentNilException.Create('AArguments');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  FCommands := ACommands;
  FArguments := AArguments;
  FPrint := APrint;
  ACommands.AddCommand('music', MusicCommand);
end;

procedure TQ3ClientSound.MusicCommand;
begin
  if FArguments.Count = 2 then
  begin
    FSystem.StartBackgroundTrack(string(FArguments.Argv(1)), string(FArguments.Argv(1)));
    FSystem.ClearBackgroundLoop;
  end
  else if FArguments.Count = 3 then
    FSystem.StartBackgroundTrack(string(FArguments.Argv(1)), string(FArguments.Argv(2)))
  else
    FPrint.Print(SMusicUsage);
end;

function TQ3ClientSound.GetHost: IQ3HostSound;
begin
  Result := FHost;
end;

procedure TQ3ClientSound.BeginLevel;
begin
  FSystem.DisableSounds;
  FSystem.BeginRegistration;
end;

procedure TQ3ClientSound.Update;
begin
  ReadVariables;
  FSystem.Update;
  FClock.NextFrame;
end;

procedure TQ3ClientSound.RawSamples(const ASamples: TArray<SmallInt>; AChannels, ASampleRate: Integer);
const
  // S_RawSamples( ssize, 22050, 2, n, sbuf, 1.0f ) of RoQInterrupt
  FULL_VOLUME = 1;
begin
  if Length(ASamples) > 0 then
    FSystem.Raw.RawSamples(ASamples, ASampleRate, AChannels, FULL_VOLUME);
end;

procedure TQ3ClientSound.StopAllSounds;
begin
  FSystem.StopAllSounds;
end;

procedure TQ3ClientSound.Shutdown;
begin
  if Assigned(FDevice) then
    FDevice.Close;
  if Assigned(FSystem) then
    FSystem.Shutdown;
end;

// S_Init: the sounds that were registered stay (s_numSfx is not cleared), the system is muted until
// S_BeginRegistration (BeginLevel)
function TQ3ClientSound.Startup: Boolean;
begin
  ReadVariables;
  Result := FDevice.Open;
  if Result then
    FSystem.Init;
end;

end.
