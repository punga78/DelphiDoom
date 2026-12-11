{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - a recorder of GL calls that only counts    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Frame.GlCallCounter;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.Classes, DelphiDoom.Q3Render.Intf;

type
  /// <summary>
  ///   IGlCallRecorder for a program that runs for any number of frames: the lines are counted and thrown away.
  ///   TGlCallRecorder writes them all to its stream, which is what the goldens of the tests need and what a
  ///   client that draws every snapshot cannot afford
  /// </summary>
  TQ3GlCallCounter = class(TInterfacedObject, IQ3GlCallCounter)
  strict private
    FStream: TMemoryStream;
    FCallCount: Int64;
    FOpenFrameCalls: Int64;
    FFrameCount: Integer;
    FInFrame: Boolean;
  public
    /// <summary>A counter at zero</summary>
    constructor Create;
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure BeginFrame;
    /// <inheritdoc/>
    procedure EndFrame(const ALabel: string);
    /// <inheritdoc/>
    procedure DiscardFrame;
    /// <inheritdoc/>
    procedure Call(const ALine: string);
    /// <summary>A stream that stays empty: nothing is written to it</summary>
    function Stream: TStream;
    /// <inheritdoc/>
    function FrameCount: Integer;
    /// <inheritdoc/>
    function InFrame: Boolean;
    /// <inheritdoc/>
    function CallCount: Int64;
  end;

implementation

uses
  DelphiDoom.OpenGl.Recorder.Types;

resourcestring
  SFrameOpen = 'A frame is already open';
  SFrameClosed = 'No frame is open';

constructor TQ3GlCallCounter.Create;
begin
  inherited Create;
  FStream := TMemoryStream.Create;
end;

destructor TQ3GlCallCounter.Destroy;
begin
  FStream.Free;
  inherited Destroy;
end;

procedure TQ3GlCallCounter.BeginFrame;
begin
  if FInFrame then
    raise EGlRecorderException.Create(SFrameOpen);
  FInFrame := True;
  FOpenFrameCalls := 0;
end;

procedure TQ3GlCallCounter.EndFrame(const ALabel: string);
begin
  if not FInFrame then
    raise EGlRecorderException.Create(SFrameClosed);
  FInFrame := False;
  Inc(FCallCount, FOpenFrameCalls);
  Inc(FFrameCount);
end;

procedure TQ3GlCallCounter.DiscardFrame;
begin
  if not FInFrame then
    raise EGlRecorderException.Create(SFrameClosed);
  FInFrame := False;
end;

procedure TQ3GlCallCounter.Call(const ALine: string);
begin
  if FInFrame then
    Inc(FOpenFrameCalls);
end;

function TQ3GlCallCounter.Stream: TStream;
begin
  Result := FStream;
end;

function TQ3GlCallCounter.FrameCount: Integer;
begin
  Result := FFrameCount;
end;

function TQ3GlCallCounter.InFrame: Boolean;
begin
  Result := FInFrame;
end;

function TQ3GlCallCounter.CallCount: Int64;
begin
  Result := FCallCount;
end;

end.
