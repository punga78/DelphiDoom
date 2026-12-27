{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - the MDR models of ioquake3     }
{  (reader, compressed bones, skinning, tags) on a small model written in      }
{  memory, with values worked out by hand (the parity with the C is in         }
{  DelphiDoom.Tests.Q3Render.Mdr)                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.MdrReader;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Models.Mdr.Types, DelphiDoom.Models.Mdr.Intf;

type
  [TestFixture]
  [Category('Models')]
  TTestMdrReader = class
  strict private
    type
      /// <summary>What the small model of the tests changes</summary>
      TMdrTestOptions = record
        Version: Integer;
        Bones: Integer;
        WeightBone: Integer;
        TriangleVertex: Integer;
        TagBone: Integer;
        OfsLodsShift: Integer;
        class function Defaults: TMdrTestOptions; static;
      end;
  strict private
    function BuildModel(const AOptions: TMdrTestOptions): TBytes;
    function ReadModel(const AOptions: TMdrTestOptions): IMdrModel;
    function ReasonOf(const AOptions: TMdrTestOptions): TMdrLoadError;
  public
    [Test]
    procedure DovrebbeAvereLeDimensioniDelleStructDelC;
    [Test]
    procedure DovrebbeLeggereFotogrammiSuperficiETag;
    [Test]
    procedure DovrebbeDeformareIVerticiConIPesiDelleOssa;
    [Test]
    procedure DovrebbeInterpolareLeOssaTraDueFotogrammi;
    [Test]
    procedure DovrebbeInterpolareUnTagEFermarsiAllUltimoFotogramma;
    [Test]
    procedure UnTagMancanteOUnFotogrammaNegativoDovrebbeDareLIdentita;
    [Test]
    procedure DovrebbeDecomprimereLeOssaComeMcUnCompress;
    [Test]
    procedure DovrebbeInterpolarePiuDi128Ossa;
    [Test]
    procedure DovrebbeRifiutareUnaVersioneDiversa;
    [Test]
    procedure DovrebbeRifiutareUnBloccoFuoriDalFile;
    [Test]
    procedure DovrebbeRifiutareNumeriDiOssaEVerticiCheNonEsistono;
  end;

implementation

uses
  DelphiDoom.Models.Mdr.Factory, DelphiDoom.Models.Mdr.BoneDecompressor, DelphiDoom.Models.Q3Player.Types;

class function TTestMdrReader.TMdrTestOptions.Defaults: TTestMdrReader.TMdrTestOptions;
begin
  Result.Version := MDR_VERSION;
  Result.Bones := 2;
  Result.WeightBone := 1;
  Result.TriangleVertex := 2;
  Result.TagBone := 1;
  Result.OfsLodsShift := 0;
end;

procedure PutInt(AStream: TStream; AValue: Integer);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

procedure PutFloat(AStream: TStream; AValue: Single);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

procedure PutName(AStream: TStream; const AText: AnsiString; ASize: Integer);
var
  LBytes: TBytes;
begin
  SetLength(LBytes, ASize);
  FillChar(LBytes[0], ASize, 0);
  Move(AText[1], LBytes[0], Length(AText));
  AStream.WriteBuffer(LBytes[0], ASize);
end;

procedure PutIntAt(AStream: TStream; AAt, AValue: Integer);
var
  LPosition: Int64;
begin
  LPosition := AStream.Position;
  AStream.Position := AAt;
  PutInt(AStream, AValue);
  AStream.Position := LPosition;
end;

// a bone: the identity with the translation AX, AY, AZ
procedure PutBone(AStream: TStream; AX, AY, AZ: Single);
begin
  PutFloat(AStream, 1);
  PutFloat(AStream, 0);
  PutFloat(AStream, 0);
  PutFloat(AStream, AX);
  PutFloat(AStream, 0);
  PutFloat(AStream, 1);
  PutFloat(AStream, 0);
  PutFloat(AStream, AY);
  PutFloat(AStream, 0);
  PutFloat(AStream, 0);
  PutFloat(AStream, 1);
  PutFloat(AStream, AZ);
end;

procedure PutWeight(AStream: TStream; ABone: Integer; AWeight, AX, AY, AZ: Single);
begin
  PutInt(AStream, ABone);
  PutFloat(AStream, AWeight);
  PutFloat(AStream, AX);
  PutFloat(AStream, AY);
  PutFloat(AStream, AZ);
end;

procedure PutVertex(AStream: TStream; AU, AV: Single; AWeights: Integer);
begin
  PutFloat(AStream, 0);
  PutFloat(AStream, 0);
  PutFloat(AStream, 1);
  PutFloat(AStream, AU);
  PutFloat(AStream, AV);
  PutInt(AStream, AWeights);
end;

function TTestMdrReader.BuildModel(const AOptions: TMdrTestOptions): TBytes;
var
  LStream: TBytesStream;
  LFrame, LBone, LSurface, LLod: Integer;
begin
  // header, two frames, one level with one surface of three vertexes and one triangle, one tag
  LStream := TBytesStream.Create;
  try
    PutInt(LStream, MDR_IDENT);
    PutInt(LStream, AOptions.Version);
    PutName(LStream, 'test', 64);
    PutInt(LStream, 2);
    PutInt(LStream, AOptions.Bones);
    PutInt(LStream, 104);
    PutInt(LStream, 1);
    PutInt(LStream, 0);
    PutInt(LStream, 1);
    PutInt(LStream, 0);
    PutInt(LStream, 0);
    for LFrame := 0 to 1 do
    begin
      PutFloat(LStream, -1);
      PutFloat(LStream, -2);
      PutFloat(LStream, -3);
      PutFloat(LStream, 4 + LFrame);
      PutFloat(LStream, 5);
      PutFloat(LStream, 6);
      PutFloat(LStream, 0);
      PutFloat(LStream, 0);
      PutFloat(LStream, 0);
      PutFloat(LStream, 9);
      PutName(LStream, AnsiString(Format('frame%d', [LFrame])), 16);
      // frame 0: bone 0 at (1, 2, 3), the others at (10, 0, 0); frame 1: bone 0 at (3, 2, 1), the others at (20, 0, 0)
      for LBone := 0 to AOptions.Bones - 1 do
        if LBone = 0 then
          PutBone(LStream, 1 + 2 * LFrame, 2, 3 - 2 * LFrame)
        else
          PutBone(LStream, 10 + 10 * LFrame, 0, 0);
    end;
    LLod := LStream.Position;
    PutIntAt(LStream, 88, LLod + AOptions.OfsLodsShift);
    PutInt(LStream, 1);
    PutInt(LStream, 12);
    PutInt(LStream, 0);
    LSurface := LStream.Position;
    PutInt(LStream, 0);
    PutName(LStream, 'Hand', 64);
    PutName(LStream, 'models/test/hand', 64);
    PutInt(LStream, 0);
    PutInt(LStream, -LSurface);
    PutInt(LStream, 3);
    PutInt(LStream, 168);
    PutInt(LStream, 1);
    PutInt(LStream, 0);
    PutInt(LStream, 0);
    PutInt(LStream, 0);
    PutInt(LStream, 0);
    // vertex 0: bone 0, offset (1, 0, 0); vertex 1: half of bone 0 and half of the weight bone; vertex 2: the weight
    // bone, offset (0, 1, 0)
    PutVertex(LStream, 0.25, 0.5, 1);
    PutWeight(LStream, 0, 1, 1, 0, 0);
    PutVertex(LStream, 0.5, 0.5, 2);
    PutWeight(LStream, 0, 0.5, 0, 0, 0);
    PutWeight(LStream, AOptions.WeightBone, 0.5, 0, 0, 0);
    PutVertex(LStream, 0.75, 0.5, 1);
    PutWeight(LStream, AOptions.WeightBone, 1, 0, 1, 0);
    PutIntAt(LStream, LSurface + 152, LStream.Position - LSurface);
    PutInt(LStream, 0);
    PutInt(LStream, 1);
    PutInt(LStream, AOptions.TriangleVertex);
    PutIntAt(LStream, LSurface + 164, LStream.Position - LSurface);
    PutIntAt(LStream, LLod + 8, LStream.Position - LLod);
    PutIntAt(LStream, 96, LStream.Position);
    PutInt(LStream, AOptions.TagBone);
    PutName(LStream, 'tag_hand', 32);
    PutIntAt(LStream, 100, LStream.Position);
    Result := Copy(LStream.Bytes, 0, LStream.Size);
  finally
    LStream.Free;
  end;
end;

function TTestMdrReader.ReadModel(const AOptions: TMdrTestOptions): IMdrModel;
begin
  Result := TMdrFactory.CreateReader.Read(BuildModel(AOptions), 'test.mdr');
end;

function TTestMdrReader.ReasonOf(const AOptions: TMdrTestOptions): TMdrLoadError;
begin
  Result := Low(TMdrLoadError);
  try
    ReadModel(AOptions);
    Assert.Fail('the model should be refused');
  except
    on E: EMdrException do
      Result := E.Reason;
  end;
end;

procedure TTestMdrReader.DovrebbeAvereLeDimensioniDelleStructDelC;
begin
  // sizeof of qfiles.h (32 and 64 bit alike: no pointer in the records)
  Assert.AreEqual(104, Integer(SizeOf(TMdrFileHeader)));
  Assert.AreEqual(168, Integer(SizeOf(TMdrFileSurface)));
  Assert.AreEqual(40, Integer(SizeOf(TMdrFileFrameHeader)));
  Assert.AreEqual(12, Integer(SizeOf(TMdrFileLod)));
  Assert.AreEqual(24, Integer(SizeOf(TMdrFileVertex)));
  Assert.AreEqual(20, Integer(SizeOf(TMdrFileWeight)));
  Assert.AreEqual(36, Integer(SizeOf(TMdrFileTag)));
  Assert.AreEqual(24, Integer(SizeOf(TMdrCompressedBone)));
  Assert.AreEqual(48, Integer(SizeOf(TMdrBoneMatrix)));
end;

procedure TTestMdrReader.DovrebbeLeggereFotogrammiSuperficiETag;
var
  LModel: IMdrModel;
  LSurface: TMdrSurface;
begin
  LModel := ReadModel(TMdrTestOptions.Defaults);
  Assert.AreEqual('test', string(LModel.Name));
  Assert.AreEqual(2, LModel.NumFrames);
  Assert.AreEqual(2, LModel.NumBones);
  Assert.AreEqual(1, LModel.NumLods);
  Assert.AreEqual('frame1', string(LModel.Frames[1].Name));
  Assert.AreEqual(Single(5), LModel.Frames[1].BoundsMax[0]);
  LSurface := LModel.Lods[0].Surfaces[0];
  Assert.AreEqual('hand', string(LSurface.Name), 'Q_strlwr');
  Assert.AreEqual('models/test/hand', string(LSurface.Shader));
  Assert.AreEqual<Integer>(3, Length(LSurface.Vertexes));
  Assert.AreEqual<Integer>(4, Length(LSurface.Weights));
  Assert.AreEqual(1, LSurface.Vertexes[2].NumWeights);
  Assert.AreEqual(3, LSurface.Vertexes[2].FirstWeight);
  Assert.AreEqual(1, LModel.NumTags);
  Assert.AreEqual('tag_hand', string(LModel.Tags[0].Name));
end;

procedure TTestMdrReader.DovrebbeDeformareIVerticiConIPesiDelleOssa;
var
  LXyz, LNormal: array[0..15] of Single;
begin
  FillChar(LXyz, SizeOf(LXyz), 0);
  FillChar(LNormal, SizeOf(LNormal), 0);
  TMdrFactory.CreateSkinner.Skin(ReadModel(TMdrTestOptions.Defaults), 0, 0, 0, 0, 0.5, LXyz, LNormal, 1);
  // vertex 0 (from 1): (1, 2, 3) + (1, 0, 0)
  Assert.AreEqual(Single(2), LXyz[4]);
  Assert.AreEqual(Single(2), LXyz[5]);
  Assert.AreEqual(Single(3), LXyz[6]);
  // vertex 1: half of (1, 2, 3) and half of (10, 0, 0)
  Assert.AreEqual(Single(5.5), LXyz[8]);
  Assert.AreEqual(Single(1), LXyz[9]);
  Assert.AreEqual(Single(1.5), LXyz[10]);
  // vertex 2: (10, 0, 0) + (0, 1, 0); the normal (0, 0, 1) is not moved by the identity
  Assert.AreEqual(Single(10), LXyz[12]);
  Assert.AreEqual(Single(1), LXyz[13]);
  Assert.AreEqual(Single(1), LNormal[14]);
  Assert.AreEqual(Single(0), LXyz[0], 'the vertexes before AFirstVertex are not touched');
end;

procedure TTestMdrReader.DovrebbeInterpolareLeOssaTraDueFotogrammi;
var
  LXyz, LNormal: array[0..11] of Single;
begin
  TMdrFactory.CreateSkinner.Skin(ReadModel(TMdrTestOptions.Defaults), 0, 0, 0, 1, 0.5, LXyz, LNormal, 0);
  // bone 0 halfway between (1, 2, 3) and (3, 2, 1): (2, 2, 2), plus the offset (1, 0, 0)
  Assert.AreEqual(Single(3), LXyz[0]);
  Assert.AreEqual(Single(2), LXyz[1]);
  Assert.AreEqual(Single(2), LXyz[2]);
  // the weight bone halfway between (10, 0, 0) and (20, 0, 0)
  Assert.AreEqual(Single(15), LXyz[8]);
end;

procedure TTestMdrReader.DovrebbeInterpolareUnTagEFermarsiAllUltimoFotogramma;
var
  LTag: TQ3Orientation;
begin
  Assert.IsTrue(TMdrFactory.CreateTagLerper.LerpTag(ReadModel(TMdrTestOptions.Defaults), 0, 1, 0.5, 'tag_hand',
    LTag));
  Assert.AreEqual(Single(15), LTag.Origin.X);
  Assert.AreEqual(Single(1), LTag.Axis[0].X);
  Assert.AreEqual(Single(1), LTag.Axis[2].Z);
  // frame 7 is the last one, 1
  Assert.IsTrue(TMdrFactory.CreateTagLerper.LerpTag(ReadModel(TMdrTestOptions.Defaults), 7, 7, 0, 'tag_hand', LTag));
  Assert.AreEqual(Single(20), LTag.Origin.X);
end;

procedure TTestMdrReader.UnTagMancanteOUnFotogrammaNegativoDovrebbeDareLIdentita;
var
  LTag: TQ3Orientation;
begin
  Assert.IsFalse(TMdrFactory.CreateTagLerper.LerpTag(ReadModel(TMdrTestOptions.Defaults), 0, 1, 0.5, 'tag_head',
    LTag));
  Assert.AreEqual(Single(1), LTag.Axis[1].Y);
  Assert.AreEqual(Single(0), LTag.Origin.X);
  Assert.IsFalse(TMdrFactory.CreateTagLerper.LerpTag(ReadModel(TMdrTestOptions.Defaults), -1, 0, 0.5, 'tag_hand',
    LTag));
  Assert.IsFalse(TMdrFactory.CreateTagLerper.LerpTag(nil, 0, 0, 0, 'tag_hand', LTag));
end;

procedure TTestMdrReader.DovrebbeDecomprimereLeOssaComeMcUnCompress;
var
  LComp: TMdrCompressedBone;
  LMatrix: TMdrBoneMatrix;
  LIndex: Integer;
begin
  // every number 32768: all zero
  for LIndex := 0 to 11 do
  begin
    LComp[LIndex * 2] := 0;
    LComp[LIndex * 2 + 1] := $80;
  end;
  // the first: 32768 + 64 -> translation x 1; the fourth: 32768 + 32766 -> rotation [0][0] 1
  LComp[0] := 64;
  LComp[6] := $FE;
  LComp[7] := $FF;
  TMdrBoneDecompressor.UnCompress(LComp, LMatrix);
  Assert.AreEqual(Single(1), LMatrix[3], 'mat[0][3]');
  Assert.AreEqual(Single(1), LMatrix[0], 'mat[0][0]');
  Assert.AreEqual(Single(0), LMatrix[1]);
  Assert.AreEqual(Single(0), LMatrix[11]);
end;

procedure TTestMdrReader.DovrebbeInterpolarePiuDi128Ossa;
var
  LOptions: TMdrTestOptions;
  LXyz, LNormal: array[0..11] of Single;
begin
  // the C lerps into bones[MDR_MAX_BONES] on the stack: here the work array grows
  LOptions := TMdrTestOptions.Defaults;
  LOptions.Bones := 130;
  LOptions.WeightBone := 129;
  LOptions.TagBone := 129;
  TMdrFactory.CreateSkinner.Skin(ReadModel(LOptions), 0, 0, 0, 1, 0.5, LXyz, LNormal, 0);
  Assert.AreEqual(Single(15), LXyz[8]);
end;

procedure TTestMdrReader.DovrebbeRifiutareUnaVersioneDiversa;
var
  LOptions: TMdrTestOptions;
begin
  LOptions := TMdrTestOptions.Defaults;
  LOptions.Version := 1;
  Assert.AreEqual(Ord(mleVersion), Ord(ReasonOf(LOptions)));
end;

procedure TTestMdrReader.DovrebbeRifiutareUnBloccoFuoriDalFile;
var
  LOptions: TMdrTestOptions;
  LData: TBytes;
begin
  // ofsLODs past the end: the C reads outside the buffer
  LOptions := TMdrTestOptions.Defaults;
  LOptions.OfsLodsShift := 100000;
  Assert.AreEqual(Ord(mleOutOfFile), Ord(ReasonOf(LOptions)));
  // shorter than the header
  LData := Copy(BuildModel(TMdrTestOptions.Defaults), 0, 50);
  try
    TMdrFactory.CreateReader.Read(LData, 'short');
    Assert.Fail('a file shorter than the header');
  except
    on E: EMdrException do
      Assert.AreEqual(Ord(mleOutOfFile), Ord(E.Reason));
  end;
end;

procedure TTestMdrReader.DovrebbeRifiutareNumeriDiOssaEVerticiCheNonEsistono;
var
  LOptions: TMdrTestOptions;
begin
  LOptions := TMdrTestOptions.Defaults;
  LOptions.WeightBone := 2;
  Assert.AreEqual(Ord(mleBadIndex), Ord(ReasonOf(LOptions)), 'bone of a weight');
  LOptions := TMdrTestOptions.Defaults;
  LOptions.TriangleVertex := 3;
  Assert.AreEqual(Ord(mleBadIndex), Ord(ReasonOf(LOptions)), 'vertex of a triangle');
  LOptions := TMdrTestOptions.Defaults;
  LOptions.TagBone := 2;
  Assert.AreEqual(Ord(mleBadIndex), Ord(ReasonOf(LOptions)), 'bone of a tag');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestMdrReader);

end.
