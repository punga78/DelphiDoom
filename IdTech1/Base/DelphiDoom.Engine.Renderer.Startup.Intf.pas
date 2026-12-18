{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the start of the game asks of the renderer        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Startup.Intf;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Scanner.ScriptGameDefines.Intf;

type
  /// <summary>
  ///   The part of the start of the game (D_DoomMain of the four d_main.pas) that depends on the
  ///   renderer of the program (issue #252, slice 3): the d_main units call it where they had a
  ///   branch of the define OPENGL. Cold: every method runs once, while the game starts
  /// </summary>
  IEngineRendererStartup = interface
    ['{4E7B2C19-8A3D-4F61-B5E2-0C9D7A16F384}']
    /// <summary>
    ///   Reads -fullscreen, then -nofullscreen and -windowed, and sets the full screen of this
    ///   renderer (D_CheckCommonParams)
    /// </summary>
    procedure ReadFullScreenParameters;
    /// <summary>Reads the parameters that only this renderer has (-fake3d, -nofake3d in software)</summary>
    procedure ReadRendererParameters;
    /// <summary>Takes the size of the screen just resolved as the size of the window (software only)</summary>
    procedure ApplyScreenSize(const AWidth, AHeight: Integer);
    /// <summary>Adds the defines that the scripts see for this renderer (OPENGL in OpenGL)</summary>
    procedure AddScriptDefines(const ADefines: IScriptGameDefines);
    /// <summary>
    ///   The file of the GL nodes to load after AWadFile (D_AddFile), built with glBSP if it is
    ///   missing; empty if there is none (always in software)
    /// </summary>
    function GlNodesFile(const AWadFile: string): string;
    /// <summary>Starts the graphics of this renderer (I_InitGraphics, GL_InitGraphics)</summary>
    procedure InitGraphics;
  end;

implementation

end.
