{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - what an emitter asks of its world          }
{                                                                              }
{  Port of Doom 3 (id Software): the members of idSoundWorldLocal and          }
{  idSoundSystemLocal that idSoundEmitterLocal reads (soundWorld->game44kHz,   }
{  listenerPos, listenerArea, ResolveOrigin, GetCurrent44kHzTime,              }
{  declManager->FindSound), as a small interface.                              }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.EmitterHost.Intf;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.Audio.D3.Types, DelphiDoom.D3Sound.Shader;

type
  /// <summary>The world as one of its emitters sees it</summary>
  ID3SoundEmitterHost = interface
    ['{4F86A0C3-2B1D-4E95-8C7A-61E3D0B5F249}']
    /// <summary>soundSystemLocal.GetCurrent44kHzTime: the time of the mixing</summary>
    function GetCurrent44kHzTime: Integer;
    /// <summary>soundWorld->game44kHz: the time of the game at the last placing of the listener</summary>
    function GetGame44kHzTime: Integer;
    /// <summary>declManager->FindSound: nil when there is no sound shader of that name</summary>
    function FindShader(const AName: AnsiString): TD3SoundShader;
    /// <summary>idSoundEmitterLocal::Spatialize against the listener and the portals of the world</summary>
    procedure Spatialize(var ASpace: TD3EmitterSpace);
  end;

implementation

end.
