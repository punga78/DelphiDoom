{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - what the game asks of the sound            }
{                                                                              }
{  Port of Doom 3 (id Software): the part of idSoundEmitter and idSoundWorld   }
{  (sound\sound.h) that the game calls, as two small interfaces.               }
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
unit DelphiDoom.D3Sound.Intf;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Decl.Sound.Types,
  DelphiDoom.D3Sound.Types;

type
  /// <summary>
  ///   idSoundEmitter: the sounds of one entity, on eight channels. The world owns it (an entity keeps the interface
  ///   until it calls <c>FreeEmitter</c>); after the world is gone every method does nothing.
  /// </summary>
  // stile-ok: S05 emettitore e mondo sono il contratto unico che il gioco vede
  ID3SoundEmitter = interface
    ['{6A1E3C59-8D24-4B07-9F31-25C7E0A84D16}']
    /// <summary>Where the sound is (Doom units), the listener that hears it as its own, the parms of the entity</summary>
    procedure UpdateEmitter(const AOrigin: TIdVec3; const AListenerId: Integer; const AParms: TSoundShaderParms);
    /// <summary>
    ///   Starts the shader of that name on a channel (<c>D3_SCHANNEL_ANY</c>: any free one); the diversity (0..1)
    ///   picks the sample. The length of the sound in milliseconds; 0 when nothing started
    /// </summary>
    function StartSound(const AShader: AnsiString; const AChannel: Integer; const ADiversity: Single;
      const AFlags: Integer; const AAllowSlow: Boolean = True): Integer;
    /// <summary>Overrides the parms of the sounds on a channel (any channel with <c>D3_SCHANNEL_ANY</c>)</summary>
    procedure ModifySound(const AChannel: Integer; const AParms: TSoundShaderParms);
    /// <summary>Stops a channel (all with <c>D3_SCHANNEL_ANY</c>)</summary>
    procedure StopSound(const AChannel: Integer);
    /// <summary>Fades a channel to a level in dB over some seconds</summary>
    procedure FadeSound(const AChannel: Integer; const ATo, AOverSeconds: Single);
    /// <summary>A sound is still on (the world finds out when the listener is placed)</summary>
    function CurrentlyPlaying: Boolean;
    /// <summary>idSoundEmitter::Free: immediately, or after the sounds that are on have finished</summary>
    procedure FreeEmitter(const AImmediate: Boolean);
    /// <summary>The slot of the emitter in the world (never 0)</summary>
    function Index: Integer;
  end;

  /// <summary>idSoundWorld as the game uses it: emitters, the listener and the classes of sounds</summary>
  // stile-ok: S05 emettitore e mondo sono il contratto unico che il gioco vede
  ID3SoundWorld = interface
    ['{0C7B52E1-4A96-4F38-B1D0-9E6F38A21C57}']
    /// <summary>A free emitter (a freed one is given out again)</summary>
    function AllocSoundEmitter: ID3SoundEmitter;
    /// <summary>
    ///   Where the listener is and looks, its id (the sounds of that id are not spatialized), the time of the game;
    ///   it also finds out which sounds have finished and where the others are heard from
    /// </summary>
    procedure PlaceListener(const AOrigin: TIdVec3; const AAxis: TIdMat3; const AListenerId, AGameTime: Integer;
      const AAreaName: AnsiString);
    /// <summary>Clears every emitter (a new map)</summary>
    procedure ClearAllSoundEmitters;
    /// <summary>Stops every sound</summary>
    procedure StopAllSounds;
    /// <summary>Fades every sound of a class (0..3) to a level in dB over some seconds</summary>
    procedure FadeSoundClasses(const ASoundClass: Integer; const ATo, AOverSeconds: Single);
    /// <summary>The emitters and the sounds that are on</summary>
    function GetStatistics: TD3SoundWorldStatistics;
  end;

implementation

end.
