{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - IFlicSceneMaker                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.FlicSceneMaker.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  System.SysUtils, DelphiDoom.Cinematic.Flic.Scene.Types, DelphiDoom.Cinematic.FlicSceneAudio.Intf,
  DelphiDoom.Cinematic.Flic.Scene.Intf;

type
  /// <summary>Makes the scene of an animation by name: the part of a game that knows nothing of files and decoders</summary>
  IFlicSceneMaker = interface
    ['{5E1B8C37-D402-49A6-B7F3-0C96A4E5D218}']
    /// <summary>The scene, or nil if there is no such animation (it is skipped)</summary>
    function TryCreateScene(const AName: string; const AOptions: TFlicSceneOptions;
      const AAudio: IFlicSceneAudio): IFlicScene;
  end;

implementation

end.
