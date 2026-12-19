{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Random.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>US_RndT: the random numbers of the game, a table of 256 bytes that is read one after the other</summary>
  IKeenRandom = interface
    ['{8D31F7A2-04C9-4B65-A2E8-5C0A9B17D3E6}']
    /// <summary>US_InitRndT: where the table starts: the low byte of the time if ARandomize, otherwise 0</summary>
    procedure Initialize(ARandomize: Boolean; ATime: Integer);
    /// <summary>The next byte of the table (the index goes up before it is read)</summary>
    function RndT: Byte;
  end;

implementation

end.
