{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - scenes of FLIC animations: contracts (#199) }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.Flic.Scene.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Cinematic.Flic.Scene.Types;

type
  /// <summary>
  ///   An animation that a viewer can skip. The caller gives the time on its own clock and whether the viewer
  ///   asked to skip (a key): the scene reads no clock and no keyboard
  /// </summary>
  IFlicScene = interface
    /// <summary>
    /// Name of the animation as given to the scene maker.
    /// </summary>
    ['{A94D6E13-5B2F-4807-93C1-E80F47D2B6A5}']
    function GetName: string;
    /// <summary>
    /// Current state: pending, playing, ended or skipped.
    /// </summary>
    function GetState: TFlicSceneState;
    /// <summary>The scene at AMilliseconds; ASkipRequested True ends it now if it can be skipped</summary>
    function Update(AMilliseconds: Integer; ASkipRequested: Boolean): TFlicSceneFrame;
    /// <summary>
    /// The animation name, for example the name of a Warcraft cave scene.
    /// </summary>
    property Name: string read GetName;
    /// <summary>
    /// Where the scene is; ended and skipped are final.
    /// </summary>
    property State: TFlicSceneState read GetState;
  end;

implementation

end.
