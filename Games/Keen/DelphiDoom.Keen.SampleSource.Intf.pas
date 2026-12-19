{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.SampleSource.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>Something that makes sound: mono samples at the rate of the mixer</summary>
  IKeenSampleSource = interface
    ['{6C1F8A40-B2D5-4E97-9A03-58E7D1C4F2B6}']
    /// <summary>Adds its next ACount samples to the first ACount entries of ABuffer</summary>
    procedure AddSamples(const ABuffer: TArray<Integer>; ACount: Integer);
  end;

implementation

end.
