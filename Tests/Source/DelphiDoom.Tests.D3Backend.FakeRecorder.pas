{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a recorder that keeps the lines   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeRecorder;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.OpenGl.Recorder.Intf;

type
  /// <summary>
  ///   IGlCallRecorder for the tests: the lines of the open frame stay in a list that the test reads and clears; a
  ///   frame is open from the start. Nothing is written to a stream
  /// </summary>
  TTestD3BackendRecorder = class(TInterfacedObject, IGlCallRecorder)
  strict private
    FLines: TStringList;
    FStream: TMemoryStream;
    FInFrame: Boolean;
    FFrameCount: Integer;
  public
    /// <summary>A recorder with an open frame and no lines</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Opens a frame (the lines are kept)</summary>
    procedure BeginFrame;
    /// <summary>Closes the frame and counts it (the lines are kept)</summary>
    procedure EndFrame(const ALabel: string);
    /// <summary>Closes the frame without counting it</summary>
    procedure DiscardFrame;
    /// <summary>Adds the line to Lines when a frame is open</summary>
    procedure Call(const ALine: string);
    /// <summary>An empty stream: nothing is written</summary>
    function Stream: TStream;
    /// <summary>The frames closed with EndFrame</summary>
    function FrameCount: Integer;
    /// <summary>True between BeginFrame (or the start) and EndFrame or DiscardFrame</summary>
    function InFrame: Boolean;
    /// <summary>The lines received while a frame was open</summary>
    function Lines: TStringList;
  end;

implementation

{ TTestD3BackendRecorder }

constructor TTestD3BackendRecorder.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
  FStream := TMemoryStream.Create;
  FInFrame := True;
end;

destructor TTestD3BackendRecorder.Destroy;
begin
  FStream.Free;
  FLines.Free;
  inherited Destroy;
end;

procedure TTestD3BackendRecorder.BeginFrame;
begin
  FInFrame := True;
end;

procedure TTestD3BackendRecorder.EndFrame(const ALabel: string);
begin
  FInFrame := False;
  Inc(FFrameCount);
end;

procedure TTestD3BackendRecorder.DiscardFrame;
begin
  FInFrame := False;
end;

procedure TTestD3BackendRecorder.Call(const ALine: string);
begin
  if FInFrame then
    FLines.Add(ALine);
end;

function TTestD3BackendRecorder.Stream: TStream;
begin
  Result := FStream;
end;

function TTestD3BackendRecorder.FrameCount: Integer;
begin
  Result := FFrameCount;
end;

function TTestD3BackendRecorder.InFrame: Boolean;
begin
  Result := FInFrame;
end;

function TTestD3BackendRecorder.Lines: TStringList;
begin
  Result := FLines;
end;

end.
