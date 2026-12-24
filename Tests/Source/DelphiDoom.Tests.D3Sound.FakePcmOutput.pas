{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - a PCM output without a card   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.FakePcmOutput;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.GameHost.Audio.Intf;

type
  /// <summary>A PCM output without a sound card: the test asks the source for bytes, nothing runs on a thread</summary>
  TFakePcmOutput = class(TInterfacedObject, IGameHostPcmOutput)
  strict private
    FAccept: Boolean;
    FOpen: Boolean;
    FRate: Integer;
    FSource: Pointer;
    FCloses: Integer;
  public
    /// <summary>An output that opens (or not, as a machine without a sound card)</summary>
    constructor Create(const AAccept: Boolean);
    /// <summary>Opens if the constructor says so; keeps the source as a weak reference, as the real output</summary>
    function Open(ARate: Integer; const ASource: IGameHostPcmSource): Boolean;
    /// <summary>Counts the closes of an open output</summary>
    procedure Close;
    /// <summary>Between an Open that succeeded and Close</summary>
    function IsOpen: Boolean;
    /// <summary>Always 0: nothing plays</summary>
    function CompletedBuffers: Integer;
    /// <summary>What the thread of a real output does: asks the source for ACount values</summary>
    function Pull(const ACount: Integer): TArray<SmallInt>;
    /// <summary>The rate of the last Open</summary>
    property Rate: Integer read FRate;
    /// <summary>How many times an open output was closed</summary>
    property Closes: Integer read FCloses;
  end;

implementation

{ TFakePcmOutput }

constructor TFakePcmOutput.Create(const AAccept: Boolean);
begin
  inherited Create;
  FAccept := AAccept;
end;

function TFakePcmOutput.Open(ARate: Integer; const ASource: IGameHostPcmSource): Boolean;
begin
  FRate := ARate;
  FOpen := FAccept;
  // the real output keeps the source as a weak reference
  if FOpen then
    FSource := Pointer(ASource);
  Result := FOpen;
end;

procedure TFakePcmOutput.Close;
begin
  if FOpen then
    Inc(FCloses);
  FOpen := False;
  FSource := nil;
end;

function TFakePcmOutput.IsOpen: Boolean;
begin
  Result := FOpen;
end;

function TFakePcmOutput.CompletedBuffers: Integer;
begin
  Result := 0;
end;

function TFakePcmOutput.Pull(const ACount: Integer): TArray<SmallInt>;
begin
  SetLength(Result, ACount);
  FillChar(Result[0], ACount * SizeOf(SmallInt), $55);
  IGameHostPcmSource(FSource).Render(PByte(@Result[0]), ACount * SizeOf(SmallInt));
end;

end.