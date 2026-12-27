{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - the synthetic MDR     }
{  models of Tests\Data\Q3Render\mdr.cases.txt, built in memory as             }
{  Tools\Verifica\288\mdrgen.c builds them (the golden has their size and      }
{  FNV-1a: the two builders are proved to give the same bytes)                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.MdrSamples;
{$I DelphiDoom.Tests.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, System.Classes;

type
  /// <summary>
  ///   build() and variant() of mdrgen.c: a linear congruential generator, every float a small integer divided by a
  ///   power of two (exact in both languages)
  /// </summary>
  TMdrSampleBuilder = class
  strict private
    FSeed: UInt64;
    FStream: TBytesStream;
    function Next(ACount: Integer): Integer;
    function Value(AShift: Integer): Single;
    procedure PutInt(AValue: Integer);
    procedure PutFloat(AValue: Single);
    procedure PutWord(AValue: Word);
    procedure PutIntAt(AAt, AValue: Integer);
    procedure PutName(const AText: AnsiString; ASize: Integer; AFill: Boolean);
    class function NegativeOf(AValue: Single): Single; static;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>build( name, seed, frames, bones, compressed, lods, tags, longNames )</summary>
    function Build(const AName: AnsiString; ASeed, AFrames, ABones: Integer; ACompressed: Boolean;
      ALods, ATags: Integer; ALongNames: Boolean): TBytes;
    /// <summary>variant(): a copy of ABase with one int32 changed (ofsEndPlus adds to ofsEnd)</summary>
    class function MakeVariant(const ABase: TBytes; const AField: string; AValue: Integer): TBytes; static;
    /// <summary>FNV-1a of the bytes</summary>
    class function Fnv(const AData: TBytes): Cardinal; static;
  end;

implementation

const
  SBadField = 'bad field %s';

constructor TMdrSampleBuilder.Create;
begin
  inherited Create;
  FStream := TBytesStream.Create;
end;

destructor TMdrSampleBuilder.Destroy;
begin
  FStream.Free;
  inherited Destroy;
end;

function TMdrSampleBuilder.Next(ACount: Integer): Integer;
begin
  FSeed := (FSeed * 1103515245 + 12345) mod 2147483648;
  Result := Integer((FSeed shr 8) mod UInt64(ACount));
end;

function TMdrSampleBuilder.Value(AShift: Integer): Single;
var
  LNumber: Integer;
begin
  LNumber := Next(20001) - 10000;
  Result := LNumber / (1 shl AShift);
end;

class function TMdrSampleBuilder.NegativeOf(AValue: Single): Single;
var
  LBits: Cardinal;
begin
  // -(float)x of the C: the sign bit flipped, also for 0 (which gives -0)
  LBits := PCardinal(@AValue)^ xor $80000000;
  Result := PSingle(@LBits)^;
end;

procedure TMdrSampleBuilder.PutInt(AValue: Integer);
begin
  FStream.WriteBuffer(AValue, SizeOf(AValue));
end;

procedure TMdrSampleBuilder.PutFloat(AValue: Single);
begin
  FStream.WriteBuffer(AValue, SizeOf(AValue));
end;

procedure TMdrSampleBuilder.PutWord(AValue: Word);
begin
  FStream.WriteBuffer(AValue, SizeOf(AValue));
end;

procedure TMdrSampleBuilder.PutIntAt(AAt, AValue: Integer);
var
  LPosition: Int64;
begin
  LPosition := FStream.Position;
  FStream.Position := AAt;
  FStream.WriteBuffer(AValue, SizeOf(AValue));
  FStream.Position := LPosition;
end;

procedure TMdrSampleBuilder.PutName(const AText: AnsiString; ASize: Integer; AFill: Boolean);
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  SetLength(LBytes, ASize);
  FillChar(LBytes[0], ASize, 0);
  if AFill then
    for LIndex := 0 to ASize - 1 do
      LBytes[LIndex] := Ord('A') + LIndex mod 26
  else if AText <> '' then
    Move(AText[1], LBytes[0], Length(AText));
  FStream.WriteBuffer(LBytes[0], ASize);
end;

function TMdrSampleBuilder.Build(const AName: AnsiString; ASeed, AFrames, ABones: Integer; ACompressed: Boolean;
  ALods, ATags: Integer; ALongNames: Boolean): TBytes;
var
  LFrame, LBone, LIndex, LLod, LSurface, LVertex, LWeight, LTriangle: Integer;
  LNumSurfaces, LVerts, LTriangles, LWeights, LLodStart, LSurfaceStart, LMaxWeights: Integer;
begin
  FSeed := UInt64(ASeed);
  FStream.Size := 0;
  LMaxWeights := ABones;
  if LMaxWeights > 3 then
    LMaxWeights := 3;
  if LMaxWeights < 1 then
    LMaxWeights := 1;
  PutInt($354D4452);
  PutInt(2);
  PutName(AName, 64, False);
  PutInt(AFrames);
  PutInt(ABones);
  PutInt(0);
  PutInt(ALods);
  PutInt(0);
  PutInt(ATags);
  PutInt(0);
  PutInt(0);
  if ACompressed then
    PutIntAt(80, -FStream.Position)
  else
    PutIntAt(80, FStream.Position);
  for LFrame := 0 to AFrames - 1 do
  begin
    for LIndex := 0 to 2 do
      PutFloat(NegativeOf(Next(4096) / 16));
    for LIndex := 0 to 2 do
      PutFloat(Next(4096) / 16);
    for LIndex := 0 to 2 do
      PutFloat(Value(6));
    PutFloat(Next(8192) / 8);
    if ACompressed then
    begin
      for LBone := 0 to ABones - 1 do
        for LIndex := 0 to 11 do
          PutWord(Word(Next(65536)));
    end
    else
    begin
      PutName(AnsiString(Format('frame%d', [LFrame])), 16, ALongNames and (LFrame = 0));
      for LBone := 0 to ABones - 1 do
        for LIndex := 0 to 11 do
          if LIndex mod 4 = 3 then
            PutFloat(Value(6))
          else
            PutFloat(Value(13));
    end;
  end;
  PutIntAt(88, FStream.Position);
  for LLod := 0 to ALods - 1 do
  begin
    LLodStart := FStream.Position;
    if LLod = 0 then
      LNumSurfaces := 2
    else
      LNumSurfaces := 1;
    PutInt(LNumSurfaces);
    PutInt(12);
    PutInt(0);
    for LSurface := 0 to LNumSurfaces - 1 do
    begin
      LSurfaceStart := FStream.Position;
      LVerts := 6 - LLod + LSurface;
      LTriangles := LVerts - 2;
      PutInt(0);
      PutName(AnsiString(Format('Surf_L%d_S%d_%s', [LLod, LSurface, string(AName)])), 64,
        ALongNames and (LLod = 0) and (LSurface = 0));
      PutName(AnsiString(Format('models/mdr/%s/s%d_%d', [string(AName), LLod, LSurface])), 64, False);
      PutInt(0);
      PutInt(-LSurfaceStart);
      PutInt(LVerts);
      PutInt(168 + 8);
      PutInt(LTriangles);
      PutInt(0);
      PutInt(2);
      PutInt(168);
      PutInt(0);
      PutInt(0);
      PutInt(ABones - 1);
      for LVertex := 0 to LVerts - 1 do
      begin
        for LIndex := 0 to 2 do
          PutFloat(Value(13));
        for LIndex := 0 to 1 do
          PutFloat(Value(12));
        LWeights := 1 + LVertex mod LMaxWeights;
        PutInt(LWeights);
        for LWeight := 0 to LWeights - 1 do
        begin
          if ABones > 0 then
            PutInt((LVertex + LWeight + LSurface) mod ABones)
          else
            PutInt(0);
          PutFloat(Next(16384) / 16384);
          for LIndex := 0 to 2 do
            PutFloat(Value(6));
        end;
      end;
      PutIntAt(LSurfaceStart + 152, FStream.Position - LSurfaceStart);
      for LTriangle := 0 to LTriangles - 1 do
      begin
        PutInt(0);
        PutInt(LTriangle + 1);
        PutInt(LTriangle + 2);
      end;
      PutIntAt(LSurfaceStart + 164, FStream.Position - LSurfaceStart);
    end;
    PutIntAt(LLodStart + 8, FStream.Position - LLodStart);
  end;
  PutIntAt(96, FStream.Position);
  for LIndex := 0 to ATags - 1 do
  begin
    if ABones > 0 then
      PutInt(LIndex mod ABones)
    else
      PutInt(0);
    PutName(AnsiString('tag_' + Chr(Ord('a') + LIndex mod 2)), 32, ALongNames and (LIndex = ATags - 1));
  end;
  PutIntAt(100, FStream.Position);
  Result := Copy(FStream.Bytes, 0, FStream.Size);
end;

class function TMdrSampleBuilder.MakeVariant(const ABase: TBytes; const AField: string; AValue: Integer): TBytes;
var
  LAt, LOld, LLod: Integer;
begin
  Result := Copy(ABase);
  if AField = 'ofsEndPlus' then
  begin
    Move(Result[100], LOld, 4);
    LOld := LOld + AValue;
    Move(LOld, Result[100], 4);
    Exit;
  end;
  Move(Result[88], LLod, 4);
  if AField = 'version' then
    LAt := 4
  else if AField = 'numFrames' then
    LAt := 72
  else if AField = 'numBones' then
    LAt := 76
  else if AField = 'numLODs' then
    LAt := 84
  else if AField = 'numTags' then
    LAt := 92
  else if AField = 'ofsEnd' then
    LAt := 100
  else if AField = 'surface.numVerts' then
    LAt := LLod + 12 + 140
  else if AField = 'surface.numTriangles' then
    LAt := LLod + 12 + 148
  else if AField = 'vertex.numWeights' then
    LAt := LLod + 12 + 168 + 8 + 20
  else
    raise EArgumentException.CreateFmt(SBadField, [AField]);
  Move(AValue, Result[LAt], 4);
end;

class function TMdrSampleBuilder.Fnv(const AData: TBytes): Cardinal;
var
  LIndex: Integer;
begin
  Result := 2166136261;
  for LIndex := 0 to High(AData) do
    Result := (Result xor AData[LIndex]) * 16777619;
end;

end.
