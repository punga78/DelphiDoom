{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - TD3WorldSaveClasses: the     }
{  classes that blocked the save of mars_city1 (T33), saved at a frame and     }
{  restored into a game made again, go on as a run with no interruption        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveWorldClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SavePlayerRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveWorldClasses = class
  strict private
    class function CreateRig: TD3SavePlayerRig; static;
    class function CreateClasses(const ARig: TD3MapRig): ID3SaveClasses; static;
    class procedure SaveTo(const ARig: TD3MapRig; const AStream: TStream); static;
    class procedure RestoreFrom(const ARig: TD3MapRig; const AStream: TStream); static;
    class function Digest(const ARig: TD3MapRig): string; static;
  public
    /// <summary>The .cm file of a box of side 16, <c>models/box.cm</c> of the rigs</summary>
    class function BoxModelFile: AnsiString; static;
    [Test]
    procedure DovrebbeRegistrareLeClassiCheBloccavanoMarsCity;
    [Test]
    procedure DovrebbePoterSalvareLaMappaConMoverPorteOggettiCamereEdEffetti;
    [Test]
    [TestCase('AlFotogramma1', '1,80')]
    [TestCase('AlFotogramma40', '40,90')]
    [TestCase('AlFotogramma75', '75,90')]
    [TestCase('AlFotogramma150', '150,90')]
    [TestCase('AlFotogramma260', '260,80')]
    procedure DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame, AFramesAfter: Integer);
    [Test]
    [TestCase('AlFotogramma75', '75')]
    [TestCase('AlFotogramma150', '150')]
    procedure DovrebbeRiscrivereGliStessiByteDopoIlRestore(const ASaveFrame: Integer);
    /// <summary>
    ///   What idTrigger_EntityName does in the rig, so that the saves cross it (#299): the first trigger
    ///   fires for mover1 and waits, the second swallows one activation, then fires and goes away
    /// </summary>
    [Test]
    procedure DovrebbeAttraversareITriggerPerNome;
    /// <summary>A body that moves after the load wakes who was at rest on it at the save</summary>
    [Test]
    procedure DovrebbeRisvegliareChiPoggiavaSulCorpo;
    /// <summary>
    ///   The members of idTrigger_EntityName, one by one, from an instance whose state has changed to one just spawned
    /// </summary>
    [Test]
    procedure DovrebbeRileggereICampiDelTriggerPerNome;
    [Test]
    [TestCase('ZeroLivelli', '0,0')]
    [TestCase('LivelloNegativo', '3,-1')]
    [TestCase('LivelloOltreILivelli', '3,4')]
    procedure DovrebbeRifiutareUnaLuceConLivelliFuoriDaiLimiti(const ALevels, ACurrentLevel: Integer);
    [Test]
    procedure DovrebbeRifiutareUnEffettoConPiuAzioniDiQuelleDelloSpawn;
    /// <summary>
    ///   The timeline of the rig that the saves cross (#255): at 1.25 s the phantasm holds the player (influence of
    ///   level 2, the view of mtrVision, the angle snapped to 45, the field of view going to 60) and light1 is in its
    ///   list; the radio chatter waits 0.15 s; at 2.5 s the player is in the private camera view; at the end the
    ///   influence and the camera are over
    /// </summary>
    [Test]
    procedure DovrebbeAttraversareInfluenzaRadioEVistaPrivata;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.Collision.Intf,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.D3Game.WorldSaveClasses, DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.Mover, DelphiDoom.D3Game.MoverBinary, DelphiDoom.D3Game.Door, DelphiDoom.D3Game.Trigger.Hurt,
  DelphiDoom.D3Game.Trigger.Count, DelphiDoom.D3Game.Trigger.EntityName,
  DelphiDoom.D3Game.Item, DelphiDoom.D3Game.Light, DelphiDoom.D3Game.EntityFx,
  DelphiDoom.D3Game.Camera.Anim, DelphiDoom.D3Game.Moveable, DelphiDoom.Collision.Model, DelphiDoom.Collision.Builder,
  DelphiDoom.Collision.Factory, DelphiDoom.Collision.CmFile.Writer, DelphiDoom.MapFile.Intf, DelphiDoom.MapFile.Map,
  DelphiDoom.MapFile.Factory, DelphiDoom.D3Game.SaveGame, DelphiDoom.D3Game.RestoreGame,
  DelphiDoom.D3Game.Push.Intf,
  DelphiDoom.D3Game.Target.SetInfluence, DelphiDoom.D3Game.FuncRadioChatter, DelphiDoom.D3Game.EarthQuake,
  DelphiDoom.D3Game.PhantomObjects, DelphiDoom.D3Game.Damagable, DelphiDoom.D3Game.SecurityCamera,
  DelphiDoom.D3Game.Activator;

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
  // a mover the script moves and turns, two doors of a team with their trigger, a trigger_hurt and a
  // trigger_count (map keys win over the defaults of the entityDef), a light the count toggles, items, objectives, a
  // camera that the script starts and waits for, a camera view, two effects and a spline path
  SEntities =
    '{'#10'"classname" "func_mover"'#10'"name" "mover1"'#10'"origin" "-200 -200 64"'#10'"size" "16 16 16"'#10'}'#10 +
    '{'#10'"classname" "func_door"'#10'"name" "door2"'#10'"origin" "-300 100 64"'#10'"size" "8 64 128"'#10 +
    '"angle" "90"'#10'"wait" "1"'#10'"team" "pair"'#10'}'#10 +
    '{'#10'"classname" "func_door"'#10'"name" "door3"'#10'"origin" "-300 164 64"'#10'"size" "8 64 128"'#10 +
    '"angle" "270"'#10'"wait" "1"'#10'"team" "pair"'#10'}'#10 +
    // a locked door (its AAS areas closed) that the script unlocks at 1.5 s
    '{'#10'"classname" "func_door"'#10'"name" "door4"'#10'"origin" "-450 0 64"'#10'"size" "8 64 128"'#10 +
    '"locked" "1"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_Hurt"'#10'"name" "hurt1"'#10 +
    '"origin" "400 -400 32"'#10'"size" "32 32 32"'#10'"delay" "0.5"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_Count"'#10'"name" "count1"'#10 +
    '"origin" "400 400 32"'#10'"size" "16 16 16"'#10'"count" "3"'#10'"delay" "0.2"'#10'"repeat" "1"'#10 +
    '"target" "light1"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_Fade"'#10'"name" "fade1"'#10 +
    '"origin" "400 0 32"'#10'"size" "16 16 16"'#10'}'#10 +
    '{'#10'"classname" "light"'#10'"name" "light1"'#10'"origin" "64 64 64"'#10'"levels" "3"'#10 +
    '"light_radius" "100 100 100"'#10'"color_demonic" "1 0 0"'#10'}'#10 +
    // the trigger that blocked mars_city2 and admin (#299): one that fires only for mover1 and one only for door2
    // (it swallows its first activation and fires once, then it removes itself)
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_EntityName"'#10'"name" "named1"'#10 +
    '"origin" "450 -100 32"'#10'"size" "16 16 16"'#10'"entityname" "mover1"'#10'"delay" "0.3"'#10 +
    '"random_delay" "0.2"'#10'"wait" "0.9"'#10'"random" "0.4"'#10'"target" "light2"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_EntityName"'#10'"name" "named2"'#10 +
    '"origin" "450 -150 32"'#10'"size" "16 16 16"'#10'"entityname" "door2"'#10'"triggerFirst" "1"'#10 +
    '"wait" "-1"'#10'"target" "light2"'#10'}'#10 +
    '{'#10'"classname" "light"'#10'"name" "light2"'#10'"origin" "450 -150 64"'#10'"levels" "4"'#10 +
    '"light_radius" "50 50 50"'#10'}'#10 +
    // a phantasm that turns light1 demonic, freezes the player (influence of level 2), narrows its view and snaps
    // its angle, then restores everything; a radio chatter; a teleport that holds the player in a private camera
    // view (#255)
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTarget_SetInfluence"'#10'"name" "influence1"'#10 +
    '"origin" "64 0 64"'#10'"radius" "200"'#10'"effect_lights" "1"'#10'"influenceLevel" "2"'#10'"time" "1.2"'#10 +
    '"fov" "60"'#10'"fovTime" "0.5"'#10'"effect_vision" "1"'#10'"mtrVision" "textures/vision"'#10 +
    '"visionRadius" "300"'#10'"flashIn" "0.1"'#10'"snapAngle" "45"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idFuncRadioChatter"'#10'"name" "radio1"'#10 +
    '"origin" "100 -100 16"'#10'"time" "0.7"'#10'"snd_radiochatter" "rig_shot"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idPlayerStart"'#10'"name" "tele1"'#10 +
    '"origin" "-100 -200 20"'#10'"angle" "90"'#10'"visualEffect" "0.8"'#10'"visualView" "view1"'#10'}'#10 +
    '{'#10'"classname" "item_pickup"'#10'"name" "item1"'#10'"origin" "-400 -400 16"'#10'"spin" "1"'#10 +
    '"size" "16 16 16"'#10'}'#10 +
    '{'#10'"classname" "item_pda"'#10'"name" "pda1"'#10'"origin" "-400 400 16"'#10'"size" "16 16 16"'#10'}'#10 +
    '{'#10'"classname" "item_videocd"'#10'"name" "cd1"'#10'"origin" "-450 400 16"'#10'"size" "16 16 16"'#10'}'#10 +
    '{'#10'"classname" "item_objective"'#10'"name" "objective1"'#10'"origin" "0 -450 16"'#10 +
    '"objectivetitle" "t"'#10'"screenshot" "s"'#10'}'#10 +
    '{'#10'"classname" "item_objectivecomplete"'#10'"name" "complete1"'#10'"origin" "50 -450 16"'#10 +
    '"objectivetitle" "t"'#10'}'#10 +
    '{'#10'"classname" "func_cameraanim"'#10'"name" "cam"'#10'"origin" "0 0 64"'#10'"anim" "intro"'#10 +
    '"anim intro" "cameras/intro"'#10'}'#10 +
    '{'#10'"classname" "func_cameraview"'#10'"name" "view1"'#10'"origin" "0 64 64"'#10 +
    '"attachedTo" "mover1"'#10'}'#10 +
    '{'#10'"classname" "func_fx"'#10'"name" "fx1"'#10'"origin" "0 300 16"'#10'"fx" "rig_shot_fx"'#10 +
    '"start" "1"'#10'"restart" "1.5"'#10'}'#10 +
    '{'#10'"classname" "func_fx"'#10'"name" "fx2"'#10'"origin" "0 350 16"'#10'"fx" "rig_random"'#10 +
    '"start" "1"'#10'"restart" "0.7"'#10'}'#10 +
    '{'#10'"classname" "func_splinemover"'#10'"name" "spline1"'#10'"origin" "0 0 128"'#10'}'#10 +
    // a quake that does not answer again for 15 seconds or so, and a box that shakes and flies at the player (#299)
    '{'#10'"classname" "func_earthquake"'#10'"name" "quake1"'#10'"origin" "0 0 32"'#10'"triggered" "1"'#10'}'#10 +
    '{'#10'"classname" "func_phantom_objects"'#10'"name" "phantom1"'#10'"origin" "0 0 32"'#10'"time" "0.5"'#10 +
    '"shake_time" "0.4"'#10'"end_time" "3"'#10'"target" "box2"'#10'}'#10 +
    '{'#10'"classname" "moveable_box"'#10'"name" "box2"'#10'"model" "models/box.lwo"'#10 +
    '"origin" "200 -400 32"'#10'"density" "0.5"'#10'}'#10 +
    // a pane that hides when it breaks and comes back, a camera that looks at the player and one that is destroyed
    // (#299)
    '{'#10'"classname" "func_damagable"'#10'"name" "pane1"'#10'"origin" "450 -250 32"'#10'"size" "16 16 16"'#10 +
    '"count" "0"'#10'"wait" "0.9"'#10'"health" "10"'#10'"hideWhenBroken" "1"'#10'}'#10 +
    '{'#10'"classname" "func_securitycamera"'#10'"name" "camera1"'#10'"origin" "-200 0 96"'#10 +
    '"model" "models/box.lwo"'#10'"scanDist" "600"'#10'"sightTime" "0.4"'#10'"wait" "0.5"'#10'"sweepSpeed" "1"'#10 +
    '"health" "100"'#10'}'#10 +
    '{'#10'"classname" "func_securitycamera"'#10'"name" "camera2"'#10'"origin" "-100 300 160"'#10 +
    '"model" "models/box.lwo"'#10'"sweepSpeed" "1"'#10'"health" "5"'#10'}'#10 +
    '{'#10'"classname" "target_damage"'#10'"name" "hit2"'#10'"origin" "-100 300 200"'#10'"target" "camera2"'#10 +
    '}'#10 +
    // rigid bodies that fall, bounce and come to rest (T33)
    '{'#10'"classname" "moveable_box"'#10'"name" "box1"'#10'"model" "models/box.lwo"'#10 +
    '"origin" "300 -300 160"'#10'"density" "0.5"'#10'"angles" "20 30 10"'#10'}'#10 +
    '{'#10'"classname" "item_moveable"'#10'"name" "mitem1"'#10'"model" "models/box.lwo"'#10 +
    '"origin" "-300 -300 120"'#10'"density" "0.5"'#10'"smoke_trail" "trail.prt"'#10'}'#10 +
    '{'#10'"classname" "item_moveable_pda"'#10'"name" "mpda1"'#10'"model" "models/box.lwo"'#10 +
    '"origin" "-300 300 140"'#10'"density" "0.5"'#10'}'#10 +
    // the activator the mover carries through a trigger at every trip, and one that waits for a trigger (#299)
    '{'#10'"classname" "func_activator"'#10'"name" "activator1"'#10'"origin" "-200 -200 200"'#10 +
    '"stay_on" "1"'#10'"bind" "mover1"'#10'}'#10 +
    '{'#10'"classname" "func_activator"'#10'"name" "activator2"'#10'"origin" "0 -450 200"'#10'}'#10 +
    '{'#10'"classname" "trigger_once"'#10'"spawnclass" "idTrigger_Multi"'#10'"name" "crossed1"'#10 +
    '"origin" "-200 -150 200"'#10'"size" "16 16 16"'#10'"noClient" "1"'#10'"wait" "0.5"'#10 +
    '"target" "light3"'#10'}'#10 +
    '{'#10'"classname" "light"'#10'"name" "light3"'#10'"origin" "-200 -100 200"'#10'"levels" "4"'#10 +
    '"light_radius" "50 50 50"'#10'}'#10;
  SScript = 'scriptEvent void activate( entity activator );'#10 +
    'scriptEvent void moveToPos( vector pos );'#10 +
    'scriptEvent void rotateOnce( vector angles );'#10 +
    'scriptEvent void time( float time );'#10 +
    'scriptEvent void accelTime( float time );'#10 +
    'scriptEvent void open();'#10 +
    'scriptEvent void close();'#10 +
    'scriptEvent void start();'#10 +
    'scriptEvent void lock( float locked );'#10 +
    'void unlock() {'#10 +
    '  sys.wait( 1.5 );'#10 +
    '  $door4.lock( 0 );'#10 +
    '}'#10 +
    'void influences() {'#10 +
    '  sys.wait( 0.5 );'#10 +
    '  $quake1.activate( $player1 );'#10 +
    '  $phantom1.activate( $player1 );'#10 +
    '  $pane1.activate( $player1 );'#10 +
    '  $hit2.activate( $player1 );'#10 +
    '  sys.wait( 0.4 );'#10 +
    '  $influence1.activate( $player1 );'#10 +
    '  $radio1.activate( $player1 );'#10 +
    '  sys.wait( 1.4 );'#10 +
    '  $tele1.activate( $player1 );'#10 +
    '}'#10 +
    'void cams() {'#10 +
    '  sys.wait( 1.1 );'#10 +
    '  $cam.start();'#10 +
    '  sys.waitFor( $cam );'#10 +
    '}'#10 +
    'void main() {'#10 +
    '  thread cams();'#10 +
    '  thread unlock();'#10 +
    '  thread influences();'#10 +
    '  while ( 1 ) {'#10 +
    '    $mover1.time( 0.6 );'#10 +
    '    $mover1.moveToPos( ''-200 -100 64'' );'#10 +
    '    $mover1.rotateOnce( ''0 90 0'' );'#10 +
    '    sys.waitFor( $mover1 );'#10 +
    '    $door2.open();'#10 +
    '    $count1.activate( $mover1 );'#10 +
    '    $hurt1.activate( $mover1 );'#10 +
    '    $named1.activate( $mover1 );'#10 +
    '    if ( $named2 ) {'#10 +
    '      $named2.activate( $door2 );'#10 +
    '    }'#10 +
    '    sys.wait( 0.4 );'#10 +
    '    $mover1.accelTime( 0.2 );'#10 +
    '    $mover1.moveToPos( ''-200 -200 64'' );'#10 +
    '    sys.waitFor( $mover1 );'#10 +
    '    $door2.close();'#10 +
    '    $count1.activate( $mover1 );'#10 +
    '  }'#10 +
    '}'#10;

