{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom audio library - the music settings read from the options   }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomAudio.OptionsSettings;

{$I DelphiDoom.XcomAudio.inc}

interface

uses
  DelphiDoom.XcomEngine.Options, DelphiDoom.XcomAudio.Intf;

type
  /// <summary>IXcomMusicSettings on the options of the game; the options belong to the game, not to this class</summary>
  TXcomOptionsMusicSettings = class(TInterfacedObject, IXcomMusicSettings)
  strict private
    FOptions: TXcomOptions;
  public
    /// <summary>Creates the settings that read the engine options.</summary>
    constructor Create(AOptions: TXcomOptions);
    /// <summary>Tells whether the music is muted.</summary>
    function Mute: Boolean;
    /// <summary>Tells whether the music always loops.</summary>
    function AlwaysLoop: Boolean;
    /// <summary>Returns the preferred music format.</summary>
    function PreferredFormat: Integer;
  end;

implementation

constructor TXcomOptionsMusicSettings.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  FOptions := AOptions;
end;

function TXcomOptionsMusicSettings.Mute: Boolean;
begin
  Result := FOptions.Mute;
end;

function TXcomOptionsMusicSettings.AlwaysLoop: Boolean;
begin
  Result := FOptions.GetBool('musicAlwaysLoop');
end;

function TXcomOptionsMusicSettings.PreferredFormat: Integer;
begin
  Result := FOptions.PreferredMusic;
end;

end.
