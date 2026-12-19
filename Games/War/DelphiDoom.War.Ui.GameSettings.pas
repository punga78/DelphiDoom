{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the settings of the game                          }
{                                                                              }
{  Port of war1 (acoto87/war1), the fields of WarContext that the cheats and   }
{  wg_setGlobalScale, wg_setGlobalSpeed, wg_setMusicVolume, wg_setSoundVolume  }
{  of war_game.c change, (c) 2019 Alejandro Coto Gutierrez, zlib License (see  }
{  Games\War\LICENSE-war1.txt). This is an altered version, not the original.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ui.GameSettings;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Ui.Intf;

type
  /// <summary>
  ///   The settings: the cheats on (wg_initGame turns them on), the audio, the scale of the window and the speed of the
  ///   game. A scale or a speed below 1 is 1; a volume is between 0 and 1
  /// </summary>
  TWarGameSettings = class(TInterfacedObject, IWarGameSettings)
  strict private
    FCheatsEnabled: Boolean;
    FMusicEnabled: Boolean;
    FSoundEnabled: Boolean;
    FAudioEnabled: Boolean;
    FGlobalScale: Single;
    FGlobalSpeed: Single;
    FMusicVolume: Single;
    FSoundVolume: Single;
  public
    /// <summary>Creates the settings with cheats, music and sound enabled, scale 3, speed 1 and full volumes.</summary>
    constructor Create;
    /// <summary>Returns whether cheats are enabled.</summary>
    function GetCheatsEnabled: Boolean;
    /// <summary>Sets whether cheats are enabled.</summary>
    procedure SetCheatsEnabled(AValue: Boolean);
    /// <summary>Returns whether music is enabled.</summary>
    function GetMusicEnabled: Boolean;
    /// <summary>Sets whether music is enabled.</summary>
    procedure SetMusicEnabled(AValue: Boolean);
    /// <summary>Returns whether sound effects are enabled.</summary>
    function GetSoundEnabled: Boolean;
    /// <summary>Sets whether sound effects are enabled.</summary>
    procedure SetSoundEnabled(AValue: Boolean);
    /// <summary>Returns whether audio is enabled.</summary>
    function GetAudioEnabled: Boolean;
    /// <summary>Sets whether audio is enabled.</summary>
    procedure SetAudioEnabled(AValue: Boolean);
    /// <summary>Returns the window scale.</summary>
    function GetGlobalScale: Single;
    /// <summary>Returns the game speed.</summary>
    function GetGlobalSpeed: Single;
    /// <summary>Returns the music volume.</summary>
    function GetMusicVolume: Single;
    /// <summary>Returns the sound effects volume.</summary>
    function GetSoundVolume: Single;
    /// <summary>Sets the window scale, not less than 1.</summary>
    procedure SetGlobalScale(AScale: Single);
    /// <summary>Sets the game speed, not less than 1.</summary>
    procedure SetGlobalSpeed(ASpeed: Single);
    /// <summary>Sets the music volume, limited between 0 and 1.</summary>
    procedure SetMusicVolume(AVolume: Single);
    /// <summary>Sets the sound effects volume, limited between 0 and 1.</summary>
    procedure SetSoundVolume(AVolume: Single);
  end;

implementation

{ TWarGameSettings }

constructor TWarGameSettings.Create;
begin
  inherited Create;
  FCheatsEnabled := True;
  FMusicEnabled := True;
  FSoundEnabled := True;
  // wg_initGame: the window starts at three times the size of the game
  FGlobalScale := 3;
  FGlobalSpeed := 1;
  FMusicVolume := 1;
  FSoundVolume := 1;
end;

function TWarGameSettings.GetCheatsEnabled: Boolean;
begin
  Result := FCheatsEnabled;
end;

procedure TWarGameSettings.SetCheatsEnabled(AValue: Boolean);
begin
  FCheatsEnabled := AValue;
end;

function TWarGameSettings.GetMusicEnabled: Boolean;
begin
  Result := FMusicEnabled;
end;

procedure TWarGameSettings.SetMusicEnabled(AValue: Boolean);
begin
  FMusicEnabled := AValue;
end;

function TWarGameSettings.GetSoundEnabled: Boolean;
begin
  Result := FSoundEnabled;
end;

procedure TWarGameSettings.SetSoundEnabled(AValue: Boolean);
begin
  FSoundEnabled := AValue;
end;

function TWarGameSettings.GetAudioEnabled: Boolean;
begin
  Result := FAudioEnabled;
end;

procedure TWarGameSettings.SetAudioEnabled(AValue: Boolean);
begin
  FAudioEnabled := AValue;
end;

function TWarGameSettings.GetGlobalScale: Single;
begin
  Result := FGlobalScale;
end;

function TWarGameSettings.GetGlobalSpeed: Single;
begin
  Result := FGlobalSpeed;
end;

function TWarGameSettings.GetMusicVolume: Single;
begin
  Result := FMusicVolume;
end;

function TWarGameSettings.GetSoundVolume: Single;
begin
  Result := FSoundVolume;
end;

procedure TWarGameSettings.SetGlobalScale(AScale: Single);
begin
  if AScale > 1 then
    FGlobalScale := AScale
  else
    FGlobalScale := 1;
end;

procedure TWarGameSettings.SetGlobalSpeed(ASpeed: Single);
begin
  if ASpeed > 1 then
    FGlobalSpeed := ASpeed
  else
    FGlobalSpeed := 1;
end;

procedure TWarGameSettings.SetMusicVolume(AVolume: Single);
begin
  if AVolume < 0 then
    FMusicVolume := 0
  else if AVolume > 1 then
    FMusicVolume := 1
  else
    FMusicVolume := AVolume;
end;

procedure TWarGameSettings.SetSoundVolume(AVolume: Single);
begin
  if AVolume < 0 then
    FSoundVolume := 0
  else if AVolume > 1 then
    FSoundVolume := 1
  else
    FSoundVolume := AVolume;
end;

end.
