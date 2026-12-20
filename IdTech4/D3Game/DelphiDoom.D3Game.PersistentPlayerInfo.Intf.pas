{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the session asks of the game about   }
{  the player between two maps                                                 }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PersistentPlayerInfo.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict;

type
  /// <summary>
  ///   <c>game->GetPersistentPlayerInfo</c> and <c>game->SetPersistentPlayerInfo</c>: what the player of a client
  ///   carries to the next map (health, armor, ammo, weapons, items)
  /// </summary>
  ID3PersistentPlayerInfo = interface
    ['{8C2E4A71-6D0B-4F95-B3A8-1E7D9C5F2046}']
    /// <summary>The info of the player now (empty without a player); the dictionary belongs to the game</summary>
    function GetPersistentPlayerInfo(const AClientNum: Integer): TIdDict;
    /// <summary>A copy of the info that the next spawn of the player of the client takes</summary>
    procedure SetPersistentPlayerInfo(const AClientNum: Integer; const AInfo: TIdDict);
  end;

implementation

end.
