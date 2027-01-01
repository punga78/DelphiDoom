{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idBrittleFracture, a pane in shards       }
{                                                                              }
{  Port of Doom 3 (id Software): game\BrittleFracture.h, BrittleFracture.cpp   }
{  (the cut is in Fracture.Geometry, the drawing in Fracture.RenderModel).     }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.BrittleFracture;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4,
  DelphiDoom.Geometry.TexturedWinding,
  DelphiDoom.Collision.Types, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Physics.StaticMulti, DelphiDoom.D3Game.Fracture.Services, DelphiDoom.D3Game.Fracture.Shard;

type
  /// <summary>
  ///   idBrittleFracture (<c>func_fracture</c>): a pane that takes damage (<c>health</c> 40, <c>bleed</c>). Its render
  ///   model is cut in shards at the spawn. Killed it activates its targets and breaks (no more damage, contents
  ///   <c>CONTENTS_RENDERMODEL | CONTENTS_TRIGGER</c>), unless <c>disableFracture</c>, which <c>activate</c> clears
  ///   (breaking a pane already dead). Touched or hit once broken it shatters: the shards near the point, and those
  ///   that hold to nothing, fall as rigid bodies, fade and go; the entity goes with the last one. Each shatter starts
  ///   the effect <c>fx</c> where it was hit, bound to the pane.
  /// </summary>
  /// <remarks>
  ///   Deviation: in a game with no triangles for the model (no render world, no cleanup of the surfaces) the pane is
  ///   not cut. It keeps the clip model of its map model; the first touch or hit after the break plays
  ///   <c>snd_shatter</c>, makes the pane not solid and removes it after SHARD_ALIVE_TIME, as if every shard had
  ///   dropped at once; <c>fx</c> starts there too.
  /// </remarks>
  TD3BrittleFracture = class(TD3Entity)
  strict private
    FLocalGame: TD3GameLocal;
    FServices: TD3FractureServices;
    FFx: AnsiString;
    FDisableFracture: Boolean;
    FShattered: Boolean;
    FMaterialName: AnsiString;
    FDecalMaterialName: AnsiString;
    FDecalSize: Single;
    FMaxShardArea: Single;
    FMaxShatterRadius: Single;
    FMinShatterRadius: Single;
    FLinearVelocityScale: Single;
    FAngularVelocityScale: Single;
    FShardMass: Single;
    FDensity: Single;
    FFriction: Single;
    FBouncyness: Single;
    FShards: TObjectList<TD3FractureShard>;
    // the clip models of the shards in the pane, nil for a pane that is not cut; FMultiReference keeps it
    FMulti: TD3PhysicsStaticMulti;
    FMultiReference: IInterface;
    FRenderModel: ID3RenderModel;
    FChanged: Boolean;
    FDrawnColor: TIdVec4;
    procedure SpawnFracture;
    procedure CreateFractures;
    procedure FractureTriangles(const ATriangles: ID3TriSurface);
    procedure AddShard(const AWinding: TGeoTexturedWinding; const ACenter: TIdVec3);
    procedure CreateMulti;
    function CreateShardModel(const AWinding: TGeoTexturedWinding): TD3ClipModel;
    procedure RemoveOverdueShards(out AFading: Boolean);
    procedure RemoveShard(const AIndex: Integer);
    procedure RunShards;
    procedure Break;
    procedure Shatter(const APoint, AImpulse: TIdVec3);
    procedure ShatterWhole(const APoint: TIdVec3);
    procedure StartFractureFx(const APoint: TIdVec3);
    procedure DropShard(const AShard: TD3FractureShard; const APoint, ADir: TIdVec3; const AImpulse: Single);
    procedure CreateBody(const AShard: TD3FractureShard);
    procedure DropFloatingIslands(const APoint, AImpulse: TIdVec3);
    procedure ProjectDecal(const APoint, ADir: TIdVec3; const ADamageDefName: AnsiString);
    procedure PlayDecalSound(const ADamageDefName: AnsiString);
    class function MomentumOf(const AGame: ID3EntityGame; const AEntity: TD3Entity): TIdVec3; static;
    procedure EventActivate;
    procedure EventTouch(const AOther: TD3Entity);
    procedure SaveShards(const ASave: ID3SaveGame);
    procedure RestoreShards(const ARestore: ID3RestoreGame);
    procedure RestoreNeighbours(const ANeighbours: TArray<TArray<Integer>>);
    class procedure WriteWinding(const ASave: ID3SaveGame; const AWinding: TGeoTexturedWinding); static;
    class function ReadWinding(const ARestore: ID3RestoreGame): TGeoTexturedWinding; static;
  public
    /// <summary>A pane of the game with what it asks of the engine</summary>
    constructor Create(const AGame: TD3GameLocal; const AServices: TD3FractureServices);
    /// <summary>The shards go with the decals and the bodies of those that dropped</summary>
    destructor Destroy; override;
    /// <summary>The model of the shards follows the pane</summary>
    procedure UpdateFromPhysics(const AMoveBack: Boolean); override;
    /// <summary>idBrittleFracture::Spawn: the settings, the health and the damage, the shards</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idBrittleFracture::Save: the state and the shards (the settings are those of the spawn arguments; the bounds
    ///   are those of the render model)
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idBrittleFracture::Restore: the shards of the spawn function, cut with other random numbers, give place to
    ///   those of the save
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   Declares <c>idBrittleFracture</c> (superclass <c>idEntity</c>) with <c>activate</c> and <c>&lt;touch&gt;</c>;
    ///   call it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal; const AServices: TD3FractureServices); static;
    /// <summary>idBrittleFracture::Think: the fall, the fading and the end of the shards</summary>
    procedure Think; override;
    /// <summary>idBrittleFracture::Killed: the targets and the break, unless the fracture is disabled</summary>
    procedure Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer; const ADir: TIdVec3;
      const ALocation: Integer); override;
    /// <summary>
    ///   idBrittleFracture::ApplyImpulse: pushes a shard that dropped; on one in the pane of a dead pane, shatters it
    /// </summary>
    procedure ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3); override;
    /// <summary>
    ///   idBrittleFracture::AddForce: on a shard that dropped; on one in the pane of a dead pane, shatters it
    /// </summary>
    procedure AddForce(const AId: Integer; const APoint, AForce: TIdVec3); override;
    /// <summary>idBrittleFracture::AddDamageEffect: a decal on the shards, unless the fracture is disabled</summary>
    procedure AddDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3;
      const ADamageDefName: AnsiString); override;
    /// <summary>idBrittleFracture::IsBroken: it takes no more damage</summary>
    function IsBroken: Boolean;
    /// <summary>
    ///   idBrittleFracture::UpdateRenderEntity: the model of the shards in the space of the world, made again when
    ///   they changed; nil for a pane that is not cut (it is drawn with its map model)
    /// </summary>
    function ShardModel: ID3RenderModel;
    /// <summary>The shards, in the order of the clip model ids (not to be changed)</summary>
    property Shards: TObjectList<TD3FractureShard> read FShards;
    /// <summary>A pane that is not cut went in pieces as a whole</summary>
    property Shattered: Boolean read FShattered;
    /// <summary>disableFracture of the spawn, cleared by <c>activate</c></summary>
    property DisableFracture: Boolean read FDisableFracture;
    /// <summary>maxShardArea, clamped to 100..10000 as the spawn does</summary>
    property MaxShardArea: Single read FMaxShardArea;
    /// <summary>shardMass, clamped to 0.001..1000</summary>
    property ShardMass: Single read FShardMass;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.IdLib.Math.Vec2,
  DelphiDoom.MathCore.Float.Vec5,
  DelphiDoom.Geometry.TexturedPoint, DelphiDoom.Geometry.TraceModel, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.SurfaceTextureCoordinates.Intf, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.PhysicsRigidBody, DelphiDoom.D3Game.GamePush.Intf,
  DelphiDoom.D3Game.Push.Intf, DelphiDoom.D3Game.Fracture.Geometry, DelphiDoom.D3Game.Fracture.Decals,
  DelphiDoom.D3Game.Fracture.RenderModel, DelphiDoom.D3Game.Entity.FxEvents;

