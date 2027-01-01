{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the steps common to the      }
{  fixtures that walk the levels of the real data                              }
{                                                                              }
{  Read only if the data is there (DELPHIDOOM_DOOM3_BASE or                    }
{  Reference\_dati\doom3, the folder that has base\pak000.pk4); the data are   }
{  not in the repository. Each step is an assertion and writes the new         }
{  warnings of the engine.                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.LevelWalkFixture;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.LevelWalker;

type
  /// <summary>
  ///   The base of the fixtures that walk a level of Doom 3 (not a fixture itself): finds the data, makes the walker,
  ///   and the steps of a walk as assertions
  /// </summary>
  TD3LevelWalkFixture = class
  strict private
    class function FindBase: string; static;
  strict protected
    FBase: string;
    FWalker: TD3LevelWalker;
    /// <summary>False, with the test passed, when the data is not there</summary>
    function HasData: Boolean;
    /// <summary>Writes the step and the new warnings of the engine</summary>
    procedure Report(const AStep: string);
    /// <summary>The trigger (or the item) is there and goes when the player stands in it</summary>
    procedure Touch(const AName: AnsiString; const AMaxFrames: Integer = 150);
    /// <summary>Touch, unless it has been touched on the way</summary>
    procedure TouchIfThere(const AName: AnsiString);
    /// <summary>The character takes the focus and the player talks to it</summary>
    procedure Talk(const AName: AnsiString);
    /// <summary>The trigger of the door opens it</summary>
    procedure OpenDoor(const AName: AnsiString);
    /// <summary>The condition becomes true within AMaxFrames</summary>
    procedure WaitFor(const AStep: string; const ACondition: TFunc<Boolean>; const AMaxFrames: Integer);
    /// <summary>The gui of the entity ends the level: the session runs the next map</summary>
    procedure LeaveBy(const AEntityName, ANextMap: AnsiString);
    /// <summary>No event of the scripts was without a handler, but the known ones</summary>
    procedure AssertNoUnsupportedEventsBut(const AKnown: array of string);
    /// <summary>Walks over the items; what the player does not need stays</summary>
    procedure PickUpAll(const ANames: array of AnsiString);
    /// <summary>Walks over the medkits while the player needs them</summary>
    procedure HealWith(const AMedkits: array of AnsiString);
    /// <summary>The player shoots what he sees until nothing comes any more, and survives</summary>
    procedure Survive(const AStep: string);
    /// <summary>The player defends himself until the condition is true</summary>
    procedure DefendUntil(const AStep: string; const ACondition: TFunc<Boolean>; const AMaxFrames: Integer);
    /// <summary>The journal of the player has the objective of this title</summary>
    function HasObjective(const ATitle: AnsiString): Boolean;
  public
    /// <summary>A walker on the data, if they are there</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the walker and its engine</summary>
    [TearDown]
    procedure TearDown;
  end;

implementation

uses
  System.IOUtils, System.RegularExpressions, DelphiDoom.D3Game.PlayerJournal.Types, DelphiDoom.D3Host.Session;

const
  SPak = 'base\pak000.pk4';
  SDataFolder = 'Reference\_dati\doom3';
  SNoData = 'Doom 3 data not found (base\pak000.pk4): test skipped';
  SUnsupported = 'script event ''([^'']+)'' is not supported';
  TALK_FRAMES = 60;
  DOOR_FRAMES = 240;
  LEAVE_FRAMES = 120;
  FIGHT_FRAMES = 4000;
  // a small medkit gives 15
  HURT_HEALTH = 86;
  // no monster in sight for this long: the fight is over
  QUIET_FRAMES = 90;
  // a look around while waiting: longer than the reload of FightOff
  DEFEND_FRAMES = 30;

class function TD3LevelWalkFixture.FindBase: string;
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
    if TFile.Exists(TPath.Combine(TPath.Combine(LCurrent, SDataFolder), SPak)) then
      Exit(TPath.Combine(LCurrent, SDataFolder));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure TD3LevelWalkFixture.Setup;
begin
  FBase := FindBase;
  FWalker := nil;
  if FBase <> '' then
    FWalker := TD3LevelWalker.Create(FBase);
end;

procedure TD3LevelWalkFixture.TearDown;
begin
  FreeAndNil(FWalker);
end;

function TD3LevelWalkFixture.HasData: Boolean;
begin
  Result := FBase <> '';
  if not Result then
    Assert.Pass(SNoData);
end;

procedure TD3LevelWalkFixture.Report(const AStep: string);
var
  LLine: string;
begin
  FWalker.Log(AStep);
  for LLine in FWalker.NewProblems do
    FWalker.Log('    ' + LLine);
end;

procedure TD3LevelWalkFixture.Touch(const AName: AnsiString; const AMaxFrames: Integer);
begin
  Assert.IsNotNull(FWalker.Find(AName), string(AName) + ' is there');
  Assert.IsTrue(FWalker.TouchTrigger(AName, AMaxFrames), string(AName) + ' touched (gone)');
  Report('touch ' + string(AName));
end;

procedure TD3LevelWalkFixture.TouchIfThere(const AName: AnsiString);
begin
  // a trigger next to the one before may have been touched on the way
  if Assigned(FWalker.Find(AName)) then
    Touch(AName)
  else
    Report(string(AName) + ' touched on the way');
end;

procedure TD3LevelWalkFixture.Talk(const AName: AnsiString);
begin
  Assert.IsTrue(FWalker.Talk(AName), string(AName) + ': the focus on the character');
  FWalker.RunFrames(TALK_FRAMES);
  Report('talk to ' + string(AName));
end;

procedure TD3LevelWalkFixture.OpenDoor(const AName: AnsiString);
begin
  Assert.IsTrue(FWalker.OpenDoor(AName, DOOR_FRAMES), string(AName) + ' opened by its trigger');
  Report('open ' + string(AName));
end;

procedure TD3LevelWalkFixture.WaitFor(const AStep: string; const ACondition: TFunc<Boolean>;
  const AMaxFrames: Integer);
begin
  Assert.IsTrue(FWalker.WaitUntil(ACondition, AMaxFrames), AStep);
  Report(AStep);
end;

procedure TD3LevelWalkFixture.LeaveBy(const AEntityName, ANextMap: AnsiString);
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

procedure TD3LevelWalkFixture.AssertNoUnsupportedEventsBut(const AKnown: array of string);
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

procedure TD3LevelWalkFixture.PickUpAll(const ANames: array of AnsiString);
var
  LName: AnsiString;
begin
  for LName in ANames do
    FWalker.PickUp(LName);
end;

procedure TD3LevelWalkFixture.HealWith(const AMedkits: array of AnsiString);
var
  LName: AnsiString;
begin
  // the medkits left on the floor by a player in good health: he comes back for them after a fight
  for LName in AMedkits do
    if (FWalker.Player.Health < HURT_HEALTH) and Assigned(FWalker.Find(LName)) then
      FWalker.PickUp(LName);
end;

procedure TD3LevelWalkFixture.Survive(const AStep: string);
begin
  Assert.IsTrue(FWalker.FightOff(QUIET_FRAMES, FIGHT_FRAMES), AStep + ': the fight is over and the player survives');
  Report(AStep);
end;

procedure TD3LevelWalkFixture.DefendUntil(const AStep: string; const ACondition: TFunc<Boolean>;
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

function TD3LevelWalkFixture.HasObjective(const ATitle: AnsiString): Boolean;
var
  LObjective: TD3ObjectiveInfo;
begin
  for LObjective in FWalker.Player.Journal.Objectives do
    if LObjective.Title = ATitle then
      Exit(True);
  Result := False;
end;

end.
