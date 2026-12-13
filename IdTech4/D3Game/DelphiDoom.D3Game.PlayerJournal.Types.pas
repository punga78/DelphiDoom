{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the types of the journal of the player    }
{                                                                              }
{  Reduced port of Doom 3 (id Software): game\Player.cpp (GivePDA, GiveEmail,  }
{  GiveVideo, GiveObjective, CompleteObjective, the tip and objective windows) }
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
unit DelphiDoom.D3Game.PlayerJournal.Types;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>idObjectiveInfo: an objective the player has</summary>
  TD3ObjectiveInfo = record
    /// <summary>The title, which is what completes it</summary>
    Title: AnsiString;
    /// <summary>The text</summary>
    Text: AnsiString;
    /// <summary>The picture</summary>
    Screenshot: AnsiString;
  end;

implementation

end.
