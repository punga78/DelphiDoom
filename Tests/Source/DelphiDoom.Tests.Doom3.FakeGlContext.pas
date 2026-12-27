{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - a window that is not one          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.FakeGlContext;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Backend.GlContext.Intf;

type
  /// <summary>The window of the tests: it is never closed, its size does not change, it counts the swaps</summary>
  TTestDoom3FakeGlContext = class(TInterfacedObject, ID3GlContext)
  strict private
    FSwaps: Integer;
  public
    /// <summary>Counts the swap</summary>
    procedure SwapBuffers;
    /// <summary>Always True: the window stays open</summary>
    function Pump: Boolean;
    /// <summary>640</summary>
    function ClientWidth: Integer;
    /// <summary>480</summary>
    function ClientHeight: Integer;
    /// <summary>The swaps so far</summary>
    property Swaps: Integer read FSwaps;
  end;

implementation

const
  CLIENT_WIDTH = 640;
  CLIENT_HEIGHT = 480;

{ TTestDoom3FakeGlContext }

procedure TTestDoom3FakeGlContext.SwapBuffers;
begin
  Inc(FSwaps);
end;

function TTestDoom3FakeGlContext.Pump: Boolean;
begin
  Result := True;
end;

function TTestDoom3FakeGlContext.ClientWidth: Integer;
begin
  Result := CLIENT_WIDTH;
end;

function TTestDoom3FakeGlContext.ClientHeight: Integer;
begin
  Result := CLIENT_HEIGHT;
end;

end.
