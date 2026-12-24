program ddc;

{$APPTYPE CONSOLE}

uses
  cmdline_compiler in 'cmdline_compiler.pas',
  DelphiDoom.ScriptHost.Compiled in '..\ScriptHost\DelphiDoom.ScriptHost.Compiled.pas',
  DelphiDoom.Ddc.LibraryApi.Intf in 'DelphiDoom.Ddc.LibraryApi.Intf.pas',
  DelphiDoom.Ddc.LibraryApi.Windows in 'DelphiDoom.Ddc.LibraryApi.Windows.pas',
  ddc_base in 'ddc_base.pas',
  DelphiDoom.Ddc.Console.Intf in 'DelphiDoom.Ddc.Console.Intf.pas',
  DelphiDoom.Ddc.Console.Windows in 'DelphiDoom.Ddc.Console.Windows.pas',
  DelphiDoom.Ddc.ScriptCompiler.Intf in 'DelphiDoom.Ddc.ScriptCompiler.Intf.pas',
  DelphiDoom.Ddc.ScriptCompiler.Dll in 'DelphiDoom.Ddc.ScriptCompiler.Dll.pas',
  DelphiDoom.Ddc.CommandLine in 'DelphiDoom.Ddc.CommandLine.pas';

{$R ddc_icon.res}

begin
  TDdcCommandLineRoutines.CmdLineCompiler;
end.
