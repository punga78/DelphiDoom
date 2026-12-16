{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the contract of the frame for the parity tools         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Parity.FrameSource.Intf;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Parity.Types;

type
  /// <summary>
  ///   The frame that the renderer has just drawn, as the parity tools read it. The software renderer has
  ///   one; the OpenGL one does not (its calls are recorded by Framework\Sistema\OpenGlBinding\Recorder)
  /// </summary>
  IEngineParityFrameSource = interface
    ['{6F1C2B7E-9A34-4D58-B0E1-7C5A2D8F9B13}']
    /// <summary>
    ///   The pixels of the frame, how big they are (1 or 4 bytes), where the view is and the hash of the palette
    ///   (0 in the modes of 32 bits); False if the engine has no screen yet, or has no such frame
    /// </summary>
    function Capture(out APixels: Pointer; out ABytesPerPixel: Integer; out ALayout: TParityFrameLayout;
      out APaletteHash: UInt64): Boolean;
    /// <summary>The frame as 32 bit pixels in any mode (the 8 bit ones go through the palette); the width and height</summary>
    /// <remarks>Raises EParityException if the renderer has no such frame</remarks>
    function ReadRgb(out AWidth, AHeight: Integer): Pointer;
  end;

implementation

end.