function Bits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := ' ' + IntToHex(PCardinal(@LValue)^, 8);
end;

function AnimText: AnsiString;
var
  LIndex: Integer;
begin
  // 30 frames at 24 a second: the camera moves along x and narrows
  Result := 'MD5Version 10'#10'commandline ""'#10'numFrames 30'#10'frameRate 24'#10'numCuts 0'#10'cuts {'#10 +
    '}'#10'camera {'#10;
  for LIndex := 0 to 29 do
    Result := Result + AnsiString(Format('( %d 0 64 ) ( 0 0 0 ) %d'#10, [LIndex * 10, 90 - (LIndex mod 5) * 10]));
  Result := Result + '}'#10;
end;

class function TTestD3GameSaveWorldClasses.CreateRig: TD3SavePlayerRig;
begin
  Result := TD3SavePlayerRig.Create(SRoom + SEntities, SScript, TArray<AnsiString>.Create('cameras/intro.md5camera',
    'models/box.cm'), TArray<AnsiString>.Create(AnimText, BoxModelFile));
end;

// the .cm of a box of side 16 around the origin, written by the collision library (as the tests of idMoveable)
class function TTestD3GameSaveWorldClasses.BoxModelFile: AnsiString;
const
  SPlanes: array[0..5] of AnsiString = ('1 0 0 -8', '-1 0 0 -8', '0 1 0 -8', '0 -1 0 -8', '0 0 1 -8', '0 0 -1 -8');
var
  LRig: TD3MapRig;
  LReader: IMapFileReader;
  LMap: TMapFile;
  LBuilder: TCollisionModelBuilder;
  LModel: TCollisionModel;
  LText: AnsiString;
  LIndex: Integer;
begin
  LText := 'Version 2'#10'{'#10'"classname" "func_static"'#10'"name" "models/box.lwo"'#10'{'#10'brushDef3'#10'{'#10;
  for LIndex := Low(SPlanes) to High(SPlanes) do
    LText := LText + '( ' + SPlanes[LIndex] + ' ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  LText := LText + '}'#10'}'#10'}'#10;
  LRig := TD3MapRig.Create;
  try
    LReader := TMapFileFactory.CreateReader(LRig.Scripts.Files, LRig.Scripts.Log);
    LMap := LReader.ParseText(LText, 'box');
    try
      LBuilder := TCollisionFactory.CreateBuilder(nil);
      try
        LModel := LBuilder.BuildFromEntity(LMap.GetEntity(0), LRig.Catalog, 0);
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
  finally
    LRig.Free;
  end;
