{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the fields of the game a save holds      }
{                                                                              }
{  Port of Doom 3 (id Software): the members of idGameLocal that              }
{  idGameLocal::SaveGame writes and InitFromSaveGame reads (Game_local.cpp).   }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SaveGame.Types;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The counters, the clock, the random seed and the cinematic of idGameLocal as a save holds them (the members of
  ///   the game that idGameLocal::SaveGame writes besides the objects)
  /// </summary>
  TD3GameSaveState = record
    FirstFreeIndex: Integer;
    NumEntities: Integer;
    NumEntitiesToDeactivate: Integer;
    SortPushers: Boolean;
    SortTeamMasters: Boolean;
    RandomSeed: Integer;
    SessionCommand: AnsiString;
    CinematicSkipTime: Integer;
    CinematicStopTime: Integer;
    CinematicMaxSkipTime: Integer;
    InCinematic: Boolean;
    SkipCinematic: Boolean;
    FrameNum: Integer;
    PreviousTime: Integer;
    Time: Integer;
    VacuumAreaNum: Integer;
    SpawnCount: Integer;
    // T33: gameLocal.camera, an entity of the save (nil: the view of the player)
    Camera: TObject;
    // idGameLocal::nextGibTime: the time before which no other gib makes its sound
    NextGibTime: Integer;
  end;

implementation

end.
