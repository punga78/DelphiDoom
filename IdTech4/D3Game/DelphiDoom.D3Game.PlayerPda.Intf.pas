{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the PDA of the player asks the       }
{  engine                                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.PlayerPda.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Intf;

type
  /// <summary>What the PDA of the player asks of the engine: the declarations and the name of the player</summary>
  ID3PlayerPdaServices = interface
    ['{6B1E3C94-2F7A-4D58-9A06-C83E5F17B2D4}']
    /// <summary>declManager (the PDAs, videos, audio logs, e-mails)</summary>
    function GetDecls: IDeclFinder;
    /// <summary>cvarSystem-&gt;GetCVarString( "ui_name" )</summary>
    function GetPlayerName: AnsiString;
  end;

  /// <summary>
  ///   What a game gives to its local player for the PDA (Supports on the game); nil services: no PDA is found
  /// </summary>
  // stile-ok: S05 la sorgente esiste solo per dare i servizi dichiarati qui
  ID3PlayerPdaSource = interface
    ['{2D8A5F13-C46B-4E97-B1A0-7F3E92C6D458}']
    /// <summary>The services of the PDA; nil without them</summary>
    function GetPdaServices: ID3PlayerPdaServices;
  end;

implementation

end.
