{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer - a context that is not one     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.GlContextFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  DelphiDoom.Q3Render.Context.Intf, DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>IQ3GlContext over a given IQ3GlApi: it counts the swaps</summary>
  TQ3FakeGlContext = class(TInterfacedObject, IQ3GlContext)
  strict private
    FApi: IQ3GlApi;
    FPresents: Integer;
  public
    /// <summary>The calls go to AApi</summary>
    constructor Create(const AApi: IQ3GlApi);
    /// <inheritdoc/>
    function GetApi: IQ3GlApi;
    /// <inheritdoc/>
    function Describe: string;
    /// <inheritdoc/>
    procedure Present;
    /// <summary>How many times Present was called</summary>
    property Presents: Integer read FPresents;
  end;

implementation

constructor TQ3FakeGlContext.Create(const AApi: IQ3GlApi);
begin
  inherited Create;
  FApi := AApi;
end;

function TQ3FakeGlContext.GetApi: IQ3GlApi;
begin
  Result := FApi;
end;

function TQ3FakeGlContext.Describe: string;
begin
  Result := 'fake OpenGL';
end;

procedure TQ3FakeGlContext.Present;
begin
  Inc(FPresents);
end;

end.
