{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - a display that is a block of memory       }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.MemoryVideoDevice;

{$I DelphiDoom.XcomEngine.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf;

type
  /// <summary>
  ///   IXcomVideoDevice without a window: it keeps the last picture it was given. It is the display of the tests and
  ///   of the screenshots taken with no window (-shot); the size asked for is the size it takes
  /// </summary>
  TXcomMemoryVideoDevice = class(TInterfacedObject, IXcomVideoDevice)
  strict private
    FPixels: TBytes;
    FWidth: Integer;
    FHeight: Integer;
    FPalette: TXcomColors;
    FPresented: Integer;
    FTitle: string;
  public
    /// <summary>Sets the video mode, keeping the requested size.</summary>
    procedure SetMode(var AWidth, AHeight: Integer; AFullscreen: Boolean);
    /// <summary>Stores the indexed frame and its palette.</summary>
    procedure Present(const APixels: TBytes; AWidth, AHeight: Integer; const APalette: TXcomColors);
    /// <summary>Stores the window title.</summary>
    procedure SetTitle(const ATitle: string);
    /// <summary>Indexed pixels of the last frame.</summary>
    property Pixels: TBytes read FPixels;
    /// <summary>Width of the last frame.</summary>
    property Width: Integer read FWidth;
    /// <summary>Height of the last frame.</summary>
    property Height: Integer read FHeight;
    /// <summary>Palette of the last frame.</summary>
    property Palette: TXcomColors read FPalette;
    /// <summary>How many pictures were presented</summary>
    property Presented: Integer read FPresented;
    /// <summary>Window title last set.</summary>
    property Title: string read FTitle;
  end;

implementation

procedure TXcomMemoryVideoDevice.SetMode(var AWidth, AHeight: Integer; AFullscreen: Boolean);
begin
  FWidth := AWidth;
  FHeight := AHeight;
end;

procedure TXcomMemoryVideoDevice.Present(const APixels: TBytes; AWidth, AHeight: Integer; const APalette: TXcomColors);
begin
  FPixels := Copy(APixels);
  FWidth := AWidth;
  FHeight := AHeight;
  FPalette := APalette;
  Inc(FPresented);
end;

procedure TXcomMemoryVideoDevice.SetTitle(const ATitle: string);
begin
  FTitle := ATitle;
end;

end.
