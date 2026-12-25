{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the spectre effect as the renderer rules ask it        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Fuzz.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of the spectre effect of the renderer rules of Doom, Heretic and Hexen that depends on the
  ///   renderer of the program (issue #252, slice 3). An interface of its own and not a method of
  ///   IEngineRendererRuleSteps because the table of the offsets (r_col_fz) exists only in those three games:
  ///   r_col_fz of Strife has no R_InitFuzzTable. Cold: when the renderer starts, when the size of the screen
  ///   changes and when the console command of the effect changes it
  /// </summary>
  IEngineRendererFuzz = interface
    ['{C3E81F5A-6D29-4B70-9A14-2F8E5B7D0C63}']
    /// <summary>
    ///   The table of the offsets of the spectres for the width of the screen: R_InitFuzzTable of r_col_fz in
    ///   software; nothing in OpenGL, that has no column drawers
    /// </summary>
    procedure InitFuzzTable;
    /// <summary>
    ///   The option of the effect (use32bitfuzzeffect, useclassicfuzzeffect) has changed: the software chooses
    ///   again the drawing routines; nothing in OpenGL
    /// </summary>
    procedure FuzzEffectChanged;
  end;

implementation

end.
