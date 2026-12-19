{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - which sounds a game asked for                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.SoundJournal;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.Intf,
  DelphiDoom.Keen.SoundManager.Intf;

type
  /// <summary>
  ///   A sound manager that counts the sounds the game asks it to play and gives every call to another manager.
  ///   The count says what happened in a game without ears and without a picture: a sound is a fact of the game
  ///   (Keen jumped, took a bonus, an enemy became a flower, a level was entered)
  /// </summary>
  TKeenSoundJournal = class(TInterfacedObject, IKeenSoundManager)
  strict private
    FInner: IKeenSoundManager;
    FCounts: array[0..KEEN_NUMSOUNDS - 1] of Integer;
  public
    /// <summary>Creates the journal wrapping the inner sound manager.</summary>
    constructor Create(const AInner: IKeenSoundManager);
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
    /// <summary>How many times the sound was asked for (also when a sound of a higher priority kept it from playing)</summary>
    function Count(ASound: Integer): Integer;
    /// <summary>The sounds that were asked for as "number x times", in the order of their numbers; empty for none</summary>
    function Summary: string;
  end;

implementation

{ TKeenSoundJournal }

constructor TKeenSoundJournal.Create(const AInner: IKeenSoundManager);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create('AInner');
  FInner := AInner;
end;

function TKeenSoundJournal.GetMode: TKeenSoundMode;
begin
  Result := FInner.Mode;
end;

procedure TKeenSoundJournal.SetMode(AMode: TKeenSoundMode);
begin
  FInner.Mode := AMode;
end;

procedure TKeenSoundJournal.PlaySound(ASound: Integer);
begin
  if (ASound >= Low(FCounts)) and (ASound <= High(FCounts)) then
    Inc(FCounts[ASound]);
  FInner.PlaySound(ASound);
end;

procedure TKeenSoundJournal.StopSound;
begin
  FInner.StopSound;
end;

function TKeenSoundJournal.SoundPlaying: Integer;
begin
  Result := FInner.SoundPlaying;
end;

procedure TKeenSoundJournal.Service;
begin
  FInner.Service;
end;

procedure TKeenSoundJournal.WaitSoundDone;
begin
  FInner.WaitSoundDone;
end;

function TKeenSoundJournal.AdLibPresent: Boolean;
begin
  Result := FInner.AdLibPresent;
end;

function TKeenSoundJournal.TrySetMode(AMode: TKeenSoundMode): Boolean;
begin
  Result := FInner.TrySetMode(AMode);
end;

procedure TKeenSoundJournal.SetDefault(AGotIt: Boolean; AMode: TKeenSoundMode);
begin
  FInner.SetDefault(AGotIt, AMode);
end;

function TKeenSoundJournal.Count(ASound: Integer): Integer;
begin
  if (ASound >= Low(FCounts)) and (ASound <= High(FCounts)) then
    Result := FCounts[ASound]
  else
    Result := 0;
end;

function TKeenSoundJournal.Summary: string;
var
  LSound: Integer;
begin
  Result := '';
  for LSound := Low(FCounts) to High(FCounts) do
    if FCounts[LSound] > 0 then
    begin
      if Result <> '' then
        Result := Result + ' ';
      Result := Result + Format('%dx%d', [LSound, FCounts[LSound]]);
    end;
end;

end.
