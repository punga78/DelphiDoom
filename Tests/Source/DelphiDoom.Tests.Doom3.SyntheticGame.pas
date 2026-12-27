{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - a game in memory that dies,       }
{  restarts and goes to the next level                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.SyntheticGame;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Doom3.Types, DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  /// <summary>
  ///   The files of a game on a disk in memory: the default scripts, the entityDefs and the materials of
  ///   TD3SyntheticData, the map <c>a</c> (the door of TD3MapRig, a target that gives <c>died</c> to the session and a
  ///   <c>target_endlevel</c> to the map <c>b</c>, both called by the console script of a test), the map <c>b</c> and a
  ///   restart menu whose Restart window covers the screen (a click anywhere restarts)
  /// </summary>
  TTestDoom3SyntheticGame = class
  public
    const
      /// <summary>The base folder of the game</summary>
      BASE = 'c:\doom3';
      /// <summary>The file of the recorded events of the tests</summary>
      EVENTS_FILE = 'c:\input\game.events';
      /// <summary>The console script that kills the session: died</summary>
      DIE_SCRIPT = '$dier.activate( $dier )';
      /// <summary>The console script that ends the level: the map b</summary>
      END_LEVEL_SCRIPT = '$ender.activate( $ender )';
    /// <summary>Writes the files of the game</summary>
    class procedure AddGame(const ADisk: TMemoryWriteDisk); static;
    /// <summary>Writes the events file: a click of the first mouse button at AFrame</summary>
    class procedure AddClick(const ADisk: TMemoryWriteDisk; const AFrame: Integer); static;
    /// <summary>An environment on the disk, a manual clock and AOutput</summary>
    class function Environment(const ADisk: TMemoryWriteDisk; const AOutput: TStringBuilder): TD3EngineEnvironment;
      static;
  end;

implementation

uses
  DelphiDoom.Wad.Fs.Intf, DelphiDoom.Clock.ManualClock, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData;

const
  SGameFolder = 'c:\doom3\base\';
  STargets: AnsiString = '{'#10'"classname" "target_sessioncommand"'#10'"name" "dier"'#10'"command" "died"'#10'}'#10 +
    '{'#10'"classname" "target_endlevel"'#10'"name" "ender"'#10'"nextMap" "b"'#10'}'#10;
  SDefs = 'entityDef target_sessioncommand { "spawnclass" "idTarget_SessionCommand" }'#10;
  SActivate: AnsiString = 'scriptEvent void activate( entity activator );'#10;
  SRestartMenu = 'windowDef Desktop {'#10 +
    '  rect 0, 0, 640, 480'#10 +
    '  backcolor 0, 0, 0, 1'#10 +
    '  menugui 1'#10 +
    '  windowDef Restart {'#10 +
    '    rect 0, 0, 640, 480'#10 +
    '    backcolor 0, 0, 1, 1'#10 +
    '    onAction {'#10 +
    '      set "cmd" "restart" ;'#10 +
    '    }'#10 +
    '  }'#10 +
    '}'#10;
  SClick = '%d button 1 down'#10'%d button 1 up'#10;

{ TTestDoom3SyntheticGame }

class procedure TTestDoom3SyntheticGame.AddGame(const ADisk: TMemoryWriteDisk);
begin
  ADisk.AddText(SGameFolder + 'script\doom_defs.script', string(TD3SyntheticData.DOOM_DEFS));
  ADisk.AddText(SGameFolder + 'script\doom_main.script', string(TD3SyntheticData.DOOM_MAIN));
  ADisk.AddText(SGameFolder + 'def\maps.def', string(TD3SyntheticData.DECLS));
  ADisk.AddText(SGameFolder + 'def\session.def', SDefs);
  ADisk.AddText(SGameFolder + 'materials\test.mtr', string(TD3SyntheticData.MATERIALS));
  ADisk.AddText(SGameFolder + 'maps\a.map', string(TD3MapRig.MapText(True) + STargets));
  ADisk.AddText(SGameFolder + 'maps\a.script', string(SActivate + TD3MapRig.DoorScript('A')));
  ADisk.AddText(SGameFolder + 'maps\b.map', string(TD3MapRig.MapText(True)));
  ADisk.AddText(SGameFolder + 'maps\b.script', string(TD3MapRig.DoorScript('B')));
  ADisk.AddText(SGameFolder + 'guis\restart.gui', SRestartMenu);
end;

class procedure TTestDoom3SyntheticGame.AddClick(const ADisk: TMemoryWriteDisk; const AFrame: Integer);
begin
  ADisk.AddText(EVENTS_FILE, Format(SClick, [AFrame, AFrame + 1]));
end;

class function TTestDoom3SyntheticGame.Environment(const ADisk: TMemoryWriteDisk;
  const AOutput: TStringBuilder): TD3EngineEnvironment;
var
  LOutput: TStringBuilder;
begin
  LOutput := AOutput;
  Result := Default(TD3EngineEnvironment);
  Result.Clock := TManualClock.Create;
  Result.Disk := ADisk;
  Result.DiskWriter := ADisk;
  Result.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  Result.BasePath := BASE;
  Result.SavePath := 'c:\save';
end;

end.
