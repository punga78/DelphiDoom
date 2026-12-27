{******************************************************************************}
{                                                                              }
{  DelphiDoom: speed library - the palettes of the translated game             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.GamePalettes.Intf;

{$I DelphiDoom.Speed.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The PLAYPAL and the COLORMAP that the translation of SPEEDH.JCL made: the colors in which the pictures of
  ///   the 3D models are drawn
  /// </summary>
  ISpeedGamePalettes = interface
    ['{9B3E5C27-81D4-4F6A-A0B2-4C7D19E8F563}']
    /// <summary>
    ///   The 768 bytes of PLAYPAL and the light levels of COLORMAP; False, with nil bytes, before a translation
    /// </summary>
    function TryGetPalettes(out APlayPal, AColorMap: TBytes): Boolean;
  end;

implementation

end.
