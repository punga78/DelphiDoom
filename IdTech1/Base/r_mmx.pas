//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit r_mmx;

interface

uses
  d_delphi;

type
  /// <summary>
  ///   The batched colour operations of the renderer as static methods (issue #266)
  /// </summary>
  TRendererMmx = class sealed
  public
    //==============================================================================
    //
    // R_BatchColorAdd32_MMX
    //
    //==============================================================================
    /// <summary>Adds a colour to a run of 32 bit pixels with saturation; False if the caller must do it.</summary>
    class function R_BatchColorAdd32_MMX(const ADest0: PLongWord; const AColor: Cardinal; const ANumpixels: integer): boolean; static;
    //==============================================================================
    //
    // R_BatchColorShade_AMD
    //
    //==============================================================================
    /// <summary>Halves a run of bytes; False if the caller must do it.</summary>
    class function R_BatchColorShade_AMD(const ADest0: PByte; const ANumbytes: integer): boolean; static;
  end;

implementation

uses
  DelphiDoom.MathCore.PixelBatch;

//==============================================================================
//
// R_BatchColorAdd32_MMX
//
//==============================================================================
// The same checks and the same bytes as the old MMX code, in Pascal (DelphiDoom.MathCore.PixelBatch)
class function TRendererMmx.R_BatchColorAdd32_MMX(const ADest0: PLongWord; const AColor: Cardinal; const ANumpixels: integer): boolean;
var
  LCount: integer;
begin
  if AColor = 0 then
  begin
    result := true;
    exit;
  end;

  LCount := ANumpixels * 4;
  if LCount and 7 <> 0 then
  begin
    result := false;
    exit;
  end;

  result := true;

  if LCount = 0 then
    exit;

  TPixelBatch.AddSaturated(System.PByte(ADest0), AColor, LCount);
end;

//==============================================================================
//
// R_BatchColorShade_AMD
//
//==============================================================================
// The same bytes as the old 3DNow code, in Pascal (DelphiDoom.MathCore.PixelBatch)
class function TRendererMmx.R_BatchColorShade_AMD(const ADest0: PByte; const ANumbytes: integer): boolean;
begin
  // Issue #40: only on a processor with 3DNow. pavgusb rounds the half up, the plain code of
  // the caller rounds it down: on the same machine the two programs must shade the screen alike (a
  // processor without 3DNow, that is every recent one, gave a pixel one unit brighter at 64 bit)
  if TDelphiRoutines.AMD3DNowMachine = 0 then
  begin
    result := false;
    exit;
  end;

  result := true;

  if ANumbytes = 0 then
    exit;

  TPixelBatch.HalveBytes(System.PByte(ADest0), ANumbytes);
end;

end.
