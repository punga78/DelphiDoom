{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the sound manager that two threads can call       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.LockedSoundManager;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.AudioLock.Intf,
  DelphiDoom.Keen.SoundManager.Intf;

type
  /// <summary>
  ///   A sound manager behind a lock: the game calls it from its thread while the sound output calls Service from
  ///   its own (in the original the timer interrupt, with the interrupts turned off around each change).
  ///   WaitSoundDone does not call Service: it waits for the output to end the sound, doing AIdle between two looks
  /// </summary>
  TKeenLockedSoundManager = class(TInterfacedObject, IKeenSoundManager)
  strict private
    FInner: IKeenSoundManager;
    FLock: IKeenAudioLock;
    FIdle: TProc;
  public
    /// <param name="AIdle">What a wait does between two looks (it must let the time of the sound go on)</param>
    /// <summary>Creates the manager wrapping the inner one so its calls are made under the audio lock.</summary>
    constructor Create(const AInner: IKeenSoundManager; const ALock: IKeenAudioLock; const AIdle: TProc);
    /// <summary>Returns the sound mode of the inner manager.</summary>
    function GetMode: TKeenSoundMode;
    /// <summary>Sets the sound mode of the inner manager.</summary>
    procedure SetMode(AMode: TKeenSoundMode);
    /// <summary>Plays the given sound.</summary>
    procedure PlaySound(ASound: Integer);
    /// <summary>Stops the sound being played.</summary>
    procedure StopSound;
    /// <summary>Returns the number of the sound being played.</summary>
    function SoundPlaying: Integer;
    /// <summary>Services the sound manager.</summary>
    procedure Service;
    /// <summary>Waits until the current sound is done.</summary>
    procedure WaitSoundDone;
    /// <summary>Tells whether an AdLib device is present.</summary>
    function AdLibPresent: Boolean;
    /// <summary>Tries to set the sound mode; returns whether it was accepted.</summary>
    function TrySetMode(AMode: TKeenSoundMode): Boolean;
    /// <summary>Sets the default sound mode when no configuration was found.</summary>
    procedure SetDefault(AGotIt: Boolean; AMode: TKeenSoundMode);
  end;

implementation

{ TKeenLockedSoundManager }

constructor TKeenLockedSoundManager.Create(const AInner: IKeenSoundManager; const ALock: IKeenAudioLock;
  const AIdle: TProc);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create('AInner');
  if not Assigned(ALock) then
    raise EArgumentNilException.Create('ALock');
  if not Assigned(AIdle) then
    raise EArgumentNilException.Create('AIdle');
  FInner := AInner;
  FLock := ALock;
  FIdle := AIdle;
end;

function TKeenLockedSoundManager.GetMode: TKeenSoundMode;
begin
  FLock.Enter;
  try
    Result := FInner.Mode;
  finally
    FLock.Leave;
  end;
end;

procedure TKeenLockedSoundManager.SetMode(AMode: TKeenSoundMode);
begin
  FLock.Enter;
  try
    FInner.Mode := AMode;
  finally
    FLock.Leave;
  end;
end;

procedure TKeenLockedSoundManager.PlaySound(ASound: Integer);
begin
  FLock.Enter;
  try
    FInner.PlaySound(ASound);
  finally
    FLock.Leave;
  end;
end;

procedure TKeenLockedSoundManager.StopSound;
begin
  FLock.Enter;
  try
    FInner.StopSound;
  finally
    FLock.Leave;
  end;
end;

function TKeenLockedSoundManager.SoundPlaying: Integer;
begin
  FLock.Enter;
  try
    Result := FInner.SoundPlaying;
  finally
    FLock.Leave;
  end;
end;

procedure TKeenLockedSoundManager.Service;
begin
  FLock.Enter;
  try
    FInner.Service;
  finally
    FLock.Leave;
  end;
end;

procedure TKeenLockedSoundManager.WaitSoundDone;
begin
  while SoundPlaying <> 0 do
    FIdle();
end;

function TKeenLockedSoundManager.AdLibPresent: Boolean;
begin
  Result := FInner.AdLibPresent;
end;

function TKeenLockedSoundManager.TrySetMode(AMode: TKeenSoundMode): Boolean;
begin
  FLock.Enter;
  try
    Result := FInner.TrySetMode(AMode);
  finally
    FLock.Leave;
  end;
end;

procedure TKeenLockedSoundManager.SetDefault(AGotIt: Boolean; AMode: TKeenSoundMode);
begin
  FLock.Enter;
  try
    FInner.SetDefault(AGotIt, AMode);
  finally
    FLock.Leave;
  end;
end;

end.
