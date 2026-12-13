{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - who reads the MODELDEF                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ModelDefParsers.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Anim.Intf;

type
  /// <summary>The reader of the MODELDEF declarations; the declarations are made before it can exist</summary>
  ID3ModelDefParsers = interface
    ['{8C6D2F93-1A04-4B7E-8D5B-E2F9A0C43B67}']
    /// <summary>nil when there is no game to read them with</summary>
    function GetParser: IModelDefParser;
  end;

implementation

end.
