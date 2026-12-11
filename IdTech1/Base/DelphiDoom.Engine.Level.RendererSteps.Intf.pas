{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the contract of the renderer in the loading of a level }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Level.RendererSteps.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   What the renderer of the program does while a level is loaded, one method for each point of the
  ///   loading where the software and the OpenGL renderers differ. Every method is called at most once
  ///   for each level, never for each element of the map
  /// </summary>
  ILevelRendererSteps = interface
    ['{8C1E5A72-3F9B-4D06-A2C8-71E4B0D95F3A}']
    /// <summary>Frees the data of the previous level, before its zone memory is freed</summary>
    procedure ReleaseLevel;
    /// <summary>
    ///   Looks for the nodes that only the renderer reads, before the other ones; True when the map has
    ///   them, so no GWA is built
    /// </summary>
    function FindOwnNodes(AMapLump: Integer): Boolean;
    /// <summary>The vertexes of the lump, when there is no GWA</summary>
    procedure LoadVertexes(ALump: Integer);
    /// <summary>
    ///   Sets the fields of sectors[] that only this renderer has, after the sectors of the map are read
    /// </summary>
    procedure CompleteSectors;
    /// <summary>
    ///   Sets the fields of segs[] that only this renderer has, after the segs of a GWA or of the map are
    ///   read and before anything moves the vertexes; not called when LoadOwnNodes gives the segs
    /// </summary>
    procedure CompleteSegs;
    /// <summary>The subsectors, nodes and segs of the renderer; False if there are none</summary>
    function LoadOwnNodes: Boolean;
    /// <summary>Before the subsectors, nodes and segs of the map are read</summary>
    procedure ReportStandardNodes;
    /// <summary>After the lines are grouped and the slime trails removed, before the slopes</summary>
    procedure PrecalcGeometry;
    /// <summary>After the specials of the sectors and of the lines are spawned</summary>
    procedure PrepareCaches;
    /// <summary>After the graphics and the sounds are precached</summary>
    procedure PreprocessLevel;
  end;

implementation

end.
