{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPlat (func_plat) on a game }
{  that loads synthetic maps                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Plat;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Plat, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GamePlat = class
  strict private
    FRig: TD3MapRig;
    class function PlatText(const ASize, AKeys: AnsiString): AnsiString; static;
    class function PlayerText(const AHealth, AOrigin: AnsiString): AnsiString; static;
    procedure Load(const AEntities: AnsiString);
    function Plat: TD3Plat;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>Default height: own height less the lip of 8</summary>
    [Test]
    procedure DovrebbeStareInBassoDiAltezzaMenoLip;
    /// <summary>The <c>height</c> key</summary>
    [Test]
    procedure DovrebbeUsareLaChiaveHeight;
    /// <summary>No trigger with <c>no_touch</c></summary>
    [Test]
    procedure NonDovrebbeAvereTriggerConNoTouch;
    /// <summary>The trigger of a wide plat stays 33 inside the sides</summary>
    [Test]
    procedure DovrebbeStringereIlTriggerDiTrentatre;
    /// <summary>The trigger of a narrow plat is one unit wide in the middle</summary>
    [Test]
    procedure DovrebbeFareUnTriggerDiUnaUnitaSeLaPiattaformaEStretta;
    /// <summary>A living player on the trigger starts the plat</summary>
    [Test]
    procedure DovrebbePartireQuandoUnGiocatoreVivoToccaIlTrigger;
    /// <summary>A dead player is ignored</summary>
    [Test]
    procedure NonDovrebbePartireConUnGiocatoreMorto;
    /// <summary>An entity that is not a player is ignored</summary>
    [Test]
    procedure NonDovrebbePartireConUnaEntitaQualsiasi;
    /// <summary><c>activate</c> goes up and back after <c>wait</c></summary>
    [Test]
    procedure DovrebbeSalireETornareDopoWait;
    /// <summary><c>&lt;teamblocked&gt;</c> reverses the motion</summary>
    [Test]
    procedure DovrebbeInvertireIlMotoSeLaSquadraEBloccata;
    /// <summary><c>&lt;partblocked&gt;</c> damages what blocks a plat with <c>damage</c></summary>
    [Test]
    procedure DovrebbeDanneggiareCioCheLaBlocca;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Player, DelphiDoom.IdLib.Math.Vec3;

type
  // the health of a player, protected in the entity
  TD3PlayerHealth = class(TD3Player);

const
  SMapName = 'p';
  SNoScript = 'void main() {}'#10;
  WIDE_SIZE = '128 128 32';
  NARROW_SIZE = '32 32 32';
  // the map origin of the plat is its upper position
  UPPER_Z = 100;
  LOWER_Z = 76;
  POSITION_TOLERANCE = 0.001;
  FRAMES_OF_THREE_SECONDS = 190;

class function TTestD3GamePlat.PlatText(const ASize, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_plat"'#10'"name" "plat1"'#10'"origin" "0 200 100"'#10'"size" "' + ASize
    + '"'#10'"time" "1"'#10 + AKeys + '}'#10;
end;

class function TTestD3GamePlat.PlayerText(const AHealth, AOrigin: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "player_doommarine"'#10'"name" "p1"'#10'"size" "32 32 64"'#10'"origin" "' + AOrigin
    + '"'#10'"health" "' + AHealth + '"'#10'}'#10;
end;

procedure TTestD3GamePlat.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GamePlat.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GamePlat.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(1);
end;

function TTestD3GamePlat.Plat: TD3Plat;
begin
  Assert.IsTrue(FRig.Game.FindEntity('plat1') is TD3Plat, 'plat1');
  Result := TD3Plat(FRig.Game.FindEntity('plat1'));
end;

procedure TTestD3GamePlat.DovrebbeStareInBassoDiAltezzaMenoLip;
begin
  Load(PlatText(WIDE_SIZE, ''));
  Assert.IsTrue(Plat.MoverState = msPos1);
  Assert.AreEqual(Double(LOWER_Z), Double(Plat.Pos1.Z), POSITION_TOLERANCE);
  Assert.AreEqual(Double(UPPER_Z), Double(Plat.Pos2.Z), POSITION_TOLERANCE);
  Assert.AreEqual(Double(LOWER_Z), Double(Plat.GetPhysics.GetOrigin.Z), POSITION_TOLERANCE);
  Assert.AreEqual(Double(1), Double(Plat.Wait), POSITION_TOLERANCE);
end;

procedure TTestD3GamePlat.DovrebbeUsareLaChiaveHeight;
begin
  Load(PlatText(WIDE_SIZE, '"height" "60"'#10));
  Assert.AreEqual(Double(40), Double(Plat.Pos1.Z), POSITION_TOLERANCE);
end;

procedure TTestD3GamePlat.NonDovrebbeAvereTriggerConNoTouch;
begin
  Load(PlatText(WIDE_SIZE, '"no_touch" "1"'#10));
  Assert.IsNull(Plat.Trigger);
end;

procedure TTestD3GamePlat.DovrebbeStringereIlTriggerDiTrentatre;
begin
  Load(PlatText(WIDE_SIZE, ''));
  Assert.IsNotNull(Plat.Trigger);
  Assert.AreEqual(255, Plat.Trigger.Id);
  Assert.AreEqual(Double(-31), Double(Plat.Trigger.Bounds.Mins[0]), POSITION_TOLERANCE);
  Assert.AreEqual(Double(31), Double(Plat.Trigger.Bounds.Maxs[1]), POSITION_TOLERANCE);
  Assert.AreEqual(Double(40), Double(Plat.Trigger.Bounds.Maxs[2]), POSITION_TOLERANCE);
  Assert.AreEqual(Double(LOWER_Z), Double(Plat.Trigger.Origin.Z), POSITION_TOLERANCE);
end;

procedure TTestD3GamePlat.DovrebbeFareUnTriggerDiUnaUnitaSeLaPiattaformaEStretta;
begin
  Load(PlatText(NARROW_SIZE, ''));
  Assert.AreEqual(Double(0), Double(Plat.Trigger.Bounds.Mins[0]), POSITION_TOLERANCE);
  Assert.AreEqual(Double(1), Double(Plat.Trigger.Bounds.Maxs[0]), POSITION_TOLERANCE);
  Assert.AreEqual(Double(1), Double(Plat.Trigger.Bounds.Maxs[1]), POSITION_TOLERANCE);
end;

procedure TTestD3GamePlat.DovrebbePartireQuandoUnGiocatoreVivoToccaIlTrigger;
begin
  Load(PlatText(NARROW_SIZE, '') + PlayerText('100', '0 200 76'));
  Assert.IsTrue(Plat.MoverState = ms1To2);
  Assert.AreEqual(FRig.Game.Time + D3_USERCMD_MSEC, Plat.StateStartTime);
end;

procedure TTestD3GamePlat.NonDovrebbePartireConUnGiocatoreMorto;
begin
  // idPlayer::Spawn gives at least 25 of health under skill 2: the player dies away from the plat, then goes on it
  Load(PlatText(NARROW_SIZE, '') + PlayerText('100', '0 -300 76'));
  TD3PlayerHealth(FRig.Game.FindEntity('p1')).ChangeHealth(0);
  FRig.Game.FindEntity('p1').SetOrigin(TIdVec3.Create(0, 200, 76));
  // a dead player does not call TouchTriggers by itself
  Assert.IsTrue(FRig.Game.FindEntity('p1').TouchTriggers);
  Assert.IsTrue(Plat.MoverState = msPos1);
end;

procedure TTestD3GamePlat.NonDovrebbePartireConUnaEntitaQualsiasi;
begin
  Load(PlatText(NARROW_SIZE, '') + '{'#10'"classname" "info_player_start"'#10'"name" "rock1"'#10
    + '"size" "32 32 64"'#10'"origin" "0 200 76"'#10'"health" "100"'#10'}'#10);
  Assert.IsTrue(FRig.Game.FindEntity('rock1').TouchTriggers);
  Assert.IsTrue(Plat.MoverState = msPos1);
end;

procedure TTestD3GamePlat.DovrebbeSalireETornareDopoWait;
begin
  Load(PlatText(WIDE_SIZE, ''));
  Plat.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Plat);
  Assert.IsTrue(Plat.MoverState = ms1To2);
  // about 1 s up
  FRig.Frames(80);
  Assert.IsTrue(Plat.MoverState = msPos2);
  Assert.AreEqual(Double(UPPER_Z), Double(Plat.GetPhysics.GetOrigin.Z), POSITION_TOLERANCE);
  // wait 1 s and 1 s down
  FRig.Frames(FRAMES_OF_THREE_SECONDS);
  Assert.IsTrue(Plat.MoverState = msPos1);
  Assert.AreEqual(Double(LOWER_Z), Double(Plat.GetPhysics.GetOrigin.Z), POSITION_TOLERANCE);
end;

procedure TTestD3GamePlat.DovrebbeInvertireIlMotoSeLaSquadraEBloccata;
var
  LBlocked: TDoomScriptEventArgs;
begin
  Load(PlatText(WIDE_SIZE, ''));
  Plat.ProcessEntityEvent(FRig.Game.GetEvents.Activate, Plat);
  FRig.Frames(20);
  LBlocked := Default(TDoomScriptEventArgs);
  LBlocked[0] := TD3Entity.EntityArg(Plat);
  LBlocked[1] := TD3Entity.EntityArg(Plat);
  Assert.IsTrue(Plat.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('<teamblocked>'), LBlocked));
  Assert.IsTrue(Plat.MoverState = ms2To1);
end;

procedure TTestD3GamePlat.DovrebbeDanneggiareCioCheLaBlocca;
var
  LPlayer: TD3Entity;
  LBlocked: TDoomScriptEventArgs;
begin
  Load(PlatText(WIDE_SIZE, '"damage" "2"'#10) + PlayerText('100', '0 -300 76'));
  LPlayer := FRig.Game.FindEntity('p1');
  LBlocked := Default(TDoomScriptEventArgs);
  LBlocked[0] := TD3Entity.EntityArg(LPlayer);
  Assert.IsTrue(Plat.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('<partblocked>'), LBlocked));
  // damage_moverCrush (10) with the scale of the plat (2), as idPlayer::Damage does; the armor (50 without the key)
  // takes ceil( 20 * 0.3 ) = 6
  Assert.AreEqual(86, LPlayer.Health);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GamePlat);

end.
