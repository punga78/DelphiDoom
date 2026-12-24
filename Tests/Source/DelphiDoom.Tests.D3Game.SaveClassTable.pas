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
  end;

implementation

uses
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.SaveGame, DelphiDoom.D3Game.RestoreGame, DelphiDoom.D3Game.SaveClassTable;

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
          Inc(LErrors);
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

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSaveClassTable);

end.
