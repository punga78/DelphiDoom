{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the game asks of a sound shader      }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SoundShaders.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>What a sound shader says that changes the state of the game</summary>
  TD3SoundShaderInfo = record
    /// <summary>The SSF_* bits of the shader</summary>
    Flags: Integer;
    /// <summary>A shader with no sample starts nothing</summary>
    HasSounds: Boolean;
    /// <summary>The name of the <c>altSound</c> shader; empty if there is none</summary>
    AltShader: AnsiString;
  end;

  /// <summary><c>declManager->FindSound</c> as far as the game without audio needs it</summary>
  ID3SoundShaders = interface // stile-ok: S05 il record e' il risultato dell'interfaccia
    ['{A4C9E710-3B52-4D8F-9E16-7D2C05B8F4A3}']
    /// <summary>The shader of that name; a default one is made for a name with no text, as the original does</summary>
    function FindShader(const AName: AnsiString): TD3SoundShaderInfo;
  end;

implementation

end.
