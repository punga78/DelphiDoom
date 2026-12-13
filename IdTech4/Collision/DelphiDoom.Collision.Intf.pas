{******************************************************************************}
{                                                                              }
{  DelphiDoom: collision library - contracts                                   }
{                                                                              }
{  Derived from CollisionModel.h and CollisionModel_local.h of Doom 3 GPL      }
{  Source Code (Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company). This unit is derived from the Doom 3 GPL source code and is       }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Collision.Intf;

{$I DelphiDoom.Collision.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3,
  DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Winding,
  DelphiDoom.Geometry.TraceModel, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Collision.Types,
  DelphiDoom.Collision.Model;

type
  /// <summary>
  ///   Where the surface materials come from (replaces declManager->FindMaterial). The
  ///   materials stay owned by the catalog and live at least as long as the models
  /// </summary>
  ICollisionMaterialCatalog = interface
    ['{5B1D7E42-9C36-4A8F-B0D5-3E7A12C94F60}']
    /// <summary>The material with that name; never nil (an unknown name is a catalog decision)</summary>
    function FindMaterial(const AName: string): TCollisionMaterial;
  end;

  /// <summary>One side of a brush: its plane and its material (idMapBrushSide)</summary>
  TCollisionBrushSide = record // stile-ok: S05 i contratti storici della libreria restano in una unit
    Plane: TGeoPlane;
    Material: TCollisionMaterial;
  end;


  /// <summary>
  ///   The geometry a collision model is built from (replaces idMapEntity: its brushes and
  ///   its polygons). Brushes come first, then polygons; the primitive number of a primitive
  ///   is its position counted over both
  /// </summary>
  ICollisionGeometrySource = interface
    ['{C3A84F19-52E7-4D60-8B1A-6F9D0E27B351}']
    /// <summary>The name of the model</summary>
    function ModelName: string;
    /// <summary>How many brushes</summary>
    function BrushCount: Integer;
    /// <summary>The sides of a brush</summary>
    function BrushSides(ABrushIndex: Integer): TArray<TCollisionBrushSide>;
    /// <summary>How many polygons</summary>
    function PolygonCount: Integer;
    /// <summary>The caller owns nothing: the returned winding is a copy the builder frees</summary>
    function PolygonWinding(APolygonIndex: Integer): TGeoWinding;
    /// <summary>The plane of a polygon</summary>
    function PolygonPlane(APolygonIndex: Integer): TGeoPlane;
    /// <summary>The material of a polygon</summary>
    function PolygonMaterial(APolygonIndex: Integer): TCollisionMaterial;
  end;

  /// <summary>
  ///   What the game asks of the collision system (idCollisionModelManager of CollisionModel.h):
  ///   a registry of models and the queries on them. Models are referred to by handle.
  ///   Debug drawing and model listing are not part of the contract.
  /// </summary>
  ICollisionModelManager = interface
    ['{8E2F6A71-0B4D-4C95-A3E8-D17C5B906F24}']
    /// <summary>Frees all the models (FreeMap)</summary>
    procedure FreeMap;
    /// <summary>Takes a model and gives its handle; the manager owns it from now on</summary>
    function AddModel(AModel: TCollisionModel): Integer;
    /// <summary>The handle of the model with that name (without case) or -1 (FindModel)</summary>
    function FindModel(const AName: string): Integer;
    /// <summary>Reads the models of a .cm file and adds them; returns how many, 0 when the file is rejected</summary>
    function LoadModelFile(AStream: TStream; AMapFileCrc: Cardinal = 0): Integer;
    /// <summary>Sets up a trace model for collision with other trace models; AMaterial may be nil (SetupTrmModel)</summary>
    function SetupTrmModel(ATrm: TTraceModel; AMaterial: TCollisionMaterial): Integer;
    /// <summary>Creates a trace model from a collision model, true if successful (TrmFromModel)</summary>
    function TrmFromModel(AHandle: Integer; ATrm: TTraceModel): Boolean;

    /// <summary>The name of a model, '' for an invalid handle</summary>
    function GetModelName(AHandle: Integer): string;
    /// <summary>The box of a model; false for an invalid handle</summary>
    function GetModelBounds(AHandle: Integer; out ABounds: TGeoBounds): Boolean;
    /// <summary>The contents of a model; false for an invalid handle</summary>
    function GetModelContents(AHandle: Integer; out AContents: Integer): Boolean;
    /// <summary>A vertex of a model; false for an invalid handle or number</summary>
    function GetModelVertex(AHandle, AVertexNum: Integer; out AVertex: TGeoVec3): Boolean;
    /// <summary>The two ends of an edge of a model; false for an invalid handle or number</summary>
    function GetModelEdge(AHandle, AEdgeNum: Integer; out AStart, AEnd: TGeoVec3): Boolean;
    /// <summary>
    ///   The points of a polygon of a model; APolygonNum is the Id of the polygon (the
    ///   modelFeature of a contact with a polygon). The caller frees the winding; nil if invalid
    /// </summary>
    function GetModelPolygon(AHandle, APolygonNum: Integer): TGeoWinding;

    /// <summary>
    ///   Translates a trm (nil for a point) and reports the first collision if any. With
    ///   AStart = AEnd it does a position test
    /// </summary>
    procedure Translation(var AResults: TCollisionTrace; const AStart, AEnd: TGeoVec3; ATrm: TTraceModel;
      const ATrmAxis: TGeoMat3; AContentMask: Integer; AModel: Integer; const AModelOrigin: TGeoVec3;
      const AModelAxis: TGeoMat3);
    /// <summary>
    ///   Rotates a trm (nil for a point) about the axis of ARotation (its origin, vector and
    ///   angle in degrees) and reports the first collision, if any: AResults.Fraction is the part
    ///   of the rotation done, EndPos and EndAxis the final position and axis of the trm. An
    ///   angle of 0 is a position test; 180 degrees or more is done in steps below 180
    /// </summary>
    procedure Rotation(var AResults: TCollisionTrace; const AStart: TGeoVec3; const ARotation: TIdRotation;
      ATrm: TTraceModel; const ATrmAxis: TGeoMat3; AContentMask: Integer; AModel: Integer;
      const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3);
    /// <summary>Returns the contents the trm is stuck in or 0 if the trm is in free space</summary>
    function Contents(const AStart: TGeoVec3; ATrm: TTraceModel; const ATrmAxis: TGeoMat3;
      AContentMask: Integer; AModel: Integer; const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3): Integer;
    /// <summary>
    ///   Stores all contact points of the trm with the model along the translation ADir * ADepth;
    ///   returns the number of contacts. The rotational part of the idVec6 direction is not supported
    ///   (a FIXME in the original too)
    /// </summary>
    function Contacts(AContacts: TList<TContactInfo>; AMaxContacts: Integer; const AStart, ADir: TGeoVec3;
      ADepth: Single; ATrm: TTraceModel; const ATrmAxis: TGeoMat3; AContentMask: Integer; AModel: Integer;
      const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3): Integer;
  end;

implementation

end.
