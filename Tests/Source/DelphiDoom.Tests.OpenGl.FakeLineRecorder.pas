{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL call recorder - a recorder of bare lines    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.FakeLineRecorder;

{$I DelphiDoom.OpenGl.Recorder.inc}

interface

uses
  System.Classes, DelphiDoom.OpenGl.Recorder.Intf;

type
  /// <summary>Keeps the lines that the thunks write, without frames</summary>
  TFakeLineRecorder = class(TInterfacedObject, IGlCallRecorder)
  strict private
    FLines: TStringList;
  public
    /// <summary>With no lines</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Nothing: there are no frames</summary>
    procedure BeginFrame;
    /// <summary>Nothing: there are no frames</summary>
    procedure EndFrame(const ALabel: string);
    /// <summary>Nothing: there are no frames</summary>
    procedure DiscardFrame;
    /// <summary>Keeps the line</summary>
    procedure Call(const ALine: string);
    /// <summary>nil: nothing is written</summary>
    function Stream: TStream;
    /// <summary>0: there are no frames</summary>
    function FrameCount: Integer;
    /// <summary>True: every call is taken</summary>
    function InFrame: Boolean;
    /// <summary>The lines received so far</summary>
    property Lines: TStringList read FLines;
  end;

implementation

constructor TFakeLineRecorder.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TFakeLineRecorder.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TFakeLineRecorder.BeginFrame;
begin
end;

procedure TFakeLineRecorder.EndFrame(const ALabel: string);
begin
end;

procedure TFakeLineRecorder.DiscardFrame;
begin
end;

procedure TFakeLineRecorder.Call(const ALine: string);
begin
  FLines.Add(ALine);
end;

function TFakeLineRecorder.Stream: TStream;
begin
  Result := nil;
end;

function TFakeLineRecorder.FrameCount: Integer;
begin
  Result := 0;
end;

function TFakeLineRecorder.InFrame: Boolean;
begin
  Result := True;
end;

end.
