{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the focus of the player on   }
{  a gui of mars_city1 (the real data)                                         }
{                                                                              }
{  The engine of Doom3 -headless on game/mars_city1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository. The intro is          }
{  cancelled, then the player is teleported in front of the interactive guis   }
{  of the map, one after the other, until idPlayer::UpdateFocus takes one.     }
{  The place is not taken from the .map: the test stands the player around the }
{  model of the entity and looks for the gui surface with GuiTrace.            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.MarsCityGuiFocus;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Doom3.Engine;

type
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameMarsCityGuiFocus = class
  strict private
    FBase: string;
    FSave: string;
    FOutput: TStringBuilder;
    FEngine: TD3Engine;
    class function Base: string; static;
    procedure Start;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   The player teleported in front of an interactive gui of mars_city1 and looking at it gets the focus on it
    ///   (focusGUIent, focusUI active): GuiTrace on the model the game presented, UpdateFocus of the player in a frame
    /// </summary>
    [Test]
    procedure IlGiocatoreDavantiAUnaGuiDovrebbePrenderneIlFuoco;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.D3Render.GuiTrace.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player, DelphiDoom.D3Game.EntityGuiTrace.Intf,
  DelphiDoom.Doom3.Types, DelphiDoom.Tests.D3Game.MarsCityIntro;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';
  START_FRAMES = 60;
  // the player stands this far from the middle of the model, in eight directions
  STAND_DISTANCE = 40.0;
  DIRECTIONS = 8;
  // FOCUS_DISTANCE of idPlayer::UpdateFocus
  FOCUS_DISTANCE = 80.0;
  MAX_CANDIDATES = 40;

class function TTestD3GameMarsCityGuiFocus.Base: string;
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

procedure TTestD3GameMarsCityGuiFocus.Setup;
begin
  FBase := Base;
  FEngine := nil;
  FOutput := nil;
  FSave := '';
end;

procedure TTestD3GameMarsCityGuiFocus.TearDown;
begin
  FreeAndNil(FEngine);
  FreeAndNil(FOutput);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
end;

procedure TTestD3GameMarsCityGuiFocus.Start;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
  LIndex: Integer;
begin
  FSave := TPath.Combine(TPath.GetTempPath, 'dd255focus' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(FSave);
  FOutput := TStringBuilder.Create;
  LOutput := FOutput;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  LEnvironment.BasePath := FBase;
  LEnvironment.SavePath := FSave;
  FEngine := TD3Engine.Create(LEnvironment);
  FEngine.Init(['+set', 'fs_basepath', AnsiString(FBase), '+set', 'fs_savepath', AnsiString(FSave), '+map', SMap]);
  TD3MarsCityIntro.Cancel(FEngine);
  for LIndex := 1 to START_FRAMES do
    FEngine.RunFrame;
  Assert.IsNotNull(FEngine.Game, FOutput.ToString);
end;

procedure TTestD3GameMarsCityGuiFocus.IlGiocatoreDavantiAUnaGuiDovrebbePrenderneIlFuoco;
var
  LPlayer: TD3Player;
  LTrace: ID3EntityGuiTrace;
  LNumber, LDirection, LCandidates, LTries: Integer;
  LEntity, LFocused: TD3Entity;
  LCenter, LStand, LEye, LForward: TIdVec3;
  LAngle: Double;
  LPoint: TD3GuiPoint;
  LAngles: TIdAngles;
  LName: string;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  Start;
  LPlayer := FEngine.Game.Game.GetLocalPlayer as TD3Player;
  Assert.IsTrue(Supports(FEngine.Game.Game, ID3EntityGuiTrace, LTrace), 'the game traces the guis');
  Assert.IsFalse(LPlayer.Focus.GuiActive, 'no focus at the start');
  LFocused := nil;
  LCandidates := 0;
  LTries := 0;
  for LNumber := D3_MAX_CLIENTS to D3_MAX_GENTITIES - 1 do
  begin
    LEntity := FEngine.Game.Game.Entities[LNumber];
    // what idPlayer::UpdateFocus asks of a gui: gui 1 there and interactive, not an item, shown
    if (not Assigned(LEntity)) or LEntity.IsHidden or (not Assigned(LEntity.Guis)) or
      (not Assigned(LEntity.Guis.Guis[0])) or (not LEntity.Guis.Guis[0].IsInteractive) or
      LEntity.SpawnArgs.GetBool('inv_item') then
      Continue;
    Inc(LCandidates);
    if LCandidates > MAX_CANDIDATES then
      Break;
    LCenter := (LEntity.GetPhysics.GetAbsBoundsMin + LEntity.GetPhysics.GetAbsBoundsMax) * 0.5;
    for LDirection := 0 to DIRECTIONS - 1 do
    begin
      LAngle := LDirection * 2 * Pi / DIRECTIONS;
      LStand := LCenter + TIdVec3.Create(Cos(LAngle) * STAND_DISTANCE, Sin(LAngle) * STAND_DISTANCE, 0);
      // idPlayer::Teleport puts the player on the floor below the place
      LPlayer.Teleport(LStand, LPlayer.ViewAngles, nil);
      FEngine.RunFrame;
      LEye := LPlayer.View.FirstPersonViewOrigin;
      LForward := LCenter - LEye;
      if LForward.Length > FOCUS_DISTANCE - 1 then
        Continue;
      LForward.Normalize;
      Inc(LTries);
      LPoint := LTrace.GuiTrace(LNumber, LEye, LEye + LForward * FOCUS_DISTANCE);
      if not LPoint.IsHit then
        Continue;
      // look at the middle of the model and let a frame of the player take the focus
      // idVec3::ToAngles: the pitch of the angles is the opposite of the elevation of the vector
      LAngles := TIdAngles.Create(-LForward.ToPitch, LForward.ToYaw, 0);
      LPlayer.Teleport(LStand, LAngles, nil);
      FEngine.RunFrame;
      FEngine.RunFrame;
      if LPlayer.Focus.GuiEntity = LEntity then
      begin
        LFocused := LEntity;
        Break;
      end;
    end;
    if Assigned(LFocused) then
      Break;
  end;
  LName := '(none)';
  if Assigned(LFocused) then
    LName := string(LFocused.GetName);
  System.Writeln(Format('mars_city1: %d interactive guis looked at, %d places traced; the focus on %s', [LCandidates,
    LTries, LName]));
  Assert.IsNotNull(LFocused, 'the player took the focus of a gui');
  Assert.IsTrue(LPlayer.Focus.GuiActive, 'focusUI');
  Assert.IsNotNull(LPlayer.ActiveGui, 'the active gui');
  Assert.IsTrue((LPlayer.ActiveGui = LFocused.Guis.Guis[0]) or (LPlayer.ActiveGui = LFocused.Guis.Guis[1]) or
    (LPlayer.ActiveGui = LFocused.Guis.Guis[2]), 'a gui of the entity is the active one');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameMarsCityGuiFocus);

end.
