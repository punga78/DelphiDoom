{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the digest of the mixing                   }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.DigestOutput;

{$I DelphiDoom.D3Sound.inc}

// The multiplication of the FNV-1a hash wraps on purpose.
{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.D3Sound.Output.Intf;

type
  /// <summary>
  ///   A device that plays nothing and keeps the 64-bit FNV-1a hash of every byte it is given (the 16-bit samples,
  ///   low byte first), the hash of each block and how many values arrived: two runs that mix the same sounds give
  ///   the same digest, without a sound card
  /// </summary>
  TD3DigestSoundOutput = class(TInterfacedObject, ID3SoundOutput)
  strict private
    const
      FNV_OFFSET_BASIS: UInt64 = $CBF29CE484222325;
      FNV_PRIME: UInt64 = $00000100000001B3;
    var
      FSpeakers: Integer;
      FDigest: UInt64;
      FValues: Int64;
      FBlockDigests: TArray<UInt64>;
      FBlocks: Integer;
    function GetBlockDigest(AIndex: Integer): UInt64;
  public
    /// <summary>A device of 2 or 6 speakers</summary>
    constructor Create(const ASpeakers: Integer = 2);
    /// <summary>The speakers of the constructor</summary>
    function GetNumberOfSpeakers: Integer;
    /// <summary>Adds the bytes of the block to the digest</summary>
    procedure Write(const ASamples: PSmallInt; const ACount: Integer);
    /// <summary>The 64-bit FNV-1a hash of all the blocks, as 16 lower case hexadecimal digits</summary>
    function DigestText: string;
    /// <summary>The 64-bit FNV-1a hash of all the blocks</summary>
    property Digest: UInt64 read FDigest;
    /// <summary>The 16-bit values written (frames times speakers)</summary>
    property Values: Int64 read FValues;
    /// <summary>The blocks written</summary>
    property Blocks: Integer read FBlocks;
    /// <summary>The hash of the block of that number (0 is the first), alone</summary>
    property BlockDigests[AIndex: Integer]: UInt64 read GetBlockDigest;
  end;

implementation

const
  SBlockOutOfRange = 'block %d of the sound digest, which has %d';

{ TD3DigestSoundOutput }

constructor TD3DigestSoundOutput.Create(const ASpeakers: Integer);
begin
  inherited Create;
  FSpeakers := ASpeakers;
  FDigest := FNV_OFFSET_BASIS;
end;

function TD3DigestSoundOutput.GetNumberOfSpeakers: Integer;
begin
  Result := FSpeakers;
end;

procedure TD3DigestSoundOutput.Write(const ASamples: PSmallInt; const ACount: Integer);
var
  LByte: PByte;
  LIndex: Integer;
  LBlockDigest: UInt64;
begin
  LByte := PByte(ASamples);
  LBlockDigest := FNV_OFFSET_BASIS;
  for LIndex := 0 to ACount * SizeOf(SmallInt) - 1 do
  begin
    FDigest := (FDigest xor LByte^) * FNV_PRIME;
    LBlockDigest := (LBlockDigest xor LByte^) * FNV_PRIME;
    Inc(LByte);
  end;
  if FBlocks = Length(FBlockDigests) then
    SetLength(FBlockDigests, FBlocks * 2 + 64);
  FBlockDigests[FBlocks] := LBlockDigest;
  Inc(FBlocks);
  Inc(FValues, ACount);
end;

function TD3DigestSoundOutput.GetBlockDigest(AIndex: Integer): UInt64;
begin
  if (AIndex < 0) or (AIndex >= FBlocks) then
    raise EArgumentOutOfRangeException.CreateFmt(SBlockOutOfRange, [AIndex, FBlocks]);
  Result := FBlockDigests[AIndex];
end;

function TD3DigestSoundOutput.DigestText: string;
begin
  Result := LowerCase(IntToHex(FDigest, 16));
end;

end.
