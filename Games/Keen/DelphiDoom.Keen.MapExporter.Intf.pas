{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.MapExporter.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>Draws a map of the game and saves it as an image file</summary>
  IKeenMapExporter = interface
    ['{7D29B1F6-E0A4-4C35-8B71-3F5A92C0D148}']
    /// <summary>Saves the map of the slot AMapNumber; the file is overwritten</summary>
    procedure SaveMapPicture(AMapNumber: Integer; const APath: string);
  end;

implementation

end.
