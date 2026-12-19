{******************************************************************************}
{                                                                              }
{  DelphiDoom: characterization of the runtime list of W_InitMultipleFiles     }
{  (issue #283)                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.WadRuntimeList;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework;

type
  /// <summary>
  ///   Documents the test on rtllist at the start of W_InitMultipleFiles (IdTech1\Base\w_wad.pas). The engine unit
  ///   cannot be linked in a test project: the list is modelled with a string list and the three statements
  ///   (the test of W_InitMultipleFiles, the creation of W_RuntimeLoad, the release of W_ShutDown) are copied as
  ///   they are. It proves what the statements do together, not the loading of real WAD files.
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseWadRuntimeList = class
  strict private
    var
      FList: TStringList;
      FCreated: Integer;
      FFreedWithShutDown: Integer;
    procedure CreateList;
    /// <summary>The first lines of W_InitMultipleFiles as they are: the list is recreated only if it exists</summary>
    procedure CurrentInit;
    /// <summary>The same with the test the name suggests ("not Assigned"): proposal, not engine code</summary>
    procedure ProposedInit;
    /// <summary>The creation at the start of W_RuntimeLoad and the entry it adds</summary>
    procedure RuntimeLoad(const AFileName: string);
    /// <summary>The end of W_ShutDown: frees the list the variable points to</summary>
    procedure ShutDown;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLasciareNilLaListaAlPrimoInit;
    [Test]
    procedure DovrebbeSostituireLaListaAlSecondoInit;
    [Test]
    procedure DovrebbeSvuotareLeVociDelPrimoCaricamentoAlSecondoInit;
    [Test]
    procedure DovrebbeNonLiberareLaListaSostituita;
    [Test]
    procedure LaProposta_DovrebbeConservareLeVociVecchieAlSecondoInit;
  end;

implementation

procedure TTestBaseWadRuntimeList.Setup;
begin
  FList := nil;
  FCreated := 0;
  FFreedWithShutDown := 0;
end;

procedure TTestBaseWadRuntimeList.TearDown;
begin
  // The lists the engine leaks are not freed here either: the test counts them
  FList.Free;
end;

procedure TTestBaseWadRuntimeList.CreateList;
begin
  FList := TStringList.Create;
  Inc(FCreated);
end;

procedure TTestBaseWadRuntimeList.CurrentInit;
begin
  if Assigned(FList) then
    CreateList;
end;

procedure TTestBaseWadRuntimeList.ProposedInit;
begin
  if not Assigned(FList) then
    CreateList;
end;

procedure TTestBaseWadRuntimeList.RuntimeLoad(const AFileName: string);
begin
  if not Assigned(FList) then
    CreateList;
  if FList.IndexOf(AFileName) < 0 then
    FList.Add(AFileName);
end;

procedure TTestBaseWadRuntimeList.ShutDown;
begin
  if Assigned(FList) then
  begin
    FList.Free;
    FList := nil;
    Inc(FFreedWithShutDown);
  end;
end;

procedure TTestBaseWadRuntimeList.DovrebbeLasciareNilLaListaAlPrimoInit;
begin
  CurrentInit;
  Assert.IsFalse(Assigned(FList));
  Assert.AreEqual(0, FCreated);
end;

procedure TTestBaseWadRuntimeList.DovrebbeSostituireLaListaAlSecondoInit;
begin
  CurrentInit;
  RuntimeLoad('A.WAD');
  CurrentInit;
  Assert.AreEqual(2, FCreated);
end;

procedure TTestBaseWadRuntimeList.DovrebbeSvuotareLeVociDelPrimoCaricamentoAlSecondoInit;
begin
  CurrentInit;
  RuntimeLoad('A.WAD');
  Assert.AreEqual(1, FList.Count);
  CurrentInit;
  // The directory of the second call is new: the entries of the first call (start lump, source index) are gone with it
  Assert.AreEqual(0, FList.Count);
end;

procedure TTestBaseWadRuntimeList.DovrebbeNonLiberareLaListaSostituita;
begin
  CurrentInit;
  RuntimeLoad('A.WAD');
  CurrentInit;
  ShutDown;
  // Two lists were created, the shut down frees one: the first one stays allocated
  Assert.AreEqual(2, FCreated);
  Assert.AreEqual(1, FFreedWithShutDown);
end;

procedure TTestBaseWadRuntimeList.LaProposta_DovrebbeConservareLeVociVecchieAlSecondoInit;
begin
  ProposedInit;
  RuntimeLoad('A.WAD');
  ProposedInit;
  // Stale entries would be reused by the next W_RuntimeLoad of the same file in the new directory
  Assert.AreEqual(1, FList.Count);
  Assert.AreEqual(1, FCreated);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestBaseWadRuntimeList);

end.
