{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - IRoqPlayer                                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.RoqPlayer.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  DelphiDoom.Imaging.Types, DelphiDoom.Cinematic.Types, DelphiDoom.Cinematic.RoqPlayerImage;

type
  /// <summary>
  ///   Gives the image of a cinematic for a time that the caller provides: the player
  ///   never reads a clock
  /// </summary>
  IRoqPlayer = interface
    ['{0A6C94D7-3E18-4F52-B7A9-D2E5C813F640}']
    /// <summary>The frame that is on screen at AMilliseconds, which is a time on the clock of the caller</summary>
    function ImageForTime(AMilliseconds: Integer): TRoqPlayerImage;
    /// <summary>The next call to ImageForTime is the start of the cinematic</summary>
    procedure ResetTime;
  end;

implementation

end.
