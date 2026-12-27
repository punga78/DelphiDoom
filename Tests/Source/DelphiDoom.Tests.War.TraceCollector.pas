{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the drawing calls that reach the     }
{  canvas, as lines of text                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.TraceCollector;

{$I DelphiDoom.War.inc}

interface

uses
  System.Classes, DelphiDoom.War.Render.Types, DelphiDoom.War.Render.Transform;

type
  /// <summary>Collects the drawing calls that reach the canvas, one line each, as the harness of the C writes them</summary>
  TTraceCollector = class(TInterfacedObject, IWarRenderTrace)
  public
    Lines: TStringList;
    /// <summary>Creates the empty list of lines.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds a "T" line with source, destination and alpha.</summary>
    procedure TraceBlit(const ABlit: TWarBlit);
    /// <summary>Adds an "S" line for an outline or an "F" line for a fill, with the color.</summary>
    procedure TraceRect(const ARect: TWarRectF; const AColor: TWarRgba; AStroke: Boolean);
    /// <summary>Adds an "L" line with the color.</summary>
    procedure TraceLine(AX1, AY1, AX2, AY2: Single; const AColor: TWarRgba);
  end;

implementation

uses
  System.SysUtils;

{ TTraceCollector }

constructor TTraceCollector.Create;
begin
  inherited Create;
  Lines := TStringList.Create;
end;

destructor TTraceCollector.Destroy;
begin
  Lines.Free;
  inherited Destroy;
end;

procedure TTraceCollector.TraceBlit(const ABlit: TWarBlit);
begin
  Lines.Add(Format('T %d %d > %d %d a%d', [Round(ABlit.Source.X), Round(ABlit.Source.Y), Round(ABlit.Destination.X),
    Round(ABlit.Destination.Y), ABlit.Color.A]));
end;

procedure TTraceCollector.TraceLine(AX1, AY1, AX2, AY2: Single; const AColor: TWarRgba);
begin
  Lines.Add(Format('L %d,%d,%d', [AColor.R, AColor.G, AColor.B]));
end;

procedure TTraceCollector.TraceRect(const ARect: TWarRectF; const AColor: TWarRgba; AStroke: Boolean);
begin
  if AStroke then
    Lines.Add(Format('S %d,%d,%d', [AColor.R, AColor.G, AColor.B]))
  else
    Lines.Add(Format('F %d,%d,%d', [AColor.R, AColor.G, AColor.B]));
end;

end.
