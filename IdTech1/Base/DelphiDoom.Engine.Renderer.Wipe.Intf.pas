{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the screen wipe asks of the renderer              }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Wipe.Intf;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Imaging.Intf,
  DelphiDoom.Imaging.ImagingMeltWipe.Intf;

type
  /// <summary>
  ///   The part of the screen wipe (f_wipe.pas) that depends on the renderer of the program
  ///   (issue #252, slice 4): how the screen is read and where the melt draws. Tepid: once per
  ///   wipe or per tic of a wipe; the columns of the melt stay in IImagingMeltWipe
  /// </summary>
  IEngineRendererWipe = interface
    ['{8D1E4B73-25C9-4A0F-9E6B-3F7A1C52D8E9}']
    /// <summary>
    ///   Copies the screen, 32 bits per pixel, SCREENWIDTH x SCREENHEIGHT, top row first, to
    ///   ADestination
    /// </summary>
    procedure ReadScreen(const ADestination: PLongWordArray);
    /// <summary>
    ///   Starts AMelt from AStart to AEnd (SCREENWIDTH x SCREENHEIGHT each) on the buffer the
    ///   renderer shows during the wipe
    /// </summary>
    procedure StartMelt(const AMelt: IImagingMeltWipe; const AStart, AEnd: PLongWordArray);
    /// <summary>True if a wipe given by wipe_ConfigureCustom replaces the melt (Radix fades)</summary>
    function RunsCustomWipe: Boolean;
  end;

implementation

end.
