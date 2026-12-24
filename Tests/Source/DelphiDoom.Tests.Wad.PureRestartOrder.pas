{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Wad library - the order of the search list after a }
{  restart in pure mode (id Tech 4)                                            }
{                                                                              }
{  The golden Tests\Data\Wad\GameFs\restartorder.golden.txt was printed by the }
{  real block of FileSystem.cpp (Tools\Verifica\251, bcc32c).                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Wad.PureRestartOrder;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Wad.Fs.PureRestartOrder, DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  [TestFixture]
  [Category('wad')]
  TTestGamePureRestartOrder = class(TObject)
  strict private
    function Run(const ASearch, AWanted: string): string;
  public
    [Test]
    procedure DovrebbeDareLOrdineDelCodiceOriginale;
    [Test]
    procedure DovrebbeFallireDoveIlCodiceOriginaleGirerebbePerSempre;
  end;

implementation

function DataPath(const AName: string): string;
begin
  Result := ExpandFileName(ExtractFilePath(ParamStr(0)) + '..\..\..\..\Tests\Data\Wad\GameFs\' + AName);
end;

{ TTestGamePureRestartOrder }

// the line of the golden: the positions in the new order, the checksums of the lock
function TTestGamePureRestartOrder.Run(const ASearch, AWanted: string): string;
var
  LWords: TArray<string>;
  LPacks: TArray<IGamePack>;
  LChecksums: TArray<Cardinal>;
  LOrder, LServer: TArray<Integer>;
  LIndex: Integer;
begin
  LWords := ASearch.Split([' '], TStringSplitOptions.ExcludeEmpty);
  SetLength(LPacks, Length(LWords));
  for LIndex := 0 to High(LWords) do
    if LWords[LIndex] <> 'D' then
      LPacks[LIndex] := TFakeGamePack.Create('pak.pk4', StrToUInt(LWords[LIndex]), []);
  LWords := AWanted.Split([' '], TStringSplitOptions.ExcludeEmpty);
  SetLength(LChecksums, Length(LWords));
  for LIndex := 0 to High(LWords) do
    LChecksums[LIndex] := StrToUInt(LWords[LIndex]);
  // the original does not enter the block without checksums
  if not TGamePureRestartOrder.TryArrange(LPacks, LChecksums, LOrder, LServer) then
    Exit(' fatal');
  Result := ' order';
  for LIndex in LOrder do
    Result := Result + ' ' + IntToStr(LIndex);
  Result := Result + ' | server';
  for LIndex in LServer do
    Result := Result + ' ' + UIntToStr(LPacks[LIndex].Checksum);
end;

procedure TTestGamePureRestartOrder.DovrebbeDareLOrdineDelCodiceOriginale;
var
  LCases, LGolden: TStringList;
  LLine, LExpected: string;
  LParts: TArray<string>;
  LIndex, LGamePak: Integer;
begin
  LCases := TStringList.Create;
  LGolden := TStringList.Create;
  try
    LCases.LoadFromFile(DataPath('restartorder.cases.txt'));
    LGolden.LoadFromFile(DataPath('restartorder.golden.txt'));
    LIndex := 0;
    for LLine in LCases do
    begin
      if (LLine = '') or LLine.StartsWith('#') then
        Continue;
      LParts := LLine.Split(['|']);
      LExpected := LGolden[LIndex];
      Inc(LIndex);
      // the game pak is taken only by the block that orders, so it is checked with the pure server
      LGamePak := Pos(' | gamepak', LExpected);
      if LGamePak > 0 then
        SetLength(LExpected, LGamePak - 1);
      Assert.AreEqual(LExpected, LParts[0] + Run(LParts[1], LParts[2]), LParts[0]);
    end;
    Assert.AreEqual<Integer>(LGolden.Count, LIndex);
  finally
    LGolden.Free;
    LCases.Free;
  end;
end;

procedure TTestGamePureRestartOrder.DovrebbeFallireDoveIlCodiceOriginaleGirerebbePerSempre;
begin
  // 99 is not there: the two paks would go to the end one after the other for ever
  Assert.AreEqual(' fatal', Run('D 10 20', '99 10 20'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestGamePureRestartOrder);

end.
