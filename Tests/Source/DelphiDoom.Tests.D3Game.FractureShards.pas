{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a pane that goes in pieces   }
{                                                                              }
{  This program is free software; you can redistribute it and/or               }
{  modify it under the terms of the GNU General Public License                 }
{  as published by the Free Software Foundation; either version 2              }
{  of the License, or (at your option) any later version.                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FractureShards;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Game.EntityFx, DelphiDoom.D3Game.FxRenderModels.Intf, DelphiDoom.D3Game.BrittleFracture, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>
  ///   idBrittleFracture with the triangles of its model: a pane of 40 by 40 in the middle of the room (attesi da
  ///   BrittleFracture.cpp, nessun oracolo del C++)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameFractureShards = class
  strict private
    FRig: TD3MapRig;
    function CreateRig(const AKeys: AnsiString): TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Pane: TD3BrittleFracture;
    procedure HitMiddle(const AImpulse: TIdVec3);
    function DroppedCount: Integer;
    function CountFx(out AFx: TD3EntityFx): Integer;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
    class procedure SaveTo(const ARig: TD3MapRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3MapRig; const AStream: TStream); static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>A clip model for every shard, with its index for id, the contents of the material, in the world</summary>
    [Test]
    procedure DovrebbeNascereTagliataInSchegge;
    /// <summary>An impulse on a pane that is alive, or whose fracture is disabled, does nothing</summary>
    [Test]
    procedure IntegraNonDovrebbePerdereSchegge;
    /// <summary>The shards within maxShatterRadius drop with a body of their own, the others stay in the pane</summary>
    [Test]
    procedure ColpitaMortaDovrebbePerdereLeScheggeVicine;
    /// <summary>The shard of the hit flies away along the impulse: impulse / mass * linearVelocityScale</summary>
    [Test]
    procedure LaScheggiaDovrebbePartireConLImpulso;
    /// <summary>The dropped shards fall on the floor, those in the pane do not move</summary>
    [Test]
    procedure LeScheggeDovrebberoCadere;
    /// <summary>After 5 seconds the dropped ones are gone and the ids of the others follow</summary>
    [Test]
    procedure LeScheggeCaduteDovrebberoSparire;
    /// <summary>With every shard dropped the entity goes with the last one</summary>
    [Test]
    procedure SenzaPiuScheggeDovrebbeSparireLEntita;
    /// <summary>The touch of an entity at a shard of a broken pane</summary>
    [Test]
    procedure ToccataRottaDovrebbePerdereLeScheggeVicineAlTocco;
    /// <summary>A hit that damages leaves a decal, which is a second surface; the drop takes it away</summary>
    [Test]
    procedure IlDannoDovrebbeLasciareUnaDecalcomania;
    /// <summary>The model is the same until the shards or the color change</summary>
    [Test]
    procedure IlModelloDovrebbeRifarsiSoloSeCambia;
    /// <summary>The save holds the shards as they were cut, those that fall with their bodies</summary>
    [Test]
    procedure IlSalvataggioDovrebbeConservareLeSchegge;
    /// <summary>The effect of the key fx starts where the pane was hit, bound to it; at every shatter</summary>
    [Test]
    procedure ColpitaDovrebbeFarPartireLEffetto;
    /// <summary>A force on a shard of a dead pane shatters it; on a dropped one it pushes the shard</summary>
    [Test]
    procedure LaForzaDovrebbeRomperlaEPoiSpingereLeScheggeCadute;
    /// <summary>A force on a pane that is alive, or with an id that is not of a shard, does nothing</summary>
    [Test]
    procedure LaForzaSuUnaLastraIntegraNonDovrebbeFareNulla;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.TriSurface.Intf, DelphiDoom.D3Render.TriSurface, DelphiDoom.D3Render.SurfaceModel,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Fracture.Shard, DelphiDoom.D3Game.SaveClassTable, DelphiDoom.D3Game.WorldSaveClasses,
  DelphiDoom.D3Game.GameSaveGame;

type
  /// <summary>The model of the pane for every name; no definition is made</summary>
  TFakePaneModels = class(TInterfacedObject, ID3FxRenderModels)
  public
    function FindModel(const AName: AnsiString): ID3RenderModel;
    function AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
    procedure UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
    procedure FreeEntityDef(const AHandle: Integer);
  end;

const
  SMapName = 'maps/shards';
  PANE_HEIGHT = 100;
  // 5000 ms of frames of 16 ms and a margin
  ALIVE_FRAMES = 320;
  TOLERANCE: Single = 0.01;

{ TFakePaneModels }

function TFakePaneModels.FindModel(const AName: AnsiString): ID3RenderModel;
var
  LVerts: TArray<TIdVec3>;
  LIndexes: TArray<Integer>;
  LTriangles: ID3TriSurface;
  LSurface: TD3ModelSurface;
begin
  LVerts := [TIdVec3.Create(0, -20, -20), TIdVec3.Create(0, -20, 20), TIdVec3.Create(0, 20, -20),
    TIdVec3.Create(0, 20, 20)];
  LIndexes := [0, 2, 1, 2, 3, 1];
  LTriangles := TD3TriSurface.Create(LVerts, LIndexes, LIndexes, nil, False);
  LSurface.MaterialName := 'textures/glass';
  LSurface.Bounds := LTriangles.Bounds;
  LSurface.NumIndexes := Length(LIndexes);
  LSurface.HasSilEdges := False;
  Result := TD3SurfaceModel.Create(AName, [LSurface], [LTriangles]);
end;

function TFakePaneModels.AddEntityDef(const AParms: TD3RenderEntityParms): Integer;
begin
  Result := 0;
end;

procedure TFakePaneModels.UpdateEntityDef(const AHandle: Integer; const AParms: TD3RenderEntityParms);
begin
end;

procedure TFakePaneModels.FreeEntityDef(const AHandle: Integer);
begin
end;

{ TTestD3GameFractureShards }

procedure TTestD3GameFractureShards.Setup;
begin
  FRig := nil;
end;

procedure TTestD3GameFractureShards.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameFractureShards.CreateRig(const AKeys: AnsiString): TD3MapRig;
begin
  Result := TD3MapRig.Create(nil, False, nil, TFakePaneModels.Create);
  Result.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  Result.Scripts.Files.SetFile(SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_fracture"'#10'"name" "pane"'#10'"origin" "0 0 ' + AnsiString(IntToStr(PANE_HEIGHT)) +
    '"'#10'"size" "4 32 32"'#10 + AKeys + '}'#10);
  Result.Runner.LoadMap(SMapName);
  Result.Frames(1);
end;

procedure TTestD3GameFractureShards.Load(const AKeys: AnsiString);
begin
  FRig := CreateRig(AKeys);
end;

function TTestD3GameFractureShards.Pane: TD3BrittleFracture;
begin
  Result := FRig.Game.FindEntity('pane') as TD3BrittleFracture;
end;

procedure TTestD3GameFractureShards.HitMiddle(const AImpulse: TIdVec3);
begin
  Pane.ApplyImpulse(0, TIdVec3.Create(0, 0, PANE_HEIGHT), AImpulse);
end;

function TTestD3GameFractureShards.DroppedCount: Integer;
var
  LShard: TD3FractureShard;
begin
  Result := 0;
  for LShard in Pane.Shards do
    if LShard.IsDropped then
      Inc(Result);
end;

function TTestD3GameFractureShards.CountFx(out AFx: TD3EntityFx): Integer;
var
  LIndex: Integer;
begin
  Result := 0;
  AFx := nil;
  for LIndex := 0 to FRig.Game.NumEntities - 1 do
    if FRig.Game.GetEntityByNumber(LIndex) is TD3EntityFx then
    begin
      AFx := TD3EntityFx(FRig.Game.GetEntityByNumber(LIndex));
      Inc(Result);
    end;
end;

procedure TTestD3GameFractureShards.ColpitaDovrebbeFarPartireLEffetto;
var
  LFx: TD3EntityFx;
  LPoint: TIdVec3;
begin
  Load('"health" "0"'#10'"maxShatterRadius" "12"'#10'"minShatterRadius" "2"'#10'"fx" "rig_shot_fx"'#10);
  Assert.AreEqual(0, CountFx(LFx), 'not before the hit');
  LPoint := TIdVec3.Create(0, 5, PANE_HEIGHT);
  Pane.ApplyImpulse(0, LPoint, TIdVec3.Create(1000, 0, 0));
  Assert.AreEqual(1, CountFx(LFx), 'one effect');
  Assert.IsTrue(LFx.GetPhysics.GetOrigin.Compare(LPoint, TOLERANCE), 'at the point of the hit');
  Assert.AreEqual<TObject>(Pane, LFx.GetBindMaster, 'bound to the pane');
  Pane.TouchedBy(nil, Default(TCollisionTrace));
  Assert.AreEqual(2, CountFx(LFx), 'another shatter, another effect');
end;

procedure TTestD3GameFractureShards.LaForzaDovrebbeRomperlaEPoiSpingereLeScheggeCadute;
var
  LIndex, LDropped: Integer;
  LBefore: TIdVec3;
begin
  Load('"health" "0"'#10'"maxShatterRadius" "12"'#10'"minShatterRadius" "2"'#10'"shardMass" "20"'#10);
  Pane.AddForce(0, TIdVec3.Create(0, 0, PANE_HEIGHT), TIdVec3.Create(1000, 0, 0));
  Assert.IsTrue(DroppedCount > 0, 'shattered');
  Assert.IsTrue(DroppedCount < Pane.Shards.Count, 'not all');
  LDropped := -1;
  for LIndex := 0 to Pane.Shards.Count - 1 do
    if Pane.Shards[LIndex].IsDropped then
      LDropped := LIndex;
  LBefore := Pane.Shards[LDropped].Body.GetLinearVelocity;
  Pane.AddForce(LDropped, Pane.Shards[LDropped].Origin, TIdVec3.Create(0, 20000, 0));
  Assert.AreEqual(LBefore.Y, Pane.Shards[LDropped].Body.GetLinearVelocity.Y, TOLERANCE, 'not before the step');
  FRig.Frames(1);
  // 20000 / 20 for 16 ms
  Assert.AreEqual(Single(16), Pane.Shards[LDropped].Body.GetLinearVelocity.Y - LBefore.Y, Single(0.5), 'pushed');
end;

procedure TTestD3GameFractureShards.LaForzaSuUnaLastraIntegraNonDovrebbeFareNulla;
begin
  Load('"health" "5"'#10);
  Pane.AddForce(0, TIdVec3.Create(0, 0, PANE_HEIGHT), TIdVec3.Create(1000, 0, 0));
  Assert.IsFalse(Pane.IsBroken, 'alive');
  Pane.Damage('damage_generic', 1.0);
  Pane.AddForce(-1, TIdVec3.Create(0, 0, PANE_HEIGHT), TIdVec3.Create(1000, 0, 0));
  Pane.AddForce(Pane.Shards.Count, TIdVec3.Create(0, 0, PANE_HEIGHT), TIdVec3.Create(1000, 0, 0));
  Assert.AreEqual(0, DroppedCount, 'no shard has that id');
end;

procedure TTestD3GameFractureShards.DovrebbeNascereTagliataInSchegge;
var
  LIndex: Integer;
  LShard: TD3FractureShard;
  LArea: Single;
begin
  Load('');
  Assert.IsTrue(Pane.Shards.Count > 8, 'more than area / maxShardArea');
  Assert.AreEqual(Integer(Pane.Shards.Count), Pane.GetPhysics.GetNumClipModels, 'a clip model each');
  Assert.AreEqual(CONTENTS_SOLID or CONTENTS_OPAQUE, Pane.GetPhysics.GetContents, 'the contents of the material');
  Assert.IsTrue(Pane.GetPhysics.GetOrigin.Compare(Pane.Shards[0].Origin), 'the entity is at its first shard');
  LArea := 0;
  for LIndex := 0 to Pane.Shards.Count - 1 do
  begin
    LShard := Pane.Shards[LIndex];
    LArea := LArea + LShard.Winding.GetArea;
    Assert.AreEqual(LIndex, LShard.ClipModel.Id);
    Assert.IsTrue(LShard.ClipModel.IsLinked, 'in the clip');
    Assert.AreSame(Pane, LShard.ClipModel.Entity);
    Assert.IsTrue(Abs(LShard.Origin.Z - PANE_HEIGHT) < 20, 'where the pane is');
    Assert.IsTrue(LShard.Neighbours.Count > 0, 'no shard is alone');
  end;
  Assert.AreEqual(Single(1600), LArea, Single(1), 'the whole pane');
end;

procedure TTestD3GameFractureShards.IntegraNonDovrebbePerdereSchegge;
begin
  Load('"disableFracture" "1"'#10'"health" "5"'#10);
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  Assert.AreEqual(0, DroppedCount, 'alive');
  Pane.Damage('damage_generic', 1.0);
  Assert.IsTrue(Pane.Health <= 0, 'dead');
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  Assert.AreEqual(0, DroppedCount, 'the fracture is disabled');
end;

procedure TTestD3GameFractureShards.ColpitaMortaDovrebbePerdereLeScheggeVicine;
var
  LShard: TD3FractureShard;
  LMiddle: TIdVec3;
begin
  Load('"health" "0"'#10'"maxShatterRadius" "12"'#10'"minShatterRadius" "2"'#10);
  LMiddle := TIdVec3.Create(0, 0, PANE_HEIGHT);
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  Assert.IsTrue(Pane.IsBroken, 'the shatter breaks it');
  Assert.IsTrue(DroppedCount > 0, 'some dropped');
  Assert.IsTrue(DroppedCount < Pane.Shards.Count, 'not all');
  for LShard in Pane.Shards do
    if LShard.IsDropped then
    begin
      Assert.IsNotNull(LShard.Body, 'a body of its own');
      Assert.AreEqual(CONTENTS_RENDERMODEL, LShard.ClipModel.Contents);
      Assert.AreEqual(NativeInt(0), LShard.Neighbours.Count);
    end
    else
    begin
      Assert.IsTrue((LShard.Origin - LMiddle).Length > 12, 'out of the radius');
      Assert.AreEqual(CONTENTS_RENDERMODEL or CONTENTS_TRIGGER, LShard.ClipModel.Contents, 'a trigger now');
    end;
end;

procedure TTestD3GameFractureShards.LaScheggiaDovrebbePartireConLImpulso;
var
  LShard: TD3FractureShard;
begin
  Load('"health" "0"'#10'"shardMass" "20"'#10);
  HitMiddle(TIdVec3.Create(4000, 0, 0));
  for LShard in Pane.Shards do
    if LShard.IsDropped then
    begin
      // 4000 * 0.1 / 20
      Assert.AreEqual(Single(20), LShard.Body.GetLinearVelocity.X, Single(0.1), 'along the impulse');
      Assert.AreEqual(Single(0), LShard.Body.GetLinearVelocity.Z, Single(0.1), 'no gravity yet');
      Assert.AreEqual(Single(0), LShard.Body.GetAngularVelocity.X, Single(0.1), 'it turns across the impulse');
    end;
end;

procedure TTestD3GameFractureShards.LeScheggeDovrebberoCadere;
var
  LShard: TD3FractureShard;
  LWhole: TIdVec3;
  LKept: TD3FractureShard;
begin
  Load('"health" "0"'#10'"maxShatterRadius" "12"'#10'"minShatterRadius" "2"'#10);
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  LKept := nil;
  for LShard in Pane.Shards do
    if not LShard.IsDropped then
      LKept := LShard;
  Assert.IsNotNull(LKept);
  LWhole := LKept.Origin;
  FRig.Frames(100);
  for LShard in Pane.Shards do
    if LShard.IsDropped then
    begin
      Assert.IsTrue(LShard.Origin.Z < 30, 'near the floor');
      Assert.IsTrue(LShard.Origin.Z > -1, 'not through the floor');
    end;
  Assert.IsTrue(LKept.Origin.Compare(LWhole), 'the pane does not move');
end;

procedure TTestD3GameFractureShards.LeScheggeCaduteDovrebberoSparire;
var
  LKept, LIndex: Integer;
begin
  Load('"health" "0"'#10'"maxShatterRadius" "12"'#10'"minShatterRadius" "2"'#10);
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  LKept := Pane.Shards.Count - DroppedCount;
  FRig.Frames(ALIVE_FRAMES);
  Assert.AreEqual(LKept, Integer(Pane.Shards.Count), 'the dropped ones are gone');
  for LIndex := 0 to LKept - 1 do
  begin
    Assert.IsFalse(Pane.Shards[LIndex].IsDropped);
    Assert.AreEqual(LIndex, Pane.Shards[LIndex].ClipModel.Id, 'the ids follow');
  end;
  Assert.AreEqual(LKept, Pane.GetPhysics.GetNumClipModels);
  Assert.AreEqual(0, Pane.ThinkFlags and (D3_TH_THINK or D3_TH_PHYSICS), 'it does not think any more');
end;

procedure TTestD3GameFractureShards.SenzaPiuScheggeDovrebbeSparireLEntita;
begin
  Load('"health" "0"'#10);
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  Assert.AreEqual(Integer(Pane.Shards.Count), DroppedCount, 'the radius of 40 takes them all');
  FRig.Frames(ALIVE_FRAMES);
  Assert.IsNull(FRig.Game.FindEntity('pane'));
end;

procedure TTestD3GameFractureShards.ToccataRottaDovrebbePerdereLeScheggeVicineAlTocco;
var
  LTrace: TCollisionTrace;
begin
  Load('"health" "5"'#10'"maxShatterRadius" "1"'#10'"minShatterRadius" "0"'#10);
  LTrace := Default(TCollisionTrace);
  LTrace.C.Id := 2;
  Pane.TouchedBy(nil, LTrace);
  Assert.AreEqual(0, DroppedCount, 'whole: nothing');
  Pane.Damage('damage_generic', 1.0);
  Assert.IsTrue(Pane.IsBroken);
  Assert.AreEqual(0, DroppedCount, 'broken, still in its place');
  Pane.TouchedBy(nil, LTrace);
  Assert.IsTrue(Pane.Shards[2].IsDropped, 'the one that was touched');
  Assert.IsTrue(DroppedCount < Pane.Shards.Count, 'not all');
end;

procedure TTestD3GameFractureShards.IlDannoDovrebbeLasciareUnaDecalcomania;
var
  LCollision: TCollisionTrace;
  LShard: TD3FractureShard;
  LDecals: Integer;
begin
  Load('"health" "0"'#10'"mtr_decal" "textures/a"'#10'"decalSize" "10"'#10);
  Assert.AreEqual(1, (Pane.ShardModel as ID3RenderModelSurfaces).NumSurfaces, 'the glass');
  LCollision := Default(TCollisionTrace);
  LCollision.C.Point := TIdVec3.Create(0, 0, PANE_HEIGHT);
  LCollision.C.Normal := TIdVec3.Create(-1, 0, 0);
  Pane.AddDamageEffect(LCollision, TIdVec3.Create(0, 0, 0), '');
  LDecals := 0;
  for LShard in Pane.Shards do
    Inc(LDecals, LShard.Decals.Count);
  Assert.IsTrue(LDecals > 0, 'a decal');
  Assert.IsTrue(LDecals < Pane.Shards.Count, 'not everywhere');
  Assert.AreEqual(2, (Pane.ShardModel as ID3RenderModelSurfaces).NumSurfaces, 'the glass and the decal');
  Assert.AreEqual('textures/a', string((Pane.ShardModel as ID3RenderModelSurfaces).Surface(1).MaterialName));
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  Assert.AreEqual(1, (Pane.ShardModel as ID3RenderModelSurfaces).NumSurfaces, 'no decal on the dropped ones');
end;

procedure TTestD3GameFractureShards.IlModelloDovrebbeRifarsiSoloSeCambia;
var
  LModel: ID3RenderModel;
begin
  Load('');
  LModel := Pane.ShardModel;
  FRig.Frames(2);
  Assert.IsTrue(LModel = Pane.ShardModel, 'nothing changed');
  Pane.SetColor(TIdVec4.Create(1, 0, 0, 1));
  Assert.IsFalse(LModel = Pane.ShardModel, 'another color');
  LModel := Pane.ShardModel;
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  Assert.IsTrue(LModel = Pane.ShardModel, 'alive: the hit does nothing');
end;

class function TTestD3GameFractureShards.CreateClasses(const ARig: TD3MapRig): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  // the point where the player starts in the rig: an idEntity with nothing of its own
  LTable.RegisterClass('idPlainStart', nil, nil);
end;

class procedure TTestD3GameFractureShards.SaveTo(const ARig: TD3MapRig; const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
begin
  LSaver := TD3GameSaveGame.Create(ARig.Game, CreateClasses(ARig), ARig.Scripts.Machine);
  try
    LSaver.Save(AStream);
  finally
    LSaver.Free;
  end;
end;

class procedure TTestD3GameFractureShards.RestoreFrom(const ARig: TD3MapRig; const AStream: TStream);
var
  LSaver: TD3GameSaveGame;
  LCatalog: ICollisionMaterialCatalog;
begin
  LCatalog := ARig.Catalog;
  LSaver := TD3GameSaveGame.Create(ARig.Game, CreateClasses(ARig), ARig.Scripts.Machine,
    function(const AName: AnsiString): TCollisionMaterial
    begin
      Result := LCatalog.FindMaterial(string(AName));
    end);
  try
    AStream.Position := 0;
    LSaver.Restore(AStream);
  finally
    LSaver.Free;
  end;
end;

procedure TTestD3GameFractureShards.IlSalvataggioDovrebbeConservareLeSchegge;
const
  SKeys = '"health" "0"'#10'"maxShatterRadius" "12"'#10'"minShatterRadius" "2"'#10;
var
  LStream: TMemoryStream;
  LRestored: TD3MapRig;
  LPane: TD3BrittleFracture;
  LIndex, LStep: Integer;
begin
  Load(SKeys);
  HitMiddle(TIdVec3.Create(1000, 0, 0));
  FRig.Frames(20);
  LRestored := nil;
  LStream := TMemoryStream.Create;
  try
    SaveTo(FRig, LStream);
    // its own cut is another one: the numbers of the game are not at the same place
    LRestored := CreateRig(SKeys + '"model" "another"'#10);
    RestoreFrom(LRestored, LStream);
    LPane := LRestored.Game.FindEntity('pane') as TD3BrittleFracture;
    for LStep := 0 to 1 do
    begin
      Assert.AreEqual(Pane.Shards.Count, LPane.Shards.Count, 'the shards');
      for LIndex := 0 to Pane.Shards.Count - 1 do
      begin
        Assert.AreEqual(Pane.Shards[LIndex].DroppedTime, LPane.Shards[LIndex].DroppedTime, 'dropped');
        Assert.AreEqual(Pane.Shards[LIndex].AtEdge, LPane.Shards[LIndex].AtEdge, 'at the edge');
        Assert.AreEqual(Pane.Shards[LIndex].Neighbours.Count, LPane.Shards[LIndex].Neighbours.Count, 'neighbours');
        Assert.IsTrue(Pane.Shards[LIndex].Origin.Compare(LPane.Shards[LIndex].Origin, TOLERANCE), 'the position');
        Assert.AreEqual(LIndex, LPane.Shards[LIndex].ClipModel.Id, 'the id');
        Assert.AreEqual(Pane.Shards[LIndex].ClipModel.Contents, LPane.Shards[LIndex].ClipModel.Contents, 'contents');
      end;
      // the fall goes on in the same way
      FRig.Frames(20);
      LRestored.Frames(20);
    end;
    FRig.Frames(ALIVE_FRAMES);
    LRestored.Frames(ALIVE_FRAMES);
    Assert.AreEqual(Pane.Shards.Count, LPane.Shards.Count, 'the dropped ones went in both');
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

end.
