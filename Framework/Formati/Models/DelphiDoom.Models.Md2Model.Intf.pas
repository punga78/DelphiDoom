{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IMd2Model                                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md2Model.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Types;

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

implementation

end.
