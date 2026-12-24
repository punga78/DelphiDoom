{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 host library - recorded input events as the source of a  }
{  program without a window                                                    }
{                                                                              }
{  Written for this repository: the events of a file (TD3InputEventFile)       }
{  given frame by frame, the same at every run.                                }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Host.RecordedInput;

{$I DelphiDoom.D3Host.inc}

interface

uses
  DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.InputFeed.Intf;

type
  /// <summary>
  ///   Gives recorded events in their frames: <c>Poll(N)</c> returns every event up to the frame N not given yet (a
  ///   frame that is not asked for is not lost: its events come with the next one).
  /// </summary>
  TD3RecordedInput = class(TInterfacedObject, ID3InputFeed)
  strict private
    FEvents: TArray<TD3InputEvent>;
    FNext: Integer;
  public
    /// <summary>The events, in the order of their frames (as <c>TD3InputEventFile.Parse</c> gives them)</summary>
    constructor Create(const AEvents: TArray<TD3InputEvent>);
    /// <summary>The events up to the frame <c>AFrame</c> not given yet</summary>
    function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
    /// <summary>The number of events of the recording</summary>
    function Count: Integer;
    /// <summary>The number of events given so far</summary>
    function Delivered: Integer;
  end;

implementation

constructor TD3RecordedInput.Create(const AEvents: TArray<TD3InputEvent>);
begin
  inherited Create;
  FEvents := Copy(AEvents);
end;

function TD3RecordedInput.Poll(const AFrame: Integer): TArray<TD3InputEvent>;
var
  LFirst: Integer;
begin
  LFirst := FNext;
  while (FNext < Length(FEvents)) and (FEvents[FNext].Frame <= AFrame) do
    Inc(FNext);
  Result := Copy(FEvents, LFirst, FNext - LFirst);
end;

function TD3RecordedInput.Count: Integer;
begin
  Result := Length(FEvents);
end;

function TD3RecordedInput.Delivered: Integer;
begin
  Result := FNext;
end;

end.
