{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the contracts of the sound of the client    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Sound.Intf;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Audio.Q3.Intf, DelphiDoom.Q3Host.Client.Intf;

type
  /// <summary>IQ3SoundClock whose frame counter (cls.framecount) the client advances</summary>
  // stile-ok: S05 contratti del suono del client
  IQ3ClientSoundClock = interface(IQ3SoundClock)
    ['{9B4E1D27-6A35-4C8F-B0D2-7E51A9C3F684}']
    /// <summary>One more frame of the client is over</summary>
    procedure NextFrame;
  end;

  /// <summary>The DMA of the sound system on an output of the machine that is opened and closed</summary>
  // stile-ok: S05 contratti del suono del client
  IQ3OutputSoundDevice = interface(IQ3SoundDevice)
    ['{2F8C6A14-D90B-4E73-95A1-4B6D0E82C357}']
    /// <summary>SNDDMA_Init: false when there is no device that can play</summary>
    function Open: Boolean;
    /// <summary>SNDDMA_Shutdown: when it returns nobody reads the buffer any more</summary>
    procedure Close;
  end;

  /// <summary>The sound of the client of the process: what cgame calls and what the client does around it</summary>
  // stile-ok: S05 contratti del suono del client
  IQ3ClientSound = interface
    ['{C7A05E3B-1842-4D96-8F4C-03B9D5E7A261}']
    /// <summary>The S_* calls of cgame</summary>
    function GetHost: IQ3HostSound;
    /// <summary>A new level: S_DisableSounds (CL_ShutdownAll) and S_BeginRegistration (CL_StartHunkUsers)</summary>
    procedure BeginLevel;
    /// <summary>S_Update and the end of a frame of the client</summary>
    procedure Update;
    /// <summary>S_Shutdown: the output is closed; the calls that follow are still accepted</summary>
    procedure Shutdown;
    /// <summary>
    ///   S_Init after S_Shutdown (snd_restart): the output opens again and the sound is muted until a level begins;
    ///   False when the output does not open (the game goes on without sound)
    /// </summary>
    function Startup: Boolean;
    /// <summary>The S_* calls of cgame</summary>
    property Host: IQ3HostSound read GetHost;
  end;

  /// <summary>What a cinematic does with the sound of the client (cl_cin.c)</summary>
  // stile-ok: S05 contratti del suono del client
  IQ3ClientRawSound = interface
    ['{6E1B3F82-A47D-4C59-9D20-B5C8E3714F06}']
    /// <summary>S_RawSamples with the volume 1: 16 bit samples, interleaved when there are two channels</summary>
    procedure RawSamples(const ASamples: TArray<SmallInt>; AChannels, ASampleRate: Integer);
    /// <summary>S_StopAllSounds: the effects, the loops and the background track</summary>
    procedure StopAllSounds;
  end;

implementation

end.
