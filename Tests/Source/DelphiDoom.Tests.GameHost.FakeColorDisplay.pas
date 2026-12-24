{******************************************************************************}
{                                                                              }
{  DelphiDoom: a fake display with the placement and the picture of colors     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.GameHost.FakeColorDisplay;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Video.Intf,
  DelphiDoom.GameHost.TrueColor.Intf;

type
  /// <summary>A display with the placement and the picture of colors, which writes in a journal</summary>
  TFakeColorDisplay = class(TInterfacedObject, IGameHostVideoDevice, IGameHostWindowPlacement,
    IGameHostTrueColorDisplay)
  strict private
    FJournal: TStrings;
  public
    /// <summary>Writes in AJournal, which is not owned</summary>
    constructor Create(const AJournal: TStrings);
    /// <summary>Writes the call in the journal</summary>
    procedure SetMode(var AWidth, AHeight: Integer; AFullscreen: Boolean);
    /// <summary>Writes the size of the picture in the journal</summary>
    procedure Present(const APixels: TBytes; AWidth, AHeight: Integer; const APalette: TGameHostPalette);
    /// <summary>Writes the title in the journal</summary>
    procedure SetTitle(const ATitle: string);
    /// <summary>Writes the placement in the journal</summary>
    procedure SetWindowPlacement(AFixed: Boolean; AX, AY: Integer; ACentered: Boolean);
    /// <summary>Writes the size in the journal and accepts the picture</summary>
    function PresentTrueColor(const APixels: TGameHostTrueColorPixels; AWidth, AHeight: Integer): Boolean;
  end;

implementation

constructor TFakeColorDisplay.Create(const AJournal: TStrings);
begin
  inherited Create;
  FJournal := AJournal;
end;

procedure TFakeColorDisplay.SetMode(var AWidth, AHeight: Integer; AFullscreen: Boolean);
begin
  FJournal.Add('mode');
end;

procedure TFakeColorDisplay.Present(const APixels: TBytes; AWidth, AHeight: Integer;
  const APalette: TGameHostPalette);
begin
  FJournal.Add(Format('present:%dx%d', [AWidth, AHeight]));
end;

procedure TFakeColorDisplay.SetTitle(const ATitle: string);
begin
  FJournal.Add('title:' + ATitle);
end;

procedure TFakeColorDisplay.SetWindowPlacement(AFixed: Boolean; AX, AY: Integer; ACentered: Boolean);
begin
  FJournal.Add(Format('place:%s:%d,%d:%s', [BoolToStr(AFixed, True), AX, AY, BoolToStr(ACentered, True)]));
end;

function TFakeColorDisplay.PresentTrueColor(const APixels: TGameHostTrueColorPixels; AWidth,
  AHeight: Integer): Boolean;
begin
  FJournal.Add(Format('colors:%dx%d', [AWidth, AHeight]));
  Result := True;
end;

end.
