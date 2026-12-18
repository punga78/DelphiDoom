{******************************************************************************}
{                                                                              }
{  DelphiDoom: collision library - the model manager                           }
{                                                                              }
{  Port of the registry part of idCollisionModelManagerLocal (CollisionModel_  }
{  local.h, CollisionModel_load.cpp, CollisionModel_contacts.cpp), Doom 3 GPL  }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Collision.Manager;

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3,
  DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Winding, DelphiDoom.Geometry.TraceModel,
  DelphiDoom.Logging.Intf, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf,
  DelphiDoom.Collision.Model, DelphiDoom.Collision.CheckCounter, DelphiDoom.Collision.Translator,
  DelphiDoom.Collision.ContentsTester, DelphiDoom.Collision.Tracer, DelphiDoom.Collision.ContentsRunner,
  DelphiDoom.Collision.TranslationRunner, DelphiDoom.Collision.TrmModel, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.Collision.Rotator, DelphiDoom.Collision.RotationRunner;

type
  /// <summary>
  ///   The registry of collision models and the queries on them. It owns the models and
  ///   the shared counter, and assembles the translator, the tester and the tracer (it is the
  ///   composition point of the library, TCollisionFactory creates it). The state that the C++
  ///   manager keeps in fields and in function statics (checkCount, the static trace work,
  ///   the contacts) is held here or per call: two managers do not disturb each other.
  ///   Not thread safe: one query at a time per manager (the C++ code has the same limit).
  /// </summary>
  TCollisionModelManager = class(TInterfacedObject, ICollisionModelManager)
  private
    FLog: ILog;
    FCatalog: ICollisionMaterialCatalog;
    FModels: TObjectList<TCollisionModel>;
    FCounter: TCollisionCheckCounter;
    FTranslator: TCollisionTranslator;
    FContentsTester: TCollisionContentsTester;
    FTracer: TCollisionTracer;
    FContentsRunner: TCollisionContentsRunner;
    FTranslationRunner: TCollisionTranslationRunner;
    FRotator: TCollisionRotator;
    FRotationRunner: TCollisionRotationRunner;
    FTrmSlot: TCollisionTrmModelSlot;
    function ModelOf(AHandle: Integer; const AFunction: string): TCollisionModel;
    procedure Say(const AText: string);
  public
    /// <summary>
    ///   ACatalog gives the "_tracemodel" material for the trace model slot and the materials
    ///   of the files; ALog may be nil
    /// </summary>
    constructor Create(const ACatalog: ICollisionMaterialCatalog; const ALog: ILog);
    destructor Destroy; override;

    /// <summary>Frees every model, so all the handles become invalid. The trace model slot is kept.</summary>
    procedure FreeMap;
    /// <summary>
    ///   Adds the model and takes its ownership; its check counts are reset because this manager counter may
    ///   already have reached the values left on it. Returns the new handle (the index in the list).
    /// </summary>
    function AddModel(AModel: TCollisionModel): Integer;
    /// <summary>
    ///   Returns the handle of the first model whose name equals <c>AName</c>, ignoring case, or -1 when
    ///   there is none.
    /// </summary>
    function FindModel(const AName: string): Integer;
    /// <summary>
    ///   Parses a .cm file from <c>AStream</c> and adds its models. Returns how many were added, 0 when the
    ///   file is rejected.
    /// </summary>
    /// <param name="AMapFileCrc">crc of the map file the models must match; 0 accepts any crc</param>
    function LoadModelFile(AStream: TStream; AMapFileCrc: Cardinal = 0): Integer;
    /// <summary>
    ///   Builds the temporary trace model slot from <c>ATrm</c> and <c>AMaterial</c> (may be nil). Always
    ///   returns the fixed handle <c>TRACE_MODEL_HANDLE</c>, which stays valid until the next call.
    /// </summary>
    function SetupTrmModel(ATrm: TTraceModel; AMaterial: TCollisionMaterial): Integer;
    /// <summary>
    ///   Fills <c>ATrm</c> from the model of <c>AHandle</c>. Returns False for an invalid handle or when the
    ///   model is not a valid trace model shape.
    /// </summary>
    function TrmFromModel(AHandle: Integer; ATrm: TTraceModel): Boolean;
    /// <summary>
    ///   Returns the name of the model, or an empty string for an invalid handle (a message is logged).
    /// </summary>
    function GetModelName(AHandle: Integer): string;
    /// <summary>
    ///   Copies the bounding box of the model into <c>ABounds</c>. Returns False for an invalid handle (a
    ///   message is logged), leaving <c>ABounds</c> untouched.
    /// </summary>
    function GetModelBounds(AHandle: Integer; out ABounds: TGeoBounds): Boolean;
    /// <summary>
    ///   Gives the contents of all the brushes and polygons of the model ored together. Returns False for an
    ///   invalid handle.
    /// </summary>
    function GetModelContents(AHandle: Integer; out AContents: Integer): Boolean;
    /// <summary>
    ///   Gives the position of a vertex of the model. Returns False, with a message logged, for an invalid
    ///   handle or a vertex number outside <c>0..NumVertices-1</c>.
    /// </summary>
    function GetModelVertex(AHandle, AVertexNum: Integer; out AVertex: TGeoVec3): Boolean;
    /// <summary>
    ///   Gives both end points of an edge. The sign of <c>AEdgeNum</c> is ignored (a negative number is a
    ///   reversed edge in polygons); returns False, with a message logged, for an invalid handle or an edge
    ///   number past the last edge.
    /// </summary>
    function GetModelEdge(AHandle, AEdgeNum: Integer; out AStart, AEnd: TGeoVec3): Boolean;
    /// <summary>
    ///   Builds a winding with the corner points of a polygon, in the order of its edges. <c>APolygonNum</c>
    ///   is the polygon Id, not an index. Returns nil for an invalid handle or an unknown Id; otherwise the
    ///   caller frees the winding.
    /// </summary>
    function GetModelPolygon(AHandle, APolygonNum: Integer): TGeoWinding;
    /// <summary>
    ///   Translates the trace model from <c>AStart</c> to <c>AEnd</c> against the model <c>AModel</c> and
    ///   reports the first collision in <c>AResults</c>. <c>AResults</c> is cleared first and left cleared
    ///   for an invalid handle; with <c>AStart</c> equal to <c>AEnd</c> it is a position test.
    /// </summary>
    procedure Translation(var AResults: TCollisionTrace; const AStart, AEnd: TGeoVec3; ATrm: TTraceModel;
      const ATrmAxis: TGeoMat3; AContentMask: Integer; AModel: Integer; const AModelOrigin: TGeoVec3;
      const AModelAxis: TGeoMat3);
    /// <summary>
    ///   Rotates the trace model about <c>ARotation</c> against the model <c>AModel</c> and reports the first
    ///   collision in <c>AResults</c>. <c>AResults</c> is cleared first and left cleared for an invalid
    ///   handle; the rotation is copied because it caches its matrix.
    /// </summary>
    procedure Rotation(var AResults: TCollisionTrace; const AStart: TGeoVec3; const ARotation: TIdRotation;
      ATrm: TTraceModel; const ATrmAxis: TGeoMat3; AContentMask: Integer; AModel: Integer;
      const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3);
    /// <summary>
    ///   Returns the contents the trace model is stuck in at <c>AStart</c>, or 0 in free space or for an
    ///   invalid handle.
    /// </summary>
    function Contents(const AStart: TGeoVec3; ATrm: TTraceModel; const ATrmAxis: TGeoMat3;
      AContentMask: Integer; AModel: Integer; const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3): Integer;
    /// <summary>
    ///   Clears <c>AContacts</c>, then stores up to <c>AMaxContacts</c> contact points of the trace model
    ///   moving from <c>AStart</c> along <c>ADir * ADepth</c> (a translation that collects every hit instead
    ///   of the first). Returns the number of contacts, 0 for an invalid handle.
    /// </summary>
    function Contacts(AContacts: TList<TContactInfo>; AMaxContacts: Integer; const AStart, ADir: TGeoVec3;
      ADepth: Single; ATrm: TTraceModel; const ATrmAxis: TGeoMat3; AContentMask: Integer; AModel: Integer;
      const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3): Integer;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Collision.Model.Types, DelphiDoom.Collision.Model.Polygon,
  DelphiDoom.Collision.CmFile.Reader, DelphiDoom.Collision.TrmExtractor;

