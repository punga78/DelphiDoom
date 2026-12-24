{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the calls of the recorded frames               }
{                                                                              }
{  An IGlCallRecorder in front of another one: every call goes on, and the     }
{  calls, the drawings and the hashes of every closed frame are kept for the   }
{  summary of Doom3 -record. Written for this repository; licensed under the   }
{  GNU General Public License, version 2 or later.                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.FrameCallCounter;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.Doom3.RecordedFrame.Types;

type
  /// <summary>
  ///   Counts the calls of the frames and passes them to the recorder behind (which writes them). The frames closed
  ///   with EndFrame are kept in order; a discarded frame is not
  /// </summary>
  TD3FrameCallCounter = class(TInterfacedObject, IGlCallRecorder)
  strict private
    FInner: IGlCallRecorder;
    FCurrent: TD3RecordedFrame;
    FFrames: TList<TD3RecordedFrame>;
  public
    /// <summary>
    ///   The line of a drawing with the generic attribute 8 without its ",texcoord=..." field; any other line as it is
    /// </summary>
    class function WithoutAliasedTexCoord(const ALine: string): string; static;
    /// <summary>In front of AInner; EArgumentNilException if it is nil</summary>
    constructor Create(const AInner: IGlCallRecorder);
    destructor Destroy; override;
    /// <summary>Opens a frame here and behind</summary>
    procedure BeginFrame;
    /// <summary>Closes the frame behind and keeps its counts</summary>
    procedure EndFrame(const ALabel: string);
    /// <summary>Discards the frame behind and its counts</summary>
    procedure DiscardFrame;
    /// <summary>Counts the call when a frame is open and passes it on</summary>
    procedure Call(const ALine: string);
    /// <summary>The stream behind</summary>
    function Stream: TStream;
    /// <summary>The frames written behind</summary>
    function FrameCount: Integer;
    /// <summary>True between BeginFrame and EndFrame or DiscardFrame behind</summary>
    function InFrame: Boolean;
    /// <summary>The frames closed with EndFrame, in order</summary>
    function Frames: TArray<TD3RecordedFrame>;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.OpenGl.Recorder.Fnv;

resourcestring
  SFrameCallCounterNil = 'The counter of the calls needs a recorder behind';

const
  SDrawElements = 'glDrawElements(';
  SAttribute8 = ',attrib8=';
  STexCoord = ',texcoord=';

{ TD3FrameCallCounter }

constructor TD3FrameCallCounter.Create(const AInner: IGlCallRecorder);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create(SFrameCallCounterNil);
  FInner := AInner;
  FFrames := TList<TD3RecordedFrame>.Create;
end;

destructor TD3FrameCallCounter.Destroy;
begin
  FFrames.Free;
  inherited Destroy;
end;

procedure TD3FrameCallCounter.BeginFrame;
begin
  FInner.BeginFrame;
  FCurrent := Default(TD3RecordedFrame);
  FCurrent.Hash := TGlFnv.Start;
  FCurrent.NameHash := TGlFnv.Start;
  FCurrent.StableHash := TGlFnv.Start;
end;

procedure TD3FrameCallCounter.EndFrame(const ALabel: string);
begin
  FInner.EndFrame(ALabel);
  FCurrent.Name := ALabel;
  FFrames.Add(FCurrent);
end;

procedure TD3FrameCallCounter.DiscardFrame;
begin
  FInner.DiscardFrame;
end;

class function TD3FrameCallCounter.WithoutAliasedTexCoord(const ALine: string): string;
var
  LStart, LEnd: Integer;
begin
  Result := ALine;
  if not ALine.StartsWith(SDrawElements) or (ALine.IndexOf(SAttribute8) < 0) then
    Exit;
  LStart := ALine.IndexOf(STexCoord);
  if LStart < 0 then
    Exit;
  LEnd := ALine.IndexOf(',', LStart + 1);
  if LEnd < 0 then
    LEnd := ALine.IndexOf(')', LStart + 1);
  if LEnd < 0 then
    Exit;
  Result := ALine.Remove(LStart, LEnd - LStart);
end;

procedure TD3FrameCallCounter.Call(const ALine: string);
var
  LParenthesis: Integer;
begin
  if FInner.InFrame then
  begin
    Inc(FCurrent.Calls);
    if ALine.StartsWith(SDrawElements) then
      Inc(FCurrent.Draws);
    FCurrent.Hash := TGlFnv.UpdateText(TGlFnv.UpdateText(FCurrent.Hash, ALine), #10);
    FCurrent.StableHash := TGlFnv.UpdateText(TGlFnv.UpdateText(FCurrent.StableHash, WithoutAliasedTexCoord(ALine)),
      #10);
    LParenthesis := ALine.IndexOf('(');
    if LParenthesis < 0 then
      LParenthesis := ALine.Length;
    FCurrent.NameHash := TGlFnv.UpdateText(TGlFnv.UpdateText(FCurrent.NameHash, ALine.Substring(0, LParenthesis)),
      #10);
  end;
  FInner.Call(ALine);
end;

function TD3FrameCallCounter.Stream: TStream;
begin
  Result := FInner.Stream;
end;

function TD3FrameCallCounter.FrameCount: Integer;
begin
  Result := FInner.FrameCount;
end;

function TD3FrameCallCounter.InFrame: Boolean;
begin
  Result := FInner.InFrame;
end;

function TD3FrameCallCounter.Frames: TArray<TD3RecordedFrame>;
begin
  Result := FFrames.ToArray;
end;

end.
