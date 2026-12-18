{******************************************************************************}
{                                                                              }
{  DelphiDoom: collision library - the collision model of Quake III Arena:     }
{  contracts                                                                   }
{                                                                              }
{  Port of cm_public.h of the Quake III Arena GPL Source Code (id Software).   }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Collision.Q3.Intf;

interface

uses
  System.SysUtils, DelphiDoom.Collision.Q3.Types;

type
  /// <summary>
  ///   The collision geometry of one patch (patchCollide_t of cm_patch.c). The first slice of
  ///   the port does not have one: the model accepts any implementation, and a patch without
  ///   it does not collide (see the README).
  /// </summary>
  IQ3PatchCollide = interface
    ['{4B7A1E92-6C30-4D85-A9F1-53E8D2C07B46}']
    /// <summary>CM_TraceThroughPatchCollide: lowers AWork.Trace.Fraction if the trace hits the patch</summary>
    procedure TraceThrough(var AWork: TQ3TraceWork);
    /// <summary>CM_PositionTestInPatchCollide</summary>
    function PositionTest(const AWork: TQ3TraceWork): Boolean;
  end;

  /// <summary>CM_GeneratePatchCollide: the collision geometry of a grid of control points</summary>
  IQ3PatchCollideBuilder = interface
    ['{9D2C5F08-1A73-4E64-B8D0-7C41A6E93F25}']
    /// <summary>
    ///   Builds the collision geometry of a patch from a grid of control points, <c>AWidth</c> columns by
    ///   <c>AHeight</c> rows. Raises <c>EQ3CollisionException</c> when a side is not odd and greater than 2
    ///   or the grid is too big.
    /// </summary>
    function Generate(const AWidth, AHeight: Integer; const APoints: TArray<TQ3Vec3>): IQ3PatchCollide;
  end;

  /// <summary>
  ///   The small contract that the player movement (bg_pmove) and the game use to ask the world:
  ///   CM_BoxTrace, CM_TransformedBoxTrace, CM_PointContents and the handles of the models. The
  ///   model is created by TQ3CollisionFactory (from a BSP, a file or bytes: CM_LoadMap) and is
  ///   released when the last reference goes away (CM_ClearMap): there is no Free to call.
  ///   AModel 0 is the world, 1 and over the inline models of the map, Q3_BOX_MODEL_HANDLE the
  ///   box of TempBoxModel. A bad handle or bad arguments raise EQ3CollisionException.
  /// </summary>
  IQ3Collision = interface
    ['{3A6D9C14-72E8-4B05-8F1D-C95B02E7A418}']
    /// <summary>CM_InlineModel</summary>
    function InlineModel(const AIndex: Integer): Integer;
    /// <summary>CM_TempBoxModel: the handle of the box (Q3_BOX_MODEL_HANDLE, or the capsule handle)</summary>
    function TempBoxModel(const AMins, AMaxs: TQ3Vec3; const ACapsule: Boolean): Integer;
    /// <summary>CM_ModelBounds</summary>
    procedure ModelBounds(const AModel: Integer; out AMins, AMaxs: TQ3Vec3);
    /// <summary>CM_PointContents: an ORed contents mask (AModel 0 = the world tree)</summary>
    function PointContents(const APoint: TQ3Vec3; const AModel: Integer): Integer;
    /// <summary>CM_BoxTrace: a point (AMins = AMaxs = 0), a box or a capsule swept from AStart to AEnd</summary>
    function BoxTrace(const AStart, AEnd, AMins, AMaxs: TQ3Vec3; const AModel, ABrushMask: Integer;
      const ACapsule: Boolean): TQ3Trace;
    /// <summary>CM_TransformedBoxTrace</summary>
    function TransformedBoxTrace(const AStart, AEnd, AMins, AMaxs: TQ3Vec3; const AModel, ABrushMask: Integer;
      const AOrigin, AAngles: TQ3Vec3; const ACapsule: Boolean): TQ3Trace;
  end;

  /// <summary>
  ///   The collision model of one Quake III map (the public functions of cm_public.h with the
  ///   state of clipMap_t in the object instead of globals). A model handle is the index of an
  ///   inline model (0 = the world, 1 and over = the brush models of the map), or
  ///   Q3_BOX_MODEL_HANDLE for the box of TempBoxModel. Errors that the original reports with
  ///   ERR_DROP raise EQ3CollisionException.
  /// </summary>
  IQ3CollisionModel = interface(IQ3Collision)
    ['{E1B94A37-5D82-4C16-93A0-2F7D8B6C0E54}']
    /// <summary>Number of visibility clusters of the map.</summary>
    function GetNumClusters: Integer;
    /// <summary>Number of inline models of the map: the world (handle 0) plus the brush models.</summary>
    function GetNumInlineModels: Integer;
    /// <summary>Number of areas of the map, the groups of leaves joined by area portals.</summary>
    function GetNumAreas: Integer;
    /// <summary>The entity lump of the map as text, as stored in the BSP.</summary>
    function GetEntityString: AnsiString;
    /// <summary>Reads the <c>cm_noAreas</c> switch.</summary>
    function GetNoAreas: Boolean;
    /// <summary>Sets the <c>cm_noAreas</c> switch.</summary>
    procedure SetNoAreas(const AValue: Boolean);
    /// <summary>Reads the <c>cm_noCurves</c> switch.</summary>
    function GetNoCurves: Boolean;
    /// <summary>Sets the <c>cm_noCurves</c> switch.</summary>
    procedure SetNoCurves(const AValue: Boolean);
    /// <summary>Reads the <c>cm_playerCurveClip</c> switch.</summary>
    function GetPlayerCurveClip: Boolean;
    /// <summary>Sets the <c>cm_playerCurveClip</c> switch.</summary>
    procedure SetPlayerCurveClip(const AValue: Boolean);
    /// <summary>Number of box traces made on the map so far.</summary>
    function GetTraceCount: Integer;
    /// <summary>Number of traces that went through a brush.</summary>
    function GetBrushTraceCount: Integer;
    /// <summary>Number of traces that went through a patch.</summary>
    function GetPatchTraceCount: Integer;
    /// <summary>Number of point contents queries made on the map so far.</summary>
    function GetPointContentsCount: Integer;

    /// <summary>CM_PointLeafnum: 0 if the map is not loaded</summary>
    function PointLeafnum(const APoint: TQ3Vec3): Integer;
    /// <summary>CM_TransformedPointContents</summary>
    function TransformedPointContents(const APoint: TQ3Vec3; const AModel: Integer;
      const AOrigin, AAngles: TQ3Vec3): Integer;
    /// <summary>
    ///   CM_BoxLeafnums: the leaves a box touches, at most AMaxCount of them (the list is as long
    ///   as the count); ALastLeaf is the last leaf that is not solid, also after an overflow
    /// </summary>
    function BoxLeafnums(const AMins, AMaxs: TQ3Vec3; const AMaxCount: Integer; out ALeafs: TArray<Integer>;
      out ALastLeaf: Integer): Integer;
    /// <summary>CM_BoxBrushes: the numbers of the brushes whose bounds touch the box</summary>
    function BoxBrushes(const AMins, AMaxs: TQ3Vec3; const AMaxCount: Integer): TArray<Integer>;

    /// <summary>CM_LeafCluster</summary>
    function LeafCluster(const ALeaf: Integer): Integer;
    /// <summary>CM_LeafArea</summary>
    function LeafArea(const ALeaf: Integer): Integer;
    /// <summary>CM_ClusterPVS: the row of a cluster (all the first row for a cluster that is not valid or a map without visibility)</summary>
    function ClusterPVS(const ACluster: Integer): TBytes;

    /// <summary>CM_AdjustAreaPortalState</summary>
    procedure AdjustAreaPortalState(const AArea1, AArea2: Integer; const AOpen: Boolean);
    /// <summary>CM_AreasConnected</summary>
    function AreasConnected(const AArea1, AArea2: Integer): Boolean;
    /// <summary>
    ///   CM_WriteAreaBits: ORs the areas of the flood of AArea into ABuffer (at least
    ///   (NumAreas + 7) div 8 bytes long) and returns that number of bytes
    /// </summary>
    function WriteAreaBits(var ABuffer: TBytes; const AArea: Integer): Integer;

    /// <summary>Number of visibility clusters of the map.</summary>
    property NumClusters: Integer read GetNumClusters;
    /// <summary>Number of inline models: the world as handle 0 and the brush models as handles 1 and over.</summary>
    property NumInlineModels: Integer read GetNumInlineModels;
    /// <summary>Number of areas of the map, the groups of leaves joined by area portals.</summary>
    property NumAreas: Integer read GetNumAreas;
    /// <summary>The entity lump of the map as text, as stored in the BSP.</summary>
    property EntityString: AnsiString read GetEntityString;
    /// <summary>The cvar cm_noAreas: every area is connected</summary>
    property NoAreas: Boolean read GetNoAreas write SetNoAreas;
    /// <summary>The cvar cm_noCurves: the patches are not tested</summary>
    property NoCurves: Boolean read GetNoCurves write SetNoCurves;
    /// <summary>The cvar cm_playerCurveClip (True by default): a point trace is clipped by the patches</summary>
    property PlayerCurveClip: Boolean read GetPlayerCurveClip write SetPlayerCurveClip;
    /// <summary>c_traces, c_brush_traces, c_patch_traces, c_pointcontents</summary>
    property TraceCount: Integer read GetTraceCount;
    /// <summary>Number of traces that went through a brush (c_brush_traces).</summary>
    property BrushTraceCount: Integer read GetBrushTraceCount;
    /// <summary>Number of traces that went through a patch (c_patch_traces).</summary>
    property PatchTraceCount: Integer read GetPatchTraceCount;
    /// <summary>Number of point contents queries made so far (c_pointcontents).</summary>
    property PointContentsCount: Integer read GetPointContentsCount;
  end;

implementation

end.
