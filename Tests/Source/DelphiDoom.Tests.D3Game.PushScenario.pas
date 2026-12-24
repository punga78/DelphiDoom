{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the scenarios of the         }
{  geometric push                                                              }
{                                                                              }
{  The fakes of Tools\Verifica\255\harness_push.cpp written in Delphi: the     }
{  entities (the pusher is entity 0), their physics, the clip model of the     }
{  pusher and the clip, answering the traces from queues. Every call writes    }
{  the line of the golden format; the scenario runs on TD3Push.                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PushScenario;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Rotation,
  DelphiDoom.Geometry.Bounds,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.Push;

type
  TD3PushScenarioRunner = class;

  /// <summary>The kind of an entity of the harness</summary>
  TD3PushFakeKind = (Entity, Actor, Player, Moveable, Projectile, Figure, MoveableItem);

  /// <summary>The physics of an entity of the harness</summary>
  TD3PushFakeBody = class(TNoRefCountObject, ID3PushBody)
  public
    /// <summary>The runner that writes the lines and answers the traces</summary>
    Runner: TD3PushScenarioRunner;
    /// <summary>The number of the entity</summary>
    Id: Integer;
    /// <summary>The state of the physics</summary>
    Origin, SavedOrigin: TIdVec3;
    /// <summary>The axis and the saved one</summary>
    Axis, SavedAxis: TIdMat3;
    /// <summary>clipMask, contents</summary>
    ClipMask, Contents: Integer;
    /// <summary>The mass</summary>
    Mass: Single;
    /// <summary>IsPushable, IsType( idPhysics_Actor::Type )</summary>
    Pushable, ActorPhysics: Boolean;
    /// <summary>The ground contact: entity number (-1 for none) and clip model id</summary>
    GroundEntity, GroundId: Integer;
    /// <summary>A body at the origin, straight, of mass 100</summary>
    constructor Create(const ARunner: TD3PushScenarioRunner; const AId: Integer);
    /// <inheritdoc/>
    function IsPushable: Boolean;
    /// <inheritdoc/>
    function GetClipMask: Integer;
    /// <inheritdoc/>
    function GetContents: Integer;
    /// <inheritdoc/>
    function IsGroundEntity(const AEntityNum: Integer): Boolean;
    /// <inheritdoc/>
    function IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
    /// <inheritdoc/>
    function GetMass: Single;
    /// <inheritdoc/>
    function GetOrigin: TIdVec3;
    /// <inheritdoc/>
    function GetAxis: TIdMat3;
    /// <inheritdoc/>
    procedure SetOrigin(const AOrigin: TIdVec3);
    /// <inheritdoc/>
    procedure SetAxis(const AAxis: TIdMat3);
    /// <inheritdoc/>
    procedure Translate(const ATranslation: TIdVec3);
    /// <inheritdoc/>
    procedure Rotate(const ARotation: TIdRotation);
    /// <inheritdoc/>
    procedure ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
      const AModel: ID3PushClipModel);
    /// <inheritdoc/>
    procedure ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
      const AModel: ID3PushClipModel);
    /// <inheritdoc/>
    procedure SaveState;
    /// <inheritdoc/>
    procedure RestoreState;
    /// <inheritdoc/>
    procedure EvaluateContacts;
    /// <inheritdoc/>
    procedure DisableClip;
    /// <inheritdoc/>
    procedure EnableClip;
    /// <inheritdoc/>
    function IsActorPhysics: Boolean;
    /// <summary>Not asked by idPush</summary>
    procedure SetPushed(const ADeltaTime: Integer);
  end;

  /// <summary>An entity of the harness</summary>
  // stile-ok: S05 i finti dell'harness stanno con il pilota che li usa
  TD3PushFakeEntity = class
  public
    /// <summary>entityNumber</summary>
    Id: Integer;
    /// <summary>Its class</summary>
    Kind: TD3PushFakeKind;
    /// <summary>Its physics (owned)</summary>
    Body: TD3PushFakeBody;
    /// <summary>The key gib, IsActiveAF, noclip</summary>
    Gib, ActiveFigure, NoClip: Boolean;
    /// <summary>The delta view angles of an actor</summary>
    DeltaViewAngles: TIdAngles;
    /// <summary>An entity of that kind</summary>
    constructor Create(const ARunner: TD3PushScenarioRunner; const AId: Integer; const AKind: TD3PushFakeKind);
    destructor Destroy; override;
  end;

  /// <summary>The clip model of the pusher: its position is the one of the physics of entity 0</summary>
  // stile-ok: S05 i finti dell'harness stanno con il pilota che li usa
  TD3PushFakeModel = class(TNoRefCountObject, ID3PushClipModel)
  public
    /// <summary>The runner</summary>
    Runner: TD3PushScenarioRunner;
    /// <summary>The physics of the pusher</summary>
    Body: TD3PushFakeBody;
    /// <summary>The bounds</summary>
    Bounds: TGeoBounds;
    /// <summary>IsEnabled</summary>
    Enabled: Boolean;
    /// <summary>GetId</summary>
    ModelId: Integer;
    /// <inheritdoc/>
    function GetBounds: TGeoBounds;
    /// <inheritdoc/>
    function GetOrigin: TIdVec3;
    /// <inheritdoc/>
    function GetAxis: TIdMat3;
    /// <inheritdoc/>
    function IsEnabled: Boolean;
    /// <inheritdoc/>
    procedure Enable;
    /// <inheritdoc/>
    procedure Disable;
    /// <inheritdoc/>
    procedure Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <inheritdoc/>
    procedure SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
    /// <inheritdoc/>
    function GetEntityNumber: Integer;
    /// <inheritdoc/>
    function GetId: Integer;
    /// <summary>None: the fake has no clip model of the game</summary>
    function GetClipModel: TD3ClipModel;
  end;

  /// <summary>The game of the harness and the commands of its scenarios</summary>
  // stile-ok: S05 i finti dell'harness stanno con il pilota che li usa
  TD3PushScenarioRunner = class(TInterfacedObject, ID3PushWorld)
  strict private
  type
    TQueuedTrace = record
      Rotation: Boolean;
      Trace: TCollisionTrace;
    end;
  var
    FOut: TStringList;
    FEntities: TObjectDictionary<Integer, TD3PushFakeEntity>;
    FPusher: TD3PushFakeEntity;
    FModel: TD3PushFakeModel;
    FTraces: TList<TQueuedTrace>;
    FTouches: TList<TArray<Integer>>;
    FPush: TD3Push;
    function Fake(const AWord: string): TD3PushFakeEntity;
    procedure Command(const AWords: TArray<string>);
    procedure WriteResult(const AMass: Single; const ATrace: TCollisionTrace);
  public
    /// <summary>A runner with the pusher (entity 0, not pushable)</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Runs every line of the scenario</summary>
    procedure Run(const AScenario: TStrings);
    /// <summary>The next trace of the queues (harness NextTrace)</summary>
    function NextTrace(const ARotation: Boolean; const AStart, AMove: TIdVec3): TCollisionTrace;
    /// <summary>Writes a line</summary>
    procedure Write(const ALine: string);
    /// <summary>The lines written</summary>
    property Output: TStringList read FOut;
    { ID3PushWorld }
    /// <inheritdoc/>
    function EntitiesTouchingBounds(const ABounds: TGeoBounds): TArray<TObject>;
    /// <inheritdoc/>
    function GetBody(const AEntity: TObject): ID3PushBody;
    /// <inheritdoc/>
    function GetEntityNumber(const AEntity: TObject): Integer;
    /// <inheritdoc/>
    function IsActor(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function IsNoclipPlayer(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function IsMoveable(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function IsProjectile(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function IsActiveGibbingFigure(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    function IsGibbingMoveableItem(const AEntity: TObject): Boolean;
    /// <inheritdoc/>
    procedure Explode(const AEntity: TObject);
    /// <inheritdoc/>
    procedure Gib(const AEntity: TObject);
    /// <inheritdoc/>
    procedure Crush(const AEntity, APusher: TObject; const AClipModelId: Integer);
    /// <inheritdoc/>
    procedure ApplyImpulse(const AEntity, APusher: TObject; const AId: Integer; const APoint, AImpulse: TIdVec3);
    /// <inheritdoc/>
    function GetDeltaViewAngles(const AEntity: TObject): TIdAngles;
    /// <inheritdoc/>
    procedure SetDeltaViewAngles(const AEntity: TObject; const AAngles: TIdAngles);
    /// <inheritdoc/>
    procedure ClipTranslation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel;
      const AStart, AEnd: TIdVec3; const AAxis: TIdMat3; const AContentMask: Integer);
    /// <inheritdoc/>
    procedure ClipRotation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel; const AStart: TIdVec3;
      const ARotation: TIdRotation; const AAxis: TIdMat3; const AContentMask: Integer);
    /// <inheritdoc/>
    procedure Error(const AText: AnsiString);
  end;

  /// <summary>gameLocal.Error of the harness: the run stops</summary>
  ED3PushScenarioError = class(Exception);

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.ClipConvert;

const
  SUnknownCommand = 'ERROR unknown command %s';
  SErrorLine = 'ERROR %s';
  // CLIPMODEL_ID_TO_JOINT_HANDLE( id ): INVALID_JOINT for an id of 0 or more
  INVALID_JOINT = -1;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

function VectorBits(const AVector: TIdVec3): string;
begin
  Result := Bits(AVector.X) + Bits(AVector.Y) + Bits(AVector.Z);
end;

function GeoBits(const AVector: TGeoVec3): string;
begin
  Result := Bits(AVector.X) + Bits(AVector.Y) + Bits(AVector.Z);
end;

function MatrixBits(const AMatrix: TIdMat3): string;
begin
  Result := VectorBits(AMatrix.Rows[0]) + VectorBits(AMatrix.Rows[1]) + VectorBits(AMatrix.Rows[2]);
end;

function RotationBits(const ARotation: TIdRotation): string;
begin
  Result := VectorBits(ARotation.Origin) + VectorBits(ARotation.Vector) + Bits(ARotation.Angle);
end;

// atof of the harness: the value as a float
function Value(const AText: string): Single;
begin
  Result := TIdCNumbers.Atof(AnsiString(AText));
end;

function Vector(const AWords: TArray<string>; const AIndex: Integer): TIdVec3;
begin
  Result := TIdVec3.Create(Value(AWords[AIndex]), Value(AWords[AIndex + 1]), Value(AWords[AIndex + 2]));
end;

function Matrix(const AWords: TArray<string>; const AIndex: Integer): TIdMat3;
begin
  Result := TIdMat3.Create(Vector(AWords, AIndex), Vector(AWords, AIndex + 3), Vector(AWords, AIndex + 6));
end;

{ TD3PushFakeBody }

constructor TD3PushFakeBody.Create(const ARunner: TD3PushScenarioRunner; const AId: Integer);
begin
  inherited Create;
  Runner := ARunner;
  Id := AId;
  Origin.Zero;
  SavedOrigin.Zero;
  Axis := TIdMat3.Identity;
  SavedAxis := TIdMat3.Identity;
  ClipMask := -1;
  Contents := 1;
  Mass := 100.0;
  Pushable := True;
  GroundEntity := -1;
end;

function TD3PushFakeBody.IsPushable: Boolean;
begin
  Result := Pushable;
end;

function TD3PushFakeBody.GetClipMask: Integer;
begin
  Result := ClipMask;
end;

function TD3PushFakeBody.GetContents: Integer;
begin
  Result := Contents;
end;

function TD3PushFakeBody.IsGroundEntity(const AEntityNum: Integer): Boolean;
begin
  Result := AEntityNum = GroundEntity;
end;

function TD3PushFakeBody.IsGroundClipModel(const AEntityNum, AId: Integer): Boolean;
begin
  Result := (AEntityNum = GroundEntity) and (AId = GroundId);
end;

function TD3PushFakeBody.GetMass: Single;
begin
  Result := Mass;
end;

function TD3PushFakeBody.GetOrigin: TIdVec3;
begin
  Result := Origin;
end;

function TD3PushFakeBody.GetAxis: TIdMat3;
begin
  Result := Axis;
end;

procedure TD3PushFakeBody.SetOrigin(const AOrigin: TIdVec3);
begin
  Runner.Write('SETORIGIN ' + IntToStr(Id) + VectorBits(AOrigin));
  Origin := AOrigin;
end;

procedure TD3PushFakeBody.SetAxis(const AAxis: TIdMat3);
begin
  Runner.Write('SETAXIS ' + IntToStr(Id) + MatrixBits(AAxis));
  Axis := AAxis;
end;

procedure TD3PushFakeBody.Translate(const ATranslation: TIdVec3);
begin
  Runner.Write('TRANSLATE ' + IntToStr(Id) + VectorBits(ATranslation));
  Origin := Origin + ATranslation;
end;

procedure TD3PushFakeBody.Rotate(const ARotation: TIdRotation);
var
  LRotation: TIdRotation;
begin
  LRotation := ARotation;
  Runner.Write('ROTATE ' + IntToStr(Id) + RotationBits(LRotation));
  Origin := LRotation * Origin;
  Axis := Axis * LRotation.ToMat3;
end;

procedure TD3PushFakeBody.ClipTranslation(var AResults: TCollisionTrace; const ATranslation: TIdVec3;
  const AModel: ID3PushClipModel);
var
  LWhat: string;
begin
  if Assigned(AModel) then
    LWhat := ' pusher'
  else
    LWhat := ' all';
  Runner.Write('CLIPT ' + IntToStr(Id) + VectorBits(ATranslation) + LWhat);
  AResults := Runner.NextTrace(False, Origin, ATranslation);
end;

procedure TD3PushFakeBody.ClipRotation(var AResults: TCollisionTrace; const ARotation: TIdRotation;
  const AModel: ID3PushClipModel);
var
  LWhat: string;
  LZero: TIdVec3;
begin
  if Assigned(AModel) then
    LWhat := ' pusher'
  else
    LWhat := ' all';
  Runner.Write('CLIPR ' + IntToStr(Id) + RotationBits(ARotation) + LWhat);
  LZero.Zero;
  AResults := Runner.NextTrace(True, Origin, LZero);
end;

procedure TD3PushFakeBody.SaveState;
begin
  Runner.Write('SAVE ' + IntToStr(Id));
  SavedOrigin := Origin;
  SavedAxis := Axis;
end;

procedure TD3PushFakeBody.RestoreState;
begin
  Runner.Write('RESTORE ' + IntToStr(Id));
  Origin := SavedOrigin;
  Axis := SavedAxis;
end;

procedure TD3PushFakeBody.EvaluateContacts;
begin
  Runner.Write('EVAL ' + IntToStr(Id));
end;

procedure TD3PushFakeBody.DisableClip;
begin
  Runner.Write('DISABLE ' + IntToStr(Id));
end;

procedure TD3PushFakeBody.EnableClip;
begin
  Runner.Write('ENABLE ' + IntToStr(Id));
end;

function TD3PushFakeBody.IsActorPhysics: Boolean;
begin
  Result := ActorPhysics;
end;

procedure TD3PushFakeBody.SetPushed(const ADeltaTime: Integer);
begin
  Runner.Write('SETPUSHED ' + IntToStr(Id) + ' ' + IntToStr(ADeltaTime));
end;

{ TD3PushFakeEntity }

constructor TD3PushFakeEntity.Create(const ARunner: TD3PushScenarioRunner; const AId: Integer;
  const AKind: TD3PushFakeKind);
begin
  inherited Create;
  Id := AId;
  Kind := AKind;
  Body := TD3PushFakeBody.Create(ARunner, AId);
  DeltaViewAngles.Zero;
end;

destructor TD3PushFakeEntity.Destroy;
begin
  Body.Free;
  inherited Destroy;
end;

{ TD3PushFakeModel }

function TD3PushFakeModel.GetBounds: TGeoBounds;
begin
  Result := Bounds;
end;

function TD3PushFakeModel.GetOrigin: TIdVec3;
begin
  Result := Body.Origin;
end;

function TD3PushFakeModel.GetAxis: TIdMat3;
begin
  Result := Body.Axis;
end;

function TD3PushFakeModel.IsEnabled: Boolean;
begin
  Result := Enabled;
end;

procedure TD3PushFakeModel.Enable;
begin
  Runner.Write('PENABLE');
  Enabled := True;
end;

procedure TD3PushFakeModel.Disable;
begin
  Runner.Write('PDISABLE');
  Enabled := False;
end;

procedure TD3PushFakeModel.Link(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  Runner.Write('PLINK' + VectorBits(AOrigin) + MatrixBits(AAxis));
  Body.Origin := AOrigin;
  Body.Axis := AAxis;
end;

procedure TD3PushFakeModel.SetPosition(const AOrigin: TIdVec3; const AAxis: TIdMat3);
begin
  Runner.Write('PPOS' + VectorBits(AOrigin) + MatrixBits(AAxis));
  Body.Origin := AOrigin;
  Body.Axis := AAxis;
end;

function TD3PushFakeModel.GetEntityNumber: Integer;
begin
  Result := Body.Id;
end;

function TD3PushFakeModel.GetId: Integer;
begin
  Result := ModelId;
end;

function TD3PushFakeModel.GetClipModel: TD3ClipModel;
begin
  Result := nil;
end;

{ TD3PushScenarioRunner }

constructor TD3PushScenarioRunner.Create;
begin
  inherited Create;
  FOut := TStringList.Create;
  FEntities := TObjectDictionary<Integer, TD3PushFakeEntity>.Create([doOwnsValues]);
  FTraces := TList<TQueuedTrace>.Create;
  FTouches := TList<TArray<Integer>>.Create;
  FPusher := TD3PushFakeEntity.Create(Self, 0, TD3PushFakeKind.Entity);
  FPusher.Body.Pushable := False;
  FEntities.Add(0, FPusher);
  FModel := TD3PushFakeModel.Create;
  FModel.Runner := Self;
  FModel.Body := FPusher.Body;
  FModel.Enabled := True;
  FModel.Bounds := TGeoBounds.Make(TGeoVec3.Make(-8, -8, -8), TGeoVec3.Make(8, 8, 8));
end;

destructor TD3PushScenarioRunner.Destroy;
begin
  FModel.Free;
  FTouches.Free;
  FTraces.Free;
  FEntities.Free;
  FOut.Free;
  inherited Destroy;
end;

procedure TD3PushScenarioRunner.Write(const ALine: string);
begin
  FOut.Add(ALine);
end;

function TD3PushScenarioRunner.Fake(const AWord: string): TD3PushFakeEntity;
begin
  if not FEntities.TryGetValue(StrToInt(AWord), Result) then
    Result := nil;
end;

function TD3PushScenarioRunner.NextTrace(const ARotation: Boolean; const AStart, AMove: TIdVec3): TCollisionTrace;
var
  LQueued: TQueuedTrace;
begin
  Result := Default(TCollisionTrace);
  Result.Fraction := 1.0;
  Result.EndPos := TD3ClipConvert.ToGeo(AStart + AMove);
  Result.EndAxis := TD3ClipConvert.ToGeo(TIdMat3.Identity);
  if FTraces.Count > 0 then
  begin
    LQueued := FTraces[0];
    FTraces.Delete(0);
    Result := LQueued.Trace;
    if not LQueued.Rotation then
      Result.EndPos := TD3ClipConvert.ToGeo(AStart + AMove * Result.Fraction);
  end;
end;

procedure TD3PushScenarioRunner.Run(const AScenario: TStrings);
var
  LLine: string;
  LWords: TArray<string>;
begin
  // the push holds the runner by its interface: it goes at the end of the run, so that the runner can go
  FPush := TD3Push.Create(Self);
  try
    try
      for LLine in AScenario do
      begin
        LWords := Trim(LLine).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
        if (Length(LWords) = 0) or LWords[0].StartsWith('#') then
          Continue;
        FOut.Add('CMD ' + TrimRight(LLine));
        Command(LWords);
      end;
    except
      // gameLocal.Error of the harness ends the run, as the C++ one exits
      on ED3PushScenarioError do;
    end;
  finally
    FreeAndNil(FPush);
  end;
end;

procedure TD3PushScenarioRunner.WriteResult(const AMass: Single; const ATrace: TCollisionTrace);
begin
  FOut.Add('RESULT' + Bits(AMass) + Bits(ATrace.Fraction) + GeoBits(ATrace.EndPos) +
    MatrixBits(TD3ClipConvert.ToId(ATrace.EndAxis)) + GeoBits(ATrace.C.Normal) + Bits(ATrace.C.Dist) +
    GeoBits(ATrace.C.Point) + ' ' + IntToStr(ATrace.C.EntityNum) + ' ' + IntToStr(ATrace.C.Id));
end;

procedure TD3PushScenarioRunner.Command(const AWords: TArray<string>);
var
  LCommand: string;
  LKind: TD3PushFakeKind;
  LEntity: TD3PushFakeEntity;
  LQueued: TQueuedTrace;
  LTouch: TArray<Integer>;
  LIndex: Integer;
  LTrace: TCollisionTrace;
  LMass: Single;
  LRotation: TIdRotation;
  LNewOrigin: TIdVec3;
  LNewAxis: TIdMat3;
  LPusher: TD3Pusher;
  LLine: string;
begin
  LCommand := AWords[0];
  LPusher.Entity := FPusher;
  LPusher.Body := FPusher.Body;
  LPusher.Model := FModel;
  if LCommand = 'entity' then
  begin
    if AWords[2] = 'actor' then
      LKind := TD3PushFakeKind.Actor
    else if AWords[2] = 'player' then
      LKind := TD3PushFakeKind.Player
    else if AWords[2] = 'moveable' then
      LKind := TD3PushFakeKind.Moveable
    else if AWords[2] = 'projectile' then
      LKind := TD3PushFakeKind.Projectile
    else if AWords[2] = 'af' then
      LKind := TD3PushFakeKind.Figure
    else if AWords[2] = 'moveableitem' then
      LKind := TD3PushFakeKind.MoveableItem
    else
      LKind := TD3PushFakeKind.Entity;
    LEntity := TD3PushFakeEntity.Create(Self, StrToInt(AWords[1]), LKind);
    FEntities.AddOrSetValue(LEntity.Id, LEntity);
  end
  else if LCommand = 'origin' then
    Fake(AWords[1]).Body.Origin := Vector(AWords, 2)
  else if LCommand = 'axis' then
    Fake(AWords[1]).Body.Axis := Matrix(AWords, 2)
  else if LCommand = 'mask' then
    Fake(AWords[1]).Body.ClipMask := StrToInt(AWords[2])
  else if LCommand = 'contents' then
    Fake(AWords[1]).Body.Contents := StrToInt(AWords[2])
  else if LCommand = 'mass' then
    Fake(AWords[1]).Body.Mass := Value(AWords[2])
  else if LCommand = 'pushable' then
    Fake(AWords[1]).Body.Pushable := StrToInt(AWords[2]) <> 0
  else if LCommand = 'actorphys' then
    Fake(AWords[1]).Body.ActorPhysics := StrToInt(AWords[2]) <> 0
  else if LCommand = 'noclip' then
    Fake(AWords[1]).NoClip := StrToInt(AWords[2]) <> 0
  else if LCommand = 'gib' then
    Fake(AWords[1]).Gib := StrToInt(AWords[2]) <> 0
  else if LCommand = 'activeaf' then
    Fake(AWords[1]).ActiveFigure := StrToInt(AWords[2]) <> 0
  else if LCommand = 'ground' then
  begin
    Fake(AWords[1]).Body.GroundEntity := StrToInt(AWords[2]);
    Fake(AWords[1]).Body.GroundId := StrToInt(AWords[3]);
  end
  else if LCommand = 'delta' then
    Fake(AWords[1]).DeltaViewAngles := TIdAngles.Create(Value(AWords[2]), Value(AWords[3]), Value(AWords[4]))
  else if LCommand = 'pbounds' then
    FModel.Bounds := TGeoBounds.Make(TD3ClipConvert.ToGeo(Vector(AWords, 1)), TD3ClipConvert.ToGeo(Vector(AWords, 4)))
  else if LCommand = 'penabled' then
    FModel.Enabled := StrToInt(AWords[1]) <> 0
  else if LCommand = 'pid' then
    FModel.ModelId := StrToInt(AWords[1])
  else if LCommand = 'touch' then
  begin
    SetLength(LTouch, Length(AWords) - 1);
    for LIndex := 1 to High(AWords) do
      LTouch[LIndex - 1] := StrToInt(AWords[LIndex]);
    FTouches.Add(LTouch);
  end
  else if LCommand = 'trace' then
  begin
    LQueued.Rotation := False;
    LQueued.Trace := Default(TCollisionTrace);
    LQueued.Trace.Fraction := Value(AWords[1]);
    LQueued.Trace.C.Normal := TD3ClipConvert.ToGeo(Vector(AWords, 2));
    LQueued.Trace.C.Dist := Value(AWords[5]);
    LQueued.Trace.C.Point := TD3ClipConvert.ToGeo(Vector(AWords, 6));
    LQueued.Trace.C.EntityNum := StrToInt(AWords[9]);
    LQueued.Trace.C.Id := StrToInt(AWords[10]);
    LQueued.Trace.EndAxis := TD3ClipConvert.ToGeo(TIdMat3.Identity);
    FTraces.Add(LQueued);
  end
  else if LCommand = 'rtrace' then
  begin
    LQueued.Rotation := True;
    LQueued.Trace := Default(TCollisionTrace);
    LQueued.Trace.Fraction := Value(AWords[1]);
    LQueued.Trace.EndPos := TD3ClipConvert.ToGeo(Vector(AWords, 2));
    LQueued.Trace.EndAxis := TD3ClipConvert.ToGeo(Matrix(AWords, 5));
    LQueued.Trace.C.Normal := TD3ClipConvert.ToGeo(Vector(AWords, 14));
    LQueued.Trace.C.Dist := Value(AWords[17]);
    LQueued.Trace.C.Point := TD3ClipConvert.ToGeo(Vector(AWords, 18));
    LQueued.Trace.C.EntityNum := StrToInt(AWords[21]);
    LQueued.Trace.C.Id := StrToInt(AWords[22]);
    FTraces.Add(LQueued);
  end
  else if LCommand = 'init' then
    FPush.InitSavingPushedEntityPositions
  else if LCommand = 'restore' then
    FPush.RestorePushedEntityPositions
  else if LCommand = 'pushed' then
  begin
    LLine := 'PUSHED ' + IntToStr(FPush.GetNumPushedEntities) + ':';
    for LIndex := 0 to FPush.GetNumPushedEntities - 1 do
      LLine := LLine + ' ' + IntToStr(GetEntityNumber(FPush.GetPushedEntity(LIndex)));
    FOut.Add(LLine);
  end
  else if LCommand = 'translate' then
  begin
    LTrace := Default(TCollisionTrace);
    LMass := FPush.ClipTranslationalPush(LTrace, LPusher, StrToInt(AWords[1]), Vector(AWords, 2), Vector(AWords, 5));
    WriteResult(LMass, LTrace);
  end
  else if LCommand = 'rotate' then
  begin
    LTrace := Default(TCollisionTrace);
    LRotation := TIdRotation.Create(Vector(AWords, 11), Vector(AWords, 14), Value(AWords[17]));
    LMass := FPush.ClipRotationalPush(LTrace, LPusher, StrToInt(AWords[1]), Matrix(AWords, 2), LRotation);
    WriteResult(LMass, LTrace);
  end
  else if LCommand = 'clippush' then
  begin
    LTrace := Default(TCollisionTrace);
    LNewOrigin := Vector(AWords, 14);
    LNewAxis := Matrix(AWords, 17);
    LMass := FPush.ClipPush(LTrace, LPusher, StrToInt(AWords[1]), Vector(AWords, 2), Matrix(AWords, 5), LNewOrigin,
      LNewAxis);
    WriteResult(LMass, LTrace);
    FOut.Add('NEW' + VectorBits(LNewOrigin) + MatrixBits(LNewAxis));
  end
  else
    FOut.Add(Format(SUnknownCommand, [LCommand]));
end;

function TD3PushScenarioRunner.EntitiesTouchingBounds(const ABounds: TGeoBounds): TArray<TObject>;
var
  LLine: string;
  LIndex: Integer;
  LTouch: TArray<Integer>;
begin
  LLine := 'BOUNDS' + GeoBits(ABounds.Mins) + GeoBits(ABounds.Maxs) + ' ->';
  Result := nil;
  if FTouches.Count > 0 then
  begin
    LTouch := FTouches[0];
    FTouches.Delete(0);
    SetLength(Result, Length(LTouch));
    for LIndex := 0 to High(LTouch) do
    begin
      Result[LIndex] := Fake(IntToStr(LTouch[LIndex]));
      LLine := LLine + ' ' + IntToStr(LTouch[LIndex]);
    end;
  end;
  FOut.Add(LLine);
end;

function TD3PushScenarioRunner.GetBody(const AEntity: TObject): ID3PushBody;
begin
  Result := TD3PushFakeEntity(AEntity).Body;
end;

function TD3PushScenarioRunner.GetEntityNumber(const AEntity: TObject): Integer;
begin
  Result := TD3PushFakeEntity(AEntity).Id;
end;

function TD3PushScenarioRunner.IsActor(const AEntity: TObject): Boolean;
begin
  Result := TD3PushFakeEntity(AEntity).Kind in [TD3PushFakeKind.Actor, TD3PushFakeKind.Player];
end;

function TD3PushScenarioRunner.IsNoclipPlayer(const AEntity: TObject): Boolean;
begin
  Result := (TD3PushFakeEntity(AEntity).Kind = TD3PushFakeKind.Player) and TD3PushFakeEntity(AEntity).NoClip;
end;

function TD3PushScenarioRunner.IsMoveable(const AEntity: TObject): Boolean;
begin
  Result := TD3PushFakeEntity(AEntity).Kind = TD3PushFakeKind.Moveable;
end;

function TD3PushScenarioRunner.IsProjectile(const AEntity: TObject): Boolean;
begin
  Result := TD3PushFakeEntity(AEntity).Kind = TD3PushFakeKind.Projectile;
end;

function TD3PushScenarioRunner.IsActiveGibbingFigure(const AEntity: TObject): Boolean;
begin
  Result := (TD3PushFakeEntity(AEntity).Kind = TD3PushFakeKind.Figure) and TD3PushFakeEntity(AEntity).Gib and
    TD3PushFakeEntity(AEntity).ActiveFigure;
end;

function TD3PushScenarioRunner.IsGibbingMoveableItem(const AEntity: TObject): Boolean;
begin
  Result := (TD3PushFakeEntity(AEntity).Kind = TD3PushFakeKind.MoveableItem) and TD3PushFakeEntity(AEntity).Gib;
end;

procedure TD3PushScenarioRunner.Explode(const AEntity: TObject);
begin
  FOut.Add('EXPLODE ' + IntToStr(GetEntityNumber(AEntity)));
end;

procedure TD3PushScenarioRunner.Gib(const AEntity: TObject);
begin
  FOut.Add('GIB ' + IntToStr(GetEntityNumber(AEntity)));
end;

procedure TD3PushScenarioRunner.Crush(const AEntity, APusher: TObject; const AClipModelId: Integer);
var
  LJoint: Integer;
begin
  // CLIPMODEL_ID_TO_JOINT_HANDLE
  if AClipModelId >= 0 then
    LJoint := INVALID_JOINT
  else
    LJoint := -1 - AClipModelId;
  FOut.Add('CRUSH ' + IntToStr(GetEntityNumber(AEntity)) + ' ' + IntToStr(LJoint));
end;

procedure TD3PushScenarioRunner.ApplyImpulse(const AEntity, APusher: TObject; const AId: Integer; const APoint,
  AImpulse: TIdVec3);
begin
  FOut.Add('IMPULSE ' + IntToStr(GetEntityNumber(AEntity)) + ' ' + IntToStr(GetEntityNumber(APusher)) + ' ' +
    IntToStr(AId) + VectorBits(APoint) + VectorBits(AImpulse));
end;

function TD3PushScenarioRunner.GetDeltaViewAngles(const AEntity: TObject): TIdAngles;
begin
  Result := TD3PushFakeEntity(AEntity).DeltaViewAngles;
end;

procedure TD3PushScenarioRunner.SetDeltaViewAngles(const AEntity: TObject; const AAngles: TIdAngles);
begin
  FOut.Add('SETDELTA ' + IntToStr(GetEntityNumber(AEntity)) + Bits(AAngles.Pitch) + Bits(AAngles.Yaw) +
    Bits(AAngles.Roll));
  TD3PushFakeEntity(AEntity).DeltaViewAngles := AAngles;
end;

procedure TD3PushScenarioRunner.ClipTranslation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel;
  const AStart, AEnd: TIdVec3; const AAxis: TIdMat3; const AContentMask: Integer);
begin
  FOut.Add('PCLIPT' + VectorBits(AStart) + VectorBits(AEnd) + MatrixBits(AAxis) + ' ' + IntToStr(AContentMask));
  AResults := NextTrace(False, AStart, AEnd - AStart);
end;

procedure TD3PushScenarioRunner.ClipRotation(var AResults: TCollisionTrace; const AModel: ID3PushClipModel;
  const AStart: TIdVec3; const ARotation: TIdRotation; const AAxis: TIdMat3; const AContentMask: Integer);
var
  LZero: TIdVec3;
begin
  FOut.Add('PCLIPR' + VectorBits(AStart) + RotationBits(ARotation) + MatrixBits(AAxis) + ' ' + IntToStr(AContentMask));
  LZero.Zero;
  AResults := NextTrace(True, AStart, LZero);
end;

procedure TD3PushScenarioRunner.Error(const AText: AnsiString);
begin
  FOut.Add(Format(SErrorLine, [string(AText)]));
  raise ED3PushScenarioError.Create(string(AText));
end;

end.
