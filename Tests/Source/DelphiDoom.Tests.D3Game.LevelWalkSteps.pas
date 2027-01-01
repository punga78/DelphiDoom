{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the steps of the levels of   }
{  the real data that the fixtures of the levels share                         }
{                                                                              }
{  Read only if the data is there (DELPHIDOOM_DOOM3_BASE or                    }
{  Reference\_dati\doom3, the folder that has base\pak000.pk4); the data are   }
{  not in the repository. Each step drives TD3LevelWalker, asserts that it did }
{  what it says and writes the new problems of the engine on the console.      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.LevelWalkSteps;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.LevelWalker;

const
  /// <summary>Frames of a short wait (a second and a half)</summary>
  START_FRAMES = 100;
  /// <summary>Frames after a talk or a click</summary>
  TALK_FRAMES = 60;
  /// <summary>The most frames a door takes to open</summary>
  DOOR_FRAMES = 240;
  /// <summary>The most frames a weapon takes to be raised</summary>
  RAISE_FRAMES = 240;
  /// <summary>The most frames a fight lasts</summary>
  FIGHT_FRAMES = 4000;
  /// <summary>The most frames before the end of a cinematic</summary>
  INTRO_FRAMES = 7000;
  /// <summary>func_door::locked of the scripts: lock( 2 ), and lock( 0 ) opens it</summary>
  LOCKED = 2;

type
  /// <summary>
  ///   The steps of a level, for the fixtures of the levels: the walker on the data (nil without the data) and the
  ///   moves that assert their own effect
  /// </summary>
  TD3LevelWalkSteps = class
  strict private
    FBase: string;
    FWalker: TD3LevelWalker;
    class function FindBase: string; static;
  strict protected
    /// <summary>Writes the step on the console, with the new problems of the engine</summary>
    procedure Report(const AStep: string);
    /// <summary>Moves the player into the trigger (or over the item), that must go within AMaxFrames</summary>
    procedure Touch(const AName: AnsiString; const AMaxFrames: Integer = 150);
    /// <summary>Touches the trigger unless it has been touched on the way</summary>
    procedure TouchIfThere(const AName: AnsiString);
    /// <summary>Talks to the character</summary>
    procedure Talk(const AName: AnsiString);
    /// <summary>Opens the door by its trigger</summary>
    procedure OpenDoor(const AName: AnsiString);
    /// <summary>Runs frames until the condition is true, within AMaxFrames</summary>
    procedure WaitFor(const AStep: string; const ACondition: TFunc<Boolean>; const AMaxFrames: Integer);
    /// <summary>Clicks the gui of the entity that ends the level: the session must start the next map</summary>
    procedure LeaveBy(const AEntityName, ANextMap: AnsiString);
    /// <summary>No event of the scripts without a handler was called, but for those of AKnown</summary>
    procedure AssertNoUnsupportedEventsBut(const AKnown: array of string);
    /// <summary>Walks over the items: each is taken or left as idPlayer::Give says</summary>
    procedure PickUpAll(const ANames: array of AnsiString);
    /// <summary>Takes the medkits still on the floor while the player is hurt</summary>
    procedure HealWith(const AMedkits: array of AnsiString);
    /// <summary>Shoots the monsters in sight until none comes; the player must survive</summary>
    procedure Survive(const AStep: string);
    /// <summary>Waits for the condition and shoots the monsters that come meanwhile</summary>
    procedure DefendUntil(const AStep: string; const ACondition: TFunc<Boolean>; const AMaxFrames: Integer);
    /// <summary>The player has the objective (by its title: another may come or go at any point)</summary>
    function HasObjective(const ATitle: AnsiString): Boolean;
    /// <summary>The data are there; without them the test passes with a note</summary>
    function HasData: Boolean;
    /// <summary>The player on the level</summary>
    property Walker: TD3LevelWalker read FWalker;
  public
    /// <summary>Finds the data and makes the walker</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the walker</summary>
    [TearDown]
    procedure TearDown;
  end;

implementation

uses
  System.IOUtils, System.RegularExpressions, DelphiDoom.D3Game.PlayerJournal.Types, DelphiDoom.D3Host.Session;

const
  SPak = 'base\pak000.pk4';
  SNoData = 'Doom 3 data not found (base\pak000.pk4): test skipped';
  LEAVE_FRAMES = 120;
  // a small medkit gives 15
  HURT_HEALTH = 86;
  // no monster in sight for this long: the fight is over
  QUIET_FRAMES = 90;
  // a look around while waiting: longer than the reload of FightOff
  DEFEND_FRAMES = 30;
  SUnsupported = 'script event ''([^'']+)'' is not supported';

class function TD3LevelWalkSteps.FindBase: string;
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

procedure TD3LevelWalkSteps.Setup;
begin
  FBase := FindBase;
  FWalker := nil;
  if FBase <> '' then
    FWalker := TD3LevelWalker.Create(FBase);
end;

procedure TD3LevelWalkSteps.TearDown;
begin
  FreeAndNil(FWalker);
end;

procedure TD3LevelWalkSteps.Report(const AStep: string);
var
  LLine: string;
begin
  FWalker.Log(AStep);
  for LLine in FWalker.NewProblems do
    FWalker.Log('    ' + LLine);
end;

procedure TD3LevelWalkSteps.Touch(const AName: AnsiString; const AMaxFrames: Integer);
begin
  Assert.IsNotNull(FWalker.Find(AName), string(AName) + ' is there');
  Assert.IsTrue(FWalker.TouchTrigger(AName, AMaxFrames), string(AName) + ' touched (gone)');
  Report('touch ' + string(AName));
end;

procedure TD3LevelWalkSteps.TouchIfThere(const AName: AnsiString);
begin
  // a trigger next to the one before may have been touched on the way
  if Assigned(FWalker.Find(AName)) then
    Touch(AName)
  else
    Report(string(AName) + ' touched on the way');
end;

procedure TD3LevelWalkSteps.Talk(const AName: AnsiString);
begin
  Assert.IsTrue(FWalker.Talk(AName), string(AName) + ': the focus on the character');
  FWalker.RunFrames(TALK_FRAMES);
  Report('talk to ' + string(AName));
end;

procedure TD3LevelWalkSteps.OpenDoor(const AName: AnsiString);
begin
  Assert.IsTrue(FWalker.OpenDoor(AName, DOOR_FRAMES), string(AName) + ' opened by its trigger');
  Report('open ' + string(AName));
end;

procedure TD3LevelWalkSteps.WaitFor(const AStep: string; const ACondition: TFunc<Boolean>;
  const AMaxFrames: Integer);
begin
  Assert.IsTrue(FWalker.WaitUntil(ACondition, AMaxFrames), AStep);
  Report(AStep);
end;

procedure TD3LevelWalkSteps.LeaveBy(const AEntityName, ANextMap: AnsiString);
var
  LWalker: TD3LevelWalker;
  LNextMap: string;
begin
  Assert.IsTrue(FWalker.ClickGui(AEntityName), string(AEntityName) + ': the focus on its gui');
  LWalker := FWalker;
  LNextMap := 'maps/' + string(ANextMap);
  Assert.IsTrue(FWalker.WaitUntil(
    function: Boolean
    begin
      Result := string(LWalker.Engine.Session.MapName) = LNextMap;
    end, LEAVE_FRAMES), string(AEntityName) + ': the session command ''' +
    string(FWalker.Engine.Session.GameCommand) + '''');
  Assert.AreEqual(Ord(ssInGame), Ord(FWalker.Engine.Session.Status), 'the next map runs');
  Report('left by ' + string(AEntityName));
end;

procedure TD3LevelWalkSteps.AssertNoUnsupportedEventsBut(const AKnown: array of string);
var
  LMatch: TMatch;
  LKnown: string;
  LFound: Boolean;
begin
  for LMatch in TRegEx.Matches(FWalker.Output, SUnsupported) do
  begin
    LFound := False;
    for LKnown in AKnown do
      LFound := LFound or (LMatch.Groups[1].Value = LKnown);
    Assert.IsTrue(LFound, 'an event of the scripts without a handler: ' + LMatch.Groups[1].Value);
  end;
end;

procedure TD3LevelWalkSteps.PickUpAll(const ANames: array of AnsiString);
var
  LName: AnsiString;
begin
  for LName in ANames do
    FWalker.PickUp(LName);
end;

procedure TD3LevelWalkSteps.HealWith(const AMedkits: array of AnsiString);
var
  LName: AnsiString;
begin
  // the medkits left on the floor by a player in good health: he comes back for them after a fight
  for LName in AMedkits do
    if (FWalker.Player.Health < HURT_HEALTH) and Assigned(FWalker.Find(LName)) then
      FWalker.PickUp(LName);
end;

procedure TD3LevelWalkSteps.Survive(const AStep: string);
begin
  Assert.IsTrue(FWalker.FightOff(QUIET_FRAMES, FIGHT_FRAMES), AStep + ': the fight is over and the player survives');
  Report(AStep);
end;

procedure TD3LevelWalkSteps.DefendUntil(const AStep: string; const ACondition: TFunc<Boolean>;
  const AMaxFrames: Integer);
var
  LEnd: Integer;
begin
  // a long wait where monsters come: a player shoots them
  LEnd := FWalker.Frames + AMaxFrames;
  while not ACondition() and (FWalker.Frames < LEnd) do
    Assert.IsTrue(FWalker.FightOff(DEFEND_FRAMES, FIGHT_FRAMES), AStep + ': the player survives the wait');
  Assert.IsTrue(ACondition(), AStep);
  Report(AStep);
end;

function TD3LevelWalkSteps.HasObjective(const ATitle: AnsiString): Boolean;
var
  LObjective: TD3ObjectiveInfo;
begin
  for LObjective in FWalker.Player.Journal.Objectives do
    if LObjective.Title = ATitle then
      Exit(True);
  Result := False;
end;

function TD3LevelWalkSteps.HasData: Boolean;
begin
  Result := FBase <> '';
  if not Result then
    Assert.Pass(SNoData);
end;

end.
