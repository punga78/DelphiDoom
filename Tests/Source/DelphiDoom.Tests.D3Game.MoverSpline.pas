{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the splines of idMover       }
{                                                                              }
{  This program is free software; you can redistribute it and/or               }
{  modify it under the terms of the GNU General Public License                 }
{  as published by the Free Software Foundation; either version 2              }
{  of the License, or (at your option) any later version.                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MoverSpline;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.MathCore.Float.Curve.Spline, DelphiDoom.D3Game.Mover, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  /// <summary>
  ///   idEntity::GetSpline, the spline of idPhysics_Parametric and of idMover (attesi da Entity.cpp, Mover.cpp e
  ///   Physics_Parametric.cpp, nessun oracolo del C++; the curves have their own tests in MathCore)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameMoverSpline = class
  strict private
    FRig: TD3SavePlayerRig;
    function Mover: TD3Mover;
    function StartOnPath: TD3Mover;
    function CreatePathCurve(const AStart, ATotal: Integer): TIdCurveSpline<TIdVec3>;
    class function CurveOf(const AKey, AValue: AnsiString): TIdCurveSpline<TIdVec3>; static;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
    class procedure SaveTo(const ARig: TD3MapRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3MapRig; const AStream: TStream); static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The rest of the key names the kind of the curve, without regard to case; the others are B-splines</summary>
    [Test]
    [TestCase('Nurbs', 'curve_Nurbs,TIdCurveNURBS')]
    [TestCase('Nubs', 'curve_NUBS,TIdCurveNonUniformBSpline')]
    [TestCase('CatmullRom', 'curve_catmullromspline,TIdCurveCatmullRomSpline')]
    [TestCase('BSpline', 'curve_anything,TIdCurveBSpline')]
    procedure DovrebbeScegliereLaCurvaDallaChiave(const AKey, AClass: string);
    /// <summary>The points with a knot every 100 ms; no key is no curve; a malformed value is an error</summary>
    [Test]
    procedure DovrebbeLeggereIPuntiDellaCurva;
    /// <summary>
    ///   startSpline: the whole move time along the curve, at constant speed, the yaw of its direction; at the end the
    ///   thread that waits goes on and the mover stays at the end of the curve, at rest
    /// </summary>
    [Test]
    procedure DovrebbeSeguireLaCurvaNelTempoDelMovimento;
    /// <summary>disableSplineAngles keeps the angles of the mover</summary>
    [Test]
    procedure DovrebbeNonGirareConGliAngoliSpenti;
    /// <summary>removeInitialSplineAngles: the yaw 90 of the start of the curve becomes 0, the yaw 0 of its end 270</summary>
    [Test]
    procedure DovrebbeTogliereGliAngoliIniziali;
    /// <summary>accelTime and decelTime longer than the move: half of it each, as the original</summary>
    [Test]
    procedure DovrebbeDividereITempiCheSuperanoIlMovimento;
    /// <summary>stopSpline: the curve goes, and the mover with it back to its destination (as the original)</summary>
    [Test]
    procedure DovrebbeLasciareLaCurvaConStopSpline;
    /// <summary>activate starts the curve of the mover itself; a mover with none just shows</summary>
    [Test]
    procedure DovrebbePartireSullaPropriaCurvaConActivate;
    /// <summary>
    ///   The save in the middle of the curve: in the first frame the restored mover is at its destination (the
    ///   &lt;postrestore&gt; event of the original comes after the entities have thought), then on the curve as the one
    ///   not saved, to its end
    /// </summary>
    [Test]
    procedure DovrebbePassareDalSalvataggioAMetaCurva;
    /// <summary>A game saved again before &lt;postrestore&gt; finds the curve (the original crashes in the save)</summary>
    [Test]
    procedure DovrebbePassareDaUnSalvataggioPrimaDelPostRestore;
  end;

implementation

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Core.Exceptions,
  DelphiDoom.MathCore.Float.Curve.Types,
  DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.EntitySpline,
  DelphiDoom.D3Game.PhysicsParametric, DelphiDoom.D3Game.SaveClassTable, DelphiDoom.D3Game.WorldSaveClasses,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.Collision.Types, DelphiDoom.Collision.Intf;

const
  SRoom = 'Version 2'#10 +
    '{'#10 +
    '"classname" "worldspawn"'#10 +
    '{'#10 +
    'brushDef3'#10 +
    '{'#10 +
    '( 1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( -1 0 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 -1 0 -528 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 1 0 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '( 0 0 -1 -16 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10 +
    '}'#10 +
    '}'#10 +
    '}'#10 +
    '{'#10'"classname" "info_player_start"'#10'"origin" "100 0 20"'#10'"angle" "30"'#10'}'#10;
  // along y, then along x: the direction goes from yaw 90 to yaw 0 (360)
  SPoints = '5 ( -400 -200 64  -400 -100 64  -400 0 64  -300 0 64  -200 0 64 )';
  // "curve_Nurbs" as the mouse of mars_city1
  SEntities =
    '{'#10'"classname" "func_mover"'#10'"name" "mover1"'#10'"origin" "-200 -200 64"'#10'"size" "8 8 8"'#10 +
    '"curve_Nurbs" "' + SPoints + '"'#10'}'#10 +
    '{'#10'"classname" "func_mover"'#10'"name" "path1"'#10'"origin" "-400 400 64"'#10'"size" "8 8 8"'#10 +
    '"curve_Nurbs" "' + SPoints + '"'#10'}'#10 +
    '{'#10'"classname" "func_mover"'#10'"name" "plain1"'#10'"origin" "-300 400 64"'#10'"size" "8 8 8"'#10'}'#10;
  // the script only waits for the spline that the tests start
  SScript = 'scriptEvent void time( float time );'#10 +
    'scriptEvent void startSpline( entity spline );'#10 +
    'scriptEvent void hide();'#10 +
    'void main() {'#10 +
    '  sys.wait( 0.1 );'#10 +
    '  $mover1.time( 1 );'#10 +
    '  $mover1.startSpline( $path1 );'#10 +
    '  sys.waitFor( $mover1 );'#10 +
    '  $plain1.hide();'#10 +
    '}'#10;
  MOVE_MSEC = 1000;
  TOLERANCE = 0.05;
  START_FRAMES = 12;
  HALF_FRAMES = 30;
  MOVE_FRAMES = 70;

procedure TTestD3GameMoverSpline.Setup;
begin
  FRig := TD3SavePlayerRig.Create(SRoom + SEntities, SScript);
end;

procedure TTestD3GameMoverSpline.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3GameMoverSpline.Mover: TD3Mover;
var
  LEntity: TD3Entity;
begin
  LEntity := FRig.Rig.Game.FindEntity('mover1');
  Assert.IsTrue(LEntity is TD3Mover, FRig.Rig.Scripts.Log.Entries.Text);
  Result := TD3Mover(LEntity);
end;

// runs to the frame in which the script has started the spline
function TTestD3GameMoverSpline.StartOnPath: TD3Mover;
begin
  FRig.Frames(START_FRAMES);
  Result := Mover;
  Assert.IsNotNull(Result.PhysicsObj.GetSpline, 'the spline is running ' + FRig.Rig.Scripts.Log.Entries.Text);
  Assert.AreEqual(Ord(mcNone), Ord(Result.LastCommand), 'the script waits for the mover');
  Assert.IsTrue(Result.MoveThread <> 0, 'the thread that waits');
end;

function TTestD3GameMoverSpline.CreatePathCurve(const AStart, ATotal: Integer): TIdCurveSpline<TIdVec3>;
begin
  Result := CurveOf('curve_Nurbs', SPoints);
  Result.MakeUniform(ATotal);
  Result.ShiftTime(AStart - Result.GetTime(0));
end;

class function TTestD3GameMoverSpline.CurveOf(const AKey, AValue: AnsiString): TIdCurveSpline<TIdVec3>;
var
  LArgs: TIdDict;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('name', 'a');
    if AKey <> '' then
      LArgs.SetValue(AKey, AValue);
    Result := TD3EntitySpline.CreateFrom(LArgs);
  finally
    LArgs.Free;
  end;
end;

class function TTestD3GameMoverSpline.CreateClasses(const ARig: TD3MapRig): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  // the point where the player starts in the rig: an idEntity with nothing of its own
  LTable.RegisterClass('idPlainStart', nil, nil);
end;

class procedure TTestD3GameMoverSpline.SaveTo(const ARig: TD3MapRig; const AStream: TStream);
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

class procedure TTestD3GameMoverSpline.RestoreFrom(const ARig: TD3MapRig; const AStream: TStream);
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

procedure TTestD3GameMoverSpline.DovrebbeScegliereLaCurvaDallaChiave(const AKey, AClass: string);
var
  LCurve: TIdCurveSpline<TIdVec3>;
begin
  LCurve := CurveOf(AnsiString(AKey), SPoints);
  try
    Assert.StartsWith(AClass + '<', LCurve.ClassName);
    Assert.IsTrue(LCurve.GetBoundaryType = TIdCurveBoundary.Clamped, 'clamped');
  finally
    LCurve.Free;
  end;
end;

procedure TTestD3GameMoverSpline.DovrebbeLeggereIPuntiDellaCurva;
var
  LCurve: TIdCurveSpline<TIdVec3>;
begin
  Assert.IsNull(CurveOf('', ''), 'no key');
  LCurve := CurveOf('curve_nubs', SPoints);
  try
    Assert.AreEqual(5, LCurve.GetNumValues);
    Assert.AreEqual(Single(0), LCurve.GetTime(0));
    Assert.AreEqual(Single(400), LCurve.GetTime(4));
    Assert.IsTrue(LCurve.GetValue(3).Compare(TIdVec3.Create(-300, 0, 64)), 'the fourth point');
  finally
    LCurve.Free;
  end;
  Assert.WillRaise(
    procedure
    begin
      CurveOf('curve_nubs', '2 ( 0 0 0  1 1 1').Free;
    end, EIdLexerException, 'no closing parenthesis');
end;

procedure TTestD3GameMoverSpline.DovrebbeSeguireLaCurvaNelTempoDelMovimento;
var
  LMover: TD3Mover;
  LCurve: TIdCurveSpline<TIdVec3>;
  LStart: Integer;
  LLength: Single;
  LExpected: TIdVec3;
begin
  LMover := StartOnPath;
  LStart := Round(LMover.PhysicsObj.GetSpline.GetTime(0));
  LCurve := CreatePathCurve(LStart, MOVE_MSEC);
  try
    Assert.AreEqual(LStart + MOVE_MSEC, LMover.PhysicsObj.GetLinearEndTime, 'the end of the curve');
    FRig.Frames(1);
    Assert.AreEqual(Double(90), Double(LMover.PhysicsObj.GetLocalAngles.Yaw), 1, 'along y at the start');

    FRig.Frames(HALF_FRAMES);
    // no acceleration: the distance along the curve is proportional to the time
    LLength := LCurve.GetLengthForTime(LStart + MOVE_MSEC);
    LExpected := LCurve.GetCurrentValue(LCurve.GetTimeForLength(
      LLength * (LMover.PhysicsObj.GetTime - LStart) / MOVE_MSEC, 0.01));
    Assert.IsTrue(LMover.GetPhysics.GetOrigin.Compare(LExpected, TOLERANCE), 'half way ' +
      string(LMover.GetPhysics.GetOrigin.ToString));
    Assert.IsTrue(LMover.GetPhysics.GetOrigin.X > -400, 'in the curve');

    FRig.Frames(MOVE_FRAMES);
    LExpected := LCurve.GetCurrentValue(LStart + MOVE_MSEC);
    Assert.IsTrue(LMover.GetPhysics.GetOrigin.Compare(LExpected, TOLERANCE), 'the end ' +
      string(LMover.GetPhysics.GetOrigin.ToString));
    Assert.IsTrue(LMover.GetPhysics.IsAtRest, 'at rest');
    Assert.AreEqual(0, LMover.MoveThread, 'nobody waits');
    Assert.IsTrue(FRig.Rig.Game.FindEntity('plain1').IsHidden, 'the thread went on');
  finally
    LCurve.Free;
  end;
end;

procedure TTestD3GameMoverSpline.DovrebbeNonGirareConGliAngoliSpenti;
var
  LMover: TD3Mover;
begin
  LMover := Mover;
  Assert.IsTrue(LMover.UseSplineAngles, 'on at the start');
  LMover.ProcessEvent(FRig.Rig.Game.GetEvents.DisableSplineAngles);
  StartOnPath;
  FRig.Frames(1);
  Assert.IsFalse(LMover.PhysicsObj.UsingSplineAngles);
  Assert.AreEqual(Single(0), LMover.PhysicsObj.GetLocalAngles.Yaw);
  LMover.ProcessEvent(FRig.Rig.Game.GetEvents.EnableSplineAngles);
  Assert.IsTrue(LMover.UseSplineAngles, 'on again');
end;

procedure TTestD3GameMoverSpline.DovrebbeTogliereGliAngoliIniziali;
var
  LMover: TD3Mover;
  LYaw: Single;
begin
  LMover := StartOnPath;
  LMover.ProcessEvent(FRig.Rig.Game.GetEvents.RemoveInitialSplineAngles);
  FRig.Frames(1);
  LYaw := LMover.PhysicsObj.GetLocalAngles.Yaw;
  Assert.IsTrue((LYaw < 1) or (LYaw > 359), Format('the start of the curve: yaw %g', [LYaw]));
  FRig.Frames(MOVE_FRAMES);
  Assert.AreEqual(Double(270), Double(LMover.PhysicsObj.GetLocalAngles.Yaw), 1, 'the end of the curve');
end;

procedure TTestD3GameMoverSpline.DovrebbeDividereITempiCheSuperanoIlMovimento;
var
  LMover: TD3Mover;
  LArgs: TDoomScriptEventArgs;
begin
  LMover := Mover;
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0] := TDoomScriptConvert.FloatArg(0.8);
  LMover.ProcessEvent(FRig.Rig.Game.GetEvents.AccelTime, LArgs);
  LMover.ProcessEvent(FRig.Rig.Game.GetEvents.DecelTime, LArgs);
  StartOnPath;
  Assert.AreEqual(500, LMover.AccelTime, 'half of the move');
  Assert.AreEqual(500, LMover.DecelTime, 'the rest');
  Assert.AreEqual(500, LMover.PhysicsObj.GetSplineAcceleration);
  Assert.AreEqual(500, LMover.PhysicsObj.GetSplineDeceleration);
  Assert.AreEqual(Ord(mvFinished), Ord(LMover.Move.Stage), 'the move ends with the curve');
end;

procedure TTestD3GameMoverSpline.DovrebbeLasciareLaCurvaConStopSpline;
var
  LMover: TD3Mover;
begin
  LMover := StartOnPath;
  FRig.Frames(HALF_FRAMES);
  LMover.ProcessEvent(FRig.Rig.Game.GetEvents.StopSpline);
  Assert.IsNull(LMover.PhysicsObj.GetSpline);
  FRig.Frames(1);
  Assert.IsTrue(LMover.GetPhysics.GetOrigin.Compare(TIdVec3.Create(-200, -200, 64), TOLERANCE),
    'the destination of the mover, where it was made');
end;

procedure TTestD3GameMoverSpline.DovrebbePartireSullaPropriaCurvaConActivate;
var
  LMover: TD3Mover;
  LPlain: TD3Mover;
begin
  LMover := FRig.Rig.Game.FindEntity('path1') as TD3Mover;
  LPlain := FRig.Rig.Game.FindEntity('plain1') as TD3Mover;
  FRig.Frames(1);
  LMover.ProcessEntityEvent(FRig.Rig.Game.GetEvents.Activate, LMover);
  LPlain.ProcessEntityEvent(FRig.Rig.Game.GetEvents.Activate, LPlain);
  Assert.IsNotNull(LMover.PhysicsObj.GetSpline, 'its own curve');
  Assert.AreEqual(Ord(mcSpline), Ord(LMover.LastCommand));
  Assert.IsNull(LPlain.PhysicsObj.GetSpline, 'no curve');
  Assert.AreEqual(Ord(mcNone), Ord(LPlain.LastCommand));
end;

procedure TTestD3GameMoverSpline.DovrebbePassareDalSalvataggioAMetaCurva;
var
  LStream: TMemoryStream;
  LReference: TD3SavePlayerRig;
  LSaved: TD3Mover;
begin
  LStream := TMemoryStream.Create;
  LReference := TD3SavePlayerRig.Create(SRoom + SEntities, SScript);
  try
    LReference.Frames(START_FRAMES + HALF_FRAMES);
    SaveTo(LReference.Rig, LStream);
    RestoreFrom(FRig.Rig, LStream);
    FRig.Frame := LReference.Frame;
    LSaved := LReference.Rig.Game.FindEntity('mover1') as TD3Mover;
    Assert.IsTrue(Mover.GetPhysics.GetOrigin.Compare(LSaved.GetPhysics.GetOrigin), 'where it was saved');

    LReference.Frames(1);
    FRig.Frames(1);
    Assert.IsTrue(Mover.GetPhysics.GetOrigin.Compare(TIdVec3.Create(-200, -200, 64), TOLERANCE),
      'the first frame: no curve yet');
    Assert.IsNotNull(Mover.PhysicsObj.GetSpline, 'the curve of <postrestore>');

    LReference.Frames(1);
    FRig.Frames(1);
    Assert.IsTrue(Mover.GetPhysics.GetOrigin.Compare(LSaved.GetPhysics.GetOrigin), 'on the curve again');
    // the push of a pusher makes the axis again from the turn of the frame, which is not the same in the two games
    Assert.IsTrue(Mover.GetPhysics.GetAxis.Compare(LSaved.GetPhysics.GetAxis, 0.0001), 'with its angles');

    LReference.Frames(MOVE_FRAMES);
    FRig.Frames(MOVE_FRAMES);
    Assert.IsTrue(Mover.GetPhysics.GetOrigin.Compare(LSaved.GetPhysics.GetOrigin), 'the end of the curve');
    Assert.IsTrue(FRig.Rig.Game.FindEntity('plain1').IsHidden, 'the thread that waited went on');
  finally
    LReference.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameMoverSpline.DovrebbePassareDaUnSalvataggioPrimaDelPostRestore;
var
  LStream: TMemoryStream;
  LMiddle: TD3SavePlayerRig;
begin
  LStream := TMemoryStream.Create;
  LMiddle := TD3SavePlayerRig.Create(SRoom + SEntities, SScript);
  try
    LMiddle.Frames(START_FRAMES + HALF_FRAMES);
    SaveTo(LMiddle.Rig, LStream);
    RestoreFrom(LMiddle.Rig, LStream);
    LStream.Clear;
    SaveTo(LMiddle.Rig, LStream);
    RestoreFrom(FRig.Rig, LStream);
    FRig.Frame := LMiddle.Frame;
    FRig.Frames(1);
    Assert.IsNotNull(Mover.PhysicsObj.GetSpline, 'the event in the queue of the save: ' +
      FRig.Rig.Scripts.Log.Entries.Text);
  finally
    LMiddle.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMoverSpline);

end.
