{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - a device that keeps a block   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.CaptureOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.D3Sound.Output.Intf;

type
  /// <summary>A device of two speakers that keeps the last block written</summary>
  TD3CaptureOutput = class(TInterfacedObject, ID3SoundOutput)
  strict private
    FLast: TArray<SmallInt>;
    FBlocks: Integer;
  public
    /// <summary>2</summary>
    function GetNumberOfSpeakers: Integer;
    /// <summary>Keeps a copy of the block</summary>
    procedure Write(const ASamples: PSmallInt; const ACount: Integer);
    /// <summary>The last block: left and right of each frame</summary>
    property Last: TArray<SmallInt> read FLast;
    /// <summary>The blocks written</summary>
    property Blocks: Integer read FBlocks;
  end;

implementation

{ TD3CaptureOutput }

function TD3CaptureOutput.GetNumberOfSpeakers: Integer;
begin
  Result := 2;
end;

procedure TD3CaptureOutput.Write(const ASamples: PSmallInt; const ACount: Integer);
begin
  SetLength(FLast, ACount);
  if ACount > 0 then
    Move(ASamples^, FLast[0], ACount * SizeOf(SmallInt));
  Inc(FBlocks);
end;

end.
