{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idMoveable on a game that    }
{  loads synthetic maps                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Moveable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Moveable, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMoveable = class
  strict private
    FRig: TD3MapRig;
    class function MoveableText(const AOrigin, AKeys: AnsiString): AnsiString; static;
    function BoxModelFile(const AName: AnsiString): AnsiString;
    procedure Load(const AEntities: AnsiString);
    function Moveable: TD3Moveable;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A box above the floor ends on it, at rest (half side plus the clip epsilon)</summary>
    [Test]
    procedure DovrebbeCadereSulPavimentoEFermarsi;
    /// <summary><c>nodrop</c></summary>
    [Test]
    procedure DovrebbeRestareDovEConNodrop;
    /// <summary>The mass comes from the density unless the map gives it</summary>
    [Test]
    procedure DovrebbeCalcolareLaMassaDallaDensita;
    /// <summary>The key <c>mass</c></summary>
    [Test]
    procedure DovrebbeUsareLaChiaveMass;
    /// <summary>With no .cm the collision model comes from the render model</summary>
    [Test]
    procedure DovrebbeAvereUnCorpoDalModelloAseSenzaCm;
    /// <summary>A model with no .cm: no body, the map loads</summary>
    [Test]
    procedure NonDovrebbeAvereUnCorpoSenzaModelloDiCollisione;
    /// <summary><c>activate</c> with <c>init_velocity</c> throws the box, which comes back to rest</summary>
    [Test]
    procedure DovrebbePartireConLaVelocitaInizialeERitornareFermo;
    /// <summary><c>nonsolid</c></summary>
    [Test]
    procedure NonDovrebbeEssereSolidoConNonsolid;
    /// <summary><c>Hide</c> and <c>Show</c></summary>
    [Test]
    procedure DovrebbeTogliereERimettereIContenutiConHideEShow;
    /// <summary><c>becomeNonSolid</c></summary>
    [Test]
    procedure DovrebbeDiventareNonSolidoConLEventoBecomeNonSolid;
    /// <summary><c>setLinearVelocity</c> throws the box up</summary>
    [Test]
    procedure DovrebbeSalireConLEventoSetLinearVelocity;
    /// <summary><c>setOwner</c> gives the owner of the clip model</summary>
    [Test]
    procedure DovrebbeAvereUnProprietarioConLEventoSetOwner;
    /// <summary>A moveable that explodes and has no broken model goes away a second after its death</summary>
    [Test]
    procedure DovrebbeSparireDopoLaMorteSeEsplode;
    /// <summary>A moveable that does not explode stays</summary>
    [Test]
    procedure DovrebbeRestareDopoLaMorteSeNonEsplode;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity,
  DelphiDoom.Collision.Types, DelphiDoom.Collision.Model, DelphiDoom.Collision.Builder,
  DelphiDoom.Collision.Factory, DelphiDoom.Collision.CmFile.Writer, DelphiDoom.MapFile.Intf, DelphiDoom.MapFile.Map,
  DelphiDoom.MapFile.Factory, DelphiDoom.Tests.D3Game.AseCube, DelphiDoom.D3Game.Physics.Intf;

const
  SMapName = 'mv';
  SNoScript = 'void main() {}'#10;
  SModel: AnsiString = 'models/box.lwo';
  SModelFile: AnsiString = 'models/box.cm';
  HIGH_ORIGIN = '0 200 40';
  FRAMES_TO_DROP = 10;
  FRAMES_TO_SETTLE = 600;
  // half side of the box (8) plus CM_CLIP_EPSILON
  REST_HEIGHT = 8.25;

class function TTestD3GameMoveable.MoveableText(const AOrigin, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "moveable_box"'#10'"name" "m1"'#10'"model" "' + SModel + '"'#10'"origin" "' + AOrigin
    + '"'#10'"density" "0.5"'#10 + AKeys + '}'#10;
end;

// a .cm with the box of side 16 around the origin, written by the collision library
function TTestD3GameMoveable.BoxModelFile(const AName: AnsiString): AnsiString;
const
  SPlanes: array[0..5] of AnsiString = ('1 0 0 -8', '-1 0 0 -8', '0 1 0 -8', '0 -1 0 -8', '0 0 1 -8', '0 0 -1 -8');
var
  LReader: IMapFileReader;
  LMap: TMapFile;
  LBuilder: TCollisionModelBuilder;
  LModel: TCollisionModel;
  LText: AnsiString;
  LIndex: Integer;
begin
  LText := 'Version 2'#10'{'#10'"classname" "func_static"'#10'"name" "' + AName + '"'#10'{'#10'brushDef3'#10'{'#10;
  for LIndex := Low(SPlanes) to High(SPlanes) do
    LText := LText + '( ' + SPlanes[LIndex] + ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  LText := LText + '}'#10'}'#10'}'#10;

  LReader := TMapFileFactory.CreateReader(FRig.Scripts.Files, FRig.Scripts.Log);
  LMap := LReader.ParseText(LText, 'box');
  try
    LBuilder := TCollisionFactory.CreateBuilder(nil);
    try
      LModel := LBuilder.BuildFromEntity(LMap.GetEntity(0), FRig.Catalog, 0);
      try
        Result := AnsiString(TCollisionFileWriter.ToText([LModel], 0));
      finally
        LModel.Free;
      end;
    finally
      LBuilder.Free;
    end;
  finally
    LMap.Free;
  end;
end;

procedure TTestD3GameMoveable.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameMoveable.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameMoveable.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile(SModelFile, BoxModelFile(SModel));
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GameMoveable.Moveable: TD3Moveable;
begin
  Assert.IsTrue(FRig.Game.FindEntity('m1') is TD3Moveable, 'm1');
  Result := TD3Moveable(FRig.Game.FindEntity('m1'));
end;

procedure TTestD3GameMoveable.DovrebbeCadereSulPavimentoEFermarsi;
begin
  Load(MoveableText(HIGH_ORIGIN, ''));
  FRig.Frames(FRAMES_TO_DROP);
  Assert.IsNotNull(Moveable.Body);
  Assert.IsTrue(Moveable.IsAtRest);
  Assert.AreEqual(REST_HEIGHT, Double(Moveable.GetPhysics.GetOrigin.Z), 0.3);
end;

procedure TTestD3GameMoveable.DovrebbeRestareDovEConNodrop;
begin
  Load(MoveableText(HIGH_ORIGIN, '"nodrop" "1"'#10));
  FRig.Frames(FRAMES_TO_DROP);
  Assert.IsTrue(Moveable.IsAtRest);
  Assert.AreEqual(40.0, Double(Moveable.GetPhysics.GetOrigin.Z), 0.01);
end;

procedure TTestD3GameMoveable.DovrebbeCalcolareLaMassaDallaDensita;
begin
  Load(MoveableText(HIGH_ORIGIN, ''));
  Assert.AreEqual(2048.0, Double(Moveable.Body.GetMass), 1.0);
end;

procedure TTestD3GameMoveable.DovrebbeUsareLaChiaveMass;
begin
  Load(MoveableText(HIGH_ORIGIN, '"mass" "10"'#10));
  Assert.AreEqual(10.0, Double(Moveable.Body.GetMass), 0.01);
end;

procedure TTestD3GameMoveable.DovrebbeAvereUnCorpoDalModelloAseSenzaCm;
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('models/cube.ase', TD3AseCube.Text);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "moveable_box"'#10'"name" "m1"'#10'"model" "models/cube.ase"'#10'"origin" "' + HIGH_ORIGIN +
    '"'#10'"density" "0.5"'#10'}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(FRAMES_TO_DROP);
  Assert.IsNotNull(Moveable.Body, FRig.Scripts.Warnings);
  Assert.AreEqual(2048.0, Double(Moveable.Body.GetMass), 1.0);
  Assert.AreEqual(REST_HEIGHT, Double(Moveable.GetPhysics.GetOrigin.Z), 0.3);
end;

procedure TTestD3GameMoveable.NonDovrebbeAvereUnCorpoSenzaModelloDiCollisione;
begin
  Load('{'#10'"classname" "moveable_box"'#10'"name" "m1"'#10'"model" "models/none.lwo"'#10'"origin" "' + HIGH_ORIGIN
    + '"'#10'}'#10);
  Assert.IsNull(Moveable.Body);
  Assert.AreEqual(40.0, Double(Moveable.GetPhysics.GetOrigin.Z), 0.01);
end;

procedure TTestD3GameMoveable.DovrebbePartireConLaVelocitaInizialeERitornareFermo;
var
  LStart: Single;
begin
  Load(MoveableText(HIGH_ORIGIN, '"init_velocity" "0 0 200"'#10));
  FRig.Frames(FRAMES_TO_DROP);
  LStart := Moveable.GetPhysics.GetOrigin.Z;
  Moveable.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Moveable);
  FRig.Frames(3);
  Assert.IsTrue(Moveable.GetPhysics.GetOrigin.Z > LStart + 1, 'the box goes up');
  FRig.Frames(FRAMES_TO_SETTLE);
  Assert.IsTrue(Moveable.IsAtRest, 'at rest again');
  Assert.AreEqual(REST_HEIGHT, Double(Moveable.GetPhysics.GetOrigin.Z), 1.0);
end;

procedure TTestD3GameMoveable.NonDovrebbeEssereSolidoConNonsolid;
begin
  Load(MoveableText(HIGH_ORIGIN, '"nonsolid" "1"'#10));
  Assert.AreEqual(CONTENTS_CORPSE or CONTENTS_RENDERMODEL, Moveable.GetPhysics.GetContents);
end;

procedure TTestD3GameMoveable.DovrebbeTogliereERimettereIContenutiConHideEShow;
begin
  Load(MoveableText(HIGH_ORIGIN, ''));
  Moveable.Hide;
  Assert.AreEqual(0, Moveable.GetPhysics.GetContents);
  Moveable.Show;
  Assert.AreEqual(CONTENTS_SOLID, Moveable.GetPhysics.GetContents);
end;

procedure TTestD3GameMoveable.DovrebbeDiventareNonSolidoConLEventoBecomeNonSolid;
begin
  Load(MoveableText(HIGH_ORIGIN, ''));
  Assert.IsTrue(Moveable.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('becomeNonSolid')));
  Assert.AreEqual(CONTENTS_CORPSE or CONTENTS_RENDERMODEL, Moveable.GetPhysics.GetContents);
end;

procedure TTestD3GameMoveable.DovrebbeSalireConLEventoSetLinearVelocity;
var
  LStart: Single;
  LArgs: TDoomScriptEventArgs;
  LMoving: ID3LinearVelocity;
begin
  Load(MoveableText(HIGH_ORIGIN, ''));
  FRig.Frames(FRAMES_TO_DROP);
  // idPhysics_RigidBody::GetLinearVelocity, that the event getLinearVelocity answers
  Assert.IsTrue(Supports(Moveable.GetPhysics, ID3LinearVelocity, LMoving), 'it has a velocity');
  Assert.IsTrue(LMoving.GetLinearVelocity.Length < 1, 'it lies on the floor');
  LStart := Moveable.GetPhysics.GetOrigin.Z;
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0].Kind := DS_EVENT_VECTOR;
  LArgs[0].VectorValue := TIdVec3.Create(0, 0, 200);
  Assert.IsTrue(Moveable.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('setLinearVelocity'), LArgs));
  Assert.IsTrue(LMoving.GetLinearVelocity.Compare(TIdVec3.Create(0, 0, 200), 0.01), 'the velocity of the event');
  FRig.Frames(3);
  Assert.IsTrue(Moveable.GetPhysics.GetOrigin.Z > LStart + 1, 'the box goes up');
  Assert.IsTrue(LMoving.GetLinearVelocity.Z < 199, 'the gravity slows it');
end;

procedure TTestD3GameMoveable.DovrebbeAvereUnProprietarioConLEventoSetOwner;
var
  LArgs: TDoomScriptEventArgs;
begin
  Load(MoveableText(HIGH_ORIGIN, ''));
  Assert.IsNotNull(FRig.Game.GetWorldEntity);
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TD3Entity.EntityArg(FRig.Game.GetWorldEntity);
  Assert.IsTrue(Moveable.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('setOwner'), LArgs));
  Assert.IsTrue(Moveable.GetPhysics.GetClipModel.Owner = FRig.Game.GetWorldEntity);
end;

procedure TTestD3GameMoveable.DovrebbeSparireDopoLaMorteSeEsplode;
begin
  Load(MoveableText(HIGH_ORIGIN, '"explode" "1"'#10));
  Moveable.Killed(0);
  Assert.IsNotNull(FRig.Game.FindEntity('m1'), 'not yet');
  // 16 ms a frame: more than the second of the delay
  FRig.Frames(100);
  Assert.IsNull(FRig.Game.FindEntity('m1'));
end;

procedure TTestD3GameMoveable.DovrebbeRestareDopoLaMorteSeNonEsplode;
begin
  Load(MoveableText(HIGH_ORIGIN, ''));
  Moveable.Killed(0);
  FRig.Frames(100);
  Assert.IsNotNull(FRig.Game.FindEntity('m1'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMoveable);

end.
