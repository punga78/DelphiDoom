{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the cameras, the cinematic   }
{  and the reader of .md5camera, on a game that loads synthetic maps           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Camera;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameCamera = class
  strict private
    FRig: TD3MapRig;
    FPlayer: TD3Player;
    class function EntityText(const AClassName, AName, AKeys: AnsiString): AnsiString; static;
    class function AnimText(const AFrames, AFrameRate: Integer; const ACuts: AnsiString = '';
      const ACutCount: Integer = 0): AnsiString; static;
    class function AnimEntity(const AKeys: AnsiString = ''): AnsiString; static;
    procedure Load(const AEntities: AnsiString; const AScript: AnsiString = 'void main() {}'#10);
    function Find(const AName: AnsiString): TD3Entity;
    procedure Activate(const AName: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereUnMd5Camera;
    [Test]
    procedure DovrebbeRifiutareUnTaglioFuoriDaiFotogrammi;
    [Test]
    procedure DovrebbeRifiutareUnaVersioneSbagliata;
    [Test]
    procedure DovrebbeCalcolareICampiVisivi;
    [Test]
    procedure DovrebbeAlternareLaVistaConActivate;
    [Test]
    procedure DovrebbeGuardareVersoAttachedView;
    [Test]
    procedure DovrebbeInterpolareEFinireLAnimazione;
    [Test]
    procedure DovrebbeSvegliareIlThreadAllaFine;
    [Test]
    procedure DovrebbeSaltareLaCinematica;
    [Test]
    procedure DovrebbeFermarsiAlSaltoMassimo;
    [Test]
    procedure DovrebbeTogliereLeEntitaMarcateCinematicRemove;
    [Test]
    procedure DovrebbeNonDanneggiareIlGiocatoreInCinematica;
    [Test]
    procedure DovrebbeObbedireASetCameraEFirstPerson;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Core.Exceptions, DelphiDoom.D3Game.Camera.AnimParser,
  DelphiDoom.D3Game.Camera.Types, DelphiDoom.D3Game.ViewFov,
  DelphiDoom.D3Game.SysGameEvents;

const
  SMapName = 'c';
  SAnimFile = 'cameras/intro.md5camera';
  TOLERANCE = 0.001;

class function TTestD3GameCamera.EntityText(const AClassName, AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassName + '"'#10'"name" "' + AName + '"'#10 + AKeys + '}'#10;
end;

class function TTestD3GameCamera.AnimText(const AFrames, AFrameRate: Integer; const ACuts: AnsiString;
  const ACutCount: Integer): AnsiString;
var
  LIndex: Integer;
begin
  Result := AnsiString(Format('MD5Version 10'#10'commandline ""'#10'numFrames %d'#10'frameRate %d'#10 +
    'numCuts %d'#10'cuts {'#10'%s'#10'}'#10'camera {'#10, [AFrames, AFrameRate, ACutCount, string(ACuts)]));
  // the camera moves 10 units along x and narrows 10 degrees a frame
  for LIndex := 0 to AFrames - 1 do
    Result := Result + AnsiString(Format('( %d 0 0 ) ( 0 0 0 ) %d'#10, [LIndex * 10, 90 - (LIndex mod 5) * 10]));
  Result := Result + '}'#10;
end;

class function TTestD3GameCamera.AnimEntity(const AKeys: AnsiString): AnsiString;
begin
  Result := EntityText('func_cameraanim', 'cam', '"anim" "intro"'#10'"anim intro" "cameras/intro"'#10 + AKeys);
end;

procedure TTestD3GameCamera.Setup;
begin
  FRig := TD3MapRig.Create;
  FPlayer := nil;
end;

procedure TTestD3GameCamera.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameCamera.Load(const AEntities, AScript: AnsiString);
begin
  FRig.AddMap(SMapName, AScript, True);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(True) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FPlayer := FRig.Game.SpawnPlayer(0) as TD3Player;
end;

function TTestD3GameCamera.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName));
end;

procedure TTestD3GameCamera.Activate(const AName: AnsiString);
begin
  Find(AName).ProcessEntityEvent(FRig.Game.GetEvents.Activate, FPlayer);
end;

procedure TTestD3GameCamera.DovrebbeLeggereUnMd5Camera;
var
  LData: TD3CameraAnimData;
begin
  LData := TD3CameraAnimParser.Parse(AnimText(3, 24, '1', 1), 'a.md5camera');
  Assert.AreEqual(24, LData.FrameRate);
  Assert.AreEqual(1, Integer(Length(LData.Cuts)));
  Assert.AreEqual(1, LData.Cuts[0]);
  Assert.AreEqual(3, Integer(Length(LData.Frames)));
  Assert.AreEqual(20.0, Double(LData.Frames[2].T.X), TOLERANCE);
  Assert.AreEqual(70.0, Double(LData.Frames[2].Fov), TOLERANCE);
end;

procedure TTestD3GameCamera.DovrebbeRifiutareUnTaglioFuoriDaiFotogrammi;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3CameraAnimParser.Parse(AnimText(3, 24, '3', 1), 'a.md5camera');
    end, EIdLexerException);
end;

procedure TTestD3GameCamera.DovrebbeRifiutareUnaVersioneSbagliata;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3CameraAnimParser.Parse('MD5Version 9'#10, 'a.md5camera');
    end, EIdLexerException);
end;

procedure TTestD3GameCamera.DovrebbeCalcolareICampiVisivi;
var
  LFovX: Single;
  LFovY: Single;
begin
  Assert.IsTrue(TD3ViewFov.Calc(90, 0, LFovX, LFovY));
  Assert.AreEqual(90.0, Double(LFovX), TOLERANCE);
  Assert.AreEqual(73.7398, Double(LFovY), TOLERANCE);
  Assert.IsTrue(TD3ViewFov.Calc(90, 1, LFovX, LFovY));
  Assert.AreEqual(106.2602, Double(LFovX), TOLERANCE);
  Assert.AreEqual(73.7398, Double(LFovY), TOLERANCE);
end;

procedure TTestD3GameCamera.DovrebbeAlternareLaVistaConActivate;
begin
  Load(EntityText('func_cameraview', 'view', '"trigger" "1"'#10'"fov" "60"'#10'"origin" "0 0 100"'#10));
  FRig.Frames(1);

  Activate('view');
  Assert.IsTrue(FRig.Game.GetCamera = Find('view'), 'la camera e la vista');
  Assert.IsTrue(FRig.Game.InCinematic);
  Assert.IsTrue(FPlayer.IsHidden, 'il giocatore si nasconde');
  FRig.Frames(1);
  Assert.AreEqual(100.0, Double(FPlayer.RenderView.Origin.Z), TOLERANCE);
  Assert.AreEqual(60.0, Double(FPlayer.RenderView.FovX), TOLERANCE);

  Activate('view');
  Assert.IsNull(FRig.Game.GetCamera);
  Assert.IsFalse(FRig.Game.InCinematic);
  Assert.IsFalse(FPlayer.IsHidden);
  Assert.AreEqual(FRig.Game.Time + FRig.Game.Msec, FRig.Game.CinematicStopTime);
end;

procedure TTestD3GameCamera.DovrebbeGuardareVersoAttachedView;
begin
  Load(EntityText('func_cameraview', 'view', '"trigger" "1"'#10'"origin" "0 0 100"'#10'"attachedView" "look"'#10) +
    EntityText('func_static', 'look', '"origin" "0 50 100"'#10));
  Activate('view');
  FRig.Frames(1);
  Assert.AreEqual(1.0, Double(FPlayer.RenderView.Axis.Rows[0].Y), TOLERANCE, 'avanti verso il bersaglio');
  Assert.AreEqual(-1.0, Double(FPlayer.RenderView.Axis.Rows[1].X), TOLERANCE);
  Assert.AreEqual(1.0, Double(FPlayer.RenderView.Axis.Rows[2].Z), TOLERANCE);
end;

procedure TTestD3GameCamera.DovrebbeInterpolareEFinireLAnimazione;
begin
  FRig.Scripts.Files.SetFile(SAnimFile, AnimText(5, 30));
  Load(AnimEntity);
  FRig.Frames(1);

  Activate('cam');
  // the view of this frame is made again: the first frame of the animation
  Assert.AreEqual(0.0, Double(FPlayer.RenderView.Origin.X), TOLERANCE);
  FRig.Frames(1);
  // 16 ms at 30 frames a second: 48 hundredths of the way to the second frame
  Assert.AreEqual(4.8, Double(FPlayer.RenderView.Origin.X), TOLERANCE);
  Assert.AreEqual(85.2, Double(FPlayer.RenderView.FovX), TOLERANCE);
  // the last frame but one is passed after 134 ms
  FRig.Frames(7);
  Assert.IsNotNull(FRig.Game.GetCamera);
  FRig.Frames(1);
  Assert.IsNull(FRig.Game.GetCamera);
  Assert.IsFalse(FRig.Game.InCinematic);
end;

procedure TTestD3GameCamera.DovrebbeSvegliareIlThreadAllaFine;
begin
  FRig.Scripts.Files.SetFile(SAnimFile, AnimText(5, 60));
  Load(AnimEntity, 'scriptEvent void start();'#10'void main() {'#10'  $cam.start();'#10 +
    '  sys.waitFor( $cam );'#10'  sys.println( "cinematic over" );'#10'}'#10);
  FRig.Frames(3);
  Assert.IsNotNull(FRig.Game.GetCamera);
  Assert.IsFalse(FRig.Scripts.Printed.Contains('cinematic over'), 'il thread aspetta');
  FRig.Frames(6);
  Assert.IsNull(FRig.Game.GetCamera);
  Assert.IsTrue(FRig.Scripts.Printed.Contains('cinematic over'), FRig.Scripts.Printed);
end;

procedure TTestD3GameCamera.DovrebbeSaltareLaCinematica;
begin
  FRig.Scripts.Files.SetFile(SAnimFile, AnimText(200, 60));
  Load(AnimEntity);
  FRig.Frames(1);
  Activate('cam');

  Assert.IsTrue(FRig.Game.SkipCinematic);
  FRig.Frames(1);

  Assert.IsNull(FRig.Game.GetCamera);
  Assert.IsFalse(FRig.Game.IsSkippingCinematic);
  Assert.IsTrue(FRig.Game.Time > 199 * 16, 'i fotogrammi sono stati eseguiti tutti insieme');
end;

procedure TTestD3GameCamera.DovrebbeFermarsiAlSaltoMassimo;
var
  LTime: Integer;
begin
  FRig.Scripts.Files.SetFile(SAnimFile, AnimText(5, 60));
  Load(AnimEntity('"cycle" "-1"'#10));
  FRig.Frames(1);
  Activate('cam');
  LTime := FRig.Game.Time;

  FRig.Game.CinematicMaxSkipSeconds := 0.1;
  Assert.IsTrue(FRig.Game.SkipCinematic);
  FRig.Frames(1);

  // the first frame past 100 ms
  Assert.AreEqual(LTime + 7 * 16, FRig.Game.Time);
  Assert.IsNotNull(FRig.Game.GetCamera);
  Assert.IsFalse(FRig.Game.IsSkippingCinematic);
end;

procedure TTestD3GameCamera.DovrebbeTogliereLeEntitaMarcateCinematicRemove;
begin
  Load(EntityText('func_cameraview', 'view', '"trigger" "1"'#10) +
    EntityText('func_static', 'gone', '"cinematic_remove" "1"'#10) + EntityText('func_static', 'stays', ''));
  Activate('view');
  FRig.Frames(1);
  Assert.IsNull(FRig.Game.FindEntity('gone'));
  Assert.IsNotNull(FRig.Game.FindEntity('stays'));
end;

procedure TTestD3GameCamera.DovrebbeNonDanneggiareIlGiocatoreInCinematica;
begin
  Load(EntityText('func_cameraview', 'view', '"trigger" "1"'#10));
  Activate('view');
  FPlayer.Damage('damage_generic', 1);
  Assert.AreEqual(100, FPlayer.Health);
  Activate('view');
  FPlayer.Damage('damage_generic', 1);
  // idPlayer::Damage: the armor (50 without the key) takes ceil( 10 * 0.3 ) = 3
  Assert.AreEqual(93, FPlayer.Health);
end;

procedure TTestD3GameCamera.DovrebbeObbedireASetCameraEFirstPerson;
begin
  TD3SysGameEvents.Declare(FRig.Scripts.Machine, FRig.Game);
  Load(EntityText('func_cameraview', 'view', ''), 'scriptEvent void setCamera( entity camera );'#10 +
    'scriptEvent void firstPerson();'#10'scriptEvent void wait( float time );'#10'void main() {'#10 +
    '  sys.setCamera( $view );'#10 +
    '  sys.wait( 0.1 );'#10'  sys.firstPerson();'#10'}'#10);
  FRig.Frames(2);
  Assert.IsTrue(FRig.Game.GetCamera = Find('view'));
  FRig.Frames(10);
  Assert.IsNull(FRig.Game.GetCamera);
end;

end.