const
  SBrittleFractureClass = 'idBrittleFracture';
  SShatterSound = 'snd_shatter';
  SBulletHoleSound = 'snd_bullethole';
  // idDeclManagerLocal::FindType for an empty name
  SEmptyDeclName = '_emptyName';
  SSaveNotCut = 'the save has no shards for this pane, which the map has cut: it was made without the render models';
  // the contents of the clip mask MASK_SOLID
  MASK_SOLID = CONTENTS_SOLID;
  // g_gravity.GetFloat() with its default
  D3_DEFAULT_GRAVITY: Single = 1066.0;
  TWO_PI: Single = 2.0 * Pi;

class procedure TD3BrittleFracture.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal; const AServices: TD3FractureServices);
var
  LGame: TD3GameLocal;
  LServices: TD3FractureServices;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LServices := AServices;
  LType := AClasses.Declare(SBrittleFractureClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3BrittleFracture.Create(LGame, LServices);
    end, TD3BrittleFracture.SpawnClass);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3BrittleFracture(ATarget).EventActivate;
    end);
  LType.AddEvent(AEvents.Touch,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3BrittleFracture(ATarget).EventTouch(TD3BrittleFracture(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

constructor TD3BrittleFracture.Create(const AGame: TD3GameLocal; const AServices: TD3FractureServices);
begin
  inherited Create(AGame, AGame);
  FLocalGame := AGame;
  FServices := AServices;
  FShards := TObjectList<TD3FractureShard>.Create;
end;

destructor TD3BrittleFracture.Destroy;
begin
  // the bodies leave the clip before the entity they belong to goes
  FreeAndNil(FShards);
  inherited Destroy;
end;

procedure TD3BrittleFracture.UpdateFromPhysics(const AMoveBack: Boolean);
begin
  inherited UpdateFromPhysics(AMoveBack);
  FChanged := True;
end;

class procedure TD3BrittleFracture.SpawnClass(const AInstance: TD3Class);
begin
  TD3BrittleFracture(AInstance).SpawnFracture;
end;

procedure TD3BrittleFracture.SpawnFracture;
begin
  FFx := SpawnArgs.GetString('fx');
  FDecalMaterialName := SpawnArgs.GetString('mtr_decal');
  FDecalSize := SpawnArgs.GetFloat('decalSize', '40');
  FMaxShardArea := TIdMath.ClampFloat(100, 10000, SpawnArgs.GetFloat('maxShardArea', '200'));
  FMaxShatterRadius := SpawnArgs.GetFloat('maxShatterRadius', '40');
  FMinShatterRadius := SpawnArgs.GetFloat('minShatterRadius', '10');
  FLinearVelocityScale := SpawnArgs.GetFloat('linearVelocityScale', '0.1');
  FAngularVelocityScale := SpawnArgs.GetFloat('angularVelocityScale', '40');
  FShardMass := TIdMath.ClampFloat(0.001, 1000.0, SpawnArgs.GetFloat('shardMass', '20'));
  FDensity := TIdMath.ClampFloat(0.001, 1000.0, SpawnArgs.GetFloat('density', '0.1'));
  FFriction := TIdMath.ClampFloat(0.0, 1.0, SpawnArgs.GetFloat('friction', '0.4'));
  FBouncyness := TIdMath.ClampFloat(0.0, 1.0, SpawnArgs.GetFloat('bouncyness', '0.01'));

  FDisableFracture := SpawnArgs.GetBool('disableFracture', '0');
  ChangeHealth(SpawnArgs.GetInt('health', '40'));
  TakeDamage := True;

  // FIXME of the original: set "bleed" so idProjectile calls AddDamageEffect
  SpawnArgs.SetBool('bleed', True);

  CreateFractures;
  TD3FractureGeometry.FindNeighbours(FShards);
end;

procedure TD3BrittleFracture.CreateMulti;
begin
  FMulti := TD3PhysicsStaticMulti.Create(Game.GetClip, Self, CreateMasterPositionFunc());
  FMultiReference := FMulti;
end;

procedure TD3BrittleFracture.CreateFractures;
var
  LModel: ID3RenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LTriangles: ID3TriSurface;
  LContents: Integer;
begin
  if not (Assigned(FServices.RenderModels) and Assigned(Game) and Assigned(Game.GetClip)) then
    Exit;
  LModel := FServices.RenderModels.FindModel(SpawnArgs.GetString('model'));
  if not (Supports(LModel, ID3RenderModelSurfaces, LSurfaces) and Supports(LModel, ID3RenderModelGeometry, LGeometry))
    or (LSurfaces.NumSurfaces = 0) then
    Exit;
  // only the first surface, as the original
  LTriangles := LGeometry.SurfaceGeometry(0);
  if not Assigned(LTriangles) or (LTriangles.NumIndexes < 3) then
    Exit;
  FMaterialName := LSurfaces.Surface(0).MaterialName;
  LContents := GetPhysics.GetContents;
  if Assigned(FServices.Materials) then
    LContents := FServices.Materials.FindMaterial(string(FMaterialName)).Contents;

  CreateMulti;
  FMulti.SetPartOrigin(0, GetPhysics.GetOrigin);
  FMulti.SetPartAxis(0, GetPhysics.GetAxis);
  FractureTriangles(LTriangles);
  FMulti.SetContents(LContents);
  SetPhysics(FMulti);
  FChanged := True;
end;

procedure TD3BrittleFracture.FractureTriangles(const ATriangles: ID3TriSurface);
var
  LSelf: TD3BrittleFracture;
  LGame: ID3EntityGame;
  LCutter: TD3FractureGeometry;
  LWinding: TGeoTexturedWinding;
  LVerts: TArray<TIdVec3>;
  LIndexes: TArray<Integer>;
  LCoordinates: ID3SurfaceTextureCoordinates;
  LTexture: TArray<TIdVec2>;
  LTriangle, LCorner, LVertex: Integer;
  LPoint: TGeoTexturedPoint;
  LAddShard: TD3ShardProc;
begin
  // locals: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  LGame := Game;
  LVerts := ATriangles.Verts;
  LIndexes := ATriangles.Indexes;
  LTexture := nil;
  if Supports(ATriangles, ID3SurfaceTextureCoordinates, LCoordinates) then
    LTexture := LCoordinates.TextureCoordinates;
  LAddShard :=
    procedure(const AWinding: TGeoTexturedWinding; const ACenter: TIdVec3)
    begin
      LSelf.AddShard(AWinding, ACenter);
    end;

  LWinding := nil;
  LCutter := TD3FractureGeometry.Create(FMaxShardArea,
    function: Single
    begin
      Result := LGame.RandomFloat;
    end);
  try
    LWinding := TGeoTexturedWinding.Create;
    for LTriangle := 0 to ATriangles.NumIndexes div 3 - 1 do
    begin
      LWinding.Clear;
      for LCorner := 2 downto 0 do
      begin
        LVertex := LIndexes[LTriangle * 3 + LCorner];
        LPoint := TGeoTexturedPoint.Make(LVerts[LVertex], 0, 0);
        if LVertex < Length(LTexture) then
        begin
          LPoint.S := LTexture[LVertex].X;
          LPoint.T := LTexture[LVertex].Y;
        end;
        LWinding.AddPoint(LPoint);
      end;
      LCutter.Fracture(LWinding, LAddShard);
    end;
  finally
    LWinding.Free;
    LCutter.Free;
  end;
end;

// the polygon of a shard, a little smaller so that it does not touch the others
function TD3BrittleFracture.CreateShardModel(const AWinding: TGeoTexturedWinding): TD3ClipModel;
var
  LPoints: TArray<TIdVec3>;
  LTraceModel: TTraceModel;
  LIndex: Integer;
begin
  SetLength(LPoints, AWinding.NumPoints);
  for LIndex := 0 to High(LPoints) do
    LPoints[LIndex] := AWinding[LIndex].Xyz;
  LTraceModel := TTraceModel.Create;
  try
    LTraceModel.SetupPolygon(LPoints);
    LTraceModel.Shrink(CM_CLIP_EPSILON);
    Result := TD3ClipModel.Create(Game.GetClip.Manager, LTraceModel);
  finally
    LTraceModel.Free;
  end;
end;

procedure TD3BrittleFracture.AddShard(const AWinding: TGeoTexturedWinding; const ACenter: TIdVec3);
var
  LShard: TD3FractureShard;
  LOrigin: TIdVec3;
  LId: Integer;
begin
  // a sliver whose points were all the same is no polygon (the original makes a trace model out of it)
  if AWinding.NumPoints < 3 then
    Exit;
  LId := FShards.Count;
  // the center is not turned by the axis of the entity, as the original
  LOrigin := GetPhysics.GetOrigin + ACenter;
  LShard := TD3FractureShard.Create(AWinding, LOrigin, GetPhysics.GetAxis);
  FShards.Add(LShard);
  LShard.ClipModel := CreateShardModel(AWinding);
  FMulti.SetPart(LShard.ClipModel, LId, True);
  FMulti.SetPartOrigin(LId, LOrigin);
  FMulti.SetPartAxis(LId, GetPhysics.GetAxis);
end;

function TD3BrittleFracture.IsBroken: Boolean;
begin
  Result := not TakeDamage;
end;

procedure TD3BrittleFracture.Break;
begin
  TakeDamage := False;
  GetPhysics.SetContents(CONTENTS_RENDERMODEL or CONTENTS_TRIGGER);
end;

procedure TD3BrittleFracture.Killed(const AInflictor, AAttacker: TD3Entity; const ADamage: Integer;
  const ADir: TIdVec3; const ALocation: Integer);
begin
  if not FDisableFracture then
  begin
    ActivateTargets(Self);
    Break;
  end;
end;

procedure TD3BrittleFracture.EventActivate;
begin
  FDisableFracture := False;
  if Health <= 0 then
    Break;
end;

// the linear velocity of an entity times its mass
class function TD3BrittleFracture.MomentumOf(const AGame: ID3EntityGame; const AEntity: TD3Entity): TIdVec3;
var
  LVelocity: ID3LinearVelocity;
  LPush: ID3GamePush;
  LBody: ID3PushBody;
begin
  Result.Zero;
  if not Assigned(AEntity) or not Supports(AEntity.GetPhysics, ID3LinearVelocity, LVelocity) then
    Exit;
  if not Supports(AEntity.GetPhysics, ID3PushBody, LBody) and Supports(AGame, ID3GamePush, LPush) then
    LBody := LPush.GetBody(AEntity);
  if Assigned(LBody) then
    Result := LVelocity.GetLinearVelocity * LBody.GetMass;
end;

procedure TD3BrittleFracture.EventTouch(const AOther: TD3Entity);
var
  LId: Integer;
begin
  if not IsBroken then
    Exit;
  if not Assigned(FMulti) then
  begin
    ShatterWhole(GetPhysics.GetOrigin);
    Exit;
  end;
  LId := TouchTrace.C.Id;
  if (LId < 0) or (LId >= FShards.Count) then
    Exit;
  Shatter(FShards[LId].Origin, MomentumOf(Game, AOther));
end;

procedure TD3BrittleFracture.ApplyImpulse(const AId: Integer; const APoint, AImpulse: TIdVec3);
begin
  if not Assigned(FMulti) then
  begin
    if (Health <= 0) and not FDisableFracture then
      ShatterWhole(APoint);
    Exit;
  end;
  if (AId < 0) or (AId >= FShards.Count) then
    Exit;
  if FShards[AId].IsDropped then
    FShards[AId].Body.ApplyImpulse(0, APoint, AImpulse)
  else if (Health <= 0) and not FDisableFracture then
    Shatter(APoint, AImpulse);
end;

procedure TD3BrittleFracture.AddForce(const AId: Integer; const APoint, AForce: TIdVec3);
begin
  if not Assigned(FMulti) then
  begin
    if (Health <= 0) and not FDisableFracture then
      ShatterWhole(APoint);
    Exit;
  end;
  if (AId < 0) or (AId >= FShards.Count) then
    Exit;
  if FShards[AId].IsDropped then
    FShards[AId].Body.AddForce(0, APoint, AForce)
  else if (Health <= 0) and not FDisableFracture then
    Shatter(APoint, AForce);
end;

// the effect of the key fx at the point of the hit, bound to the pane
procedure TD3BrittleFracture.StartFractureFx(const APoint: TIdVec3);
begin
  TD3EntityFxEvents.StartFx(FLocalGame, FFx, APoint, GetPhysics.GetAxis, Self, True);
end;

procedure TD3BrittleFracture.ShatterWhole(const APoint: TIdVec3);
begin
  if FShattered then
    Exit;
  EmitSound(SShatterSound, D3_SND_CHANNEL_ANY);
  if not IsBroken then
    Break;
  StartFractureFx(APoint);
  // every shard dropped: nothing left to touch, the entity goes when the last one would have faded
  FShattered := True;
  GetPhysics.SetContents(0);
  PostEventMS(Game.GetEvents.Remove, D3_SHARD_ALIVE_TIME);
end;

procedure TD3BrittleFracture.Shatter(const APoint, AImpulse: TIdVec3);
var
  LShard: TD3FractureShard;
  LDir: TIdVec3;
  LMagnitude: Single;
begin
  EmitSound(SShatterSound, D3_SND_CHANNEL_ANY);
  if not IsBroken then
    Break;
  StartFractureFx(APoint);

  LDir := AImpulse;
  LMagnitude := LDir.Normalize;
  for LShard in FShards do
    if not LShard.IsDropped and
      ((LShard.Origin - APoint).LengthSqr <= FMaxShatterRadius * FMaxShatterRadius) then
      DropShard(LShard, APoint, LDir, LMagnitude);

  DropFloatingIslands(APoint, AImpulse);
end;

procedure TD3BrittleFracture.DropFloatingIslands(const APoint, AImpulse: TIdVec3);
var
  LShard: TD3FractureShard;
  LDir: TIdVec3;
begin
  LDir := AImpulse;
  LDir.Normalize;
  // an island does not change the others when it drops: they are found together
  for LShard in TD3FractureGeometry.FloatingIslands(FShards) do
    DropShard(LShard, APoint, LDir, 0);
end;

procedure TD3BrittleFracture.DropShard(const AShard: TD3FractureShard; const APoint, ADir: TIdVec3;
  const AImpulse: Single);
var
  LOrigin, LAway: TIdVec3;
  LDistance, LSpin: Single;
  LId: Integer;
begin
  // don't display decals on dropped shards
  AShard.Decals.Clear;
  AShard.Leave;

  // remove the clip model from the static physics object
  LId := AShard.ClipModel.Id;
  FMulti.SetPart(nil, LId, False);
  LOrigin := AShard.Origin;

  // set the dropped time for fading
  AShard.DroppedTime := Game.GetTime;

  LAway := LOrigin - APoint;
  LDistance := LAway.Normalize;
  LSpin := 1;
  // the square root of the library answers for the shards nearer than the smallest radius as well
  if LDistance <= FMaxShatterRadius then
    LSpin := TIdMath.Sqrt(LDistance - FMinShatterRadius) *
      (1.0 / TIdMath.Sqrt(FMaxShatterRadius - FMinShatterRadius));

  CreateBody(AShard);
  AShard.Body.ApplyImpulse(0, LOrigin, ADir * (AImpulse * FLinearVelocityScale));
  AShard.Body.SetAngularVelocity(ADir.Cross(LAway) * (LSpin * FAngularVelocityScale));
  AShard.ClipModel.Id := LId;

  BecomeActive(D3_TH_PHYSICS);
  FChanged := True;
end;

// the rigid body of a shard, with its clip model where it is
procedure TD3BrittleFracture.CreateBody(const AShard: TD3FractureShard);
var
  LBody: TD3PhysicsRigidBody;
  LGravity: Single;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  // the body links the model where the body is: at the origin of the world, until it is told
  LOrigin := AShard.Origin;
  LAxis := AShard.Axis;
  LBody := TD3PhysicsRigidBody.Create(CreatePhysicsHost, Game, Game.GetClip, Self);
  AShard.SetBody(LBody);
  LBody.SetBody(AShard.ClipModel, FDensity);
  LBody.SetMass(FShardMass);
  LBody.SetOrigin(LOrigin);
  LBody.SetAxis(LAxis);
  LBody.SetBouncyness(FBouncyness);
  LBody.SetFriction(0.6, 0.6, FFriction);
  LGravity := D3_DEFAULT_GRAVITY;
  if Assigned(FServices.Gravity) then
    LGravity := FServices.Gravity.GetGravity;
  LBody.SetGravity(TIdVec3.Create(0, 0, -LGravity));
  LBody.SetContents(CONTENTS_RENDERMODEL);
  LBody.SetClipMask(MASK_SOLID or CONTENTS_MOVEABLECLIP);
end;

procedure TD3BrittleFracture.RemoveShard(const AIndex: Integer);
var
  LIndex: Integer;
begin
  // a shard still in the pane is never overdue: the physics of the pane has no model to free here
  FShards.Delete(AIndex);
  FMulti.RemovePart(AIndex);
  for LIndex := AIndex to FShards.Count - 1 do
    FShards[LIndex].ClipModel.Id := LIndex;
  FChanged := True;
end;

procedure TD3BrittleFracture.RemoveOverdueShards(out AFading: Boolean);
var
  LIndex: Integer;
begin
  AFading := False;
  LIndex := 0;
  while LIndex < FShards.Count do
  begin
    if not FShards[LIndex].IsDropped then
    begin
      Inc(LIndex);
      Continue;
    end;
    AFading := True;
    if Game.GetTime - FShards[LIndex].DroppedTime > D3_SHARD_ALIVE_TIME then
      RemoveShard(LIndex)
    else
      Inc(LIndex);
  end;
end;

procedure TD3BrittleFracture.RunShards;
var
  LShard: TD3FractureShard;
  LTime, LStep: Integer;
  LAtRest: Boolean;
begin
  LTime := Game.GetTime;
  LStep := LTime - Game.GetPreviousTime;
  LAtRest := True;
  for LShard in FShards do
  begin
    if not LShard.IsDropped then
      Continue;
    LShard.Body.Evaluate(LStep, LTime);
    if not LShard.Body.IsAtRest then
      LAtRest := False;
  end;
  if LAtRest then
    BecomeInactive(D3_TH_PHYSICS)
  else
    BecomeActive(D3_TH_PHYSICS);
end;

procedure TD3BrittleFracture.Think;
var
  LFading: Boolean;
begin
  if not Assigned(FMulti) then
  begin
    inherited Think;
    Exit;
  end;

  RemoveOverdueShards(LFading);
  // remove the entity when nothing is visible
  if FShards.Count = 0 then
  begin
    PostEventMS(Game.GetEvents.Remove, 0);
    Exit;
  end;

  if ThinkFlags and D3_TH_PHYSICS <> 0 then
    RunShards;

  if LFading then
  begin
    FChanged := True;
    BecomeActive(D3_TH_THINK);
  end
  else
    BecomeInactive(D3_TH_THINK);
  RunPhysics;
end;

procedure TD3BrittleFracture.AddDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3;
  const ADamageDefName: AnsiString);
begin
  if not FDisableFracture then
    ProjectDecal(ACollision.C.Point, ACollision.C.Normal, ADamageDefName);
end;

procedure TD3BrittleFracture.PlayDecalSound(const ADamageDefName: AnsiString);
var
  LDef: ID3EntityDef;
  LSound: AnsiString;
  LLength: Integer;
begin
  // try to get the sound from the damage def
  LDef := nil;
  if ADamageDefName <> '' then
    LDef := World.FindEntityDef(ADamageDefName);
  if not Assigned(LDef) then
  begin
    EmitSound(SBulletHoleSound, D3_SND_CHANNEL_ANY);
    Exit;
  end;
  // a def without the key: the original starts the default sound of the empty name, which draws a number
  LSound := LDef.GetDict.GetString(SShatterSound);
  if LSound = '' then
    LSound := SEmptyDeclName;
  StartSoundShader(LSound, D3_SND_CHANNEL_ANY, 0, LLength);
end;

procedure TD3BrittleFracture.ProjectDecal(const APoint, ADir: TIdVec3; const ADamageDefName: AnsiString);
var
  LDecals: TD3FractureDecals;
begin
  PlayDecalSound(ADamageDefName);
  LDecals := TD3FractureDecals.Create(APoint, ADir, FDecalSize, Game.RandomFloat * TWO_PI);
  try
    LDecals.Project(FShards);
  finally
    LDecals.Free;
  end;
  FChanged := True;
end;

function TD3BrittleFracture.ShardModel: ID3RenderModel;
var
  LTriangles: array[Boolean] of ID3TriSurface;
  LMaterials: array[Boolean] of AnsiString;
  LBuilder: TD3FractureRenderModel;
  LDecals: Boolean;
  LColor: TIdVec4;
begin
  LColor := GetColor;
  if Assigned(FMulti) and (FChanged or not Assigned(FRenderModel) or not LColor.Compare(FDrawnColor, 0)) then
  begin
    FChanged := False;
    FDrawnColor := LColor;
    LMaterials[False] := FMaterialName;
    LMaterials[True] := FDecalMaterialName;
    for LDecals := False to True do
    begin
      LBuilder := TD3FractureRenderModel.Create(Assigned(FServices.MaterialInfo) and
        FServices.MaterialInfo.ShouldCreateBackSides(LMaterials[LDecals]));
      try
        LBuilder.AddShards(FShards, LDecals, LColor, Game.GetTime);
        LTriangles[LDecals] := LBuilder.Triangles;
      finally
        LBuilder.Free;
      end;
    end;
    FRenderModel := TD3FractureRenderModel.Model(LMaterials, LTriangles);
  end;
  Result := FRenderModel;
end;

class procedure TD3BrittleFracture.WriteWinding(const ASave: ID3SaveGame; const AWinding: TGeoTexturedWinding);
var
  LPoints: TArray<TIdVec5>;
  LIndex: Integer;
begin
  SetLength(LPoints, AWinding.NumPoints);
  for LIndex := 0 to High(LPoints) do
    LPoints[LIndex] := TIdVec5.Create(AWinding[LIndex].Xyz.X, AWinding[LIndex].Xyz.Y, AWinding[LIndex].Xyz.Z,
      AWinding[LIndex].S, AWinding[LIndex].T);
  ASave.WriteWinding(LPoints);
end;

class function TD3BrittleFracture.ReadWinding(const ARestore: ID3RestoreGame): TGeoTexturedWinding;
var
  LPoint: TIdVec5;
  LPoints: TArray<TIdVec5>;
begin
  LPoints := ARestore.ReadWinding;
  Result := TGeoTexturedWinding.Create;
  for LPoint in LPoints do
    Result.AddPoint(TGeoTexturedPoint.Make(TIdVec3.Create(LPoint.X, LPoint.Y, LPoint.Z), LPoint.S, LPoint.T));
end;

class procedure TD3BrittleFracture.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LFracture: TD3BrittleFracture;
begin
  LFracture := TD3BrittleFracture(AInstance);
  ASave.WriteBool(LFracture.FDisableFracture);
  ASave.WriteBool(LFracture.FShattered);
  ASave.WriteBool(Assigned(LFracture.FMulti));
  if Assigned(LFracture.FMulti) then
    LFracture.SaveShards(ASave);
end;

procedure TD3BrittleFracture.SaveShards(const ASave: ID3SaveGame);
var
  LShard, LNeighbour: TD3FractureShard;
  LDecal: TGeoTexturedWinding;
  LHasNeighbour: Boolean;
begin
  ASave.WriteMaterial(FMaterialName);
  FMulti.SaveTo(ASave);
  ASave.WriteInt(GetPhysics.GetContents);
  ASave.WriteInt(FShards.Count);
  for LShard in FShards do
  begin
    WriteWinding(ASave, LShard.Winding);
    ASave.WriteInt(LShard.Decals.Count);
    for LDecal in LShard.Decals do
      WriteWinding(ASave, LDecal);
    ASave.WriteInt(LShard.Neighbours.Count);
    for LNeighbour in LShard.Neighbours do
      ASave.WriteInt(FShards.IndexOf(LNeighbour));
    ASave.WriteInt(Length(LShard.EdgeHasNeighbour));
    for LHasNeighbour in LShard.EdgeHasNeighbour do
      ASave.WriteBool(LHasNeighbour);
    ASave.WriteInt(LShard.DroppedTime);
    ASave.WriteInt(LShard.IslandNum);
    ASave.WriteBool(LShard.AtEdge);
    if LShard.IsDropped then
      LShard.Body.SaveTo(ASave);
  end;
end;

class procedure TD3BrittleFracture.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LFracture: TD3BrittleFracture;
begin
  LFracture := TD3BrittleFracture(AInstance);
  LFracture.FDisableFracture := ARestore.ReadBool;
  LFracture.FShattered := ARestore.ReadBool;
  if ARestore.ReadBool then
  begin
    LFracture.RestoreShards(ARestore);
    Exit;
  end;
  if Assigned(LFracture.FMulti) then
    ARestore.Error(SSaveNotCut);
  if LFracture.FShattered then
    LFracture.GetPhysics.SetContents(0)
  else if LFracture.IsBroken then
    LFracture.GetPhysics.SetContents(CONTENTS_RENDERMODEL or CONTENTS_TRIGGER);
end;

procedure TD3BrittleFracture.RestoreShards(const ARestore: ID3RestoreGame);
var
  LShard: TD3FractureShard;
  LWinding: TGeoTexturedWinding;
  LNeighbours: TArray<TArray<Integer>>;
  LEdges: TArray<Boolean>;
  LContents, LIndex, LItem: Integer;
begin
  FMaterialName := ARestore.ReadMaterial;
  // the bodies of the shards of the spawn first: the physics of the pane frees the models it has
  FShards.Clear;
  if not Assigned(FMulti) then
  begin
    CreateMulti;
    SetPhysics(FMulti);
  end;
  FMulti.RestoreFrom(ARestore);
  LContents := ARestore.ReadInt;
  SetLength(LNeighbours, ARestore.ReadInt);
  for LIndex := 0 to High(LNeighbours) do
  begin
    LWinding := ReadWinding(ARestore);
    try
      LShard := TD3FractureShard.Create(LWinding, FMulti.GetOrigin, FMulti.GetAxis);
    finally
      LWinding.Free;
    end;
    FShards.Add(LShard);
    for LItem := 0 to ARestore.ReadInt - 1 do
      LShard.Decals.Add(ReadWinding(ARestore));
    SetLength(LNeighbours[LIndex], ARestore.ReadInt);
    for LItem := 0 to High(LNeighbours[LIndex]) do
      LNeighbours[LIndex][LItem] := ARestore.ReadInt;
    LEdges := nil;
    SetLength(LEdges, ARestore.ReadInt);
    for LItem := 0 to High(LEdges) do
      LEdges[LItem] := ARestore.ReadBool;
    LShard.SetEdges(LEdges);
    LShard.DroppedTime := ARestore.ReadInt;
    LShard.IslandNum := ARestore.ReadInt;
    LShard.AtEdge := ARestore.ReadBool;
    LShard.ClipModel := CreateShardModel(LShard.Winding);
    if LShard.IsDropped then
    begin
      CreateBody(LShard);
      LShard.ClipModel.Id := LIndex;
      LShard.Body.RestoreFrom(ARestore);
    end
    else
      FMulti.RestorePart(LIndex, LShard.ClipModel);
  end;
  FMulti.SetContents(LContents);
  RestoreNeighbours(LNeighbours);
  FChanged := True;
end;

procedure TD3BrittleFracture.RestoreNeighbours(const ANeighbours: TArray<TArray<Integer>>);
var
  LIndex, LNeighbour: Integer;
begin
  // the lists of the save have both sides
  for LIndex := 0 to High(ANeighbours) do
    for LNeighbour in ANeighbours[LIndex] do
      FShards[LIndex].Neighbours.Add(FShards[LNeighbour]);
end;

end.
