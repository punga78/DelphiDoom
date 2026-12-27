{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the Wad library (DUnitX)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
program DelphiDoom.Tests.Wad;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  DelphiDoom.Tests.Shared.GuardedMemory in 'Source\DelphiDoom.Tests.Shared.GuardedMemory.pas',
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  DelphiDoom.Wad.Types in '..\Framework\Formati\Wad\DelphiDoom.Wad.Types.pas',
  DelphiDoom.Wad.Name in '..\Framework\Formati\Wad\DelphiDoom.Wad.Name.pas',
  DelphiDoom.Wad.Text in '..\Framework\Formati\Wad\DelphiDoom.Wad.Text.pas',
  DelphiDoom.Wad.FileBase in '..\Framework\Formati\Wad\DelphiDoom.Wad.FileBase.pas',
  DelphiDoom.Wad.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Intf.pas',
  DelphiDoom.Wad.Indicators in '..\Framework\Formati\Wad\DelphiDoom.Wad.Indicators.pas',
  DelphiDoom.Wad.Source.Base in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Base.pas',
  DelphiDoom.Wad.Source.Wad in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Wad.pas',
  DelphiDoom.Wad.Source.Wad2 in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Wad2.pas',
  DelphiDoom.Wad.Source.Pak in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Pak.pas',
  DelphiDoom.Wad.Zip.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.Zip.Intf.pas',
  DelphiDoom.Wad.Source.Zip in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Zip.pas',
  DelphiDoom.Wad.Source.Folder in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.Folder.pas',
  DelphiDoom.Wad.Source.SingleFile in '..\Framework\Formati\Wad\Source\DelphiDoom.Wad.Source.SingleFile.pas',
  DelphiDoom.Wad.Directory in '..\Framework\Formati\Wad\DelphiDoom.Wad.Directory.pas',
  DelphiDoom.Wad.Builder in '..\Framework\Formati\Wad\DelphiDoom.Wad.Builder.pas',
  DelphiDoom.Wad.LumpCache in '..\Framework\Formati\Wad\DelphiDoom.Wad.LumpCache.pas',
  DelphiDoom.Wad.Level.Types in '..\Framework\Formati\Wad\DelphiDoom.Wad.Level.Types.pas',
  DelphiDoom.Wad.Pak.Types in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.Types.pas',
  DelphiDoom.Wad.Pak.Intf in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.Intf.pas',
  DelphiDoom.Wad.PakPathResolver.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.PakPathResolver.Intf.pas',
  DelphiDoom.Wad.Pak.Names in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.Names.pas',
  DelphiDoom.Wad.Pak.GameDirectories in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.GameDirectories.pas',
  DelphiDoom.Wad.Pak.Index in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.Index.pas',
  DelphiDoom.Wad.Pak.PathResolver in '..\Framework\Formati\Wad\Pak\DelphiDoom.Wad.Pak.PathResolver.pas',
  DelphiDoom.Wad.Factory in '..\Framework\Formati\Wad\DelphiDoom.Wad.Factory.pas',
  DelphiDoom.IdLib.Hashing.Types in '..\Framework\Matematica\IdLib\Hashing\DelphiDoom.IdLib.Hashing.Types.pas',
  DelphiDoom.IdLib.Hashing.Md4 in '..\Framework\Matematica\IdLib\Hashing\DelphiDoom.IdLib.Hashing.Md4.pas',
  DelphiDoom.IdLib.Text.Strings in '..\Framework\Matematica\IdLib\Text\DelphiDoom.IdLib.Text.Strings.pas',
  DelphiDoom.IdLib.Core.Intf in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.Core.Intf.pas',
  DelphiDoom.IdLib.IdLibCVars.Intf in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.IdLibCVars.Intf.pas',
  DelphiDoom.IdLib.IdLibFileData in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.IdLibFileData.pas',
  DelphiDoom.IdLib.IdLibFileSystem.Intf in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.IdLibFileSystem.Intf.pas',
  DelphiDoom.IdLib.Core.Exceptions in '..\Framework\Matematica\IdLib\Core\DelphiDoom.IdLib.Core.Exceptions.pas',
  DelphiDoom.IdLib.Text.Types in '..\Framework\Matematica\IdLib\Text\DelphiDoom.IdLib.Text.Types.pas',
  DelphiDoom.IdLib.Text.Token in '..\Framework\Matematica\IdLib\Text\DelphiDoom.IdLib.Text.Token.pas',
  DelphiDoom.IdLib.Text.Str in '..\Framework\Matematica\IdLib\Text\DelphiDoom.IdLib.Text.Str.pas',
  DelphiDoom.IdLib.Text.Lexer in '..\Framework\Matematica\IdLib\Text\DelphiDoom.IdLib.Text.Lexer.pas',
  DelphiDoom.Wad.Fs.Types in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Types.pas',
  DelphiDoom.Wad.Fs.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Intf.pas',
  DelphiDoom.Wad.Fs.Search.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Search.Intf.pas',
  DelphiDoom.Wad.Fs.PureRestartOrder in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PureRestartOrder.pas',
  DelphiDoom.Tests.Wad.PureRestartOrder in 'Source\DelphiDoom.Tests.Wad.PureRestartOrder.pas',
  DelphiDoom.Tests.Wad.PureRestart in 'Source\DelphiDoom.Tests.Wad.PureRestart.pas',
  DelphiDoom.Wad.Fs.SearchArrangement.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.SearchArrangement.Intf.pas',
  DelphiDoom.Wad.Fs.GameFolder.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.GameFolder.Intf.pas',
  DelphiDoom.Wad.GameSearchFilter.Intf in '..\Framework\Formati\Wad\DelphiDoom.Wad.GameSearchFilter.Intf.pas',
  DelphiDoom.Wad.Fs.Write.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Write.Intf.pas',
  DelphiDoom.Wad.Fs.ModList.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.ModList.Intf.pas',
  DelphiDoom.Wad.Fs.PureServer.Intf in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PureServer.Intf.pas',
  DelphiDoom.Wad.Fs.Paths in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Paths.pas',
  DelphiDoom.Wad.Fs.AddonParser in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.AddonParser.pas',
  DelphiDoom.Wad.Fs.DiskWriter in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.DiskWriter.pas',
  DelphiDoom.Wad.Fs.WriteFile in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.WriteFile.pas',
  DelphiDoom.Wad.Fs.Writer in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Writer.pas',
  DelphiDoom.Wad.Fs.ModLister in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.ModLister.pas',
  DelphiDoom.Wad.Fs.PackStatus in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PackStatus.pas',
  DelphiDoom.Wad.Fs.PureServer in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PureServer.pas',
  DelphiDoom.Wad.Fs.Disk in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Disk.pas',
  DelphiDoom.Wad.Fs.Pack in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Pack.pas',
  DelphiDoom.Wad.Fs.PackLoader in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.PackLoader.pas',
  DelphiDoom.Wad.Fs.GameFile in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.GameFile.pas',
  DelphiDoom.Wad.Fs.FileSystem in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.FileSystem.pas',
  DelphiDoom.Wad.Fs.Factory in '..\Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Factory.pas',
  DelphiDoom.Wad.Dll.Intf in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.Intf.pas',
  DelphiDoom.Wad.Dll.Text in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.Text.pas',
  DelphiDoom.Wad.Dll.ErrorSink in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.ErrorSink.pas',
  DelphiDoom.Wad.Dll.SourceAdapter in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.SourceAdapter.pas',
  DelphiDoom.Wad.Dll.DirectoryAdapter in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.DirectoryAdapter.pas',
  DelphiDoom.Wad.Dll.BuilderAdapter in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.BuilderAdapter.pas',
  DelphiDoom.Wad.Dll.Engine in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.Engine.pas',
  DelphiDoom.Wad.Dll.ClientCheck in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.ClientCheck.pas',
  DelphiDoom.Wad.Dll.ClientSource in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.ClientSource.pas',
  DelphiDoom.Wad.Dll.ClientDirectory in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.ClientDirectory.pas',
  DelphiDoom.Wad.Dll.ClientBuilder in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.ClientBuilder.pas',
  DelphiDoom.Wad.Dll.Client in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.Client.pas',
  DelphiDoom.Wad.Dll.Loader in '..\Framework\Formati\Wad\Dll\DelphiDoom.Wad.Dll.Loader.pas',
  DelphiDoom.Tests.Wad.Helpers in 'Source\DelphiDoom.Tests.Wad.Helpers.pas',
  DelphiDoom.Tests.Wad.Name in 'Source\DelphiDoom.Tests.Wad.Name.pas',
  DelphiDoom.Tests.Wad.LumpText in 'Source\DelphiDoom.Tests.Wad.LumpText.pas',
  DelphiDoom.Tests.Wad.FileBase in 'Source\DelphiDoom.Tests.Wad.FileBase.pas',
  DelphiDoom.Tests.Wad.Sources in 'Source\DelphiDoom.Tests.Wad.Sources.pas',
  DelphiDoom.Tests.Wad.Directory in 'Source\DelphiDoom.Tests.Wad.Directory.pas',
  DelphiDoom.Tests.Wad.Builder in 'Source\DelphiDoom.Tests.Wad.Builder.pas',
  DelphiDoom.Tests.Wad.LumpCache in 'Source\DelphiDoom.Tests.Wad.LumpCache.pas',
  DelphiDoom.Tests.Wad.Level in 'Source\DelphiDoom.Tests.Wad.Level.pas',
  DelphiDoom.Tests.Wad.Dll in 'Source\DelphiDoom.Tests.Wad.Dll.pas',
  DelphiDoom.Tests.Wad.RealWads in 'Source\DelphiDoom.Tests.Wad.RealWads.pas',
  DelphiDoom.Tests.Wad.PakNames in 'Source\DelphiDoom.Tests.Wad.PakNames.pas',
  DelphiDoom.Tests.Wad.PakGameDirectories in 'Source\DelphiDoom.Tests.Wad.PakGameDirectories.pas',
  DelphiDoom.Tests.Wad.PakIndex in 'Source\DelphiDoom.Tests.Wad.PakIndex.pas',
  DelphiDoom.Tests.Wad.PakPathResolver in 'Source\DelphiDoom.Tests.Wad.PakPathResolver.pas',
  DelphiDoom.Tests.Wad.PathDivergence in 'Source\DelphiDoom.Tests.Wad.PathDivergence.pas',
  DelphiDoom.Tests.Wad.DiskTimestamp in 'Source\DelphiDoom.Tests.Wad.DiskTimestamp.pas',
  DelphiDoom.Tests.Wad.Pk3 in 'Source\DelphiDoom.Tests.Wad.Pk3.pas',
  DelphiDoom.Tests.Wad.MemoryDisk in 'Source\DelphiDoom.Tests.Wad.MemoryDisk.pas',
  DelphiDoom.Tests.Wad.GameFileSystem in 'Source\DelphiDoom.Tests.Wad.GameFileSystem.pas',
  DelphiDoom.Tests.Wad.MemoryWriteDisk in 'Source\DelphiDoom.Tests.Wad.MemoryWriteDisk.pas',
  DelphiDoom.Tests.Wad.GameFileWriter in 'Source\DelphiDoom.Tests.Wad.GameFileWriter.pas',
  DelphiDoom.Tests.Wad.SearchControl in 'Source\DelphiDoom.Tests.Wad.SearchControl.pas',
  DelphiDoom.Tests.Wad.GameFolderSelection in 'Source\DelphiDoom.Tests.Wad.GameFolderSelection.pas',
  DelphiDoom.Tests.Wad.PureServer in 'Source\DelphiDoom.Tests.Wad.PureServer.pas',
  DelphiDoom.Tests.Wad.ModLister in 'Source\DelphiDoom.Tests.Wad.ModLister.pas',
  DelphiDoom.Tests.Wad.AddonParser in 'Source\DelphiDoom.Tests.Wad.AddonParser.pas';

var
  Runner: ITestRunner;
  Results: IRunResults;
  Logger: ITestLogger;
  NUnitLogger: ITestLogger;

begin
  try
    TDUnitX.CheckCommandLine;
    Runner := TDUnitX.CreateRunner;
    Runner.UseRTTI := True;
    Runner.FailsOnNoAsserts := False;

    Logger := TDUnitXConsoleLogger.Create(True);
    Runner.AddLogger(Logger);
    NUnitLogger := TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile);
    Runner.AddLogger(NUnitLogger);

    Results := Runner.Execute;
    if not Results.AllPassed then
      System.ExitCode := EXIT_ERRORS;

{$IFNDEF CI}
    if TDUnitX.Options.ExitBehavior = TDUnitXExitBehavior.Pause then
    begin
      System.Write('Done.. press <Enter> key to quit.');
      System.Readln;
    end;
{$ENDIF}
  except
    on E: Exception do
      System.Writeln(E.ClassName, ': ', E.Message);
  end;
end.
