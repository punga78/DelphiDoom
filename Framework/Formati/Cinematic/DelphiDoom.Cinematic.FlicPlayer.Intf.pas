{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - IFlicPlayer                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.FlicPlayer.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types, DelphiDoom.Cinematic.Flic.Types,
  DelphiDoom.Cinematic.Flic.Intf;

type
  /// <summary>
  ///   Gives the image of an animation for a time that the caller provides: the player
  ///   never reads a clock
  /// </summary>
  IFlicPlayer = interface
    ['{B4E07C93-52A1-4D68-9F3B-1C6A8D2E7F05}']
    /// <summary>The frame that is on screen at AMilliseconds, a time on the clock of the caller</summary>
    function ImageForTime(AMilliseconds: Integer): TFlicPlayerImage;
    /// <summary>The next call to ImageForTime is the start of the animation</summary>
    procedure ResetTime;
  end;

implementation

end.
