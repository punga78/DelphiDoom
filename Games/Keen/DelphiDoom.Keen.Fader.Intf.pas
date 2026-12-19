{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Fader.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>The palette registers of the EGA and the fades of id_vw.c</summary>
  IKeenFader = interface
    ['{B7203F6C-D418-4E95-A3C7-09F62E8B5D11}']
    /// <summary>The 16 palette registers as they are now (a color number of the EGA for each color of a pixel)</summary>
    function Registers: TKeenPaletteRegisters;
    /// <summary>Tells whether the screen is currently faded.</summary>
    function IsFaded: Boolean;
    /// <summary>Restores the default palette colors.</summary>
    procedure SetDefaultColors;
    /// <summary>Fades the screen out to black.</summary>
    procedure FadeOut;
    /// <summary>Fades the screen in from black to the normal colors.</summary>
    procedure FadeIn;
    /// <summary>Fades the screen up to the brightest level.</summary>
    procedure FadeUp;
    /// <summary>Fades the screen down from the brightest level.</summary>
    procedure FadeDown;
  end;

implementation

end.
