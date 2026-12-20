{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the physics of the player on }
{  mars_city1                                                                  }
{                                                                              }
{  The real map with the real collision model: the box of the player touches   }
{  the trigger of the intro at its first think and the cinematic freezes it;   }
{  with the intro cancelled the synthetic usercmd makes it walk, jump and      }
{  land, and the view bobs.                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityPlayerPhysics;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>idPhysics_Player on the real map</summary>
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityPlayerPhysics = class
  strict private
    class function Base: string; static;
  public
    /// <summary>
    ///   At the first think the box of the player is in trigger_once_19: 1.5 s later the camera of the intro starts
    ///   and the player is frozen (PM_FREEZE) on the floor of the start
    /// </summary>
    [Test]
    procedure IlGiocatoreDovrebbeAvviareLaCinematicaIniziale;
    /// <summary>
    ///   With the intro cancelled: forward makes the player walk on the floor with the view bobbing, the jump takes it
    ///   up and it lands again (a soft landing moves the view)
    /// </summary>
    [Test]
    procedure IlGiocatoreDovrebbeCamminareSaltareEAtterrare;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.PlayerPhysics.Types, DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine, DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  // the relay of the intro waits 1.5 s: 94 frames of 16 ms
  CAMERA_FRAMES = 120;
  // the player falls the 4.25 units from the spawn and settles
  SETTLE_FRAMES = 30;
  WALK_FRAMES = 60;
  JUMP_FRAMES = 60;
  // the origin of info_player_start (-3632 -3416 188) on the floor (192 + the clip epsilon of the fake bounds)
  SPAWN_X = -3632.0;
  SPAWN_Y = -3416.0;

type
  TEngineRun = reference to procedure(const AEngine: TD3Engine);

procedure RunOnMap(const ABase: string; const ARun: TEngineRun);
var
  LSave: string;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
begin
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255physplayer' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
      end;
    LEnvironment.BasePath := ABase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    try
      LEngine.Init(['+set', 'fs_basepath', AnsiString(ABase), '+set', 'fs_savepath', AnsiString(LSave), '+map', SMap]);
      ARun(LEngine);
    finally
      LEngine.Free;
    end;
  finally
    TDirectory.Delete(LSave, True);
  end;
end;

function LocalPlayer(const AEngine: TD3Engine): TD3Player;
begin
  Assert.IsNotNull(AEngine.Game, 'the game');
  Assert.IsTrue(AEngine.Game.Game.GetLocalPlayer is TD3Player, 'the player');
  Result := TD3Player(AEngine.Game.Game.GetLocalPlayer);
  Assert.IsNotNull(Result.Movement.Physics, 'the physics of the player (the game has a clip)');
end;

procedure Frames(const AEngine: TD3Engine; const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    AEngine.RunFrame;
end;

class function TTestD3GameMarsCityPlayerPhysics.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure TTestD3GameMarsCityPlayerPhysics.IlGiocatoreDovrebbeAvviareLaCinematicaIniziale;
var
  LBase: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  RunOnMap(LBase,
    procedure(const AEngine: TD3Engine)
    var
      LPlayer: TD3Player;
    begin
      Frames(AEngine, CAMERA_FRAMES);
      LPlayer := LocalPlayer(AEngine);
      Assert.IsNull(AEngine.Game.Game.FindEntity(TD3MarsCityIntro.TriggerName), 'the trigger_once fired and went');
      Assert.IsNotNull(AEngine.Game.Game.GetCamera, 'the camera of the intro');
      Assert.AreEqual(D3_PM_FREEZE, LPlayer.Movement.Physics.GetState.MovementType, 'frozen');
      Assert.IsTrue(LPlayer.Movement.FrozenFrames > 0, 'frozen frames');
      Assert.IsTrue(LPlayer.Movement.Physics.HasGroundContacts, 'on the floor');
      Assert.AreEqual(Double(SPAWN_X), Double(LPlayer.Movement.Physics.GetOrigin.X), 0.001);
      Assert.AreEqual(Double(SPAWN_Y), Double(LPlayer.Movement.Physics.GetOrigin.Y), 0.001);
    end);
end;

procedure TTestD3GameMarsCityPlayerPhysics.IlGiocatoreDovrebbeCamminareSaltareEAtterrare;
var
  LBase: string;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  RunOnMap(LBase,
    procedure(const AEngine: TD3Engine)
    var
      LPlayer: TD3Player;
      LStart, LWalked: TIdVec3;
      LIndex, LBobFrames: Integer;
      LHighest: Single;
    begin
      TD3MarsCityIntro.Cancel(AEngine);
      Frames(AEngine, SETTLE_FRAMES);
      LPlayer := LocalPlayer(AEngine);
      Assert.IsNull(AEngine.Game.Game.GetCamera, 'no intro');
      Assert.IsTrue(LPlayer.Movement.Physics.HasGroundContacts, 'on the floor');
      Assert.IsTrue(LPlayer.Movement.Physics.IsWalking, 'walking');
      LStart := LPlayer.Movement.Physics.GetOrigin;

      // walk forward
      AEngine.Game.TestUsercmds.SetMoves(127, 0, 0);
      LBobFrames := 0;
      for LIndex := 1 to WALK_FRAMES do
      begin
        AEngine.RunFrame;
        if LPlayer.View.Bob.BobCycle <> 0 then
          Inc(LBobFrames);
      end;
      LWalked := LPlayer.Movement.Physics.GetOrigin - LStart;
      System.Writeln(Format('mars_city1: the player walked (%.4f %.4f %.4f) in %d frames, speed %.4f, %d bobbing',
        [LWalked.X, LWalked.Y, LWalked.Z, WALK_FRAMES, LPlayer.Movement.Physics.GetLinearVelocity.Length, LBobFrames],
        TFormatSettings.Invariant));
      Assert.IsTrue(LWalked.Length > 50, 'the player walked');
      Assert.IsTrue(LPlayer.Movement.Physics.HasGroundContacts, 'still on the floor');
      Assert.IsTrue(LBobFrames > 0, 'the view bobs while walking');

      // jump on the spot
      AEngine.Game.TestUsercmds.SetMoves(0, 0, 127);
      LHighest := LPlayer.Movement.Physics.GetOrigin.Z;
      for LIndex := 1 to JUMP_FRAMES do
      begin
        AEngine.RunFrame;
        if LPlayer.Movement.Physics.GetOrigin.Z > LHighest then
          LHighest := LPlayer.Movement.Physics.GetOrigin.Z;
      end;
      AEngine.Game.TestUsercmds.Clear;
      Frames(AEngine, 2);
      System.Writeln(Format('mars_city1: the player jumped %.4f units, %d jumps, %d landings, land change %d, ' +
        'fall delta %.4f', [LHighest - LStart.Z - LWalked.Z, LPlayer.Movement.Jumps, LPlayer.Movement.Landings,
        LPlayer.View.Bob.LandChange, LPlayer.Movement.HighestFall], TFormatSettings.Invariant));
      Assert.AreEqual(1, LPlayer.Movement.Jumps, 'one jump: the button is held');
      Assert.IsTrue(LHighest - LStart.Z - LWalked.Z > 40, 'about pm_jumpheight 48 up');
      Assert.IsTrue(LPlayer.Movement.Physics.HasGroundContacts, 'landed');
      Assert.AreEqual(1, LPlayer.Movement.Landings, 'a soft landing');
      Assert.AreEqual(-8, LPlayer.View.Bob.LandChange, 'landChange of a soft landing');
      Assert.AreEqual(100, LPlayer.Health, 'no damage');
    end);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityPlayerPhysics);

end.