end;

class function TTestD3GameSaveWorldClasses.CreateClasses(const ARig: TD3MapRig): ID3SaveClasses;
var
  LTable: TD3SaveClassTable;
begin
  LTable := TD3SaveClassTable.Create(ARig.Classes);
  Result := LTable;
  TD3WorldSaveClasses.RegisterClasses(LTable);
  // the point where the player starts in the rig: an idEntity with nothing of its own
  LTable.RegisterClass('idPlainStart', nil, nil);
end;

class procedure TTestD3GameSaveWorldClasses.SaveTo(const ARig: TD3MapRig; const AStream: TStream);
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

class procedure TTestD3GameSaveWorldClasses.RestoreFrom(const ARig: TD3MapRig; const AStream: TStream);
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

class function TTestD3GameSaveWorldClasses.Digest(const ARig: TD3MapRig): string;
var
  LNumber, LTime: Integer;
  LEntity: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LRow: Integer;
  LPlayer: TD3Player;
  LColor: TIdVec4;
  LCamera: TD3Entity;
  LInfluenceEntity: TD3Entity;
  LPrivateCamera: TD3Entity;
begin
  LCamera := ARig.Game.GetCamera;
  // a number of gameLocal.random every frame: the seed of the generator goes through the save
  Result := Format('time %d frame %d random %d threads %d cinematic %d camera %d', [ARig.Game.Time,
    ARig.Game.FrameNum, ARig.Game.RandomInt(1000000), ARig.Scripts.Machine.NumThreads,
    Ord(ARig.Game.InCinematic), Ord(Assigned(LCamera))]);
  for LNumber := 0 to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := ARig.Game.Entities[LNumber];
    if not Assigned(LEntity) then
      Continue;
    LOrigin := LEntity.GetPhysics.GetOrigin;
    LAxis := LEntity.GetPhysics.GetAxis;
    Result := Result + Format(' | %d %s %d %d %d %d', [LNumber, string(LEntity.GetClassname), LEntity.ThinkFlags,
      LEntity.Health, Ord(LEntity.IsHidden), LEntity.GetPhysics.GetContents]) +
      Bits(LOrigin.X) + Bits(LOrigin.Y) + Bits(LOrigin.Z);
    for LRow := 0 to 2 do
      Result := Result + Bits(LAxis.Rows[LRow].X) + Bits(LAxis.Rows[LRow].Y) + Bits(LAxis.Rows[LRow].Z);
    if LEntity is TD3Mover then
      Result := Result + Format(' mover %d %d %d', [Ord(TD3Mover(LEntity).LastCommand),
        Ord(TD3Mover(LEntity).Move.Stage), TD3Mover(LEntity).MoveThread]);
    if LEntity is TD3MoverBinary then
      Result := Result + Format(' binary %d %d %d', [Ord(TD3MoverBinary(LEntity).MoverState),
        TD3MoverBinary(LEntity).StateStartTime, TD3MoverBinary(LEntity).MoveThread]);
    if LEntity is TD3Door then
      Result := Result + Format(' trigger %d aas %d', [Ord(Assigned(TD3Door(LEntity).Trigger)),
        Ord(TD3Door(LEntity).AasAreaClosed)]);
    if LEntity is TD3TriggerHurt then
      Result := Result + Format(' hurt %d %d', [Ord(TD3TriggerHurt(LEntity).IsOn), TD3TriggerHurt(LEntity).NextTime]);
    if LEntity is TD3TriggerCount then
      Result := Result + Format(' count %d %d', [TD3TriggerCount(LEntity).Count, TD3TriggerCount(LEntity).Goal]);
    if LEntity is TD3TriggerEntityName then
      Result := Result + Format(' entityname %d %d', [TD3TriggerEntityName(LEntity).NextTriggerTime,
        Ord(TD3TriggerEntityName(LEntity).TriggerFirst)]);
    if LEntity is TD3Light then
    begin
      LColor := LEntity.GetColor;
      Result := Result + Format(' light %d', [TD3Light(LEntity).CurrentLevel]) + Bits(LColor.X);
    end;
    if LEntity is TD3Item then
      Result := Result + Format(' item %d', [Ord(TD3Item(LEntity).CanPickUp)]);
    if LEntity is TD3EntityFx then
      Result := Result + Format(' fx %d', [TD3EntityFx(LEntity).Started]);
    if LEntity is TD3CameraAnim then
      Result := Result + Format(' cam %d %d', [TD3CameraAnim(LEntity).StartTime, TD3CameraAnim(LEntity).ThreadNum]);
    if LEntity is TD3TargetSetInfluence then
      Result := Result + Format(' influence %d %d', [Ord(TD3TargetSetInfluence(LEntity).RestoreOnTrigger),
        TD3TargetSetInfluence(LEntity).LightList.Count]) + Bits(TD3TargetSetInfluence(LEntity).Delay);
    if LEntity is TD3EarthQuake then
      Result := Result + Format(' quake %d', [TD3EarthQuake(LEntity).NextTriggerTime]);
    if LEntity is TD3PhantomObjects then
      for LTime in TD3PhantomObjects(LEntity).TargetTimes do
        Result := Result + Format(' phantom %d', [LTime]);
    if LEntity is TD3Damagable then
      Result := Result + Format(' damagable %d %d', [TD3Damagable(LEntity).Count,
        TD3Damagable(LEntity).NextTriggerTime]);
    if LEntity is TD3SecurityCamera then
      Result := Result + Format(' security %d %d %d', [Ord(TD3SecurityCamera(LEntity).AlertMode),
        Ord(TD3SecurityCamera(LEntity).Sweeping), Ord(Assigned(TD3SecurityCamera(LEntity).Body))]);
    if LEntity is TD3Activator then
      Result := Result + Format(' activator %d', [Ord(TD3Activator(LEntity).StayOn)]);
    if LEntity is TD3FuncRadioChatter then
      Result := Result + ' radio' + Bits(TD3FuncRadioChatter(LEntity).Time);
  end;
  LPlayer := ARig.Game.GetLocalPlayer as TD3Player;
  LInfluenceEntity := LPlayer.Influence.Entity;
  LPrivateCamera := LPlayer.PrivateCameraView;
  Result := Result + ' | player' + Bits(LPlayer.Movement.Physics.PlayerGetOrigin.X) +
    Bits(LPlayer.Movement.Physics.PlayerGetOrigin.Y) + Bits(LPlayer.Movement.Physics.PlayerGetOrigin.Z) +
    Bits(LPlayer.View.FirstPersonViewOrigin.X) + Bits(LPlayer.View.FirstPersonViewOrigin.Y) +
    Bits(LPlayer.ViewAngles.Yaw) +
    Format(' influence %d %s %d private %d mask %d', [LPlayer.GetInfluenceLevel, string(LPlayer.Influence.Material),
    Ord(Assigned(LInfluenceEntity)), Ord(Assigned(LPrivateCamera)), LPlayer.ButtonMask]) +
    Bits(LPlayer.Influence.Fov) + Bits(LPlayer.Influence.Radius);
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeRegistrareLeClassiCheBloccavanoMarsCity;
var
  LRig: TD3SavePlayerRig;
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
  LName: AnsiString;
