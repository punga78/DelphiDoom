{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - one block of the mixing to many devices    }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.SplitOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Output.Intf;

type
  /// <summary>
  ///   A device that gives every block to each of its devices, in order (the counter of the summary, the digest,
  ///   the recorder, the sound card). They must all have the same number of speakers
  /// </summary>
  TD3SplitSoundOutput = class(TInterfacedObject, ID3SoundOutput)
  strict private
    FOutputs: TArray<ID3SoundOutput>;
  public
    /// <summary>
    ///   Over those devices (at least one); raises <c>EArgumentNilException</c> for a nil one and
    ///   <c>ED3SoundException</c> when their speakers differ
    /// </summary>
    constructor Create(const AOutputs: array of ID3SoundOutput);
    /// <summary>The speakers of the devices</summary>
    function GetNumberOfSpeakers: Integer;
    /// <summary>The same block to each device</summary>
    procedure Write(const ASamples: PSmallInt; const ACount: Integer);
  end;

implementation

const
  SNoOutputs = 'a split sound output needs at least one device';
  SNilOutput = 'device %d of a split sound output is nil';
  SSpeakersDiffer = 'device %d of a split sound output has %d speakers, the first one %d';

{ TD3SplitSoundOutput }

constructor TD3SplitSoundOutput.Create(const AOutputs: array of ID3SoundOutput);
var
  LIndex: Integer;
begin
  inherited Create;
  if Length(AOutputs) = 0 then
    raise ED3SoundException.Create(SNoOutputs);
  SetLength(FOutputs, Length(AOutputs));
  for LIndex := 0 to High(AOutputs) do
  begin
    if not Assigned(AOutputs[LIndex]) then
      raise EArgumentNilException.CreateFmt(SNilOutput, [LIndex]);
    if AOutputs[LIndex].GetNumberOfSpeakers <> AOutputs[0].GetNumberOfSpeakers then
      raise ED3SoundException.CreateFmt(SSpeakersDiffer, [LIndex, AOutputs[LIndex].GetNumberOfSpeakers,
        AOutputs[0].GetNumberOfSpeakers]);
    FOutputs[LIndex] := AOutputs[LIndex];
  end;
end;

function TD3SplitSoundOutput.GetNumberOfSpeakers: Integer;
begin
  Result := FOutputs[0].GetNumberOfSpeakers;
end;

procedure TD3SplitSoundOutput.Write(const ASamples: PSmallInt; const ACount: Integer);
var
  LOutput: ID3SoundOutput;
begin
  for LOutput in FOutputs do
    LOutput.Write(ASamples, ACount);
end;

end.
