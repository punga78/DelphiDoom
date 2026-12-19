{******************************************************************************}
{                                                                              }
{  DelphiDoom: glbsp - arrays of the level being built                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Port of the level arrays of level.c of glBSP 2.24 (C) 2000-2007 Andrew      }
{  Apted                                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Glbsp.Level.Data;

interface

uses
  System.Generics.Collections,
  System.SysUtils,
  DelphiDoom.Glbsp.Level.Types;

const
  SNoSuchObject = 'No such %s number #%d';

type
  /// <summary>
  ///   All the objects of the level: they are created through the New
  ///   methods, found through the Lookup methods and freed together with
  ///   the container. It replaces the global arrays of the C original
  /// </summary>
  TGlbspLevelData = class
  private
    FVertices: TObjectList<TGlbspVertex>;
    FLinedefs: TObjectList<TGlbspLinedef>;
    FSidedefs: TObjectList<TGlbspSidedef>;
    FSectors: TObjectList<TGlbspSector>;
    FThings: TObjectList<TGlbspThing>;
    FSegs: TObjectList<TGlbspSeg>;
    FSubsecs: TObjectList<TGlbspSubsec>;
    FNodes: TObjectList<TGlbspNode>;
    FStaleNodes: TObjectList<TGlbspNode>;
    FWallTips: TObjectList<TGlbspWallTip>;
    FNumNormalVert: Integer;
    FNumGlVert: Integer;
    FNumCompleteSeg: Integer;
    FDoingNormal: Boolean;
    FDoingHexen: Boolean;
    function Lookup<T: class>(const AList: TObjectList<T>; const AIndex: Integer;
      const AKind: string): T;
  public
    /// <summary>Creates the empty object lists, which own their elements</summary>
    constructor Create;
    destructor Destroy; override;

    /// <summary>Creates a vertex, adds it to Vertices and returns it</summary>
    function NewVertex: TGlbspVertex;
    /// <summary>Creates a linedef, adds it to Linedefs and returns it</summary>
    function NewLinedef: TGlbspLinedef;
    /// <summary>Creates a sidedef, adds it to Sidedefs and returns it</summary>
    function NewSidedef: TGlbspSidedef;
    /// <summary>Creates a sector, adds it to Sectors and returns it</summary>
    function NewSector: TGlbspSector;
    /// <summary>Creates a thing, adds it to Things and returns it</summary>
    function NewThing: TGlbspThing;
    /// <summary>Creates a seg, adds it to Segs and returns it</summary>
    function NewSeg: TGlbspSeg;
    /// <summary>Creates a subsector, adds it to Subsecs and returns it</summary>
    function NewSubsec: TGlbspSubsec;
    /// <summary>Creates a node, adds it to Nodes and returns it</summary>
    function NewNode: TGlbspNode;
    /// <summary>Creates a node of the existing tree, adds it to StaleNodes and returns it</summary>
    function NewStaleNode: TGlbspNode;
    /// <summary>Creates a wall tip, adds it to WallTips and returns it</summary>
    function NewWallTip: TGlbspWallTip;

    /// <summary>Returns the vertex at AIndex; raises EGlbspLevelException when out of range</summary>
    /// <exception cref="EGlbspLevelException">no object with that index</exception>
    function LookupVertex(const AIndex: Integer): TGlbspVertex;
    /// <summary>Returns the linedef at AIndex; raises EGlbspLevelException when out of range</summary>
    function LookupLinedef(const AIndex: Integer): TGlbspLinedef;
    /// <summary>Returns the sidedef at AIndex; raises EGlbspLevelException when out of range</summary>
    function LookupSidedef(const AIndex: Integer): TGlbspSidedef;
    /// <summary>Returns the sector at AIndex; raises EGlbspLevelException when out of range</summary>
    function LookupSector(const AIndex: Integer): TGlbspSector;
    /// <summary>
    /// Returns the node of the existing tree at AIndex; raises EGlbspLevelException when out of range
    /// </summary>
    function LookupStaleNode(const AIndex: Integer): TGlbspNode;

    /// <summary>Vertices of the level, in index order; the list owns them</summary>
    property Vertices: TObjectList<TGlbspVertex> read FVertices;
    /// <summary>Linedefs of the level, in index order; the list owns them</summary>
    property Linedefs: TObjectList<TGlbspLinedef> read FLinedefs;
    /// <summary>Sidedefs of the level, in index order; the list owns them</summary>
    property Sidedefs: TObjectList<TGlbspSidedef> read FSidedefs;
    /// <summary>Sectors of the level, in index order; the list owns them</summary>
    property Sectors: TObjectList<TGlbspSector> read FSectors;
    /// <summary>Things of the level, in index order; the list owns them</summary>
    property Things: TObjectList<TGlbspThing> read FThings;
    /// <summary>Segs created by the node builder; the list owns them</summary>
    property Segs: TObjectList<TGlbspSeg> read FSegs;
    /// <summary>Subsectors created by the node builder; the list owns them</summary>
    property Subsecs: TObjectList<TGlbspSubsec> read FSubsecs;
    /// <summary>Nodes of the tree being built; the list owns them</summary>
    property Nodes: TObjectList<TGlbspNode> read FNodes;
    /// <summary>
    /// Nodes read from the existing NODES lump, kept to reuse their partition lines; the list owns them
    /// </summary>
    property StaleNodes: TObjectList<TGlbspNode> read FStaleNodes;
    /// <summary>Wall tips (line directions around a vertex) of the level; the list owns them</summary>
    property WallTips: TObjectList<TGlbspWallTip> read FWallTips;
    /// <summary>Number of normal (non GL) vertices, including those added by splits</summary>
    property NumNormalVert: Integer read FNumNormalVert write FNumNormalVert;
    /// <summary>Number of GL-only vertices created while building</summary>
    property NumGlVert: Integer read FNumGlVert write FNumGlVert;
    /// <summary>
    /// Number of segs that are written to the lumps, counted by the node builder and checked by the writer
    /// </summary>
    property NumCompleteSeg: Integer read FNumCompleteSeg write FNumCompleteSeg;
    /// <summary>The normal nodes are built too, not only the GL ones</summary>
    property DoingNormal: Boolean read FDoingNormal write FDoingNormal;
    /// <summary>True when the level is in the Hexen format (a BEHAVIOR lump or the ForceHexen option)</summary>
    property DoingHexen: Boolean read FDoingHexen write FDoingHexen;
  end;

implementation

{ TGlbspLevelData }

constructor TGlbspLevelData.Create;
begin
  inherited Create;
  FVertices := TObjectList<TGlbspVertex>.Create(True);
  FLinedefs := TObjectList<TGlbspLinedef>.Create(True);
  FSidedefs := TObjectList<TGlbspSidedef>.Create(True);
  FSectors := TObjectList<TGlbspSector>.Create(True);
  FThings := TObjectList<TGlbspThing>.Create(True);
  FSegs := TObjectList<TGlbspSeg>.Create(True);
  FSubsecs := TObjectList<TGlbspSubsec>.Create(True);
  FNodes := TObjectList<TGlbspNode>.Create(True);
  FStaleNodes := TObjectList<TGlbspNode>.Create(True);
  FWallTips := TObjectList<TGlbspWallTip>.Create(True);
end;

destructor TGlbspLevelData.Destroy;
begin
  FWallTips.Free;
  FStaleNodes.Free;
  FNodes.Free;
  FSubsecs.Free;
  FSegs.Free;
  FThings.Free;
  FSectors.Free;
  FSidedefs.Free;
  FLinedefs.Free;
  FVertices.Free;
  inherited Destroy;
end;

function TGlbspLevelData.Lookup<T>(const AList: TObjectList<T>; const AIndex: Integer;
  const AKind: string): T;
begin
  if (AIndex < 0) or (AIndex >= AList.Count) then
    raise EGlbspLevelException.CreateFmt(SNoSuchObject, [AKind, AIndex]);
  Result := AList[AIndex];
end;

function TGlbspLevelData.NewVertex: TGlbspVertex;
begin
  Result := TGlbspVertex.Create;
  FVertices.Add(Result);
end;

function TGlbspLevelData.NewLinedef: TGlbspLinedef;
begin
  Result := TGlbspLinedef.Create;
  FLinedefs.Add(Result);
end;

function TGlbspLevelData.NewSidedef: TGlbspSidedef;
begin
  Result := TGlbspSidedef.Create;
  FSidedefs.Add(Result);
end;

function TGlbspLevelData.NewSector: TGlbspSector;
begin
  Result := TGlbspSector.Create;
  FSectors.Add(Result);
end;

function TGlbspLevelData.NewThing: TGlbspThing;
begin
  Result := TGlbspThing.Create;
  FThings.Add(Result);
end;

function TGlbspLevelData.NewSeg: TGlbspSeg;
begin
  Result := TGlbspSeg.Create;
  FSegs.Add(Result);
end;

function TGlbspLevelData.NewSubsec: TGlbspSubsec;
begin
  Result := TGlbspSubsec.Create;
  FSubsecs.Add(Result);
end;

function TGlbspLevelData.NewNode: TGlbspNode;
begin
  Result := TGlbspNode.Create;
  FNodes.Add(Result);
end;

function TGlbspLevelData.NewStaleNode: TGlbspNode;
begin
  Result := TGlbspNode.Create;
  FStaleNodes.Add(Result);
end;

function TGlbspLevelData.NewWallTip: TGlbspWallTip;
begin
  Result := TGlbspWallTip.Create;
  FWallTips.Add(Result);
end;

function TGlbspLevelData.LookupVertex(const AIndex: Integer): TGlbspVertex;
begin
  Result := Lookup<TGlbspVertex>(FVertices, AIndex, 'vertex');
end;

function TGlbspLevelData.LookupLinedef(const AIndex: Integer): TGlbspLinedef;
begin
  Result := Lookup<TGlbspLinedef>(FLinedefs, AIndex, 'linedef');
end;

function TGlbspLevelData.LookupSidedef(const AIndex: Integer): TGlbspSidedef;
begin
  Result := Lookup<TGlbspSidedef>(FSidedefs, AIndex, 'sidedef');
end;

function TGlbspLevelData.LookupSector(const AIndex: Integer): TGlbspSector;
begin
  Result := Lookup<TGlbspSector>(FSectors, AIndex, 'sector');
end;

function TGlbspLevelData.LookupStaleNode(const AIndex: Integer): TGlbspNode;
begin
  Result := Lookup<TGlbspNode>(FStaleNodes, AIndex, 'stale_node');
end;

end.
