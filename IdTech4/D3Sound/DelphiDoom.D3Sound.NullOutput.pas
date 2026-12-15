{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - a device that plays nothing                }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.NullOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.D3Sound.Output.Intf;

type
  /// <summary>
  ///   The device of a run without sound card (<c>Doom3 -headless</c>): it keeps no sample, only how many blocks
  ///   arrived, how many had a sample that was not zero and the largest value, so that a run can tell that something
  ///   was mixed
  /// </summary>
  TD3NullSoundOutput = class(TInterfacedObject, ID3SoundOutput)
  strict private
    FSpeakers: Integer;
    FBlocks: Integer;
    FAudibleBlocks: Integer;
    FPeak: Integer;
  public
    /// <summary>A device of 2 or 6 speakers</summary>
    constructor Create(const ASpeakers: Integer = 2);
    /// <summary>The speakers of the constructor</summary>
    function GetNumberOfSpeakers: Integer;
    /// <summary>Counts the block and looks for its largest value</summary>
    procedure Write(const ASamples: PSmallInt; const ACount: Integer);
    /// <summary>The blocks written</summary>
    property Blocks: Integer read FBlocks;
    /// <summary>The blocks with a value that is not zero</summary>
    property AudibleBlocks: Integer read FAudibleBlocks;
    /// <summary>The largest absolute value of all the blocks (0..32768)</summary>
    property Peak: Integer read FPeak;
  end;

implementation

{$POINTERMATH ON}

{ TD3NullSoundOutput }

constructor TD3NullSoundOutput.Create(const ASpeakers: Integer);
begin
  inherited Create;
  FSpeakers := ASpeakers;
end;

function TD3NullSoundOutput.GetNumberOfSpeakers: Integer;
begin
  Result := FSpeakers;
end;

procedure TD3NullSoundOutput.Write(const ASamples: PSmallInt; const ACount: Integer);
var
  LIndex: Integer;
  LValue: Integer;
  LBlockPeak: Integer;
begin
  Inc(FBlocks);
  LBlockPeak := 0;
  for LIndex := 0 to ACount - 1 do
  begin
    LValue := Abs(Integer(ASamples[LIndex]));
    if LValue > LBlockPeak then
      LBlockPeak := LValue;
  end;
  if LBlockPeak > 0 then
    Inc(FAudibleBlocks);
  if LBlockPeak > FPeak then
    FPeak := LBlockPeak;
end;

end.
