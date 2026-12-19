{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the commands of the players (contract)    }
{                                                                              }
{  Where the game gets the usercmd_t of each tic (the clientCmds that the      }
{  session gives to idGameLocal::RunFrame). Written for the repository.        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Usercmds.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Host.Input.Types;

type
  /// <summary>The usercmd of the local player for a tic</summary>
  ID3UsercmdSource = interface
    ['{2F6A9D13-7C48-4E05-B1A2-93D0E5C7F861}']
    /// <summary>The command of that tic</summary>
    function TicCmd(const ATicNumber: Integer): TD3Usercmd;
  end;

implementation

end.
