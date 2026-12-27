{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the topics of docs_search                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.DocsCatalog;

{$I DelphiDoom.Mcp.inc}

interface

uses
  DelphiDoom.Mcp.Docs.Types,
  DelphiDoom.Mcp.Docs.Intf;

type
  /// <summary>
  ///   The documentation written in the server: only what a model needs to make a level and try
  ///   it. The worked example has been run with the engine (docs\MCP_SERVER.md)
  /// </summary>
  TMcpDocsCatalog = class(TInterfacedObject, IMcpDocsCatalog)
  strict private
    class function Topic(const AName, ATitle: string; const ALines: array of string): TMcpDocTopic; static;
  public
    /// <summary>Every topic</summary>
    function Topics: TArray<TMcpDocTopic>;
  end;

implementation

{ TMcpDocsCatalog }

class function TMcpDocsCatalog.Topic(const AName, ATitle: string; const ALines: array of string): TMcpDocTopic;
var
  LIndex: Integer;
begin
  Result.Name := AName;
  Result.Title := ATitle;
  Result.Text := '';
  for LIndex := 0 to High(ALines) do
    Result.Text := Result.Text + ALines[LIndex] + #10;
end;

function TMcpDocsCatalog.Topics: TArray<TMcpDocTopic>;
begin
  Result := [
    Topic('wad', 'WAD files, lumps and the lumps of a map', [
      'A WAD is "IWAD" (a whole game) or "PWAD" (an addition loaded after it), then a directory of lumps with',
      'names of at most 8 characters. A later lump with the same name wins.',
      'A Doom map is the marker (MAP01 or E1M1) followed by THINGS, LINEDEFS, SIDEDEFS, VERTEXES, SEGS,',
      'SSECTORS, NODES, SECTORS, REJECT, BLOCKMAP (Hexen also BEHAVIOR). level_create and level_edit write all',
      'of them. Tools: wad_info, wad_list_lumps, wad_read_lump, wad_create, wad_put_lump, wad_move_lump,',
      'wad_rename_lump, wad_remove_lump, level_check.',
      'Doom 2 and Freedoom 2 use MAPxx, Doom, Heretic and Freedoom 1 use ExMy.']),
    Topic('level', 'level_create: rooms, lines, things', [
      'Coordinates are map units, y up (north). "sectors" are polygons of [x, y] corners; rooms that share a',
      'stretch of wall are joined. A room inside another is a platform or a pit.',
      '"lines" give properties to walls: every wall that lies inside the segment from-to gets them (a segment',
      'shorter than the wall matches nothing). "front" is the side to the right going from -> to.',
      'A player needs 56 units of height and climbs steps of at most 24.',
      'level_check says whether the exit and the keys can be reached; its warnings are worth reading.']),
    Topic('doors', 'Doors, keys, exits and other line specials of Doom', [
      'Line specials: 1 door (open, wait, close), 26 blue, 27 yellow, 28 red door (manual: use the line, the',
      'sector behind it opens). 31 door stays open (32 blue, 33 red, 34 yellow). 11 exit switch (use),',
      '52 exit (walk over), 51 secret exit switch, 124 secret exit (walk). 62 lift (switch), 88 lift (walk),',
      '97 teleport (walk, to the teleport landing thing 14 in the tagged sector).',
      'A door is a thin sector with ceilingHeight equal to the floor height, texture "DOORTRAK" on its sides.',
      'Its two faces are lines with the door special, "front" toward the player who uses it, the texture in',
      '"front":{"upper":"BIGDOOR2"}.',
      'An exit switch is a one sided wall with special 11 and "front":{"middle":"SW1COMP"}.',
      'Sector specials: 9 secret, 7 damage 5%, 5 damage 10%, 16 damage 20%.']),
    Topic('things', 'Thing numbers of Doom', [
      '1..4 player starts, 11 deathmatch start, 14 teleport landing.',
      'Monsters: 3004 zombieman, 9 shotgun guy, 3001 imp, 3002 demon, 3003 baron, 3005 cacodemon.',
      'Weapons and ammo: 2001 shotgun, 2002 chaingun, 2007 clip, 2008 shells, 2048 box of bullets.',
      'Health and armor: 2011 stimpack, 2012 medikit, 2014 health bonus, 2015 armor bonus, 2018 green armor.',
      'Keys: 5 blue card, 6 yellow card, 13 red card, 40 blue skull, 39 yellow skull, 38 red skull.',
      'Decoration: 2035 barrel, 2028 lamp, 35 candelabra.']),
    Topic('pilot', 'pilot script: the steps of "script"', [
      'One step for line, "#" starts a comment. Coordinates are map units (those of the state x, y).',
      'hold TICS [forward N] [back N] [side N] [turn N] [fire] [use] [weapon N]   keys held (35 tics a second)',
      'goto X Y [radius N] [speed N] [timeout TIC] [fire] [use] [fight] [range N]   turn to the point and walk',
      'face X Y [timeout TIC]   turn without walking        hunt TICS [range N]   fight the monsters in sight',
      'heal HEALTH TICS   wait, fighting        climb Z   jump or crouch to the height        shot N   picture',
      'Use "use" acts once every 6 tics: "face" the wall or door, then "hold 6 use". A door takes about 40',
      'tics to open. "goto" gives up after 700 tics (GAVE UP) and the run fails; it walks in a straight line,',
      'so give a point for each turn of the way. The script plays only while a level runs: after the exit',
      'switch the intermission shows ("shot" a few tics later photographs it).']),
    Topic('try', 'game_run, demo_record, demo_play: trying a level', [
      'game_run plays a map without a window: the automatic pilot (random walk, shoots and uses; it does not',
      'know the way) or "script". Check "outcome", "mapFromIwad" (must be false for your map), "errors",',
      '"state" (x, y, health), the frame, and with a script "pilot.levelLeft" (the exit was taken).',
      'demo_record is game_run that writes a .lmp; demo_play plays it: with "compareState" set to the',
      'state.file of the recording, "sameState" says the level still behaves the same. The same iwad and',
      'files must be given. With the shareware DOOM1.WAD a PWAD needs "devparm".']),
    Topic('graphics', 'Images: patches, sprites, flats, palettes', [
      'image_import turns a PNG into a patch, a sprite (between SS_START and SS_END), a flat (square, a power',
      'of two from 64 to 4096, between FF_START and FF_END) or a menu graphic, with the palette of a game or',
      'the PLAYPAL of a WAD. Alpha below 128 is transparent (flats have no transparency).',
      'Sprite names: 4 letters, a frame letter, a rotation 0..8 (0 = seen the same from every side), e.g.',
      'TROOA0. image_export gives a PNG back. palette_create makes PLAYPAL and COLORMAP.']),
    Topic('sound', 'Sounds and music', [
      'sound_import makes a DMX lump (format 3, 8 bit mono, any rate up to 65535 Hz, no resampling) from a',
      'WAV and other formats; sound effects are lumps DSxxxxxx. sound_export gives a WAV.',
      'music_import: MUS stays, MIDI and XMI become MUS (or MIDI). Doom 2 music lumps are D_xxxxxx.']),
    Topic('definitions', 'DEHACKED, UMAPINFO, ACTORDEF, DECORATE', [
      'defs_edit checks the text and puts it in its lump; with warnings it writes only with "force".',
      'DEHACKED (Boom syntax), e.g. "Misc 0" then "Initial Bullets = 100".',
      'UMAPINFO, e.g. "MAP MAP01 {" newline "levelname = \"Keys\"" newline "music = \"D_RUNNIN\"" newline',
      '"next = \"MAP02\"" newline "}" (pass "iwad" so that its musics count as present).',
      'ACTORDEF and DECORATE: only the shape is checked here; run game_run to hear the engine.']),
    Topic('scripting', 'ACS and DDScript', [
      'script_compile with "acs" compiles to the BEHAVIOR of Hexen maps (only the line of the first error);',
      '"ddscript" compiles the Pascal Script of DelphiDoom with ddc_<game>.dll (line and column); include',
      'directives are refused.']),
    Topic('example', 'Worked example: three rooms, a red key, an exit', [
      'level_create {"path":"keys.wad","map":"MAP01","sectors":[',
      ' {"points":[[0,0],[256,0],[256,256],[0,256]]},',
      ' {"points":[[256,64],[272,64],[272,192],[256,192]],"ceilingHeight":0,"wall":"DOORTRAK"},',
      ' {"points":[[272,64],[528,64],[528,192],[272,192]]},',
      ' {"points":[[528,0],[784,0],[784,256],[528,256]]}],',
      ' "lines":[{"from":[256,192],"to":[256,64],"special":28,"front":{"upper":"BIGDOOR2"}},',
      '  {"from":[272,64],"to":[272,192],"special":28,"front":{"upper":"BIGDOOR2"}},',
      '  {"from":[784,256],"to":[784,0],"special":11,"front":{"middle":"SW1COMP"}}],',
      ' "things":[{"type":1,"x":64,"y":64,"angle":0},{"type":13,"x":192,"y":64},',
      '  {"type":3004,"x":440,"y":128,"angle":180},{"type":2012,"x":600,"y":60}]}',
      'Then game_run {"game":"doom","iwad":"...FREEDOOM2.WAD","files":["keys.wad"],"map":"MAP01",',
      '"script":"..."} with the script:',
      'goto 192 64', 'goto 220 128', 'face 272 128', 'hold 6 use', 'hold 40', 'goto 500 128 use',
      'goto 740 128 radius 24', 'face 800 128', 'hold 12 use', 'shot 1', 'hold 100', 'shot 2',
      'It takes the key, opens the two faces of the door, crosses the room and takes the exit.'])];
end;

end.