resourcestring
  SInvalidHandle = 'TCollisionModelManager.%s: invalid model handle';
  SInvalidVertex = 'TCollisionModelManager.GetModelVertex: invalid vertex number';
  SInvalidEdge = 'TCollisionModelManager.GetModelEdge: invalid edge number';
  STraceModelMaterial = '_tracemodel';

{ TCollisionModelManager }

constructor TCollisionModelManager.Create(const ACatalog: ICollisionMaterialCatalog; const ALog: ILog);
begin
  inherited Create;
  FCatalog := ACatalog;
  FLog := ALog;
  FModels := TObjectList<TCollisionModel>.Create(True);
  FCounter := TCollisionCheckCounter.Create;
  FTranslator := TCollisionTranslator.Create(FCounter);
  FContentsTester := TCollisionContentsTester.Create(FCounter);
  FRotator := TCollisionRotator.Create(FCounter);
  FTracer := TCollisionTracer.Create(FTranslator, FContentsTester, FRotator);
  FContentsRunner := TCollisionContentsRunner.Create(FCounter, FTracer);
  FTranslationRunner := TCollisionTranslationRunner.Create(FLog, FCounter, FTracer, FContentsRunner);
  FRotationRunner := TCollisionRotationRunner.Create(FCounter, FTracer, FContentsRunner);
  FTrmSlot := TCollisionTrmModelSlot.Create(FCatalog.FindMaterial(STraceModelMaterial));
