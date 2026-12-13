{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - a PCM output that opens no     }
{  device: the test asks for the samples itself                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.PcmOutputFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Audio.Intf;

type
  /// <summary>IGameHostPcmOutput that keeps what it is asked and plays nothing</summary>
  TQ3FakePcmOutput = class(TInterfacedObject, IGameHostPcmOutput)
  strict private
    [weak] FSource: IGameHostPcmSource;
    FCanOpen: Boolean;
    FOpen: Boolean;
    FOpens: Integer;
    FRate: Integer;
  public
    /// <summary>With ACanOpen False it is a machine with no sound device</summary>
    constructor Create(ACanOpen: Boolean = True);
    /// <inheritdoc/>
    function Open(ARate: Integer; const ASource: IGameHostPcmSource): Boolean;
    /// <inheritdoc/>
    procedure Close;
    /// <inheritdoc/>
    function IsOpen: Boolean;
    /// <inheritdoc/>
    function CompletedBuffers: Integer;
    /// <summary>The next AFrames stereo frames of the source, as the thread of an output asks for them</summary>
    function Pull(AFrames: Integer): TArray<SmallInt>;
    /// <summary>How many times it was opened</summary>
    property Opens: Integer read FOpens;
    /// <summary>The rate of the last Open</summary>
    property Rate: Integer read FRate;
  end;

implementation

{ TQ3FakePcmOutput }

constructor TQ3FakePcmOutput.Create(ACanOpen: Boolean);
begin
  inherited Create;
  FCanOpen := ACanOpen;
end;

function TQ3FakePcmOutput.Open(ARate: Integer; const ASource: IGameHostPcmSource): Boolean;
begin
  Inc(FOpens);
  FRate := ARate;
  FOpen := FCanOpen;
  if FOpen then
    FSource := ASource;
  Result := FOpen;
end;

procedure TQ3FakePcmOutput.Close;
begin
  FOpen := False;
  FSource := nil;
end;

function TQ3FakePcmOutput.IsOpen: Boolean;
begin
  Result := FOpen;
end;

function TQ3FakePcmOutput.CompletedBuffers: Integer;
begin
  Result := 0;
end;

function TQ3FakePcmOutput.Pull(AFrames: Integer): TArray<SmallInt>;
var
  LSource: IGameHostPcmSource;
begin
  SetLength(Result, AFrames * 2);
  LSource := FSource;
  if Assigned(LSource) and (AFrames > 0) then
    LSource.Render(PByte(@Result[0]), Length(Result) * SizeOf(SmallInt));
end;

end.
