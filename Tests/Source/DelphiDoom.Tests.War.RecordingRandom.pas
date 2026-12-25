{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a generator that records its limits  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.RecordingRandom;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Sound.Intf;

type
  /// <summary>A generator that gives the numbers it was told, in order, and remembers the limits it was asked</summary>
  TRecordingRandom = class(TInterfacedObject, IWarRandom)
  strict private
    FValues: TArray<Integer>;
    FNext: Integer;
    FLimits: TArray<Integer>;
  public
    /// <summary>A generator that gives AValues in order.</summary>
    constructor Create(const AValues: array of Integer);
    /// <summary>Records the limit and gives the next value, 0 when they are over.</summary>
    function Below(ALimit: Integer): Integer;
    /// <summary>The limits asked so far, in order</summary>
    property Limits: TArray<Integer> read FLimits;
  end;

implementation

{ TRecordingRandom }

constructor TRecordingRandom.Create(const AValues: array of Integer);
var
  LIndex: Integer;
begin
  inherited Create;
  SetLength(FValues, Length(AValues));
  for LIndex := 0 to High(AValues) do
    FValues[LIndex] := AValues[LIndex];
end;

function TRecordingRandom.Below(ALimit: Integer): Integer;
begin
  FLimits := FLimits + [ALimit];
  if FNext < Length(FValues) then
    Result := FValues[FNext]
  else
    Result := 0;
  Inc(FNext);
end;

end.
