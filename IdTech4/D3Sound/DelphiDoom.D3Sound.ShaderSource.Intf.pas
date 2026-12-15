{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - where the world finds a sound shader       }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.ShaderSource.Intf;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.D3Sound.Shader;

type
  /// <summary><c>declManager->FindSound</c> as the sound world needs it</summary>
  ID3SoundShaderSource = interface
    ['{93D2B5A0-7E18-4C6F-8A42-1B0F7C35E9D8}']
    /// <summary>
    ///   The shader of that name, always the same object for the same name (any case); nil when there is no
    ///   sound declaration of that name. The source owns the shaders
    /// </summary>
    function FindShader(const AName: AnsiString): TD3SoundShader;
  end;

implementation

end.
