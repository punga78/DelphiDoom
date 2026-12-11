{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer - frames that draw nothing      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.FramesFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Types;

type
  /// <summary>Writes one line for each call; EndFrame can fail</summary>
  TQ3FakeRenderFrames = class(TInterfacedObject, IQ3RenderFrames)
  strict private
    FLines: TStringList;
    FFailOnEnd: Boolean;
  public
    /// <summary>No call yet</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure BeginFrame;
    /// <inheritdoc/>
    procedure EndFrame(const ALabel: string);
    /// <inheritdoc/>
    procedure AbortFrame;
    /// <inheritdoc/>
    function Totals: TQ3RenderTotals;
    /// <summary>All the calls, one for each line</summary>
    property Lines: TStringList read FLines;
    /// <summary>EndFrame raises EQ3RenderException</summary>
    property FailOnEnd: Boolean read FFailOnEnd write FFailOnEnd;
  end;

implementation

resourcestring
  SEndFailed = 'The frame does not end';

constructor TQ3FakeRenderFrames.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TQ3FakeRenderFrames.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TQ3FakeRenderFrames.BeginFrame;
begin
  FLines.Add('begin');
end;

procedure TQ3FakeRenderFrames.EndFrame(const ALabel: string);
begin
  if FFailOnEnd then
    raise EQ3RenderException.Create(SEndFailed);
  FLines.Add('end ' + ALabel);
end;

procedure TQ3FakeRenderFrames.AbortFrame;
begin
  FLines.Add('abort');
end;

function TQ3FakeRenderFrames.Totals: TQ3RenderTotals;
begin
  Result := Default(TQ3RenderTotals);
  Result.Frames := 3;
end;

end.
