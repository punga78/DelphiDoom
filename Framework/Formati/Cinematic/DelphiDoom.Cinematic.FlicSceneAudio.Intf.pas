{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - IFlicSceneAudio                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.FlicSceneAudio.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  System.SysUtils, DelphiDoom.Cinematic.Flic.Scene.Types;

type
  /// <summary>
  ///   The sound that goes with a scene (the voice of an introduction, the music of an ending). The scene says
  ///   when it starts and when it is over; what plays and how is the audio's own business
  /// </summary>
  IFlicSceneAudio = interface
    ['{7C0E5A92-31D8-4B76-A4F9-186BD2E3C507}']
    /// <summary>The first update of the scene</summary>
    procedure SceneStarted;
    /// <summary>The scene ended by itself (ASkipped False) or was skipped: the sound stops</summary>
    procedure SceneFinished(ASkipped: Boolean);
  end;

implementation

end.