begin
  LRig := CreateRig;
  try
    LTable := TD3SaveClassTable.Create(LRig.Rig.Classes);
    LClasses := LTable;
    TD3WorldSaveClasses.RegisterClasses(LTable);
    for LName in TArray<AnsiString>.Create('idMover', 'idDoor', 'idTrigger_Fade', 'idTrigger_Hurt', 'idTrigger_Count',
      'idSplinePath', 'idItem', 'idPDAItem', 'idVideoCDItem', 'idObjective', 'idObjectiveComplete', 'idCameraView',
      'idCameraAnim', 'idEntityFx', 'idAnimatedEntity', 'idAFAttachment', 'idAnimated', 'idAFEntity_Generic',
      'idMoveable', 'idMoveableItem', 'idMoveablePDAItem', 'idActor', 'idAI', 'idTrigger_EntityName',
      'idEarthQuake', 'idPhantomObjects', 'idPlat', 'idRiser', 'idTrigger_Timer', 'idFuncSplat',
      'idVacuumSeparatorEntity', 'idDamagable', 'idSecurityCamera', 'idActivator',
      'idAI_Vagary') do
      Assert.IsTrue(LTable.IsSaveable(LRig.Rig.Classes.GetClass(LName)), string(LName));
  finally
    LClasses := nil;
    LRig.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbePoterSalvareLaMappaConMoverPorteOggettiCamereEdEffetti;
