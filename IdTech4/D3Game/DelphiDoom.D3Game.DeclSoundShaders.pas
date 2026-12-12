{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the sound shaders of the declarations     }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DeclSoundShaders;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Intf, DelphiDoom.D3Game.SoundShaders.Intf;

type
  /// <summary>
  ///   <c>ID3SoundShaders</c> over the declaration manager. A sound declaration that is not a sound shader (a
  ///   manager with a placeholder type) has no flags and counts as having a sample.
  /// </summary>
  TD3DeclSoundShaders = class(TInterfacedObject, ID3SoundShaders)
  strict private
    FFinder: IDeclFinder;
  public
    /// <summary>Over the finder of the declarations</summary>
    constructor Create(const AFinder: IDeclFinder);
    /// <summary>The flags and the samples of the shader of that name</summary>
    function FindShader(const AName: AnsiString): TD3SoundShaderInfo;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types, DelphiDoom.Decl.Sound.Intf;

constructor TD3DeclSoundShaders.Create(const AFinder: IDeclFinder);
begin
  inherited Create;
  FFinder := AFinder;
end;

function TD3DeclSoundShaders.FindShader(const AName: AnsiString): TD3SoundShaderInfo;
var
  LSound: IDeclSound;
  LAlternate: IDecl;
begin
  Result.Flags := 0;
  Result.HasSounds := True;
  Result.AltShader := '';
  if Supports(FFinder.FindType(DECL_SOUND, AName), IDeclSound, LSound) then
  begin
    Result.Flags := LSound.GetParms.SoundShaderFlags;
    Result.HasSounds := LSound.GetNumSounds > 0;
    if Supports(LSound.GetAltSound, IDecl, LAlternate) then
      Result.AltShader := LAlternate.GetName;
  end;
end;

end.
