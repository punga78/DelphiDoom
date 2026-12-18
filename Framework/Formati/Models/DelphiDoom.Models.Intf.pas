{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - the contracts                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Intf;

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Types;

type
  /// <summary>
  ///   The data of an MD2 model, ready to draw: for every frame the vertexes of all the triangles
  ///   (three for each, already in the axis order of the renderer), and the texture points that are
  ///   the same for all the frames. The frames with the same name (without the number at the end)
  ///   make a group: the animation of the model (STAND, RUN...).
  /// </summary>
  IMd2Model = interface
    /// <summary>Number of animation frames, each with its own copy of every triangle vertex.</summary>
    ['{E2C41B87-5D3A-4A19-8F60-1B7D9A0C3E55}']
    function GetFrameCount: Integer;
    /// <summary>Vertexes of every frame: three for each triangle</summary>
    function GetVertexCount: Integer;
    /// <summary>
    ///   The first vertex of a frame. The memory belongs to the model and stays valid as long as
    ///   the model lives and is not merged with another one
    /// </summary>
    function GetFrameVertices(const AFrame: Integer): PModelVertex;
    /// <summary>The first texture point (there is one for each vertex)</summary>
    function GetTexCoords: PModelTexCoord;
    /// <summary>Number of animation groups; a merge adds the groups of the other model as they are.</summary>
    function GetGroupCount: Integer;
    /// <summary>The name of a group of frames, in capital letters, without the number</summary>
    function GetGroupName(const AIndex: Integer): string;
    /// <summary>The first frame of a group, or -1 if the group does not exist</summary>
    function GetGroupStartFrame(const AIndex: Integer): Integer;
    /// <summary>The last frame of a group, or -1 if the group does not exist</summary>
    function GetGroupEndFrame(const AIndex: Integer): Integer;
    /// <summary>The index of a group by name (the case does not count), or -1</summary>
    function FindGroup(const AName: string): Integer;
    /// <summary>
    ///   Puts the frames of another model after the ones of this: the animations of a model made
    ///   of more files. False, and nothing changes, if the models do not have the same number of
    ///   vertexes
    /// </summary>
    function MergeFrames(const AOther: IMd2Model): Boolean;
    /// <summary>Frames of the model; after MergeFrames it is the sum of both models.</summary>
    property FrameCount: Integer read GetFrameCount;
    /// <summary>
    /// Vertexes in each frame: three for every triangle, since corners are not shared. 0 for a file
    /// without triangles.
    /// </summary>
    property VertexCount: Integer read GetVertexCount;
    /// <summary>Number of animation groups (STAND, RUN...); GetGroupName accepts 0 to GroupCount - 1.</summary>
    property GroupCount: Integer read GetGroupCount;
  end;

  /// <summary>Reads the bytes of an MD2 file</summary>
  IMd2Parser = interface
    ['{A93F5D12-7C0B-4E48-B2D6-4F8A1E6C9B07}']
    /// <summary>
    ///   Makes the model from the bytes of the file. The placement is applied to the vertexes, in
    ///   Quake axis order (x forward, y left, z up): the model gets the order of the renderer
    ///   (the old x, y, z become z, x, y). Raises EModelsException if the file is not a valid MD2
    ///   (too short, wrong magic, offsets or indexes outside the file).
    /// </summary>
    function Parse(const ABytes: TBytes; const APlacement: TModelPlacement): IMd2Model;
  end;

  /// <summary>
  ///   Where a procedural model is drawn: a call for each command of the model. The renderer
  ///   gives the real calls (OpenGL), a test gives a recorder.
  /// </summary>
  IModelRenderer = interface
    /// <summary>Opens a primitive; the vertexes that follow belong to it until EndPrimitive.</summary>
    /// <param name="AMode">GL primitive number (4 triangles, 5 strip, 6 fan, 7 quads, 9 polygon).</param>
    ['{5D8E2A41-B3F6-4C07-9A15-E0C7D4B28F93}']
    procedure BeginPrimitive(const AMode: Integer);
    /// <summary>Closes the open primitive; an implementation may turn its vertexes into triangles now.</summary>
    procedure EndPrimitive;
    /// <summary>Sets the texture point of the vertexes that follow.</summary>
    procedure TexCoord2f(const AU, AV: Single);
    /// <summary>Adds a vertex in the current matrix space, in the axis order of the renderer.</summary>
    procedure Vertex3f(const AX, AY, AZ: Single);
    /// <summary>Sets an opaque color, components 0..1.</summary>
    procedure Color3f(const AR, AG, AB: Single);
    /// <summary>Sets a color with alpha, components 0..1.</summary>
    procedure Color4f(const AR, AG, AB, AA: Single);
    /// <summary>Sets the normal of the vertexes that follow; an implementation may ignore it.</summary>
    procedure Normal3f(const ANX, ANY, ANZ: Single);
    /// <summary>Chooses which matrix the next matrix calls change (GL matrix mode number).</summary>
    procedure MatrixMode(const AMode: Integer);
    /// <summary>Saves the current matrix on the stack.</summary>
    procedure PushMatrix;
    /// <summary>Restores the matrix saved by the last PushMatrix.</summary>
    procedure PopMatrix;
    /// <summary>Moves the following geometry by the given distance on each axis.</summary>
    procedure Translatef(const AX, AY, AZ: Single);
    /// <summary>Rotates the following geometry around an axis.</summary>
    /// <param name="AAngle">Angle in degrees.</param>
    /// <param name="AX">Axis x.</param>
    /// <param name="AY">Axis y.</param>
    /// <param name="AZ">Axis z.</param>
    procedure Rotatef(const AAngle, AX, AY, AZ: Single);
    /// <summary>Resets the current matrix to the identity.</summary>
    procedure LoadIdentity;
    /// <summary>Scales the following geometry on each axis.</summary>
    procedure Scalef(const AX, AY, AZ: Single);
  end;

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
