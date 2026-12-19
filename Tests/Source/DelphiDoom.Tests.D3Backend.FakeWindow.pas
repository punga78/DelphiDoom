{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the window                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeWindow;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.D3Backend.Window.Intf;

type
  /// <summary>ID3BackendWindow for the tests: the swap is the line GLimp_SwapBuffers() of the harness</summary>
  TTestD3BackendWindow = class(TInterfacedObject, ID3BackendWindow)
  strict private
    FLines: TStrings;
    FSwaps: Integer;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ALines: TStrings);
    /// <summary>Writes GLimp_SwapBuffers() and counts the swap</summary>
    procedure SwapBuffers;
    /// <summary>The swaps</summary>
    property Swaps: Integer read FSwaps;
  end;

implementation

{ TTestD3BackendWindow }

constructor TTestD3BackendWindow.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TTestD3BackendWindow.SwapBuffers;
begin
  Inc(FSwaps);
  FLines.Add('GLimp_SwapBuffers()');
end;

end.
