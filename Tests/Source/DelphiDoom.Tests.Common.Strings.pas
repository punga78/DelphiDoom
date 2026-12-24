{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TDStrings and TDStringList of d_delphi                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.Strings;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  DUnitX.TestFramework,
  d_delphi;

type
  /// <summary>Lines, objects, name=value pairs and the reading and writing of TDStrings and TDStringList</summary>
  [TestFixture]
  [Category('common')]
  TTestCommonStrings = class(TObject)
  strict private
    FList: TDStringList;
    FFolder: string;
    function TempFile(const AName: string): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAggiungereInserireECancellare;
    [Test]
    procedure DovrebbeCrescereOltreLaCapacitaIniziale;
    [Test]
    procedure DovrebbeOrdinareSpostandoGliOggetti;
    [Test]
    procedure DovrebbeScambiareDueRigheConIlLoroOggetto;
    [Test]
    procedure DovrebbeIgnorareGliIndiciFuoriIntervallo;
    [Test]
    procedure DovrebbeNonSostituireLaRigaZero;
    [Test]
    procedure DovrebbeCercareSenzaDistinguereLeMaiuscole;
    [Test]
    procedure DovrebbeLeggereEScrivereLeCoppieNomeValore;
    [Test]
    procedure DovrebbeUnireEDividereIlTesto;
    [Test]
    procedure DovrebbeUnireEDividereIlTestoConVirgole;
    [Test]
    procedure DovrebbeConfrontareDueListe;
    [Test]
    procedure DovrebbeDareUnaCopiaDelTesto;
    [Test]
    procedure DovrebbeSalvareERileggereUnFile;
    [Test]
    procedure DovrebbeLeggereUnFileUtf16ComeTestoAOttoBit;
    [Test]
    procedure DovrebbeDareFalsoSeIlFileNonSiApre;
    [Test]
    procedure DovrebbeLeggereDaUnoStream;
    [Test]
    [TestCase('solo bom', '255;254|-', '|')]
    [TestCase('due caratteri', '255;254;97;0;98;0|ab', '|')]
    [TestCase('otto bit', '97;98|ab', '|')]
    [TestCase('un byte', '97|a', '|')]
    [TestCase('si ferma allo zero', '97;0;98|a', '|')]
    procedure DovrebbeLeggereUnoStreamDiByte(const ABytes, AExpected: string);
    [Test]
    procedure DovrebbeSvuotareLaListaPerUnoStreamVuoto;
    [Test]
    procedure DovrebbeUsareIComportamentiDiBaseSenzaOggetti;
    [Test]
    procedure DovrebbeSpostareESostituireConLaClasseDiBase;
  end;

implementation

uses
  DelphiDoom.Tests.Common.FakeStrings;

procedure TTestCommonStrings.Setup;
begin
  FList := TDStringList.Create;
  FFolder := TPath.Combine(TPath.GetTempPath, 'DelphiDoomStrings_' + TPath.GetGUIDFileName(False));
  TDirectory.CreateDirectory(FFolder);
end;

procedure TTestCommonStrings.TearDown;
begin
  FList.Free;
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

function TTestCommonStrings.TempFile(const AName: string): string;
begin
  Result := TPath.Combine(FFolder, AName);
end;

procedure TTestCommonStrings.DovrebbeAggiungereInserireECancellare;
begin
  Assert.AreEqual(0, FList.Add('b'));
  FList.Insert(0, 'a');
  FList.Insert(2, 'c');
  FList.Append('d');
  Assert.AreEqual(4, FList.Add('%s%d', ['e', 1]));
  Assert.AreEqual('a'#13#10'b'#13#10'c'#13#10'd'#13#10'e1'#13#10, FList.Text);
  FList.Delete(1);
  Assert.AreEqual('c', FList[1]);
  FList.Delete(FList.Count - 1);
  Assert.AreEqual(3, FList.Count);
  FList.Clear;
  Assert.AreEqual(0, FList.Count);
  Assert.AreEqual(0, FList.Capacity);
  FList.Clear;
  Assert.AreEqual(0, FList.Count);
end;

procedure TTestCommonStrings.DovrebbeCrescereOltreLaCapacitaIniziale;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 199 do
    FList.Add(IntToStr(LIndex));
  Assert.AreEqual(200, FList.Count);
  Assert.IsTrue(FList.Capacity >= 200);
  Assert.AreEqual('0', FList[0]);
  Assert.AreEqual('199', FList[199]);
end;

procedure TTestCommonStrings.DovrebbeOrdinareSpostandoGliOggetti;
var
  LFirst, LSecond: TObject;
  LIndex: Integer;
begin
  LFirst := TObject.Create;
  LSecond := TObject.Create;
  try
    FList.Sort;
    FList.AddObject('z', LFirst);
    FList.AddObject('a', LSecond);
    for LIndex := 20 downto 1 do
      FList.Add('m' + Format('%.2d', [LIndex]));
    FList.Sort;
    Assert.AreEqual('a', FList[0]);
    Assert.AreSame(LSecond, FList.Objects[0]);
    Assert.AreEqual('m01', FList[1]);
    Assert.AreEqual('z', FList[21]);
    Assert.AreSame(LFirst, FList.Objects[21]);
    Assert.AreEqual(21, FList.IndexOfObject(LFirst));
    Assert.AreEqual(-1, FList.IndexOfObject(Self));
  finally
    LFirst.Free;
    LSecond.Free;
  end;
end;

procedure TTestCommonStrings.DovrebbeScambiareDueRigheConIlLoroOggetto;
begin
  FList.AddObject('a', Self);
  FList.Add('b');
  FList.Exchange(0, 1);
  Assert.AreEqual('b', FList[0]);
  Assert.AreSame(TObject(Self), FList.Objects[1]);
  // un indice fuori intervallo non scambia nulla
  FList.Exchange(-1, 0);
  FList.Exchange(0, 2);
  Assert.AreEqual('b', FList[0]);
end;

procedure TTestCommonStrings.DovrebbeIgnorareGliIndiciFuoriIntervallo;
begin
  FList.Add('a');
  Assert.AreEqual('', FList[-1]);
  Assert.AreEqual('', FList[1]);
  Assert.IsNull(FList.Objects[1]);
  FList.Objects[1] := Self;
  FList.Delete(-1);
  FList.Delete(1);
  FList.Insert(5, 'x');
  FList.Insert(-1, 'x');
  Assert.AreEqual(1, FList.Count);
  FList.Objects[0] := Self;
  Assert.AreSame(TObject(Self), FList.Objects[0]);
end;

procedure TTestCommonStrings.DovrebbeNonSostituireLaRigaZero;
begin
  // difetto conservato (docs\PIANO_TUTTO_A_CLASSI.md): Put accetta solo gli indici maggiori di zero
  FList.Add('a');
  FList.Add('b');
  FList[0] := 'x';
  FList[1] := 'y';
  Assert.AreEqual('a', FList[0]);
  Assert.AreEqual('y', FList[1]);
end;

procedure TTestCommonStrings.DovrebbeCercareSenzaDistinguereLeMaiuscole;
begin
  FList.Add('Doom');
  FList.Add('Heretic');
  Assert.AreEqual(1, FList.IndexOf('HERETIC'));
  Assert.AreEqual(-1, FList.IndexOf('Hexen'));
end;

procedure TTestCommonStrings.DovrebbeLeggereEScrivereLeCoppieNomeValore;
begin
  FList.Add('testa');
  FList.Add('a=1');
  FList.Add('b=2=3');
  Assert.AreEqual('1', FList.Values['a']);
  Assert.AreEqual('2=3', FList.Values['b']);
  Assert.AreEqual('', FList.Values['c']);
  Assert.AreEqual(1, FList.IndexOfName('a'));
  Assert.AreEqual(-1, FList.IndexOfName('c'));
  Assert.AreEqual('b', FList.Names[2]);
  Assert.AreEqual('', FList.Names[0]);
  Assert.AreEqual('1', FList.ValuesIdx[1]);
  Assert.AreEqual('', FList.ValuesIdx[0]);
  FList.Values['a'] := '9';
  Assert.AreEqual('9', FList.Values['a']);
  FList.Values['c'] := '4';
  Assert.AreEqual('4', FList.Values['c']);
  Assert.AreEqual(4, FList.Count);
  FList.Values['c'] := '';
  FList.Values['non c''e'] := '';
  Assert.AreEqual(3, FList.Count);
end;

procedure TTestCommonStrings.DovrebbeUnireEDividereIlTesto;
begin
  FList.Text := 'a'#13#10#10'b'#13'c';
  Assert.AreEqual(4, FList.Count);
  Assert.AreEqual('', FList[1]);
  Assert.AreEqual('c', FList[3]);
  FList.SetText('x'#10'y');
  Assert.AreEqual('x'#13#10'y'#13#10, FList.Text);
  FList.Text := '';
  Assert.AreEqual(0, FList.Count);
  Assert.AreEqual('', FList.Text);
end;

procedure TTestCommonStrings.DovrebbeUnireEDividereIlTestoConVirgole;
begin
  Assert.AreEqual('', FList.CommaText);
  FList.Add('');
  Assert.AreEqual('""', FList.CommaText);
  FList.Clear;
  FList.Add('a');
  FList.Add('b c');
  FList.Add('d,e');
  Assert.AreEqual('a,"b c","d,e"', FList.CommaText);
  FList.CommaText := '  x , "y z",w v  ';
  Assert.AreEqual(4, FList.Count);
  Assert.AreEqual('x', FList[0]);
  Assert.AreEqual('y z', FList[1]);
  Assert.AreEqual('w', FList[2]);
  Assert.AreEqual('v', FList[3]);
end;

procedure TTestCommonStrings.DovrebbeConfrontareDueListe;
var
  LOther: TDStringList;
begin
  LOther := TDStringList.Create;
  try
    FList.AddObject('a', Self);
    Assert.IsFalse(FList.Equals(LOther));
    LOther.Add('A');
    Assert.IsFalse(FList.Equals(LOther));
    LOther.Clear;
    LOther.AddStrings(FList);
    Assert.IsTrue(FList.Equals(LOther));
    Assert.AreSame(TObject(Self), LOther.Objects[0]);
  finally
    LOther.Free;
  end;
end;

procedure TTestCommonStrings.DovrebbeDareUnaCopiaDelTesto;
var
  LText: PChar;
begin
  FList.Add('a');
  LText := FList.GetText;
  try
    Assert.AreEqual('a'#13#10, string(LText));
  finally
    StrDispose(LText);
  end;
end;

procedure TTestCommonStrings.DovrebbeSalvareERileggereUnFile;
var
  LName: string;
begin
  LName := TempFile('righe.txt');
  FList.Add('uno');
  FList.Add('due');
  Assert.IsTrue(FList.SaveToFile(LName));
  Assert.AreEqual(Int64(10), Int64(Length(System.IOUtils.TFile.ReadAllBytes(LName))));
  FList.Clear;
  Assert.IsTrue(FList.LoadFromFile(LName));
  Assert.AreEqual('due', FList[1]);
  FList.Clear;
  Assert.IsTrue(FList.SaveToFile(LName));
  Assert.IsTrue(FList.LoadFromFile(LName));
  Assert.AreEqual(0, FList.Count);
end;

procedure TTestCommonStrings.DovrebbeLeggereUnFileUtf16ComeTestoAOttoBit;
var
  LName: string;
begin
  LName := TempFile('utf16.txt');
  System.IOUtils.TFile.WriteAllBytes(LName, TBytes.Create($FF, $FE, Ord('a'), 0, Ord('b'), 0));
  Assert.IsTrue(FList.LoadFromFile(LName));
  Assert.AreEqual(1, FList.Count);
  Assert.AreEqual('ab', FList[0]);
end;

procedure TTestCommonStrings.DovrebbeDareFalsoSeIlFileNonSiApre;
begin
  Assert.IsFalse(FList.LoadFromFile(TempFile('manca.txt')));
  Assert.IsFalse(FList.SaveToFile(TempFile('cartella\manca\x.txt')));
end;

procedure TTestCommonStrings.DovrebbeLeggereDaUnoStream;
var
  LStream: TDMemoryStream;
  LBytes: AnsiString;
begin
  LStream := TDMemoryStream.Create;
  try
    LBytes := 'a'#13#10'b'#10'c';
    LStream.Write(LBytes[1], Length(LBytes));
    Assert.IsTrue(FList.LoadFromStream(LStream));
    Assert.AreEqual(3, FList.Count);
    Assert.AreEqual('c', FList[2]);
  finally
    LStream.Free;
  end;
end;

procedure TTestCommonStrings.DovrebbeLeggereUnoStreamDiByte(const ABytes, AExpected: string);
var
  LStream: TDMemoryStream;
  LByte: Byte;
  LText: string;
begin
  LStream := TDMemoryStream.Create;
  try
    for LText in ABytes.Split([';']) do
    begin
      LByte := StrToInt(LText);
      LStream.Write(LByte, 1);
    end;
    Assert.IsTrue(FList.LoadFromStream(LStream));
    if AExpected = '-' then
      Assert.AreEqual(0, FList.Count)
    else
    begin
      Assert.AreEqual(1, FList.Count);
      Assert.AreEqual(AExpected, FList[0]);
    end;
  finally
    LStream.Free;
  end;
end;

procedure TTestCommonStrings.DovrebbeSvuotareLaListaPerUnoStreamVuoto;
var
  LStream: TDMemoryStream;
begin
  LStream := TDMemoryStream.Create;
  try
    FList.Add('a');
    Assert.IsTrue(FList.LoadFromStream(LStream));
    Assert.AreEqual(0, FList.Count);
  finally
    LStream.Free;
  end;
end;

procedure TTestCommonStrings.DovrebbeUsareIComportamentiDiBaseSenzaOggetti;
var
  LFake: TFakeStrings;
begin
  LFake := TFakeStrings.Create;
  try
    Assert.AreEqual(0, LFake.AddObject('a', Self));
    // la classe di base non conserva oggetti
    Assert.IsNull(LFake.Objects[0]);
    Assert.AreEqual(1, LFake.Capacity);
    LFake.Capacity := 99;
    Assert.AreEqual(1, LFake.Capacity);
  finally
    LFake.Free;
  end;
end;

procedure TTestCommonStrings.DovrebbeSpostareESostituireConLaClasseDiBase;
var
  LFake: TFakeStrings;
begin
  LFake := TFakeStrings.Create;
  try
    LFake.Add('a');
    LFake.Add('b');
    LFake.Add('c');
    LFake.Move(0, 2);
    Assert.AreEqual('b'#13#10'c'#13#10'a'#13#10, LFake.Text);
    LFake.Move(1, 1);
    LFake[1] := 'z';
    Assert.AreEqual('b'#13#10'z'#13#10'a'#13#10, LFake.Text);
    LFake.Exchange(0, 2);
    Assert.AreEqual('a'#13#10'z'#13#10'b'#13#10, LFake.Text);
  finally
    LFake.Free;
  end;
end;

end.
