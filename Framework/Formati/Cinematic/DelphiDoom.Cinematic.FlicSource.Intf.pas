{******************************************************************************}
{                                                                              }
{  DelphiDoom: cinematic library - IFlicSource                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Cinematic.FlicSource.Intf;

{$I DelphiDoom.Cinematic.inc}

interface

uses
  System.SysUtils, DelphiDoom.Cinematic.Flic.Scene.Types;

type
  /// <summary>Where the files of the animations are: by name, not by path</summary>
  IFlicSource = interface
    ['{2F83B1D6-9A47-4C05-8E1B-D5C0763A9E48}']
    /// <summary>The bytes of the animation called AName; False if there is no such animation</summary>
    function TryRead(const AName: string; out ABytes: TBytes): Boolean;
  end;

implementation

end.
