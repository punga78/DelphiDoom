{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the window of the recorded frames              }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.NullWindow;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Backend.Window.Intf;

type
  /// <summary>The window of Doom3 -record: there is no screen, a swap only counts</summary>
  TD3NullWindow = class(TInterfacedObject, ID3BackendWindow)
  strict private
    FSwaps: Integer;
  public
    /// <summary>Counts the swap</summary>
    procedure SwapBuffers;
    /// <summary>The swaps so far</summary>
    property Swaps: Integer read FSwaps;
  end;

implementation

{ TD3NullWindow }

procedure TD3NullWindow.SwapBuffers;
begin
  Inc(FSwaps);
end;

end.