var
  LRig: TD3SavePlayerRig;
  LSaver: TD3GameSaveGame;
begin
  LRig := CreateRig;
  try
    LRig.Frames(3);
    LSaver := TD3GameSaveGame.Create(LRig.Rig.Game, CreateClasses(LRig.Rig), LRig.Rig.Scripts.Machine);
    try
      // Length is a NativeInt at 64 bit
      Assert.AreEqual(0, Integer(Length(LSaver.UnsavedClasses)), 'classes that cannot be saved');
    finally
      LSaver.Free;
    end;
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeProseguireComeUnaCorsaSenzaInterruzione(const ASaveFrame,
  AFramesAfter: Integer);
var
  LReference: TD3SavePlayerRig;
  LSaved: TD3SavePlayerRig;
  LRestored: TD3SavePlayerRig;
  LExpected: TStringList;
  LStream: TMemoryStream;
  LFrame: Integer;
begin
  LExpected := TStringList.Create;
  LStream := TMemoryStream.Create;
  LReference := nil;
  LSaved := nil;
  LRestored := nil;
  try
    // the run with no interruption
    LReference := CreateRig;
    LReference.Frames(ASaveFrame);
    for LFrame := 1 to AFramesAfter do
    begin
      LReference.Frames(1);
      LExpected.Add(Digest(LReference.Rig));
    end;
    // the same frames, saved, then restored into a game made again from nothing (map, then the player)
    LSaved := CreateRig;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved.Rig, LStream);
    FreeAndNil(LSaved);
    LRestored := CreateRig;
    RestoreFrom(LRestored.Rig, LStream);
    LRestored.Frame := ASaveFrame;
    for LFrame := 1 to AFramesAfter do
    begin
      LRestored.Frames(1);
      Assert.AreEqual(LExpected[LFrame - 1], Digest(LRestored.Rig), Format('frame %d after the save', [LFrame]));
    end;
  finally
    LRestored.Free;
    LSaved.Free;
    LReference.Free;
    LStream.Free;
    LExpected.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeRiscrivereGliStessiByteDopoIlRestore(const ASaveFrame: Integer);
