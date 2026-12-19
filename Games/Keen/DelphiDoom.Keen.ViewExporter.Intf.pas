{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ViewExporter.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   Shows a part of a map as the game does (the tile refresh manager on the video memory of the EGA, with the
  ///   sprites) and saves the 320x200 screen as an image file
  /// </summary>
  IKeenViewExporter = interface
    ['{B6C2E8F4-17A3-4D59-8E0B-92F5D3A61C07}']
    /// <summary>The screen of the map of the slot AMapNumber with the origin at the global position (AGlobalX, AGlobalY)</summary>
    procedure SaveViewPicture(AMapNumber, AGlobalX, AGlobalY: Integer; const ASprites: array of TKeenViewSprite;
      const APath: string);
  end;

implementation

end.
