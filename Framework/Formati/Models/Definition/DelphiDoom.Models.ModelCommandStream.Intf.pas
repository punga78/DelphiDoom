{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IModelCommandStream                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.ModelCommandStream.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Types, DelphiDoom.Models.Intf;

type
  /// <summary>
  ///   The commands of a procedural model (the old TDDModelLoader without the script and the
  ///   drawing): a list of commands, each one for a frame. A script fills the list through
  ///   AddCommand (the engine runs the script), a binary model (DMX) gives it back in one piece.
  /// </summary>
  IModelCommandStream = interface
    /// <summary>Number of commands in the list.</summary>
    ['{C61A9E03-4B72-4D58-A0F4-8E5B3D17C264}']
    function GetCommandCount: Integer;
    /// <summary>Command at a position; raises EModelsException when the index is out of range.</summary>
    function GetCommand(const AIndex: Integer): TModelCommand;
    /// <summary>The frame stamped on commands added by AddCommand.</summary>
    function GetCurrentFrame: Integer;
    /// <summary>Changes the frame stamped on commands added from now on; no range check.</summary>
    procedure SetCurrentFrame(const AValue: Integer);
    /// <summary>Nesting limit of CALLFRAME commands used by Play.</summary>
    function GetMaxRecursionDepth: Integer;
    /// <summary>Changes the nesting limit of Play; Clear does not reset it.</summary>
    procedure SetMaxRecursionDepth(const AValue: Integer);
    /// <summary>Size of the sorted frame list; 0 until IdentifyFrames or LoadFromBytes has run.</summary>
    function GetFrameCount: Integer;
    /// <summary>The frame number at a position of the sorted list of frames</summary>
    function GetFrame(const AIndex: Integer): Integer;
    /// <summary>Empties the list of commands and goes back to the frame 0</summary>
    procedure Clear;
    /// <summary>
    ///   Adds a command to the current frame. The parameters not used are 0. Call
    ///   IdentifyFrames when the script is over
    /// </summary>
    procedure AddCommand(const ACommand: Integer; const AParam0: Single = 0.0;
      const AParam1: Single = 0.0; const AParam2: Single = 0.0; const AParam3: Single = 0.0);
    /// <summary>
    ///   Makes the sorted list of the frames that the commands use (the frame of each command
    ///   and the frames they call)
    /// </summary>
    procedure IdentifyFrames;
    /// <summary>The position of a frame number in the sorted list of frames, or -1</summary>
    function IndexOfFrame(const AFrame: Integer): Integer;
    /// <summary>
    ///   Takes the commands of a binary model (DMX) and finds the frames. False, and nothing
    ///   changes, if the bytes are not a DMX model (wrong number, negative size); raises
    ///   EModelsException if the bytes are shorter than the commands they say. As in the old
    ///   AppendFromStream (a defect that is kept), the commands that were in the list are
    ///   replaced, not followed.
    /// </summary>
    function LoadFromBytes(const ABytes: TBytes): Boolean;
    /// <summary>The binary model (DMX) of the commands</summary>
    function SaveToBytes: TBytes;
    /// <summary>
    ///   Sends the commands of a frame to the renderer, in the order they were added; a frame can
    ///   call another (up to MaxRecursionDepth deep, never a frame that is already being drawn)
    /// </summary>
    procedure Play(const AFrame: Integer; const ARenderer: IModelRenderer);
    /// <summary>Number of stored commands; valid indexes of Commands are 0 to CommandCount - 1.</summary>
    property CommandCount: Integer read GetCommandCount;
    /// <summary>Read only access to a command record; EModelsException for a bad index.</summary>
    property Commands[const AIndex: Integer]: TModelCommand read GetCommand;
    /// <summary>Frame number given to the next added command; it starts at 0 and Clear resets it.</summary>
    property CurrentFrame: Integer read GetCurrentFrame write SetCurrentFrame;
    /// <summary>How deep Play follows CALLFRAME; defaults to MODEL_DEFAULT_RECURSION_DEPTH.</summary>
    property MaxRecursionDepth: Integer read GetMaxRecursionDepth write SetMaxRecursionDepth;
    /// <summary>Number of distinct frames found by IdentifyFrames; not the command count.</summary>
    property FrameCount: Integer read GetFrameCount;
    /// <summary>Frame number at a position of the sorted list; EModelsException when out of range.</summary>
    property Frames[const AIndex: Integer]: Integer read GetFrame;
  end;

implementation

end.
