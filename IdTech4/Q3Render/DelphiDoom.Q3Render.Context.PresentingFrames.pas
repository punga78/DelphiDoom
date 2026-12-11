{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - frames that end on the screen              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Context.PresentingFrames;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Context.Intf;

type
  /// <summary>
  ///   The frames of a renderer that draws into a context: after EndFrame has run the backend the buffers are
  ///   swapped. A frame that is aborted is not shown
  /// </summary>
  TQ3PresentingFrames = class(TInterfacedObject, IQ3RenderFrames)
  strict private
    FInner: IQ3RenderFrames;
    FContext: IQ3GlContext;
  public
    /// <summary>Neither may be nil</summary>
    constructor Create(const AInner: IQ3RenderFrames; const AContext: IQ3GlContext);
    /// <inheritdoc/>
    procedure BeginFrame;
    /// <inheritdoc/>
    procedure EndFrame(const ALabel: string);
    /// <inheritdoc/>
    procedure AbortFrame;
    /// <inheritdoc/>
    function Totals: TQ3RenderTotals;
  end;

implementation

constructor TQ3PresentingFrames.Create(const AInner: IQ3RenderFrames; const AContext: IQ3GlContext);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create('AInner');
  if not Assigned(AContext) then
    raise EArgumentNilException.Create('AContext');
  FInner := AInner;
  FContext := AContext;
end;

procedure TQ3PresentingFrames.BeginFrame;
begin
  FInner.BeginFrame;
end;

procedure TQ3PresentingFrames.EndFrame(const ALabel: string);
begin
  FInner.EndFrame(ALabel);
  FContext.Present;
end;

procedure TQ3PresentingFrames.AbortFrame;
begin
  FInner.AbortFrame;
end;

function TQ3PresentingFrames.Totals: TQ3RenderTotals;
begin
  Result := FInner.Totals;
end;

end.
