{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - composition root of the library            }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.Factory;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.Decl.Intf, DelphiDoom.Audio.D3.Types, DelphiDoom.Audio.SoundSample.Cache,
  DelphiDoom.D3Sound.Output.Intf, DelphiDoom.D3Sound.System;

type
  /// <summary>The only place of the library that puts the concrete classes together</summary>
  TD3SoundFactory = class sealed
  public
    /// <summary>
    ///   A sound system whose shaders come from the declarations and whose samples come from the cache (not owned:
    ///   it must outlive the system and every world). The system is counted: keep it through an interface
    /// </summary>
    class function CreateSystem(const AOutput: ID3SoundOutput; const AFinder: IDeclFinder;
      const ACache: TSoundSampleCache; const ACvars: TD3SoundCvars): TD3SoundSystem; static;
  end;

implementation

uses
  DelphiDoom.D3Sound.DeclShaderSource;

{ TD3SoundFactory }

class function TD3SoundFactory.CreateSystem(const AOutput: ID3SoundOutput; const AFinder: IDeclFinder;
  const ACache: TSoundSampleCache; const ACvars: TD3SoundCvars): TD3SoundSystem;
begin
  Result := TD3SoundSystem.Create(AOutput, ACvars, TD3DeclSoundShaderSource.Create(AFinder, ACache));
end;

end.
