{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - several sources of input events as one         }
{                                                                              }
{  Written for this repository: the polled keyboard and mouse and the          }
{  characters and the wheel of the window come from different places, the      }
{  system input reads one source. Licensed under the GNU General Public        }
{  License, version 2 or later.                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.InputFeedChain;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Host.InputFeed.Types, DelphiDoom.D3Host.InputFeed.Intf;

type
  /// <summary>The events of every source, one source after the other in the order given to the constructor</summary>
  TD3InputFeedChain = class(TInterfacedObject, ID3InputFeed)
  strict private
    FFeeds: TArray<ID3InputFeed>;
  public
    /// <summary>On the sources; EArgumentNilException if one is nil</summary>
    constructor Create(const AFeeds: array of ID3InputFeed);
    /// <summary>The events of the first source, then those of the second, ...</summary>
    function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
  end;

implementation

const
  SFeedsNil = 'AFeeds';

{ TD3InputFeedChain }

constructor TD3InputFeedChain.Create(const AFeeds: array of ID3InputFeed);
var
  LIndex: Integer;
begin
  inherited Create;
  SetLength(FFeeds, Length(AFeeds));
  for LIndex := 0 to High(AFeeds) do
  begin
    if not Assigned(AFeeds[LIndex]) then
      raise EArgumentNilException.Create(SFeedsNil);
    FFeeds[LIndex] := AFeeds[LIndex];
  end;
end;

function TD3InputFeedChain.Poll(const AFrame: Integer): TArray<TD3InputEvent>;
var
  LFeed: ID3InputFeed;
begin
  Result := nil;
  for LFeed in FFeeds do
    Result := Result + LFeed.Poll(AFrame);
end;

end.