var
  LSaved: TD3SavePlayerRig;
  LRestored: TD3SavePlayerRig;
  LFirst: TMemoryStream;
  LSecond: TMemoryStream;
begin
  LFirst := TMemoryStream.Create;
  LSecond := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := CreateRig;
    LSaved.Frames(ASaveFrame);
    SaveTo(LSaved.Rig, LFirst);
    LRestored := CreateRig;
    RestoreFrom(LRestored.Rig, LFirst);
    SaveTo(LRestored.Rig, LSecond);
    Assert.AreEqual<Int64>(LFirst.Size, LSecond.Size, 'size');
    Assert.IsTrue(CompareMem(LFirst.Memory, LSecond.Memory, LFirst.Size), 'the bytes of the two saves');
  finally
    LRestored.Free;
    LSaved.Free;
    LSecond.Free;
    LFirst.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeRisvegliareChiPoggiavaSulCorpo;
const
  REST_FRAMES = 400;
  PUSH: TIdVec3 = (X: 0; Y: 0; Z: 200000);
var
  LSaved, LRestored: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LBelow, LAbove: TD3Entity;
  LBody: ID3PushBody;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LRestored := nil;
  try
    LSaved := CreateRig;
    LSaved.Frames(REST_FRAMES);
    LBelow := LSaved.Rig.Game.FindEntity('box1');
    LAbove := LSaved.Rig.Game.FindEntity('mitem1');
    Assert.IsTrue(LAbove.IsAtRest and LBelow.IsAtRest, 'both at rest at the save');
    LBelow.AddContactEntity(LAbove);
    SaveTo(LSaved.Rig, LStream);
    LRestored := CreateRig;
    RestoreFrom(LRestored.Rig, LStream);
    LRestored.Frame := REST_FRAMES;
    LBelow := LRestored.Rig.Game.FindEntity('box1');
    LAbove := LRestored.Rig.Game.FindEntity('mitem1');
    Assert.IsTrue(LAbove.IsAtRest, 'at rest after the load');
    // the contacts are saved too: a mover below would ask them who stands on it before the next step
    Assert.IsTrue(Supports(LAbove.GetPhysics, ID3PushBody, LBody) and LBody.IsGroundEntity(D3_ENTITYNUM_WORLD),
      'on the floor after the load');
    LBody := nil;
    LBelow.ApplyImpulse(0, LBelow.GetPhysics.GetOrigin, PUSH);
    // the step of the body below alone: in a frame the other one would fall at rest again
    LBelow.GetPhysics.Evaluate(D3_USERCMD_MSEC, LRestored.Rig.Game.Time + D3_USERCMD_MSEC);
    Assert.IsFalse(LAbove.IsAtRest, 'awake with the body below');
  finally
    LRestored.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeAttraversareITriggerPerNome;
