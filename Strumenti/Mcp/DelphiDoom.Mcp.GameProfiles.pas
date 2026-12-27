{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the profiles of Doom, Heretic, Hexen and Strife    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.GameProfiles;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.LevelCheck.Types,
  DelphiDoom.Mcp.GameProfile.Types;

type
  /// <summary>
  ///   The table of the game profiles. The numbers come from the line specials and the thing
  ///   types of the games (p_spec, info of each game); keys and locks are known for Doom and
  ///   Heretic only: Hexen and Strife locks are treated as open
  /// </summary>
  TMcpGameProfiles = class
  strict private
    class function Keyed(ANumber, AKey: Integer): TMcpKeyedNumber; static;
    class function Doom: TMcpGameProfile; static;
    class function Heretic: TMcpGameProfile; static;
    class function Hexen: TMcpGameProfile; static;
    class function Strife: TMcpGameProfile; static;
  public
    /// <summary>The profile named AName (doom, heretic, hexen, strife, any case); EMcpToolException otherwise</summary>
    class function Find(const AName: string): TMcpGameProfile; static;
    /// <summary>The profile used when a call names no game: doom for Doom maps, hexen for Hexen maps</summary>
    class function ForFormat(AFormat: TMcpLevelFormat): TMcpGameProfile; static;
    /// <summary>The names accepted by Find</summary>
    class function Names: TArray<string>; static;
    /// <summary>True when AValues holds AValue</summary>
    class function Contains(const AValues: TArray<Integer>; AValue: Integer): Boolean; static;
    /// <summary>The key of ANumber in AKeyed, MCP_KEY_NONE when it is not there</summary>
    class function KeyOf(const AKeyed: TArray<TMcpKeyedNumber>; ANumber: Integer): Integer; static;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Mcp.Types;

const
  KEY_BLUE = 1;
  KEY_YELLOW = 2;
  // red in Doom, green in Heretic
  KEY_THIRD = 3;
  // MTF_EASY, MTF_NORMAL, MTF_HARD
  SKILL_FLAGS = 7;
  // Hexen: the skills, the three classes (MTF_FIGHTER, MTF_CLERIC, MTF_MAGE) and single, coop, deathmatch
  HEXEN_DEFAULT_FLAGS = SKILL_FLAGS or $20 or $40 or $80 or $100 or $200 or $400;
  DOOM_STARTS: array[0..4] of Integer = (1, 2, 3, 4, 11);
  // DR doors (1, 26, 27, 28, 117) and D1 doors (31, 32, 33, 34, 118)
  DOOM_MANUAL: array[0..9] of Integer = (1, 26, 27, 28, 31, 32, 33, 34, 117, 118);
  // W1/WR/M1 teleports and the silent teleports of Boom
  DOOM_TELEPORTS: array[0..9] of Integer = (39, 97, 125, 126, 174, 195, 207, 208, 209, 210);
  // W1/S1 exit and secret exit, Boom G1 exits
  DOOM_EXITS: array[0..5] of Integer = (11, 51, 52, 124, 197, 198);
  // Teleport_NewMap, Teleport_EndGame, Exit_Normal and Exit_Secret of ZDoom
  HEXEN_EXITS: array[0..3] of Integer = (74, 75, 243, 244);
  // Door_Close, Door_Open, Door_Raise, Door_LockedRaise with tag 0 act on the sector behind
  HEXEN_MANUAL: array[0..3] of Integer = (10, 11, 12, 13);
  // Teleport, Teleport_NoFog
  HEXEN_TELEPORTS: array[0..1] of Integer = (70, 71);
  HEXEN_STARTS: array[0..8] of Integer = (1, 2, 3, 4, 11, 9100, 9101, 9102, 9103);
  PROFILE_NAMES: array[0..3] of string = ('doom', 'heretic', 'hexen', 'strife');

resourcestring
  SUnknownGame = 'Unknown game "%s": use doom, heretic, hexen or strife';

{ TMcpGameProfiles }

class function TMcpGameProfiles.Keyed(ANumber, AKey: Integer): TMcpKeyedNumber;
begin
  Result.Number := ANumber;
  Result.Key := AKey;
end;

class function TMcpGameProfiles.Contains(const AValues: TArray<Integer>; AValue: Integer): Boolean;
var
  LValue: Integer;
begin
  for LValue in AValues do
    if LValue = AValue then
      Exit(True);
  Result := False;
end;

class function TMcpGameProfiles.KeyOf(const AKeyed: TArray<TMcpKeyedNumber>; ANumber: Integer): Integer;
var
  LKeyed: TMcpKeyedNumber;
begin
  for LKeyed in AKeyed do
    if LKeyed.Number = ANumber then
      Exit(LKeyed.Key);
  Result := MCP_KEY_NONE;
end;

class function TMcpGameProfiles.Doom: TMcpGameProfile;
begin
  Result := Default(TMcpGameProfile);
  Result.Name := PROFILE_NAMES[0];
  Result.Format := TMcpLevelFormat.Doom;
  Result.DefaultThingFlags := SKILL_FLAGS;
  Result.SkillFlags := SKILL_FLAGS;
  Result.StartTypes := TArray<Integer>.Create(DOOM_STARTS[0], DOOM_STARTS[1], DOOM_STARTS[2],
    DOOM_STARTS[3], DOOM_STARTS[4]);
  Result.ExitSpecials := TArray<Integer>.Create(DOOM_EXITS[0], DOOM_EXITS[1], DOOM_EXITS[2],
    DOOM_EXITS[3], DOOM_EXITS[4], DOOM_EXITS[5]);
  Result.ManualSpecials := TArray<Integer>.Create(DOOM_MANUAL[0], DOOM_MANUAL[1], DOOM_MANUAL[2],
    DOOM_MANUAL[3], DOOM_MANUAL[4], DOOM_MANUAL[5], DOOM_MANUAL[6], DOOM_MANUAL[7], DOOM_MANUAL[8],
    DOOM_MANUAL[9]);
  Result.TeleportSpecials := TArray<Integer>.Create(DOOM_TELEPORTS[0], DOOM_TELEPORTS[1],
    DOOM_TELEPORTS[2], DOOM_TELEPORTS[3], DOOM_TELEPORTS[4], DOOM_TELEPORTS[5], DOOM_TELEPORTS[6],
    DOOM_TELEPORTS[7], DOOM_TELEPORTS[8], DOOM_TELEPORTS[9]);
  // DR, D1, SR and S1 locked doors of Doom
  Result.LockedSpecials := TArray<TMcpKeyedNumber>.Create(Keyed(26, KEY_BLUE), Keyed(27, KEY_YELLOW),
    Keyed(28, KEY_THIRD), Keyed(32, KEY_BLUE), Keyed(33, KEY_THIRD), Keyed(34, KEY_YELLOW),
    Keyed(99, KEY_BLUE), Keyed(133, KEY_BLUE), Keyed(134, KEY_THIRD), Keyed(135, KEY_THIRD),
    Keyed(136, KEY_YELLOW), Keyed(137, KEY_YELLOW));
  // key cards and skull keys open the same doors
  Result.Keys := TArray<TMcpKeyedNumber>.Create(Keyed(5, KEY_BLUE), Keyed(40, KEY_BLUE),
    Keyed(6, KEY_YELLOW), Keyed(39, KEY_YELLOW), Keyed(13, KEY_THIRD), Keyed(38, KEY_THIRD));
  // in DOOM.WAD, DOOM2.WAD and Freedoom alike
  Result.DefaultWall := 'STARTAN3';
  Result.DefaultFloor := 'FLOOR4_8';
  Result.DefaultCeiling := 'CEIL3_5';
end;

class function TMcpGameProfiles.Heretic: TMcpGameProfile;
begin
  Result := Doom;
  Result.Name := PROFILE_NAMES[1];
  // the Doom exits and the W1 secret exit of Heretic (105)
  Result.ExitSpecials := Result.ExitSpecials + [105];
  Result.TeleportSpecials := TArray<Integer>.Create(39, 97);
  // the locked doors of Heretic: blue, yellow and green
  Result.LockedSpecials := TArray<TMcpKeyedNumber>.Create(Keyed(26, KEY_BLUE), Keyed(27, KEY_YELLOW),
    Keyed(28, KEY_THIRD), Keyed(32, KEY_BLUE), Keyed(33, KEY_THIRD), Keyed(34, KEY_YELLOW));
  Result.Keys := TArray<TMcpKeyedNumber>.Create(Keyed(79, KEY_BLUE), Keyed(80, KEY_YELLOW),
    Keyed(73, KEY_THIRD));
  // the textures of Doom are not in HERETIC.WAD: the description has to name them
  Result.DefaultWall := '';
  Result.DefaultFloor := '';
  Result.DefaultCeiling := '';
end;

class function TMcpGameProfiles.Hexen: TMcpGameProfile;
begin
  Result := Default(TMcpGameProfile);
  Result.Name := PROFILE_NAMES[2];
  Result.Format := TMcpLevelFormat.Hexen;
  Result.DefaultThingFlags := HEXEN_DEFAULT_FLAGS;
  Result.SkillFlags := SKILL_FLAGS;
  Result.StartTypes := TArray<Integer>.Create(HEXEN_STARTS[0], HEXEN_STARTS[1], HEXEN_STARTS[2],
    HEXEN_STARTS[3], HEXEN_STARTS[4], HEXEN_STARTS[5], HEXEN_STARTS[6], HEXEN_STARTS[7],
    HEXEN_STARTS[8]);
  Result.ExitSpecials := TArray<Integer>.Create(HEXEN_EXITS[0], HEXEN_EXITS[1], HEXEN_EXITS[2],
    HEXEN_EXITS[3]);
  Result.ManualSpecials := TArray<Integer>.Create(HEXEN_MANUAL[0], HEXEN_MANUAL[1], HEXEN_MANUAL[2],
    HEXEN_MANUAL[3]);
  Result.TeleportSpecials := TArray<Integer>.Create(HEXEN_TELEPORTS[0], HEXEN_TELEPORTS[1]);
  Result.ArgumentTags := True;
end;

class function TMcpGameProfiles.Strife: TMcpGameProfile;
begin
  Result := Doom;
  Result.Name := PROFILE_NAMES[3];
  Result.TeleportSpecials := TArray<Integer>.Create(39, 97);
  // the many keys of Strife are not modelled: its locked doors count as open
  Result.LockedSpecials := nil;
  Result.Keys := nil;
  Result.DefaultWall := '';
  Result.DefaultFloor := '';
  Result.DefaultCeiling := '';
end;

class function TMcpGameProfiles.Find(const AName: string): TMcpGameProfile;
begin
  if SameText(AName, PROFILE_NAMES[0]) then
    Result := Doom
  else if SameText(AName, PROFILE_NAMES[1]) then
    Result := Heretic
  else if SameText(AName, PROFILE_NAMES[2]) then
    Result := Hexen
  else if SameText(AName, PROFILE_NAMES[3]) then
    Result := Strife
  else
    raise EMcpToolException.CreateFmt(SUnknownGame, [AName]);
end;

class function TMcpGameProfiles.ForFormat(AFormat: TMcpLevelFormat): TMcpGameProfile;
begin
  if AFormat = TMcpLevelFormat.Hexen then
    Result := Hexen
  else
    Result := Doom;
end;

class function TMcpGameProfiles.Names: TArray<string>;
begin
  Result := TArray<string>.Create(PROFILE_NAMES[0], PROFILE_NAMES[1], PROFILE_NAMES[2], PROFILE_NAMES[3]);
end;

end.
