{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the contracts of the program Warcraft32           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.App.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>Where the pictures of the game go: a window, or nowhere (a run with no window has none)</summary>
  IWarFramePresenter = interface
    ['{3E81B5D7-0A42-4C96-8F13-A7D96C0E5B24}']
    /// <summary>Shows the picture (AWidth x AHeight, one $FFRRGGBB value per pixel, rows from the top)</summary>
    procedure Present(const APixels: TArray<Cardinal>; AWidth, AHeight: Integer);
    /// <summary>Says something to the player (the title of the window): "Game saved", the file that was loaded...</summary>
    procedure SetStatus(const AText: string);
  end;

implementation

end.
