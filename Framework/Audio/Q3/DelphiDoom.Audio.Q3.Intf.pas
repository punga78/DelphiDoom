{******************************************************************************}
{                                                                              }
{  DelphiDoom: audio library - Quake III sound, injected contracts             }
{  Based on the Quake III Arena GPL Source Code (id Software)                  }
{  Copyright (C) 1999-2005 Id Software, Inc.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Audio.Q3.Intf;
{$I DelphiDoom.Audio.inc}

interface

uses
  System.SysUtils, DelphiDoom.Audio.Q3.Types;

type
  /// <summary>
  ///   The time of the sound system: Com_Milliseconds and the frame counter of the client
  ///   (cls.framecount), given from outside so that a test controls them
  /// </summary>
  // stile-ok: S05 contratti del sistema sonoro
  IQ3SoundClock = interface
    ['{5A1C7E32-8B64-4D09-A3F1-62E7C0D95B18}']
    /// <summary>Com_Milliseconds</summary>
    function GetMilliseconds: Integer;
    /// <summary>cls.framecount</summary>
    function GetFrameCount: Integer;
    /// <summary>Com_Milliseconds</summary>
    property Milliseconds: Integer read GetMilliseconds;
    /// <summary>cls.framecount</summary>
    property FrameCount: Integer read GetFrameCount;
  end;

  /// <summary>
  ///   The device that plays the DMA buffer (SNDDMA_*): what Quake III asks of the
  ///   platform, nothing else
  /// </summary>
  // stile-ok: S05 contratti del sistema sonoro
  IQ3SoundDevice = interface
    ['{C3E4B906-1D7A-4F58-9B20-A8F6D13E4C75}']
    /// <summary>The format of the buffer (after SNDDMA_Init)</summary>
    function GetDma: TQ3DmaInfo;
    /// <summary>The buffer that the mixer writes: Samples * SampleBits / 8 bytes</summary>
    function GetBuffer: PByte;
    /// <summary>SNDDMA_GetDMAPos: the position of the device, in samples of the buffer</summary>
    function GetPosition: Integer;
    /// <summary>SNDDMA_BeginPainting</summary>
    procedure BeginPainting;
    /// <summary>SNDDMA_Submit</summary>
    procedure Submit;
    /// <summary>The format of the buffer</summary>
    property Dma: TQ3DmaInfo read GetDma;
  end;

  /// <summary>Where the files of sounds come from (FS_ReadFile)</summary>
  // stile-ok: S05 contratti del sistema sonoro
  IQ3SoundFileSource = interface
    ['{E8A2D571-3F96-4B0C-8D14-7C5B9A0F2E63}']
    /// <summary>The bytes of the file; False if it does not exist</summary>
    function ReadFile(const AName: string; out ABytes: TBytes): Boolean;
  end;

  /// <summary>
  ///   The background track of the sound system (S_StartBackgroundTrack and the two that
  ///   go with it): the sound system only knows this, who builds it gives it one
  /// </summary>
  // stile-ok: S05 contratti del sistema sonoro
  IQ3BackgroundMusic = interface
    ['{4D7B1F93-A2C6-4E58-9B07-61E3D8C5A4F2}']
    /// <summary>
    ///   S_StartBackgroundTrack: the intro, then the loop over and over (an empty loop is
    ///   the intro). An empty intro changes nothing
    /// </summary>
    procedure Start(const AIntro, ALoop: string);
    /// <summary>The track that runs ends with its file (the "music" command with one name)</summary>
    procedure ClearLoop;
    /// <summary>S_StopBackgroundTrack: what was waiting in the raw samples is thrown away</summary>
    procedure Stop;
    /// <summary>S_UpdateBackgroundTrack: fills the room of the raw samples</summary>
    procedure Update;
    /// <summary>True while a file is being fed to the mixer</summary>
    function IsPlaying: Boolean;
  end;

implementation

end.
