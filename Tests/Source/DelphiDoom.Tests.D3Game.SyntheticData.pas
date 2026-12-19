{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 composition roots - the files of a tiny     }
{  game, written for these tests (no game data)                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SyntheticData;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   What the composition roots need besides the map of <c>TD3MapRig</c>: the default scripts, the entityDefs and
  ///   the materials
  /// </summary>
  TD3SyntheticData = class
  public const
    /// <summary>script/doom_defs.script: only the events the scripts of the tests call</summary>
    DOOM_DEFS: AnsiString =
      'scriptEvent void println( string text );'#10 +
      'scriptEvent void waitFor( entity mover );'#10;
    /// <summary>script/doom_main.script</summary>
    DOOM_MAIN: AnsiString = 'void doom_main() { sys.println( "default function ran" ); }'#10;
    /// <summary>A file of the folder def</summary>
    DECLS: AnsiString =
      'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
      'entityDef func_door { "spawnclass" "idDoor" }'#10 +
      'entityDef player_doommarine { "spawnclass" "idPlayer" }'#10 +
      'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
      'entityDef target_endlevel { "spawnclass" "idTarget_EndLevel" }'#10 +
      // the original stops the game in idPlayer::Init without it (idWeapon::GetAmmoNameForNum)
      'entityDef ammo_types { "ammo_bullets" "1" }'#10;
    /// <summary>A file of the folder materials</summary>
    MATERIALS: AnsiString =
      'textures/solid { solid }'#10 +
      '_tracemodel { solid }'#10;
  end;

implementation

end.