var
  LRig: TD3SavePlayerRig;
  LNamed: TD3TriggerEntityName;
begin
  LRig := CreateRig;
  try
    LNamed := LRig.Rig.Game.FindEntity('named1') as TD3TriggerEntityName;
    Assert.IsTrue((LRig.Rig.Game.FindEntity('named2') as TD3TriggerEntityName).TriggerFirst, 'triggerFirst');
    LRig.Frames(75);
    Assert.IsTrue(LNamed.NextTriggerTime > 0, 'named1 fired for mover1');
    Assert.IsFalse((LRig.Rig.Game.FindEntity('named2') as TD3TriggerEntityName).TriggerFirst,
      'the first activation is swallowed');
    // the second turn of the loop of the script, before the last save of the cases (frame 260)
    LRig.Frames(185);
    Assert.IsNull(LRig.Rig.Game.FindEntity('named2'), 'wait -1: fired once and removed');
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeRileggereICampiDelTriggerPerNome;
var
  LSaved: TD3SavePlayerRig;
  LFresh: TD3SavePlayerRig;
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
  LNamed: TD3TriggerEntityName;
  LNamedFresh: TD3TriggerEntityName;
begin
  LStream := TMemoryStream.Create;
  LSaved := nil;
  LFresh := nil;
  try
    LSaved := CreateRig;
    LSaved.Frames(75);
    LNamed := LSaved.Rig.Game.FindEntity('named1') as TD3TriggerEntityName;
    LSave := TD3SaveGame.Create(LStream, CreateClasses(LSaved.Rig), nil, nil);
    TD3TriggerEntityName.SaveClass(LNamed, LSave);
    LSave := nil;
    LStream.Position := 0;
    LFresh := CreateRig;
    // named2 has other values in every key
    LNamedFresh := LFresh.Rig.Game.FindEntity('named2') as TD3TriggerEntityName;
    LRestore := TD3RestoreGame.Create(LStream, CreateClasses(LFresh.Rig), nil, nil, nil);
    TD3TriggerEntityName.RestoreClass(LNamedFresh, LRestore);
    LRestore := nil;
    Assert.AreEqual<Int64>(LStream.Size, LStream.Position, 'every byte is read');
    Assert.AreEqual(Single(0.9), LNamedFresh.Wait, 'wait');
    Assert.AreEqual(Single(0.4), LNamedFresh.Random, 'random');
    Assert.AreEqual(Single(0.3), LNamedFresh.Delay, 'delay');
    Assert.AreEqual(Single(0.2), LNamedFresh.RandomDelay, 'random_delay');
    Assert.AreEqual(LNamed.NextTriggerTime, LNamedFresh.NextTriggerTime, 'nextTriggerTime');
    Assert.IsFalse(LNamedFresh.TriggerFirst, 'triggerFirst');
    Assert.AreEqual(AnsiString('mover1'), LNamedFresh.EntityName, 'entityname');
  finally
    LFresh.Free;
    LSaved.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeRifiutareUnaLuceConLivelliFuoriDaiLimiti(const ALevels,
  ACurrentLevel: Integer);
var
  LRig: TD3SavePlayerRig;
  LLight: TD3Entity;
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LWalk: ID3RestoreGame;
  LIndex: Integer;
  LPosition: Int64;
  LValue: Integer;
  LMessage: string;
