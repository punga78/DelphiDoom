{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the fades of the view, the   }
{  fades of the sound classes and the skins in a game of the composition root  }
{  (synthetic data): trigger_fade, the flashes of the teleports,               }
{  target_fadesoundclass, setSkin of an entity and of the weapon, the save     }
{  in the middle of a fade                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ViewFadesGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Composition,
  DelphiDoom.D3Game.Player, DelphiDoom.Tests.IdLib.Fakes, DelphiDoom.Tests.D3Game.FakeFadeSoundWorld;

type
  /// <summary>
  ///   The fades and the skins in the game; the expected values are read from Trigger.cpp (idTrigger_Fade),
  ///   Misc.cpp (Event_TeleportStage), Player.cpp (Event_ExitTeleporter), Target.cpp (idTarget_FadeSoundClass),
  ///   Entity.cpp and Weapon.cpp (Event_SetSkin)
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameViewFadesGame = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FSound: TD3FakeFadeSoundWorld;
    FSoundRef: IInterface;
    function Load: TD3GameComposition;
    procedure Frames(const AComposition: TD3GameComposition; const ACount: Integer);
    function Entity(const AComposition: TD3GameComposition; const AName: AnsiString): TD3Entity;
    procedure Activate(const AComposition: TD3GameComposition; const AName: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The bug of the port: the local player of idTrigger_Fade was always missing</summary>
    [Test]
    procedure UnTriggerFadeDovrebbeSfumareLaVistaEPoiAttivareIBersagli;
    [Test]
    procedure IlTeletrasportoConVisualFxDovrebbeLampeggiareEAbbassareIlSuono;
    [Test]
    procedure LUscitaDalTeletrasportoDovrebbeLampeggiare;
    [Test]
    procedure TargetFadeSoundClassDovrebbeSfumareLaClasseERimettereIlVolume;
    [Test]
    procedure SetSkinDovrebbeCambiareLaSkinDiUnEntita;
    [Test]
    procedure SetSkinDellArmaDovrebbeValereAncheperIlModelloDelMondo;
    [Test]
    procedure IlSalvataggioAMetaDiUnFadeDovrebbeProseguireComeLaCorsaIntera;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.D3Game.Weapon, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData;

const
  SMapName = 'maps/a';
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef info_player_teleport { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef trigger_fade { "spawnclass" "idTrigger_Fade" }'#10 +
    'entityDef target_fadesoundclass { "spawnclass" "idTarget_FadeSoundClass" }'#10 +
    'entityDef func_static { "spawnclass" "idStaticEntity" }'#10 +
    'entityDef damage_telefrag { "damage" "1000" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10;
  // the flash of mars_city1 (fredflash, fredflashend): white at 0.8 in 0.1 s, then nothing
  SEntities: AnsiString =
    '{'#10'"classname" "trigger_fade"'#10'"name" "flash1"'#10'"origin" "0 0 32"'#10 +
    '"fadeColor" "1 1 1 .8"'#10'"fadeTime" ".1"'#10'"target" "flashend"'#10'}'#10 +
    '{'#10'"classname" "trigger_fade"'#10'"name" "flashend"'#10'"origin" "0 0 48"'#10 +
    '"fadeColor" "0 0 0 0"'#10'"fadeTime" ".1"'#10'}'#10 +
    '{'#10'"classname" "trigger_fade"'#10'"name" "slow1"'#10'"origin" "0 0 64"'#10 +
    '"fadeColor" "0 0 0 1"'#10'"fadeTime" "2"'#10'}'#10 +
    '{'#10'"classname" "info_player_teleport"'#10'"name" "tele3"'#10'"origin" "300 300 0"'#10'"visualFx" "1"'#10 +
    '"teleportDelay" "0.5"'#10'}'#10 +
    '{'#10'"classname" "info_player_teleport"'#10'"name" "tele4"'#10'"origin" "-300 -300 0"'#10 +
    '"visualEffect" "1"'#10'"visualView" "tele3"'#10'}'#10 +
    '{'#10'"classname" "target_fadesoundclass"'#10'"name" "fadesound1"'#10'"origin" "0 0 80"'#10 +
    '"fadeClass" "2"'#10'"fadeDB" "10"'#10'"fadeTime" "1.5"'#10'"fadeDuration" "0.5"'#10'}'#10 +
    '{'#10'"classname" "func_static"'#10'"name" "static1"'#10'"origin" "0 200 16"'#10 +
    '"skin" "skins/first"'#10'}'#10;
  SETTLE_FRAMES = 10;

procedure TTestD3GameViewFadesGame.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', SDecls);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FSound := TD3FakeFadeSoundWorld.Create;
  FSoundRef := FSound;
end;

procedure TTestD3GameViewFadesGame.TearDown;
begin
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FSoundRef := nil;
  FLogRef := nil;
  FFilesRef := nil;
end;

function TTestD3GameViewFadesGame.Load: TD3GameComposition;
begin
  Result := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars, nil, FSound);
  Result.Loader.LoadMap(SMapName);
  Frames(Result, SETTLE_FRAMES);
end;

procedure TTestD3GameViewFadesGame.Frames(const AComposition: TD3GameComposition; const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    AComposition.Runner.RunFrame(1);
end;

function TTestD3GameViewFadesGame.Entity(const AComposition: TD3GameComposition;
  const AName: AnsiString): TD3Entity;
begin
  Result := AComposition.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName));
end;

procedure TTestD3GameViewFadesGame.Activate(const AComposition: TD3GameComposition; const AName: AnsiString);
begin
  Entity(AComposition, AName).ProcessEntityEvent(AComposition.Game.GetEvents.Activate,
    AComposition.Game.GetLocalPlayer);
end;

procedure TTestD3GameViewFadesGame.UnTriggerFadeDovrebbeSfumareLaVistaEPoiAttivareIBersagli;
var
  LGame: TD3GameComposition;
  LPlayer: TD3Player;
  LStart: Integer;
begin
  LGame := Load;
  try
    LPlayer := LGame.Game.GetLocalPlayer as TD3Player;
    LStart := LGame.Game.Time;
    Activate(LGame, 'flash1');
    Assert.AreEqual(1, LPlayer.View.Fading.Fades, 'the fade of flash1');
    Assert.AreEqual(Single(0.8), LPlayer.View.Fading.FadeToColor.W);
    Assert.AreEqual(LStart + 100, LPlayer.View.Fading.FadeTime, 'SEC2MS( fadeTime )');
    Frames(LGame, 3);
    Assert.IsTrue(LPlayer.View.Fading.FadeColor.W > 0, 'the view goes white');
    // EV_ActivateTargets after fadeTime: flashend fades back to nothing
    while LGame.Game.Time <= LStart + 100 do
      Frames(LGame, 1);
    Frames(LGame, 1);
    Assert.AreEqual(2, LPlayer.View.Fading.Fades, 'flashend activated by flash1');
    Assert.AreEqual(Single(0), LPlayer.View.Fading.FadeToColor.W);
    Frames(LGame, 10);
    Assert.AreEqual(0, LPlayer.View.Fading.FadeTime, 'the fade is over');
    Assert.AreEqual(Single(0), LPlayer.View.Fading.FadeColor.W);
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameViewFadesGame.IlTeletrasportoConVisualFxDovrebbeLampeggiareEAbbassareIlSuono;
var
  LGame: TD3GameComposition;
  LPlayer: TD3Player;
  LStart: Integer;
begin
  LGame := Load;
  try
    LPlayer := LGame.Game.GetLocalPlayer as TD3Player;
    LStart := LGame.Game.Time;
    FSound.Fades.Clear;
    Activate(LGame, 'tele3');
    Assert.AreEqual(1, LPlayer.View.Fading.Flashes, 'playerView.Flash( colorWhite, 125 )');
    Assert.AreEqual(LStart + 125, LPlayer.View.Fading.FadeTime);
    Assert.AreEqual('0 -20 0.5', FSound.Fades.Text.Trim, 'the world sounds down by 20 dB over teleportDelay');
    while LGame.Game.Time < LStart + 500 do
      Frames(LGame, 1);
    Frames(LGame, 1);
    Assert.AreEqual('0 -20 0.5'#13#10'0 0 0.25', FSound.Fades.Text.Trim, 'back in a quarter of a second');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameViewFadesGame.LUscitaDalTeletrasportoDovrebbeLampeggiare;
var
  LGame: TD3GameComposition;
  LPlayer: TD3Player;
  LIndex: Integer;
begin
  LGame := Load;
  try
    LPlayer := LGame.Game.GetLocalPlayer as TD3Player;
    // visualEffect: the player waits in the view for a second, then exits the teleporter
    Activate(LGame, 'tele4');
    Assert.AreEqual(0, LPlayer.View.Fading.Flashes, 'not yet');
    for LIndex := 1 to 80 do
      Frames(LGame, 1);
    Assert.AreEqual(1, LPlayer.View.Fading.Flashes, 'playerView.Flash( colorWhite, 120 ) of Event_ExitTeleporter');
    Assert.IsTrue(LPlayer.View.Fading.FadeFromColor.X = 1, 'from white');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameViewFadesGame.TargetFadeSoundClassDovrebbeSfumareLaClasseERimettereIlVolume;
var
  LGame: TD3GameComposition;
  LStart: Integer;
begin
  LGame := Load;
  try
    FSound.Fades.Clear;
    LStart := LGame.Game.Time;
    Activate(LGame, 'fadesound1');
    // no fadeIn: down by fadeDB
    Assert.AreEqual('2 -10 1.5', FSound.Fades.Text.Trim);
    while LGame.Game.Time < LStart + 500 do
      Frames(LGame, 1);
    Frames(LGame, 1);
    // EV_RestoreVolume after fadeDuration: the class 0 to fadeDB, as the original
    Assert.AreEqual('2 -10 1.5'#13#10'0 10 1.5', FSound.Fades.Text.Trim);
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameViewFadesGame.SetSkinDovrebbeCambiareLaSkinDiUnEntita;
var
  LGame: TD3GameComposition;
  LStatic: TD3Entity;
begin
  LGame := Load;
  try
    LStatic := Entity(LGame, 'static1');
    Assert.AreEqual(AnsiString('skins/first'), LStatic.CustomSkin, 'the key skin at the spawn');
    LStatic.SetSkin('skins/second');
    Assert.AreEqual(AnsiString('skins/second'), LStatic.CustomSkin);
    Assert.AreEqual(AnsiString('skins/first'), LStatic.SpawnArgs.GetString('skin'), 'the key does not change');
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameViewFadesGame.SetSkinDellArmaDovrebbeValereAncheperIlModelloDelMondo;
var
  LGame: TD3GameComposition;
  LWeapon: TD3Weapon;
begin
  LGame := Load;
  try
    Assert.IsTrue(Entity(LGame, 'player1_weapon') is TD3Weapon, 'the weapon of the player');
    LWeapon := TD3Weapon(Entity(LGame, 'player1_weapon'));
    Assert.IsNotNull(LWeapon.GetWorldModel, 'its world model');
    LWeapon.EventSetSkin('skins/flashlight_on');
    Assert.AreEqual(AnsiString('skins/flashlight_on'), LWeapon.CustomSkin);
    Assert.AreEqual(AnsiString('skins/flashlight_on'), LWeapon.GetWorldModel.CustomSkin);
    // idWeapon::Clear: no skin on the view model
    LWeapon.Clear;
    Assert.AreEqual(AnsiString(''), LWeapon.CustomSkin);
  finally
    LGame.Free;
  end;
end;

procedure TTestD3GameViewFadesGame.IlSalvataggioAMetaDiUnFadeDovrebbeProseguireComeLaCorsaIntera;
var
  LFull, LSaved, LRestored: TD3GameComposition;
  LStream: TMemoryStream;
  LSaver: TD3GameSaveGame;
  LFullPlayer, LRestoredPlayer: TD3Player;
  LFrame: Integer;
begin
  LStream := TMemoryStream.Create;
  LFull := nil;
  LSaved := nil;
  LRestored := nil;
  try
    // the whole run: slow1 fades to black over 2 s, the frames go on 100 frames after the save
    LFull := Load;
    Activate(LFull, 'slow1');
    Frames(LFull, 30);
    // the same run saved at the same frame
    LSaved := Load;
    Activate(LSaved, 'slow1');
    Frames(LSaved, 30);
    // fl.notarget and the skin of idEntity go into the save too
    LSaved.Game.GetLocalPlayer.NoTarget := True;
    Entity(LSaved, 'static1').SetSkin('skins/second');
    LSaver := LSaved.CreateSaveGame;
    try
      LSaver.Save(LStream);
    finally
      LSaver.Free;
    end;
    FreeAndNil(LSaved);
    LRestored := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars, nil, FSound);
    LRestored.Loader.LoadMap(SMapName);
    LSaver := LRestored.CreateSaveGame;
    try
      LStream.Position := 0;
      LSaver.Restore(LStream);
    finally
      LSaver.Free;
    end;
    LFullPlayer := LFull.Game.GetLocalPlayer as TD3Player;
    LRestoredPlayer := LRestored.Game.GetLocalPlayer as TD3Player;
    Assert.IsTrue(LRestoredPlayer.NoTarget, 'fl.notarget');
    Assert.AreEqual(AnsiString('skins/second'), Entity(LRestored, 'static1').CustomSkin, 'the skin of SetSkin');
    Assert.AreEqual(LFullPlayer.View.Fading.FadeTime, LRestoredPlayer.View.Fading.FadeTime, 'fadeTime');
    Assert.IsTrue(LFullPlayer.View.Fading.FadeColor = LRestoredPlayer.View.Fading.FadeColor, 'fadeColor');
    // 30 + 100 frames of 16 ms: past the 2 s of the fade
    for LFrame := 1 to 100 do
    begin
      Frames(LFull, 1);
      Frames(LRestored, 1);
      Assert.IsTrue(LFullPlayer.View.Fading.FadeColor = LRestoredPlayer.View.Fading.FadeColor,
        Format('the colour at the frame %d after the save', [LFrame]));
    end;
    Assert.AreEqual(Single(1), LRestoredPlayer.View.Fading.FadeColor.W, 'black at the end');
  finally
    LRestored.Free;
    LSaved.Free;
    LFull.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameViewFadesGame);

end.
