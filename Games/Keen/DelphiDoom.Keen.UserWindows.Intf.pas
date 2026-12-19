{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.UserWindows.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf,
  DelphiDoom.Keen.BufferedVideo.Intf;

type
  /// <summary>The windows and the printing of the user manager (id_us.c)</summary>
  IKeenUserWindows = interface
    /// <summary>Returns the current window rectangle.</summary>
    ['{E48A60D2-7B31-4C59-9F06-3D15C7A2E8B4}']
    function GetWindow: TKeenWindowRec;
    /// <summary>Returns the X print position.</summary>
    function GetPrintX: Integer;
    /// <summary>Sets the X print position.</summary>
    procedure SetPrintX(AValue: Integer);
    /// <summary>Returns the Y print position.</summary>
    function GetPrintY: Integer;
    /// <summary>Sets the Y print position.</summary>
    procedure SetPrintY(AValue: Integer);
    /// <summary>Returns the buffered video the windows draw on.</summary>
    function GetVideo: IKeenBufferedVideo;
    /// <summary>US_Print: line feeds go to the left of the window, a line down</summary>
    procedure Print(const AText: AnsiString);
    /// <summary>Prints an unsigned number at the print position.</summary>
    procedure PrintUnsigned(AValue: Cardinal);
    /// <summary>Prints a signed number at the print position.</summary>
    procedure PrintSigned(AValue: Integer);
    /// <summary>USL_PrintInCenter</summary>
    procedure PrintInCenter(const AText: AnsiString; const ARect: TKeenRect);
    /// <summary>Prints the text centered in the window.</summary>
    procedure PrintCentered(const AText: AnsiString);
    /// <summary>US_CPrintLine; a string wider than the window is an EKeenException (Quit in the C)</summary>
    procedure CPrintLine(const AText: AnsiString);
    /// <summary>Prints the text, centering each line in the window.</summary>
    procedure CPrint(const AText: AnsiString);
    /// <summary>Clears the window.</summary>
    procedure ClearWindow;
    /// <summary>US_DrawWindow: the place and the size are in characters of 8 pixels</summary>
    procedure DrawWindow(AX, AY, AWidth, AHeight: Integer);
    /// <summary>Opens a window of the given size centered on the screen.</summary>
    procedure CenterWindow(AWidth, AHeight: Integer);
    /// <summary>US_SaveWindow</summary>
    function SaveWindow: TKeenWindowRec;
    /// <summary>Restores the given window rectangle.</summary>
    procedure RestoreWindow(const AWindow: TKeenWindowRec);
    /// <summary>Changes the window in place (the C code adds to WindowX and the like)</summary>
    procedure SetWindow(const AWindow: TKeenWindowRec);
    /// <summary>
    ///   US_LineInput: a line of text typed at (AX, AY). False if the player left with escape (ABuffer is then not
    ///   changed)
    /// </summary>
    function LineInput(AX, AY: Integer; var ABuffer: AnsiString; const ADefault: AnsiString; AEscapeOk: Boolean;
      AMaxChars, AMaxWidth: Integer): Boolean;
    /// <summary>Current window rectangle.</summary>
    property Window: TKeenWindowRec read GetWindow;
    /// <summary>X print position.</summary>
    property PrintX: Integer read GetPrintX write SetPrintX;
    /// <summary>Y print position.</summary>
    property PrintY: Integer read GetPrintY write SetPrintY;
    /// <summary>Buffered video the windows draw on.</summary>
    property Video: IKeenBufferedVideo read GetVideo;
  end;

implementation

end.
