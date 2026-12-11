{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - a screen without a window      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ScreenFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  DelphiDoom.Quake3.Screen.Intf, DelphiDoom.Quake3.Input.Intf, DelphiDoom.Q3Render.Context.Intf;

type
  /// <summary>IQ3Screen over a given context: the player closes it when Open is set to False</summary>
  TQ3FakeScreen = class(TInterfacedObject, IQ3Screen)
  strict private
    FContext: IQ3GlContext;
    FOpen: Boolean;
    FPumps: Integer;
  public
    /// <summary>An open screen with this context</summary>
    constructor Create(const AContext: IQ3GlContext);
    /// <inheritdoc/>
    function GetContext: IQ3GlContext;
    /// <inheritdoc/>
    function Pump: Boolean;
    /// <inheritdoc/>
    function GetMouseLook: IQ3MouseLook;
    /// <summary>What Pump answers</summary>
    property Open: Boolean read FOpen write FOpen;
    /// <summary>How many times Pump was called</summary>
    property Pumps: Integer read FPumps;
  end;

implementation

constructor TQ3FakeScreen.Create(const AContext: IQ3GlContext);
begin
  inherited Create;
  FContext := AContext;
  FOpen := True;
end;

function TQ3FakeScreen.GetContext: IQ3GlContext;
begin
  Result := FContext;
end;

function TQ3FakeScreen.GetMouseLook: IQ3MouseLook;
begin
  Result := nil;
end;

function TQ3FakeScreen.Pump: Boolean;
begin
  Inc(FPumps);
  Result := FOpen;
end;

end.
