{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Rlew.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The RLEW expansion of the maps (CA_RLEWexpand)</summary>
  IKeenRlew = interface
    ['{C83D0F52-1A6B-4E97-B4C5-7E29A1D80F36}']
    /// <summary>
    ///   Expands ADestLength bytes (words, the odd byte is not written) from the words of ASource that start
    ///   at ASourceOffset. A word equal to ATag is followed by a count and a value
    /// </summary>
    function Expand(const ASource: TBytes; ASourceOffset, ADestLength: Integer;
      ATag: Word): TBytes;
  end;

implementation

end.
