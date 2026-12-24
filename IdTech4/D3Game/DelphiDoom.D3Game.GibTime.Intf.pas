{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the time of the next gib (contract)       }
{                                                                              }
{  gameLocal.GetGibTime and SetGibTime (nextGibTime of idGameLocal) as an      }
{  interface of the game. Written for this repository; licensed under the GNU  }
{  General Public License, version 2 or later.                                 }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.GibTime.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>The time before which no entity gibs (idGameLocal::nextGibTime, 0 when a map is loaded)</summary>
  ID3GibTime = interface
    ['{8E4F2A61-3B7C-4D95-A1E0-5C2B9D6F7A13}']
    /// <summary>idGameLocal::GetGibTime</summary>
    function GetGibTime: Integer;
    /// <summary>idGameLocal::SetGibTime</summary>
    procedure SetGibTime(const ATime: Integer);
  end;

implementation

end.
