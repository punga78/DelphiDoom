{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a map with the player that   }
{  walks, for the tests of the save                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SavePlayerRig;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Host.Session.Intf, DelphiDoom.D3Game.HudGuis.Intf,
  DelphiDoom.Tests.D3Game.MapRig;

type
  /// <summary>
  ///   A <c>TD3MapRig</c> that loads a map and spawns the player of client 0 after it (as the session does), and runs
  ///   frames with a usercmd that is a function of the number of the frame: a run that is restored from a save gets the
  ///   same usercmds as the run with no interruption when its count goes on from the frame of the save.
  /// </summary>
  TD3SavePlayerRig = class
  strict private
    FRig: TD3MapRig;
    FLoader: ID3MapLoader;
    FFrame: Integer;
  public
    /// <summary>
    ///   The map (<c>maps/player.map</c>, it must have a point where the player starts) and its script, loaded, and
    ///   the player
    /// </summary>
    constructor Create(const AMapText, AScript: AnsiString); overload;
    /// <summary>
    ///   The same, with more files of the game (a name and its text each) written before the map is loaded and the
    ///   gui manager of the entities (nil: no gui), given to the game before the map is loaded
    /// </summary>
    constructor Create(const AMapText, AScript: AnsiString; const AFileNames, AFileTexts: TArray<AnsiString>;
      const AEntityGuis: ID3HudGuis = nil); overload;
    destructor Destroy; override;
    /// <summary>Runs frames; before each one the player gets the usercmd of the number of the frame</summary>
    procedure Frames(const ACount: Integer);
    /// <summary>The usercmd of a frame: it walks, runs, turns, jumps and crouches</summary>
    class function UsercmdOf(const AFrame: Integer): TD3Usercmd; static;
    /// <summary>The rig</summary>
    property Rig: TD3MapRig read FRig;
    /// <summary>The frames run from the start of the map (a restored run sets it to the frame of the save)</summary>
    property Frame: Integer read FFrame write FFrame;
  end;

implementation

uses
  DelphiDoom.D3Game.PlayerMapLoader, DelphiDoom.D3Game.Player;

const
  SMapName = 'maps/player';

constructor TD3SavePlayerRig.Create(const AMapText, AScript: AnsiString);
begin
  Create(AMapText, AScript, nil, nil);
end;

constructor TD3SavePlayerRig.Create(const AMapText, AScript: AnsiString; const AFileNames,
  AFileTexts: TArray<AnsiString>; const AEntityGuis: ID3HudGuis);
var
  LIndex: Integer;
begin
  inherited Create;
  FRig := TD3MapRig.Create;
  FRig.Game.EntityGuis := AEntityGuis;
  for LIndex := 0 to Length(AFileNames) - 1 do
    FRig.Scripts.Files.SetFile(AFileNames[LIndex], AFileTexts[LIndex]);
  FRig.Scripts.Files.SetFile(SMapName + '.map', AMapText);
  FRig.Scripts.Files.SetFile(SMapName + '.script', AScript);
  FLoader := TD3PlayerMapLoader.Create(FRig.Runner, FRig.Game);
  FLoader.LoadMap(SMapName);
end;

destructor TD3SavePlayerRig.Destroy;
begin
  // the map goes before the rig
  if Assigned(FLoader) then
    FLoader.UnloadMap;
  FLoader := nil;
  FRig.Free;
  inherited Destroy;
end;

class function TD3SavePlayerRig.UsercmdOf(const AFrame: Integer): TD3Usercmd;
begin
  Result := Default(TD3Usercmd);
  // forward always, to the side for a while, running every other second, a jump every 50 frames, crouched now and
  // then; the yaw turns all the time and the pitch goes up and down
  Result.ForwardMove := 127;
  if (AFrame div 30) mod 3 = 1 then
    Result.RightMove := -100;
  if (AFrame div 60) mod 2 = 0 then
    Result.Buttons := BUTTON_RUN;
  if AFrame mod 50 = 10 then
    Result.UpMove := 127
  else if (AFrame mod 90) >= 70 then
    Result.UpMove := -127;
  Result.Angles[1] := SmallInt((AFrame * 300) and $FFFF);
  Result.Angles[0] := SmallInt(((AFrame mod 40) - 20) * 100);
  Result.GameFrame := AFrame;
end;

procedure TD3SavePlayerRig.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    (FRig.Game.GetLocalPlayer as TD3Player).SetUsercmd(UsercmdOf(FFrame));
    FRig.Frames(1);
  end;
end;

end.
