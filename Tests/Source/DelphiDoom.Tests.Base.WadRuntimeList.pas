{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the runtime list of w_wad (issue #283)                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.WadRuntimeList;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  DUnitX.TestFramework;

type
  /// <summary>
  ///   The WADs loaded at run time across two calls of W_InitMultipleFiles (the retry of d_main). The real w_wad is
  ///   compiled with the shims of Tests\Shim\Wad and reads small WAD files made in a temporary folder. A file whose
  ///   stream was not freed cannot be deleted: that is how the tests see the release.
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseWadRuntimeList = class
  strict private
    FFolder: string;
    FBaseFile: string;
    FRuntimeFile: string;
    FStreams: TList;
    procedure WriteWad(const AFileName: string; const ALumpName: AnsiString);
    procedure InitFiles;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLiberareIFileCaricatiARuntimeAlSecondoInit;
    [Test]
    procedure DovrebbeRicaricareLoStessoFileDopoUnSecondoInit;
    [Test]
    procedure DovrebbeLiberareIFileCaricatiARuntimeConLoShutDown;
    [Test]
    procedure DovrebbeRipartireDopoLoShutDown;
  end;

implementation

uses
  d_delphi,
  w_wad,
  DelphiDoom.Engine.Wad.Services;

const
  SBaseLump = 'BASELUMP';
  SRuntimeLump = 'EXTRA';

procedure TTestBaseWadRuntimeList.WriteWad(const AFileName: string; const ALumpName: AnsiString);
var
  LStream: TFileStream;
  LHeader: wadinfo_t;
  LEntry: filelump_t;
  LData: integer;
begin
  LData := $01020304;
  LHeader.identification := PWAD;
  LHeader.numlumps := 1;
  LHeader.infotableofs := SizeOf(LHeader) + SizeOf(LData);
  LEntry.filepos := SizeOf(LHeader);
  LEntry.size := SizeOf(LData);
  FillChar(LEntry.name, SizeOf(LEntry.name), 0);
  Move(ALumpName[1], LEntry.name, Length(ALumpName));

  LStream := TFileStream.Create(AFileName, fmCreate);
  try
    LStream.WriteBuffer(LHeader, SizeOf(LHeader));
    LStream.WriteBuffer(LData, SizeOf(LData));
    LStream.WriteBuffer(LEntry, SizeOf(LEntry));
  finally
    LStream.Free;
  end;
end;

procedure TTestBaseWadRuntimeList.InitFiles;
var
  LFiles: TDStringList;
begin
  LFiles := TDStringList.Create;
  try
    LFiles.Add(FBaseFile);
    TWadRoutines.W_InitMultipleFiles(LFiles);
    // the engine never frees the streams of the files of the list: the test does, to delete them
    FStreams.Add(LFiles.Objects[0]);
  finally
    LFiles.Free;
  end;
end;

procedure TTestBaseWadRuntimeList.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'dd283-' + TGUID.NewGuid.ToString);
  TDirectory.CreateDirectory(FFolder);
  FBaseFile := TPath.Combine(FFolder, 'base.wad');
  // W_RuntimeLoad turns the name to upper case
  FRuntimeFile := TPath.Combine(FFolder, 'extra.wad');
  WriteWad(FBaseFile, SBaseLump);
  WriteWad(FRuntimeFile, SRuntimeLump);
  FStreams := TList.Create;
  TWadRoutines.W_Configure(TEngineWadServices.Create);
end;

procedure TTestBaseWadRuntimeList.TearDown;
var
  LI: integer;
begin
  TWadRoutines.W_ShutDown;
  for LI := 0 to FStreams.Count - 1 do
    TObject(FStreams[LI]).Free;
  FStreams.Free;
  TDirectory.Delete(FFolder, True);
end;

procedure TTestBaseWadRuntimeList.DovrebbeLiberareIFileCaricatiARuntimeAlSecondoInit;
begin
  InitFiles;
  TWadRoutines.W_RuntimeLoad(FRuntimeFile, F_ORIGIN_WAD);

  InitFiles;

  Assert.IsTrue(System.SysUtils.DeleteFile(FRuntimeFile), 'il file caricato a runtime e'' ancora aperto');
end;

procedure TTestBaseWadRuntimeList.DovrebbeRicaricareLoStessoFileDopoUnSecondoInit;
begin
  InitFiles;
  TWadRoutines.W_RuntimeLoad(FRuntimeFile, F_ORIGIN_WAD);
  InitFiles;

  Assert.AreEqual(-1, TWadRoutines.W_CheckNumForName(SRuntimeLump));
  TWadRoutines.W_RuntimeLoad(FRuntimeFile, F_ORIGIN_WAD);

  Assert.AreEqual(2, TWadRoutines.W_NumLumps);
  Assert.AreEqual(1, TWadRoutines.W_CheckNumForName(SRuntimeLump));
end;

procedure TTestBaseWadRuntimeList.DovrebbeLiberareIFileCaricatiARuntimeConLoShutDown;
begin
  InitFiles;
  TWadRoutines.W_RuntimeLoad(FRuntimeFile, F_ORIGIN_WAD);

  TWadRoutines.W_ShutDown;

  Assert.IsTrue(System.SysUtils.DeleteFile(FRuntimeFile));
end;

procedure TTestBaseWadRuntimeList.DovrebbeRipartireDopoLoShutDown;
begin
  InitFiles;
  TWadRoutines.W_RuntimeLoad(FRuntimeFile, F_ORIGIN_WAD);
  TWadRoutines.W_ShutDown;

  InitFiles;
  TWadRoutines.W_RuntimeLoad(FRuntimeFile, F_ORIGIN_WAD);

  Assert.AreEqual(1, TWadRoutines.W_CheckNumForName(SRuntimeLump));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestBaseWadRuntimeList);

end.
