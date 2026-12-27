{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - TD3SaveClassTable and the    }
{  damaged saves of TD3RestoreGame                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveClassTable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Tests.D3Game.SaveClasses;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSaveClassTable = class
  strict private
    FLines: TStringList;
    FRig: TTestSaveClassRig;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareDiSalvareUnaClasseNonRegistrata;
    [Test]
    procedure DovrebbeRifiutareLaRegistrazioneDiUnaClasseNonDichiarata;
    [Test]
    procedure DovrebbeDireQualiClassiSiPossonoSalvare;
    [Test]
    procedure DovrebbeDareSoloErroriDelGiocoSuUnSalvataggioTronco;
    [Test]
    procedure DovrebbeLasciareGliOggettiAlChiamanteDopoRestoreObjects;
    [Test]
    procedure DovrebbeLasciareGliOggettiAlChiamanteSeRestoreObjectsFallisce;
    [Test]
    [TestCase('TroppiVertici', '0,40')]
    [TestCase('VerticiNegativi', '0,-1')]
    [TestCase('TroppiSpigoli', '1,33')]
    [TestCase('TroppiPoligoni', '2,17')]
    [TestCase('VerticeDiUnoSpigolo', '3,8')]
    [TestCase('SpigoliDiUnPoligono', '4,17')]
    [TestCase('SpigoloDiUnPoligono', '5,13')]
    [TestCase('SpigoloZeroDiUnPoligono', '5,0')]
    procedure DovrebbeRifiutareUnTraceModelFuoriDaiSuoiArray(const AField, AValue: Integer);
  strict private
    function SaveOneObject: TMemoryStream;
  end;

implementation

uses
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.SaveGame, DelphiDoom.D3Game.RestoreGame, DelphiDoom.D3Game.SaveClassTable,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.TraceModel;

procedure TTestD3GameSaveClassTable.Setup;
begin
  FLines := TStringList.Create;
  FRig := TTestSaveClassRig.Create(FLines);
end;

procedure TTestD3GameSaveClassTable.TearDown;
begin
  FreeAndNil(FRig);
  FreeAndNil(FLines);
end;

procedure TTestD3GameSaveClassTable.DovrebbeRifiutareDiSalvareUnaClasseNonRegistrata;
var
  LObject: TObject;
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
begin
  LObject := FRig.Classes.CreateInstance('hX');
  LStream := TMemoryStream.Create;
  try
    LSave := TD3SaveGame.Create(LStream, FRig.Classes, nil, nil);
    LSave.AddObject(LObject);
    Assert.WillRaiseWithMessage(
      procedure
      begin
        LSave.Close;
      end, ED3GameException, 'TD3SaveClassTable: the class ''hX'' has no Save and Restore (it cannot be saved)');
    // nothing of the object was written: the error comes before its first member
    Assert.AreEqual<Int64>(0, LStream.Size);
  finally
    LSave := nil;
    LStream.Free;
    LObject.Free;
  end;
end;

procedure TTestD3GameSaveClassTable.DovrebbeRifiutareLaRegistrazioneDiUnaClasseNonDichiarata;
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
begin
  LTable := TD3SaveClassTable.Create(FRig.ClassSystem);
  LClasses := LTable;
  Assert.WillRaise(
    procedure
    begin
      LTable.RegisterClass('hNotDeclared', nil, nil);
    end, EArgumentException);
end;

procedure TTestD3GameSaveClassTable.DovrebbeDireQualiClassiSiPossonoSalvare;
var
  LTable: TD3SaveClassTable;
  LClasses: ID3SaveClasses;
begin
  LTable := TD3SaveClassTable.Create(FRig.ClassSystem);
  LClasses := LTable;
  LTable.RegisterClass('hA', nil, nil);
  Assert.IsTrue(LTable.IsSaveable(FRig.ClassSystem.GetClass('hA')), 'hA');
  Assert.IsTrue(LTable.IsSaveable(FRig.ClassSystem.GetClass('idClass')), 'idClass');
  Assert.IsFalse(LTable.IsSaveable(FRig.ClassSystem.GetClass('hB')), 'hB');
  Assert.IsFalse(LTable.IsSaveable(FRig.ClassSystem.GetClass('hX')), 'hX');
end;

procedure TTestD3GameSaveClassTable.DovrebbeDareSoloErroriDelGiocoSuUnSalvataggioTronco;
var
  LFull: TMemoryStream;
  LPart: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
  LObject: TTestSaveC;
  LLength: Integer;
  LErrors: Integer;
begin
  LFull := TMemoryStream.Create;
  LPart := TMemoryStream.Create;
  LObject := TTestSaveC(FRig.Classes.CreateInstance('hC'));
  try
    LObject.A := 7;
    LObject.Link := LObject;
    LObject.C := 1.25;
    LObject.Name := 'name';
    LSave := TD3SaveGame.Create(LFull, FRig.Classes, nil, nil);
    LSave.WriteBuildNumber(0);
    LSave.AddObject(LObject);
    LSave.WriteObjectList;
    LSave.WriteString('after the list');
    LSave.Close;
    LSave := nil;
    LErrors := 0;
    // every save cut short: the reads stop with an error of the game and free what they made
    for LLength := 0 to LFull.Size - 1 do
    begin
      LPart.Clear;
      LPart.Write(LFull.Memory^, LLength);
      LPart.Position := 0;
      LRestore := TD3RestoreGame.Create(LPart, FRig.Classes, nil, nil, nil);
      try
        LRestore.ReadBuildNumber;
        LRestore.CreateObjects;
        LRestore.ReadString;
        LRestore.RestoreObjects;
        LRestore.DeleteObjects;
      except
        on ED3GameException do
        begin
          Inc(LErrors);
          // an error of RestoreObjects leaves the objects to the caller
          LRestore.DeleteObjects;
        end;
      end;
      LRestore := nil;
    end;
    Assert.AreEqual<Integer>(LFull.Size, LErrors);
  finally
    LObject.Free;
    LPart.Free;
    LFull.Free;
  end;
end;

function TTestD3GameSaveClassTable.SaveOneObject: TMemoryStream;
var
  LObject: TTestSaveC;
  LSave: ID3SaveGame;
begin
  Result := TMemoryStream.Create;
  LObject := TTestSaveC(FRig.Classes.CreateInstance('hC'));
  try
    LObject.A := 7;
    LObject.Link := LObject;
    LObject.C := 1.25;
    LObject.Name := 'name';
    LSave := TD3SaveGame.Create(Result, FRig.Classes, nil, nil);
    LSave.WriteBuildNumber(0);
    LSave.AddObject(LObject);
    LSave.WriteObjectList;
    LSave.Close;
    LSave := nil;
  finally
    LObject.Free;
  end;
  Result.Position := 0;
end;

procedure TTestD3GameSaveClassTable.DovrebbeLasciareGliOggettiAlChiamanteDopoRestoreObjects;
var
  LStream: TMemoryStream;
  LRestore: ID3RestoreGame;
begin
  LStream := SaveOneObject;
  try
    LRestore := TD3RestoreGame.Create(LStream, FRig.Classes, nil, nil, nil);
    LRestore.ReadBuildNumber;
    LRestore.CreateObjects;
    LRestore.RestoreObjects;
    // an error after the restore (the game reads on and fails): the objects are the caller's, who may use them
    Assert.WillRaise(
      procedure
      begin
        LRestore.Error('after the restore');
      end, ED3GameException);
    Assert.AreEqual(2, LRestore.ObjectCount, 'the objects after the error');
    Assert.AreEqual(7, TTestSaveC(LRestore.ObjectAt(1)).A, 'the object is alive');
    // DeleteObjects frees them once; a second call or an error frees nothing
    LRestore.DeleteObjects;
    Assert.AreEqual(0, LRestore.ObjectCount, 'after DeleteObjects');
    LRestore.DeleteObjects;
    Assert.WillRaise(
      procedure
      begin
        LRestore.Error('after DeleteObjects');
      end, ED3GameException);
    LRestore := nil;
  finally
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveClassTable.DovrebbeLasciareGliOggettiAlChiamanteSeRestoreObjectsFallisce;
var
  LStream: TMemoryStream;
  LRestore: ID3RestoreGame;
begin
  LStream := SaveOneObject;
  try
    // the last byte of the object is missing: RestoreObjects fails half way, the object refers to itself
    LStream.Size := LStream.Size - 1;
    LRestore := TD3RestoreGame.Create(LStream, FRig.Classes, nil, nil, nil);
    LRestore.ReadBuildNumber;
    LRestore.CreateObjects;
    Assert.WillRaise(
      procedure
      begin
        LRestore.RestoreObjects;
      end, ED3GameException);
    Assert.AreEqual(2, LRestore.ObjectCount, 'the objects are left to the caller');
    Assert.AreEqual(7, TTestSaveC(LRestore.ObjectAt(1)).A, 'the members read before the error');
    LRestore.DeleteObjects;
    Assert.AreEqual(0, LRestore.ObjectCount, 'after DeleteObjects');
    LRestore := nil;
  finally
    LStream.Free;
  end;
end;

procedure TTestD3GameSaveClassTable.DovrebbeRifiutareUnTraceModelFuoriDaiSuoiArray(const AField, AValue: Integer);
var
  LModel: TTraceModel;
  LRead: TTraceModel;
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
begin
  LStream := TMemoryStream.Create;
  LModel := TTraceModel.Create;
  LRead := TTraceModel.Create;
  try
    // a box (8 vertexes, 12 edges, 6 polygons of 4 edges), then one count or index made hostile
    LModel.SetupBox(TGeoBounds.Make(TIdVec3.Create(-8, -8, -8), TIdVec3.Create(8, 8, 8)));
    case AField of
      0:
        LModel.NumVerts := AValue;
      1:
        LModel.NumEdges := AValue;
      2:
        LModel.NumPolys := AValue;
      3:
        LModel.Edges[1].V[0] := AValue;
      4:
        LModel.Polys[0].NumEdges := AValue;
      5:
        LModel.Polys[0].Edges[0] := AValue;
    end;
    LSave := TD3SaveGame.Create(LStream, FRig.Classes, nil, nil);
    LSave.WriteTraceModel(LModel);
    LSave := nil;
    LStream.Position := 0;
    LRestore := TD3RestoreGame.Create(LStream, FRig.Classes, nil, nil, nil);
    // the original reads the counts as they are (its users index outside the arrays): here it is an error
    Assert.WillRaise(
      procedure
      begin
        LRestore.ReadTraceModel(LRead);
      end, ED3GameException);
    LRestore := nil;
  finally
    LRead.Free;
    LModel.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveClassTable);

end.