end;

destructor TCollisionModelManager.Destroy;
begin
  FTrmSlot.Free;
  FRotationRunner.Free;
  FTranslationRunner.Free;
  FContentsRunner.Free;
  FTracer.Free;
  FRotator.Free;
  FContentsTester.Free;
  FTranslator.Free;
  FCounter.Free;
  FModels.Free;
  inherited Destroy;
end;

procedure TCollisionModelManager.Say(const AText: string);
begin
  if Assigned(FLog) then
    FLog.Info(AText + #10);
end;

function TCollisionModelManager.ModelOf(AHandle: Integer; const AFunction: string): TCollisionModel;
begin
  Result := nil;
  if AHandle = TRACE_MODEL_HANDLE then
    Result := FTrmSlot.Model
  else if (AHandle >= 0) and (AHandle < FModels.Count) then
    Result := FModels[AHandle];
  if not Assigned(Result) then
    Say(Format(SInvalidHandle, [AFunction]));
end;

procedure TCollisionModelManager.FreeMap;
begin
  FModels.Clear;
end;

function TCollisionModelManager.AddModel(AModel: TCollisionModel): Integer;
begin
  // the counter of this manager may already have reached the values left on the model
  AModel.ResetCheckCounts;
  Result := FModels.Add(AModel);
end;

function TCollisionModelManager.FindModel(const AName: string): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FModels.Count - 1 do
    if SameText(FModels[LIndex].Name, AName) then
      Exit(LIndex);
  Result := -1;
end;

function TCollisionModelManager.LoadModelFile(AStream: TStream; AMapFileCrc: Cardinal): Integer;
var
  LReader: TCollisionFileReader;
  LList: TObjectList<TCollisionModel>;
  LIndex: Integer;
begin
  Result := 0;
  LReader := TCollisionFileReader.Create(FCatalog, FLog);
  try
    LList := LReader.LoadFromStream(AStream, AMapFileCrc);
  finally
    LReader.Free;
  end;
  if not Assigned(LList) then
    Exit;
  try
    LList.OwnsObjects := False;
    for LIndex := 0 to LList.Count - 1 do
    begin
      AddModel(LList[LIndex]);
      Inc(Result);
    end;
  finally
    LList.Free;
  end;
end;

function TCollisionModelManager.SetupTrmModel(ATrm: TTraceModel; AMaterial: TCollisionMaterial): Integer;
begin
  FTrmSlot.Setup(ATrm, AMaterial);
  Result := TRACE_MODEL_HANDLE;
end;

function TCollisionModelManager.TrmFromModel(AHandle: Integer; ATrm: TTraceModel): Boolean;
var
  LModel: TCollisionModel;
begin
  LModel := ModelOf(AHandle, 'TrmFromModel');
  Result := Assigned(LModel) and TCollisionTrmExtractor.Extract(LModel, ATrm, FLog);
end;

function TCollisionModelManager.GetModelName(AHandle: Integer): string;
var
  LModel: TCollisionModel;
begin
  LModel := ModelOf(AHandle, 'GetModelName');
  if Assigned(LModel) then
    Result := LModel.Name
  else
    Result := '';
end;

function TCollisionModelManager.GetModelBounds(AHandle: Integer; out ABounds: TGeoBounds): Boolean;
var
  LModel: TCollisionModel;
begin
  LModel := ModelOf(AHandle, 'GetModelBounds');
  Result := Assigned(LModel);
  if Result then
    ABounds := LModel.Bounds;
end;

function TCollisionModelManager.GetModelContents(AHandle: Integer; out AContents: Integer): Boolean;
var
  LModel: TCollisionModel;
begin
  LModel := ModelOf(AHandle, 'GetModelContents');
  Result := Assigned(LModel);
  if Result then
    AContents := LModel.Contents;
end;

function TCollisionModelManager.GetModelVertex(AHandle, AVertexNum: Integer; out AVertex: TGeoVec3): Boolean;
var
  LModel: TCollisionModel;
begin
  Result := False;
  LModel := ModelOf(AHandle, 'GetModelVertex');
  if not Assigned(LModel) then
    Exit;
  if (AVertexNum < 0) or (AVertexNum >= LModel.NumVertices) then
  begin
    Say(SInvalidVertex);
    Exit;
  end;
  AVertex := LModel.Vertices[AVertexNum].P;
  Result := True;
end;

function TCollisionModelManager.GetModelEdge(AHandle, AEdgeNum: Integer; out AStart, AEnd: TGeoVec3): Boolean;
var
  LModel: TCollisionModel;
begin
  Result := False;
  LModel := ModelOf(AHandle, 'GetModelEdge');
  if not Assigned(LModel) then
    Exit;
  AEdgeNum := Abs(AEdgeNum);
  if AEdgeNum >= LModel.NumEdges then
  begin
    Say(SInvalidEdge);
    Exit;
  end;
  AStart := LModel.Vertices[LModel.Edges[AEdgeNum].VertexNum[0]].P;
  AEnd := LModel.Vertices[LModel.Edges[AEdgeNum].VertexNum[1]].P;
  Result := True;
end;

function TCollisionModelManager.GetModelPolygon(AHandle, APolygonNum: Integer): TGeoWinding;
var
  LModel: TCollisionModel;
  LPolygon: TCmPolygon;
  LIndex: Integer;
  LEdgeNum: Integer;
  LVertex: Integer;
begin
  Result := nil;
  LModel := ModelOf(AHandle, 'GetModelPolygon');
  if not Assigned(LModel) then
    Exit;
  LPolygon := LModel.PolygonById(APolygonNum);
  if not Assigned(LPolygon) then
    Exit;
  Result := TGeoWinding.Create;
  for LIndex := 0 to LPolygon.NumEdges - 1 do
  begin
    LEdgeNum := LPolygon.Edges[LIndex];
    if LEdgeNum < 0 then
      LVertex := 1
    else
      LVertex := 0;
    Result.AddPoint(LModel.Vertices[LModel.Edges[Abs(LEdgeNum)].VertexNum[LVertex]].P);
  end;
end;

procedure TCollisionModelManager.Translation(var AResults: TCollisionTrace; const AStart,
  AEnd: TGeoVec3; ATrm: TTraceModel; const ATrmAxis: TGeoMat3; AContentMask: Integer; AModel: Integer;
  const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3);
var
  LModel: TCollisionModel;
begin
  AResults := Default(TCollisionTrace);
  LModel := ModelOf(AModel, 'Translation');
  if not Assigned(LModel) then
    Exit;
  FTranslationRunner.Translate(AResults, AStart, AEnd, ATrm, ATrmAxis, AContentMask, LModel, AModelOrigin,
    AModelAxis);
end;

procedure TCollisionModelManager.Rotation(var AResults: TCollisionTrace; const AStart: TGeoVec3;
  const ARotation: TIdRotation; ATrm: TTraceModel; const ATrmAxis: TGeoMat3; AContentMask: Integer;
  AModel: Integer; const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3);
var
  LModel: TCollisionModel;
  LRotation: TIdRotation;
begin
  AResults := Default(TCollisionTrace);
  LModel := ModelOf(AModel, 'Rotation');
  if not Assigned(LModel) then
    Exit;
  // the rotation caches its matrix: work on a copy
  LRotation := ARotation;
  FRotationRunner.Rotate(AResults, AStart, LRotation, ATrm, ATrmAxis, AContentMask, LModel, AModelOrigin,
    AModelAxis);
end;

function TCollisionModelManager.Contents(const AStart: TGeoVec3; ATrm: TTraceModel; const ATrmAxis: TGeoMat3;
  AContentMask: Integer; AModel: Integer; const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3): Integer;
var
  LModel: TCollisionModel;
  LResults: TCollisionTrace;
begin
  Result := 0;
  LModel := ModelOf(AModel, 'Contents');
  if not Assigned(LModel) then
    Exit;
  LResults := Default(TCollisionTrace);
  Result := FContentsRunner.ContentsTrm(LResults, AStart, ATrm, ATrmAxis, AContentMask, LModel,
    AModelOrigin, AModelAxis);
end;

function TCollisionModelManager.Contacts(AContacts: TList<TContactInfo>; AMaxContacts: Integer;
  const AStart, ADir: TGeoVec3; ADepth: Single; ATrm: TTraceModel; const ATrmAxis: TGeoMat3;
  AContentMask: Integer; AModel: Integer; const AModelOrigin: TGeoVec3; const AModelAxis: TGeoMat3): Integer;
var
  LModel: TCollisionModel;
  LResults: TCollisionTrace;
  LEnd: TGeoVec3;
begin
  AContacts.Clear;
  Result := 0;
  LModel := ModelOf(AModel, 'Translation');
  if not Assigned(LModel) then
    Exit;
  // same as Translation but instead of storing the first collision we store all collisions as contacts
  LEnd := AStart + ADir * ADepth;
  FTranslationRunner.Translate(LResults, AStart, LEnd, ATrm, ATrmAxis, AContentMask, LModel, AModelOrigin,
    AModelAxis, AContacts, AMaxContacts);
  Result := AContacts.Count;
end;

end.
