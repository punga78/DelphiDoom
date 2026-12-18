{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingWallScale                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingWallScale.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>The scale of the texture of a wall at an angle</summary>
  IImagingWallScale = interface
    ['{F3A6D940-1B58-4E72-A0C3-8E7B5D214F69}']
    /// <summary>The scale in 16.16, with the limits of the engine; AOverflow tells that a limit was hit</summary>
    function FromGlobalAngle(const AContext: TImagingScaleContext; AVisAngle: Cardinal;
      out AOverflow: Boolean): Integer;
    /// <summary>The same without the overflow flag</summary>
    function FromGlobalAngleFixed(const AContext: TImagingScaleContext;
      AVisAngle: Cardinal): Integer;
    /// <summary>The same in floating point</summary>
    function FromGlobalAngleDouble(const AContext: TImagingScaleContext;
      AVisAngle: Cardinal): Double;
  end;

implementation

end.