begin
  LStream := TMemoryStream.Create;
  LRig := CreateRig;
  try
    LRig.Frames(3);
    LLight := LRig.Rig.Game.FindEntity('light1');
    Assert.IsTrue(LLight is TD3Light, 'light1');
    LSave := TD3SaveGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil);
    TD3Light.SaveClass(LLight, LSave);
    LSave := nil;
    // the place of levels and currentLevel, walked as idLight::Restore reads them
    LStream.Position := 0;
    LWalk := TD3RestoreGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil, nil);
    LWalk.ReadVec3;
    LWalk.ReadBool;
    for LIndex := 1 to 7 do
      LWalk.ReadVec3;
    for LIndex := 0 to D3_MAX_SHADER_PARMS - 1 do
      LWalk.ReadFloat;
    LWalk.ReadBool;
    LWalk.ReadBool;
    LWalk.ReadBool;
    LWalk.ReadMaterial;
    LPosition := LStream.Position;
    Assert.AreEqual(3, LWalk.ReadInt, 'the levels of the map');
    LWalk := nil;
    LStream.Position := LPosition;
    LValue := ALevels;
    LStream.WriteBuffer(LValue, SizeOf(LValue));
    LValue := ACurrentLevel;
    LStream.WriteBuffer(LValue, SizeOf(LValue));
    LStream.Position := 0;
    LMessage := '';
    try
      LWalk := TD3RestoreGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil, nil);
      TD3Light.RestoreClass(LLight, LWalk);
    except
      on E: ED3GameException do
        LMessage := E.Message;
    end;
    Assert.Contains(LMessage, 'invalid level');
  finally
    LRig.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeRifiutareUnEffettoConPiuAzioniDiQuelleDelloSpawn;
const
  // started, nextTriggerTime and the flag of the effect come before the number of the actions
  COUNT_POSITION = 9;
var
  LRig: TD3SavePlayerRig;
  LFx: TD3Entity;
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
  LCount: Integer;
  LDelay: Single;
  LStart: Integer;
  LFlags: Cardinal;
  LMessage: string;
begin
  LStream := TMemoryStream.Create;
  LRig := CreateRig;
  try
    LRig.Frames(3);
    LFx := LRig.Rig.Game.FindEntity('fx1');
    Assert.IsTrue(LFx is TD3EntityFx, 'fx1');
    LSave := TD3SaveGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil);
    TD3EntityFx.SaveClass(LFx, LSave);
    LSave := nil;
    // one action more than the effect has, at the end of the save (delay, start, four flags without a model)
    LStream.Position := COUNT_POSITION;
    LStream.ReadBuffer(LCount, SizeOf(LCount));
    Assert.IsTrue(LCount > 0, 'the actions of the effect');
    Inc(LCount);
    LStream.Position := COUNT_POSITION;
    LStream.WriteBuffer(LCount, SizeOf(LCount));
    LStream.Position := LStream.Size;
    LDelay := 0;
    LStart := -1;
    LFlags := 0;
    LStream.WriteBuffer(LDelay, SizeOf(LDelay));
    LStream.WriteBuffer(LStart, SizeOf(LStart));
    LStream.WriteBuffer(LFlags, SizeOf(LFlags));
    LStream.Position := 0;
    LMessage := '';
    try
      LRestore := TD3RestoreGame.Create(LStream, CreateClasses(LRig.Rig), nil, nil, nil);
      TD3EntityFx.RestoreClass(LFx, LRestore);
    except
      on E: ED3GameException do
        LMessage := E.Message;
    end;
    Assert.Contains(LMessage, 'actions do not fit');
  finally
    LRig.Free;
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveWorldClasses.DovrebbeAttraversareInfluenzaRadioEVistaPrivata;
var
  LRig: TD3SavePlayerRig;
  LPlayer: TD3Player;
  LInfluence: TD3TargetSetInfluence;
begin
  LRig := CreateRig;
  try
    LPlayer := LRig.Rig.Game.GetLocalPlayer as TD3Player;
    LInfluence := LRig.Rig.Game.FindEntity('influence1') as TD3TargetSetInfluence;
    LRig.Frames(75);
    Assert.AreEqual(1, LInfluence.LightList.Count, 'light1 has color_demonic');
    Assert.AreEqual(2, LPlayer.GetInfluenceLevel, 'the influence of level 2');
    Assert.AreEqual(AnsiString('textures/vision'), LPlayer.Influence.Material, 'mtrVision');
    Assert.IsTrue(LPlayer.Influence.Entity = LInfluence, 'the entity of the view, with visionRadius');
    Assert.AreEqual(Double(45), Double(LPlayer.ViewAngles.Yaw), 0.001, 'snapAngle');
    Assert.IsTrue((LPlayer.Influence.Fov >= 60) and (LPlayer.Influence.Fov < 90), 'the field of view toward 60');
    Assert.AreEqual(Double(0.15), Double((LRig.Rig.Game.FindEntity('radio1') as TD3FuncRadioChatter).Time), 0.0001,
      'the radio waits the sound (no sample: 0) and 150 ms');
    LRig.Frames(75);
    Assert.AreEqual(0, LPlayer.GetInfluenceLevel, 'restored after time');
    Assert.AreEqual(Single(0), LPlayer.Influence.Fov, 'no field of view of the influence');
    Assert.IsTrue(LPlayer.PrivateCameraView = LRig.Rig.Game.FindEntity('view1'), 'the private camera view');
    Assert.IsTrue(LPlayer.IsHidden, 'the player hides in the private camera view');
    LRig.Frames(110);
    Assert.IsNull(LPlayer.PrivateCameraView, 'out of the teleporter');
    Assert.IsFalse(LPlayer.IsHidden, 'shown again');
  finally
    LRig.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveWorldClasses);

end.
