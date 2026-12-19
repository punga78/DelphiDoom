{******************************************************************************}
{                                                                              }
{  DelphiDoom: racing library - the contracts                                  }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Racing.PlayerEvents.Intf;

{$I DelphiDoom.Racing.inc}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.Racing.Types;

type
  /// <summary>What happens in the game when the laps of a player change</summary>
  IRacingPlayerEvents = interface
    ['{19F6D3A8-5C27-4E90-B8A4-6D1E0F7B3C52}']
    /// <summary>A lap was completed: the game stores the result and asks if it is a record</summary>
    procedure LapCompleted(const AScore: TRacingScore);
    /// <summary>The result of the player after a lap or at the end of the race</summary>
    procedure ScoreChanged(const AScore: TRacingScore);
  end;

implementation

end.
